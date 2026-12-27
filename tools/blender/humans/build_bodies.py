# Rechnet aus people.py die Körper aller Figuren und legt sie als Zahlen in tools/blender/humans/bodies/ ab. Läuft IN Blender.
#
# Nur nötig, wenn sich people.py ändert. Dafür braucht es zwei Dinge, die NICHT im Projekt liegen (Quellen: THIRD_PARTY_LICENSES.md):
# die Blender-Erweiterung MPFB (MakeHuman) und das Paket «makehuman_system_assets» (CC0). Mit eigenem Blender-Benutzerordner
# (BLENDER_USER_RESOURCES) bleibt das normale Blender unverändert:
#
#   blender --background --python tools/blender/humans/build_bodies.py -- <Ordner mit den MakeHuman-Dateien> [Namen]
#
# Jede Datei enthält die Punkte (Zehntelmillimeter) von Körper, Augen und Brauen/Wimpern in der Haltung, in der die Kleider gebaut sind: Arme
# schräg nach unten, Finger leicht gekrümmt, Blick nach +Y, Füsse auf z = 0, linke Hand bei −X. Dreiecke, UV und Knochen-
# gewichte sind bei allen gleich und stehen einmal in topology.npz. Zusammengebaut wird die Figur in lib/human.py.

import glob
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import people  # noqa: E402
from bl_ext.user_default.mpfb.services.humanservice import HumanService  # noqa: E402
from bl_ext.user_default.mpfb.services.targetservice import TargetService  # noqa: E402

ARGUMENTS = sys.argv[sys.argv.index("--") + 1:]
ASSETS = Path(ARGUMENTS[0])
TARGET = HERE / "bodies"
ARM_ANGLE: float = 27.0                          # Grad von der Senkrechten, wie im Baukasten der Kleider
FINGER_BEND: dict[str, float] = {"index": 13, "middle": 17, "ring": 20, "pinky": 23, "thumb": 14}      # Grad je Fingerglied

# Knochen von MakeHuman (Skelett «game_engine») → Knochen im Spiel
BONES: dict[str, str] = {"pelvis": "Hips", "spine_01": "Spine", "spine_02": "Chest", "spine_03": "Chest", "neck_01": "Neck", "head": "Head"}
SIDE_BONES: dict[str, str] = {"clavicle": "Shoulder", "upperarm": "UpperArm", "lowerarm": "LowerArm", "hand": "Hand", "thigh": "UpperLeg",
                              "calf": "LowerLeg", "foot": "Foot", "ball": "Foot"}
SIDE_BONES |= {f"{finger}_0{n}": "Hand" for finger in FINGER_BEND for n in (1, 2, 3)}
for _name, _bone in SIDE_BONES.items():
    BONES[_name + "_l"], BONES[_name + "_r"] = "Left" + _bone, "Right" + _bone
BODY_POINTS: int = 13380                         # so viele Punkte hat der Körper, danach kommen Hilfspunkte von MakeHuman
ALL_POINTS: int = 19158                          # samt den Hilfspunkten, an denen Kleider und Haare hängen
# Sichtbare Teile der Haut (Feld «pieces» je Fläche). 0 = liegt immer unter Kleidern: Das Spiel bekommt davon weder Netz noch Bild.
PIECES: tuple[str, ...] = ("", "Head", "Arms", "Hands", "Legs", "Feet")
GAME_BONES: list[str] = ["Hips", "Spine", "Chest", "Neck", "Head"] + [s + b for s in ("Left", "Right") for b in (
    "Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")]


def asset(name: str) -> str:
    return sorted(glob.glob(f"{ASSETS.as_posix()}/**/{name}.mhclo", recursive=True))[0]


def add_shape(human: bpy.types.Object, name: str, value: float) -> None:
    area, target = name.split("/")
    for side in ("l", "r") if "*" in target else ("",):
        TargetService.load_target(human, TargetService.target_full_path(target.replace("*", side)), weight=value, name=target.replace("*", side))


# Alle bekommen das Netz der ersten Brauen. Welche Haare darauf liegen, wählt lib/human.py über das Feld im Bild.
def make(body: people.Body) -> tuple[bpy.types.Object, list[bpy.types.Object], bpy.types.Object]:
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    info = TargetService.get_default_macro_info_dict()
    info.update(gender=body.gender, age=body.age, weight=body.weight, muscle=body.muscle, proportions=body.proportions, height=body.tall)
    info["race"] = dict(zip(("caucasian", "asian", "african"), body.race))
    human = HumanService.create_human(mask_helpers=False, macro_detail_dict=info)
    for name, value in body.shape.items():
        add_shape(human, name, value)
    if body.smile > 0:
        for unit, share in (("mouth-corner-puller", 0.75), ("mouth-elevation", 0.12)):
            add_expression(human, unit, body.smile * share)
    add_shape(human, "eyebrows/eyebrows-trans-up", body.lively)
    add_shape(human, "eyebrows/eyebrows-angle-up", body.lively * 0.8)
    rig = HumanService.add_builtin_rig(human, "game_engine")
    parts = [HumanService.add_mhclo_asset(asset(name), human, asset_type=kind, subdiv_levels=0)
             for kind, name in (("Eyes", "low-poly"), ("Eyebrows", "eyebrow001"), ("Eyelashes", "eyelashes01"))]
    return human, parts, rig


def add_expression(human: bpy.types.Object, unit: str, value: float) -> None:
    files = glob.glob(f"{Path(TargetService.target_full_path('nose-hump-incr')).parents[1].as_posix()}/expression/units/caucasian/{unit}.target*")
    TargetService.load_target(human, files[0], weight=value, name=unit)


def pose(rig: bpy.types.Object) -> None:
    """Arme in die Haltung der Kleider bringen und Finger leicht krümmen. Blender schaut hier noch nach −Y (MakeHuman)."""
    bones = rig.pose.bones

    def turn(name: str, rotation: Matrix) -> None:
        bone = bones[name]
        head = bone.matrix.translation.copy()
        bone.matrix = Matrix.Translation(head) @ rotation.to_4x4() @ Matrix.Translation(-head) @ bone.matrix
        bpy.context.view_layer.update()

    for side, sign in (("l", 1), ("r", -1)):
        goal = Vector((sign * math.sin(math.radians(ARM_ANGLE)), 0, -math.cos(math.radians(ARM_ANGLE))))
        for name, child in (("upperarm", "lowerarm"), ("lowerarm", "hand"), ("hand", "middle_01")):
            now = (bones[f"{child}_{side}"].head - bones[f"{name}_{side}"].head).normalized()
            turn(f"{name}_{side}", now.rotation_difference(goal).to_matrix())
        across = (bones[f"index_01_{side}"].head - bones[f"pinky_01_{side}"].head).normalized()
        palm = goal.cross(across) * sign                      # zeigt aus der Handfläche heraus
        for finger, degrees in FINGER_BEND.items():
            for n in (1, 2, 3):
                bone = bones[f"{finger}_0{n}_{side}"]
                axis = (bone.tail - bone.head).normalized().cross(palm)
                if axis.length > 0.05:
                    turn(bone.name, Matrix.Rotation(math.radians(degrees), 3, axis.normalized()))


def pieces_of(points: np.ndarray, faces: np.ndarray, weights: np.ndarray, joints: dict[str, np.ndarray]) -> np.ndarray:
    """Teilt die Flächen des Körpers auf (Haltung und Grösse der Spielfigur)."""
    corners = np.where(faces < 0, faces[:, :1], faces)
    middle, share = points[corners].mean(1), weights[corners].mean(1)
    tall = points[:, 2].max()

    def of(*names: str) -> np.ndarray:
        return sum(share[:, GAME_BONES.index(side + name)] for side in ("Left", "Right") for name in names)

    crotch = points[(np.abs(points[:, 0]) < 0.012) & (points[:, 2] > 0.35 * tall)][:, 2].min()
    result = np.zeros(len(faces), dtype=np.int8)
    collar = joints["LeftUpperArm_head"][2]
    result[(middle[:, 2] > collar - 0.012 * tall) & (np.abs(middle[:, 0]) < 0.088 * tall) & (of("UpperArm", "LowerArm", "Hand") < 0.3)] = 1
    axis = joints["LeftHand_head"] - joints["LeftUpperArm_head"]
    mirrored = np.abs(middle) * [-1, 0, 0] + middle * [0, 1, 1]
    along = (mirrored - joints["LeftUpperArm_head"]) @ axis / (axis @ axis)
    arm = of("UpperArm", "LowerArm", "Hand") > 0.5
    result[arm & (along > 0.10)] = 2
    result[arm & (along > 0.88)] = 3
    leg = of("UpperLeg", "LowerLeg", "Foot") > 0.5
    result[leg & (middle[:, 2] < crotch - 0.095 * tall)] = 4
    result[leg & (middle[:, 2] < joints["LeftFoot_head"][2] + 0.045 * tall)] = 5
    print("Flächen je Teil:", {name or "verdeckt": int((result == i).sum()) for i, name in enumerate(PIECES)})
    return result


def points_of(obj: bpy.types.Object) -> np.ndarray:
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    flat = np.empty(len(evaluated.data.vertices) * 3, dtype=np.float32)
    evaluated.data.vertices.foreach_get("co", flat)
    matrix = np.array(evaluated.matrix_world)
    points = flat.reshape(-1, 3) @ matrix[:3, :3].T + matrix[:3, 3]
    return points * np.array([-1, -1, 1])                     # nach +Y schauen, linke Hand bei −X


def topology(objects: list[bpy.types.Object]) -> dict[str, np.ndarray]:
    result = {}
    for key, obj in zip(("body", "eyes", "brows", "lashes"), objects):
        mesh = obj.data
        keep = [p for p in mesh.polygons]
        if key == "body":                                     # Hilfsflächen von MakeHuman (für Kleider) weglassen
            group = obj.vertex_groups["body"].index
            is_body = np.array([any(g.group == group for g in v.groups) for v in mesh.vertices])
            private = obj.vertex_groups["genitals"].index
            is_body &= np.array([all(g.group != private for g in v.groups) for v in mesh.vertices])
            keep = [p for p in keep if all(is_body[i] for i in p.vertices)]
        result[key + "_faces"] = np.array([list(p.vertices) if len(p.vertices) == 4 else [*p.vertices, -1] for p in keep], dtype=np.int32)
        uvs = mesh.uv_layers.active.data
        result[key + "_uvs"] = np.array([[tuple(uvs[i].uv) for i in p.loop_indices] + [(0, 0)] * (4 - len(p.vertices)) for p in keep], dtype=np.float32)
    human = objects[0]
    names = {g.index: BONES.get(g.name) for g in human.vertex_groups}
    count = ALL_POINTS                 # die Punkte des Körpers stehen vor den Hilfspunkten
    weights = np.zeros((count, len(GAME_BONES)), dtype=np.float32)
    for vertex in human.data.vertices[:count]:
        for entry in vertex.groups:
            if names[entry.group]:
                weights[vertex.index, GAME_BONES.index(names[entry.group])] += entry.weight
    weights /= np.maximum(weights.sum(1, keepdims=True), 1e-6)
    result["weights"], result["helper_weights"] = weights[:BODY_POINTS], weights[BODY_POINTS:]
    ears = human.vertex_groups["ears"].index
    result["ears"] = np.array([any(g.group == ears for g in v.groups) for v in human.data.vertices[:BODY_POINTS]])
    result["bones"] = np.array(GAME_BONES)
    return result


def measure(body: people.Body) -> dict[str, np.ndarray]:
    human, parts, rig = make(body)
    pose(rig)
    result = {key: points_of(obj) for key, obj in zip(("body", "eyes", "brows", "lashes"), [human, *parts])}
    to_game = np.array(rig.matrix_world)
    joints = {}
    for name, game in BONES.items():
        if game + "_head" not in joints:                      # erster Knochen der Kette = Gelenk
            bone = rig.pose.bones[name]
            joints[game + "_head"], joints[game + "_tail"] = np.array(bone.head), np.array(bone.tail)
    for side, game in (("l", "Left"), ("r", "Right")):
        joints[game + "Hand_tail"] = np.array(rig.pose.bones[f"middle_03_{side}"].tail)
        joints[game + "Foot_tail"] = np.array(rig.pose.bones[f"ball_{side}"].tail)
    result["helper"] = result["body"][BODY_POINTS:ALL_POINTS]     # daran hängen die Kleider aus build_wear.py
    result["body"] = result["body"][:BODY_POINTS]
    floor = result["body"][:, 2].min()
    for key in result:
        result[key][:, 2] -= floor
    for key, place in joints.items():
        result[key] = ((to_game[:3, :3] @ place + to_game[:3, 3]) * np.array([-1, -1, 1]) - np.array([0, 0, floor])).astype(np.float32)
    if body is people.PLAYER:
        shared = topology([human, *parts])
        shared["pieces"] = pieces_of(result["body"], shared["body_faces"], shared["weights"], result)
        np.savez_compressed(TARGET / "topology.npz", **shared)
    for key in ("body", "helper", "eyes", "brows", "lashes"):  # Zehntelmillimeter genügen und machen die Dateien klein
        result[key] = np.round(result[key] * 10000).astype(np.int16)
    return result


def main() -> None:
    TARGET.mkdir(exist_ok=True)
    wanted = ARGUMENTS[1:]
    if not wanted or "player" in wanted:
        np.savez_compressed(TARGET / "player.npz", **measure(people.PLAYER))
        np.savez_compressed(TARGET / "player_sturdy.npz", **measure(people.PLAYER_STURDY))
        for index, face in enumerate(people.FACES):
            np.savez_compressed(TARGET / f"face_{index + 1}.npz", **{k: v for k, v in measure(face).items() if k in ("body", "helper", "eyes", "brows", "lashes")
                                                                     or k.startswith("Head")})
    for name, body in people.PEOPLE.items():
        if not wanted or name in wanted:
            np.savez_compressed(TARGET / f"{name}.npz", **measure(body))
            print("fertig:", name)


main()
