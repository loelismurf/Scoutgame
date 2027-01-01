# Realistische Figuren (läuft IN Blender): Körper aus tools/blender/humans/bodies/ plus Kleider und Haare aus dem Baukasten.
#
# Die Kleider (player_clothes.py) und Haare (player_hair.py) sind für den Körper aus player_kit.py gebaut, den «Schnitt».
# Fitting überträgt jeden Punkt auf einen anderen Körper: Die Höhe wird zwischen Merkpunkten umgerechnet (Sohle, Schritt,
# Schulter, Kinn, Augen, Scheitel). Quer dazu bleibt der Abstand zur Haut gleich. Danach wird jeder Punkt, der trotzdem
# im Körper steckt, herausgeschoben. So passen alle Kleider allen Figuren, vom Kind bis zum Grossvater.
#
# Alles in Metern: x zur Seite (linke Hand bei −x), y nach vorn, z nach oben.

import math
from pathlib import Path

import bmesh
import bpy
import figure as fg
import figure_moves as moves
import model_shapes as ms
import numpy as np
import player_hair
import player_shape as ps
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
from player_kit import PlayerKit

BODIES: Path = Path(__file__).resolve().parents[1] / "humans" / "bodies"
TOPOLOGY = np.load(BODIES / "topology.npz")
BONES: list[str] = [str(name) for name in TOPOLOGY["bones"]]
CORNERS: np.ndarray = np.where(TOPOLOGY["body_faces"] < 0, TOPOLOGY["body_faces"][:, :1], TOPOLOGY["body_faces"])
HEAD, ARMS, HANDS, LEGS, FEET = 1, 2, 3, 4, 5    # TOPOLOGY["pieces"]
SKIN, EYES, BROWS = "human_skin", "human_eyes", "human_brows"
LASH_FIELD: int = 13                             # Feld der Wimpern in human_brows.png (1–12 = Brauen)
ARM_ANGLE: float = 27.0                          # wie in build_bodies.py
HAIRLINE_SHARE: float = 0.45                      # So hoch zwischen Augen und Scheitel beginnt vorn das Haar.
PARTS: tuple[str, ...] = ("body", "eyes", "brows", "lashes", "helper")      # helper: Hilfspunkte, an denen Kleider hängen (Wear)


def share(*names: str) -> np.ndarray:
    """Anteil dieser Knochen an jedem Punkt des Körpers."""
    return TOPOLOGY["weights"][:, [i for i, bone in enumerate(BONES) if bone in names]].sum(1)


class Body:
    """Punkte und Gelenke einer Figur, auf die gewünschte Grösse gebracht."""

    def __init__(self, name: str, height: float) -> None:
        data = np.load(BODIES / f"{name}.npz")
        self.points = {key: data[key].astype(float) / 10000 for key in PARTS}
        self.height = height
        scale = height / self.points["body"][:, 2].max()
        for key in PARTS:
            self.points[key] *= scale
        self.joints = {key: data[key].astype(float) * scale for key in data.files if data[key].ndim == 1}

    def bones(self) -> fg.Bones:
        j = {name: Vector(place) for name, place in self.joints.items()}

        def middle(place: Vector) -> Vector:
            return Vector((0, place.y, place.z))

        hips = middle(j["LeftUpperLeg_head"])
        crown = Vector((0, j["Head_head"].y, self.height))
        bones: fg.Bones = {
            "Hips": ("", hips, middle(j["Spine_head"])), "Spine": ("Hips", middle(j["Spine_head"]), middle(j["Chest_head"])),
            "Chest": ("Spine", middle(j["Chest_head"]), middle(j["Neck_head"])),
            "Neck": ("Chest", middle(j["Neck_head"]), middle(j["Head_head"])), "Head": ("Neck", middle(j["Head_head"]), crown)}
        for side in ("Right", "Left"):
            bones[side + "Shoulder"] = ("Chest", j[side + "Shoulder_head"], j[side + "UpperArm_head"])
            bones[side + "UpperArm"] = (side + "Shoulder", j[side + "UpperArm_head"], j[side + "LowerArm_head"])
            bones[side + "LowerArm"] = (side + "UpperArm", j[side + "LowerArm_head"], j[side + "Hand_head"])
            hand = j[side + "Hand_head"]
            bones[side + "Hand"] = (side + "LowerArm", hand, hand + (hand - j[side + "LowerArm_head"]).normalized() * 0.12 * self.height)
            bones[side + "UpperLeg"] = ("Hips", j[side + "UpperLeg_head"], j[side + "LowerLeg_head"])
            bones[side + "LowerLeg"] = (side + "UpperLeg", j[side + "LowerLeg_head"], j[side + "Foot_head"])
            bones[side + "Foot"] = (side + "LowerLeg", j[side + "Foot_head"], j[side + "Foot_tail"])
        return bones

    # ------------------------------------------------------------------ Haut, Augen, Brauen

    def mesh(self, name: str, key: str, faces: np.ndarray, material: str, color: tuple = (1, 1, 1, 1),
             uv_field: tuple[int, int] | None = None, shapes: dict[str, np.ndarray] | None = None) -> bpy.types.Object:
        """Netz aus einem Teil des Körpers. faces: Nummern der Flächen. shapes: Name → verschobene Punkte (Blend Shapes)."""
        table, uvs = TOPOLOGY[key + "_faces"][faces], TOPOLOGY[key + "_uvs"][faces]
        used, order = np.unique(table[table >= 0], return_inverse=True)
        numbers = np.full(table.shape, -1)
        numbers[table >= 0] = order
        points = self.points[key]
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([tuple(p) for p in points[used]], [], [tuple(int(i) for i in row if i >= 0) for row in numbers])
        mesh.materials.append(ms.named_material(material))
        flat = uvs[table >= 0].copy()
        if uv_field is not None:
            flat = (flat + np.array([uv_field[0], 3 - uv_field[1]])) / 4
        mesh.uv_layers.new(name="UVMap").data.foreach_set("uv", flat.astype(np.float32).ravel())
        tones = np.broadcast_to(np.array(color, dtype=np.float32), (len(flat), 4))
        mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER").data.foreach_set("color", tones.ravel())
        mesh.shade_smooth()
        if key == "body":                                     # Licht wie am ganzen Körper, damit man keine Naht sieht
            mesh.normals_split_custom_set_from_vertices(normals(points)[used])
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        if shapes:
            obj.shape_key_add(name="Basis", from_mix=False)
            for shape, moved in shapes.items():
                if np.abs(moved[used] - points[used]).max() > 0.0004:
                    obj.shape_key_add(name=shape, from_mix=False).data.foreach_set("co", moved[used].astype(np.float32).ravel())
        weights = TOPOLOGY["weights"][used] if key == "body" else np.eye(len(BONES))[[BONES.index("Head")] * len(used)]
        set_weights(obj, weights)
        return obj

    def skin(self, name: str, pieces: list[int], material: str = SKIN, color: tuple = (1, 1, 1, 1),
             shapes: dict[str, np.ndarray] | None = None, hidden: set[int] | None = None) -> bpy.types.Object:
        """hidden: Hautpunkte unter den Kleidern (Wear.hides); Flächen, die ganz darunter liegen, fehlen."""
        shown = np.isin(TOPOLOGY["pieces"], pieces)
        if hidden:
            shown &= ~np.isin(CORNERS, list(hidden)).all(1)
        return self.mesh(name, "body", np.nonzero(shown)[0], material, color, None, shapes)

    def face_parts(self, brows: int, hair_color: tuple = (1, 1, 1), shapes: dict[str, dict[str, np.ndarray]] | None = None,
                   eye_color: tuple = (1, 1, 1)) -> list[bpy.types.Object]:
        """Augen, Brauen und Wimpern. brows: Nummer der Brauen (1–12). Deckkraft der Eckenfarbe 1 = Haarfarbe, 0 = Wimpern."""
        shapes = shapes or {}
        whole = {key: np.arange(len(TOPOLOGY[key + "_faces"])) for key in PARTS[1:4]}
        row, column = divmod(brows - 1, 4)
        lash_row, lash_column = divmod(LASH_FIELD - 1, 4)
        return [self.mesh("Body_Eyes", "eyes", whole["eyes"], EYES, (*eye_color, 1.0), shapes=shapes.get("eyes")),
                fg.join("Body_Brows", [
                    self.mesh("Body_Brows", "brows", whole["brows"], BROWS, (*hair_color, 1.0), (column, row), shapes.get("brows")),
                    self.mesh("Lashes", "lashes", whole["lashes"], BROWS, (1, 1, 1, 0.0), (lash_column, lash_row), shapes.get("lashes"))])]


def skirt_shorts(body: Body, sturdy: np.ndarray, material: str, field: tuple[float, float]) -> bpy.types.Object:
    """Kurze dunkle Radlerhose, die unter jedem Rock sitzt. Die Haut der Beine beginnt erst darunter (Body_Legs), ohne die Hose wäre
    der Rock innen leer. sturdy: Punkte der kräftigen Statur. field: weisses Feld der Kleider-Textur."""
    points = body.points["body"]
    hip, knee = (float(body.joints[name][2]) for name in ("LeftUpperLeg_head", "LeftLowerLeg_head"))
    corners = points[CORNERS]
    arms = share(*(side + bone for side in ("Left", "Right") for bone in ("Shoulder", "UpperArm", "LowerArm", "Hand")))
    faces = np.nonzero((corners[..., 2].max(1) < hip + 0.10) & (corners[..., 2].min(1) > knee + 0.095) & (arms[CORNERS].max(1) < 0.05))[0]
    near = np.concatenate([CORNERS[faces][:, [i, (i + 1) % 4]] for i in range(4)])
    near = np.concatenate([near, near[:, ::-1]])

    def cloth(skin: np.ndarray) -> np.ndarray:
        result = skin.copy()
        for _ in range(12):                                    # der Stoff liegt glatt an und spannt über Vertiefungen
            total, count = np.zeros_like(skin), np.zeros(len(skin))
            np.add.at(total, near[:, 0], result[near[:, 1]])
            np.add.at(count, near[:, 0], 1)
            used = count > 0
            result[used] = result[used] * 0.5 + total[used] / count[used, None] * 0.5
        out = normals(skin)
        return result + out * np.maximum(0.004 - ((result - skin) * out).sum(1), 0)[:, None]

    basis = cloth(points)
    body.points["body"] = basis
    obj = body.mesh("Skirt_Shorts", "body", faces, material, (0.012, 0.013, 0.016, 1.0), None, {"sturdy": cloth(sturdy)})
    body.points["body"] = points
    layer = obj.data.uv_layers[0].data
    layer.foreach_set("uv", np.tile(np.array(field, dtype=np.float32), len(layer)))
    return obj


def normals(points: np.ndarray) -> np.ndarray:
    """Weiche Normalen je Punkt des Körpers."""
    a, b, c, d = (points[CORNERS[:, i]] for i in range(4))
    face = np.cross(c - a, d - b)
    total = np.zeros_like(points)
    for i in range(4):
        np.add.at(total, CORNERS[:, i], face)
    return total / np.maximum(np.linalg.norm(total, axis=1, keepdims=True), 1e-9)


def set_weights(obj: bpy.types.Object, weights: np.ndarray) -> None:
    obj.vertex_groups.clear()
    for column, bone in enumerate(BONES):
        used = np.nonzero(weights[:, column] > 0.004)[0]
        if len(used):
            group = obj.vertex_groups.new(name=bone)
            for index in used:
                group.add([int(index)], float(weights[index, column]), "REPLACE")


def attach(obj: bpy.types.Object, rig: bpy.types.Object) -> None:
    obj.parent = rig
    for modifier in list(obj.modifiers):
        obj.modifiers.remove(modifier)
    obj.modifiers.new("Rig", "ARMATURE").object = rig


# ---------------------------------------------------------------------------------------------- Querschnitte

class Section:
    """Umriss entlang einer Achse: Mitte quer, halbe Breite, vorn und hinten, je an den Stellen «at» (steigend)."""

    def __init__(self, at: np.ndarray, center: np.ndarray, half: np.ndarray, front: np.ndarray, back: np.ndarray) -> None:
        self.at, self.values = at, np.stack([center, half, front, back], axis=1)

    def __call__(self, place: np.ndarray) -> np.ndarray:
        return np.stack([np.interp(place, self.at, self.values[:, i]) for i in range(4)], axis=1)

    @staticmethod
    def measure(along: np.ndarray, side: np.ndarray, depth: np.ndarray, at: np.ndarray, reach: float, centered: bool) -> "Section":
        """Misst Punkte: along entlang der Achse, side quer, depth nach vorn. centered: Mitte quer ist 0."""
        rows = []
        for place in at:
            near = np.abs(along - place) < reach
            if near.sum() < 6:
                rows.append([np.nan] * 4)
                continue
            low, high = side[near].min(), side[near].max()
            center = 0.0 if centered else (low + high) / 2
            rows.append([center, max(high - center, center - low), depth[near].max(), depth[near].min()])
        table = np.array(rows)
        for column in range(4):
            known = ~np.isnan(table[:, column])
            table[:, column] = np.interp(at, at[known], table[known, column])
            table[:, column] = np.convolve(np.pad(table[:, column], 1, mode="edge"), [0.25, 0.5, 0.25], "valid")
        return Section(at, *table.T)


def transfer(side: np.ndarray, depth: np.ndarray, old: np.ndarray, new: np.ndarray, scale: float) -> tuple[np.ndarray, np.ndarray]:
    """Punkt im alten Querschnitt → Punkt im neuen. Innerhalb des Körpers im Verhältnis, ausserhalb mit gleichem Abstand."""
    portion = np.clip((0.0 - old[:, 3]) / np.maximum(old[:, 2] - old[:, 3], 1e-4), 0.2, 0.8)
    middle = new[:, 3] + (new[:, 2] - new[:, 3]) * portion
    x = side - old[:, 0]
    reach_old = np.maximum(np.where(depth > 0, old[:, 2], -old[:, 3]), 0.004)
    reach_new = np.maximum(np.where(depth > 0, new[:, 2] - middle, middle - new[:, 3]), 0.004)
    half_old, half_new = np.maximum(old[:, 1], 0.004), np.maximum(new[:, 1], 0.004)
    u, v = x / half_old, depth / reach_old
    size = np.maximum(np.hypot(u, v), 1e-6)
    inside = np.minimum(size, 1.0) / size
    lift_x, lift_y = x * (1 - inside), depth * (1 - inside)
    return new[:, 0] + u * inside * half_new + lift_x * scale, middle + v * inside * reach_new + lift_y * scale


class Pattern:
    """Der Schnitt: Masse des Körpers, für den die Kleider gebaut sind (player_kit.py)."""

    def __init__(self, kit: PlayerKit) -> None:
        self.kit, m, high = kit, kit.scale, kit.sheet.height
        up = lambda y: (high - np.asarray(y, dtype=float)) * m           # noqa: E731  Bildzeile → Höhe in Metern
        self.crotch, self.shoulder = float(up(kit.sheet.split)), float(up(kit.shoulder_y))
        self.chin, self.eyes, self.crown = float(up(ps.CHIN_Y)), float(up(ps.EYE_Y)), float(up(ps.CROWN_Y))
        self.hairline = float(up(ps.scalp(90, player_hair.hairline(90))[1]))
        self.equator = float(up(ps.EQUATOR_Y))
        self.knee, self.ankle = float(up(kit.knee_y)), float(up(768))
        rows = []
        for y in np.arange(ps.CROWN_Y + 2, high - 60, 4.0):
            if y > kit.sheet.split:                          # Rock und Schürze: beide Beine zusammen
                half, deep, z = self._leg(y)
                rows.append((up(y), kit.leg_center(y) + half, z + deep, z - deep))
                continue
            torso = kit.torso(max(y, kit.torso_ys[0]))
            shape = [np.abs(torso[:, 0]).max(), torso[:, 2].max(), -torso[:, 2].min()] if y >= kit.torso_ys[0] else [0, 0, 0]
            if 106 < y < 172:
                shape = np.maximum(shape, [np.interp(y, [108, 122, 138, 148, 156, 170], line) for line in (
                    (20, 20.5, 21.5, 23, 25, 27), (17, 17, 16, 13, 10, 8), (23, 24, 25, 25, 25, 25))])
            if y < 134:
                shape = np.maximum(shape, ps.head_size(y))
            rows.append((up(y), shape[0], shape[1], -shape[2]))
        table = np.array(rows)[::-1] * np.array([1, m, m, m])
        self.trunk = Section(table[:, 0], np.zeros(len(table)), table[:, 1], table[:, 2], table[:, 3])
        ys = np.arange(kit.sheet.split - 40, 800, 6.0)[::-1]
        legs = np.array([[kit.leg_center(y), *self._leg(y)] for y in ys]) * m
        self.leg = Section(up(ys), legs[:, 0], legs[:, 1], legs[:, 3] + legs[:, 2], legs[:, 3] - legs[:, 2])
        self.arms = {}
        for name in ("Left", "Right"):
            start, end = (np.array(kit.point(*kit.joints[name + key], 0)) for key in ("Shoulder", "Wrist"))
            self.arms[name] = (start, end)

    @staticmethod
    def _leg(y: float) -> tuple[float, float, float]:
        marks = [440, 520, 566, 600, 640, 680, 720, 750, 760, 772]
        return (float(np.interp(y, marks, [40, 35, 29, 23.5, 25, 22, 17.5, 15.6, 14.7, 14.0])),
                float(np.interp(y, marks, [44, 40, 34, 27, 27, 23.5, 20, 17.0, 15.2, 14.5])), PlayerKit.leg_depth(y))

    def arm_radius(self, s: np.ndarray) -> np.ndarray:
        return np.interp(s, [0, 0.25, 0.5, 0.75, 1.0], np.array([16.5, 15.0, 13.0, 12.2, 9.2]) * self.kit.scale)


    def lift(self, p: np.ndarray, regions: list[str]) -> np.ndarray:
        """Ungefährer Abstand der Punkte von der Haut des Schnitts (am Rumpf und an den Beinen; an den Armen 0)."""
        where = np.array(regions)
        result = np.zeros(len(p))
        for region, sign in (("", 0), ("LeftLeg", -1), ("RightLeg", 1)):
            used = where == region
            if not used.any():
                continue
            section = self.trunk(p[used, 2]) if sign == 0 else self.leg(p[used, 2]) * np.array([sign, 1, 1, 1])
            middle = (section[:, 2] + section[:, 3]) / 2 if sign else 0.0
            x, y = p[used, 0] - section[:, 0], p[used, 1] - middle
            deep = np.where(y > 0, section[:, 2] - middle, middle - section[:, 3])
            size = np.hypot(x / np.maximum(section[:, 1], 0.004), y / np.maximum(deep, 0.004))
            result[used] = np.hypot(x, y) * (1 - 1 / np.maximum(size, 1.0))
        result[p[:, 2] < self.ankle + 0.03] = 0
        return result


class Fitting:
    """Überträgt Punkte vom Schnitt auf einen Körper."""

    def __init__(self, pattern: Pattern, body: Body) -> None:
        self.old, self.body = pattern, body
        p, j = body.points["body"], body.joints
        tall = self.tall = body.height
        self.scale = tall / 1.70
        self.is_hair = False
        arm = share(*(s + b for s in ("Left", "Right") for b in ("UpperArm", "LowerArm", "Hand")))
        head_weight = share("Head")
        z = p[:, 2]
        crotch = z[(np.abs(p[:, 0]) < 0.007 * tall) & (z > 0.35 * tall)].min()
        shoulder = j["LeftUpperArm_head"][2]
        eyes = body.points["eyes"].mean(0)
        front = p[(head_weight > 0.6) & (np.abs(p[:, 0]) < 0.004 * tall)]
        chin = front[front[:, 1] > eyes[1] - 0.012 * tall][:, 2].min()
        self.eyes, self.chin, self.crotch = eyes, chin, crotch
        old = pattern
        hairline = eyes[2] + (tall - eyes[2]) * HAIRLINE_SHARE
        self.heights = (np.array([0, old.knee, old.crotch, old.shoulder, old.chin, old.eyes, old.hairline, old.crown, old.crown + 1]),
                        np.array([0, j["LeftLowerLeg_head"][2], crotch, shoulder, chin, eyes[2], hairline, tall, tall + self.scale]))
        # Ohren und Nase zählen nicht zum Umriss des Kopfs, sonst sässen Hüte und Haare zu weit weg.
        nose = (np.abs(p[:, 0]) < 0.012 * tall) & (z > chin + 0.012 * tall) & (z < eyes[2] + 0.004 * tall) & (p[:, 1] > eyes[1])
        trunk = (arm < 0.4) & ~TOPOLOGY["ears"] & ~nose
        at = np.arange(0.06 * tall, tall - 0.004, 0.006 * tall)
        self.trunk = Section.measure(z[trunk], p[trunk, 0], p[trunk, 1], at, 0.007 * tall, True)
        self.arms, self.legs, self.feet = {}, {}, {}
        for name, sign in (("Left", -1), ("Right", 1)):
            leg = (share(name + "UpperLeg", name + "LowerLeg", name + "Foot") > 0.5) & (p[:, 0] * sign > 0)
            at = np.arange(0.05 * tall, crotch + 0.01, 0.01 * tall)
            self.legs[name] = Section.measure(z[leg], p[leg, 0], p[leg, 1], at, 0.009 * tall, False)
            start, wrist = j[name + "UpperArm_head"], j[name + "Hand_head"]
            long = np.linalg.norm(wrist - start)
            along = (wrist - start) / long
            across = np.array([-along[2], 0, along[0]]) * (1 if along[2] < 0 else -1)
            mine = (share(name + "UpperArm", name + "LowerArm", name + "Hand") > 0.5) & (p[:, 0] * sign > 0)
            local = p[mine] - start
            elbow = (j[name + "LowerArm_head"] - start) @ along / long
            section = Section.measure(local @ along / long, local @ across, local[:, 1], np.arange(0.16, 1.02, 0.03), 0.02, False)
            self.arms[name] = (start, along, across, long, elbow, section)
            foot = p[(share(name + "Foot") > 0.5) & (p[:, 0] * sign > 0) & (z < 0.03 * tall)]
            self.feet[name] = (foot.min(0), foot.max(0), j[name + "Foot_head"][2])
        faces = [tuple(int(i) for i in row if i >= 0) for row in TOPOLOGY["body_faces"]]
        # Je ein Suchbaum für Rumpf, Arme und Beine: Sonst fände ein Hosenbein das andere Bein und ein Ärmel den Bauch.
        points = [Vector(q) for q in p]
        self.trees = {}
        limbs = {name: share(*(name + b for b in ("UpperArm", "LowerArm", "Hand"))) for name in ("Left", "Right")}
        thighs = {name: share(*(name + b for b in ("UpperLeg", "LowerLeg", "Foot"))) for name in ("Left", "Right")}

        def tree(allowed: np.ndarray) -> tuple[BVHTree, list[int]]:
            numbers = [i for i, face in enumerate(faces) if allowed[list(face)].all()]
            return BVHTree.FromPolygons(points, [faces[i] for i in numbers]), numbers

        self.trees[""] = tree(limbs["Left"] + limbs["Right"] < 0.6)
        for name, other in (("Left", "Right"), ("Right", "Left")):
            self.trees[name + "Arm"] = tree(limbs[name] > 0.05)
            self.trees[name + "Leg"] = tree((thighs[other] < 0.45) & (limbs["Left"] + limbs["Right"] < 0.3))

    # ------------------------------------------------------------------ Abbildungen je Körperteil

    def on_trunk(self, p: np.ndarray) -> np.ndarray:
        height = np.interp(p[:, 2], *self.heights)
        # Haare fallen vom Kopf gerade herunter: Unter den Augen gilt für sie weiter der Umriss auf Augenhöhe.
        lowest_old, lowest = (self.old.eyes, self.eyes[2]) if self.is_hair else (0.0, 0.0)
        x, y = transfer(p[:, 0], p[:, 1], self.old.trunk(np.maximum(p[:, 2], lowest_old)), self.trunk(np.maximum(height, lowest)), self.scale)
        result = np.stack([x, y, height], axis=1)
        above = p[:, 2] > self.old.equator
        if above.any():
            result[above] = self.on_skull(p[above])
        return result

    def on_skull(self, p: np.ndarray) -> np.ndarray:
        """Oberhalb der breitesten Stelle ist der Kopf eine Halbkugel: Dort zählt der Abstand in alle Richtungen."""
        old, m = self.old, self.old.kit.scale
        level = float(np.interp(old.equator, *self.heights))
        center, half, front, back = self.trunk(np.array([level]))[0]
        middle = back + (front - back) * ps.SKULL[3] / (ps.SKULL[2] + ps.SKULL[3])
        away = p - np.array([0, 0, old.equator])
        size_old = np.stack([np.full(len(p), ps.SKULL[0]), np.where(away[:, 1] > 0, ps.SKULL[2], ps.SKULL[3]), np.full(len(p), ps.SKULL[1])], 1) * m
        size_new = np.stack([np.full(len(p), half), np.where(away[:, 1] > 0, front - middle, middle - back),
                             np.full(len(p), self.body.height - level)], 1)
        ratio = away / size_old
        long = np.maximum(np.linalg.norm(ratio, axis=1, keepdims=True), 1e-6)
        inside = np.minimum(long, 1) / long
        return np.array([center, middle, level]) + ratio * inside * size_new + away * (1 - inside) * self.scale

    def on_arm(self, p: np.ndarray, name: str) -> np.ndarray:
        first, last = self.old.arms[name]
        long_old = np.linalg.norm(last - first)
        axis = (last - first) / long_old
        side = np.array([-axis[2], 0, axis[0]]) * (1 if axis[2] < 0 else -1)
        local = p - first
        s, depth, width = local @ axis / long_old, local[:, 1], local @ side
        start, along, across, long, elbow, section = self.arms[name]
        place = np.interp(s, [-1, 0, 0.5, 1, 2], [-1, 0, elbow, 1, 2])
        radius = self.old.arm_radius(s)
        old = np.stack([np.zeros_like(radius), radius, radius, -radius], axis=1)
        u, v = transfer(width, depth, old, section(place), self.scale)
        return start + along * (place * long)[:, None] + across * u[:, None] + np.array([0, 1, 0]) * v[:, None]

    def on_leg(self, p: np.ndarray, name: str) -> np.ndarray:
        sign = -1 if name == "Left" else 1
        height = np.interp(p[:, 2], *self.heights)
        old = self.old.leg(p[:, 2]) * np.array([sign, 1, 1, 1])
        shifted = old.copy()                                  # Mitte der Tiefe des alten Beins liegt hinter der Achse
        middle = (old[:, 2] + old[:, 3]) / 2
        shifted[:, 2] -= middle
        shifted[:, 3] -= middle
        x, y = transfer(p[:, 0], p[:, 1] - middle, shifted, self.legs[name](height), self.scale)
        return np.stack([x, y, height], axis=1)

    def on_foot(self, p: np.ndarray, name: str) -> np.ndarray:
        sign, m = (-1 if name == "Left" else 1), self.old.kit.scale
        low, high, ankle = self.feet[name]
        heel, toe, half, center = -46 * m, 62 * m, 24 * m, 70 * m * sign
        height = p[:, 2] * np.interp(p[:, 2], [0, self.old.ankle], [1.0, ankle * 1.25 / self.old.ankle])
        y = low[1] + (p[:, 1] - heel) / (toe - heel) * (high[1] - low[1])
        x = (low[0] + high[0]) / 2 + (p[:, 0] - center) / half * (high[0] - low[0]) / 2
        return np.stack([x, y, height], axis=1)

    def fit(self, p: np.ndarray, weights: np.ndarray, hangs: bool = False) -> np.ndarray:
        """Punkte (Meter, Körper des Schnitts) auf diesen Körper. weights: Knochengewichte. hangs: Rock, folgt nicht den Beinen."""
        result = np.zeros_like(p)
        rest = np.ones(len(p))
        for name in ("Left", "Right"):
            regions = [((name + "UpperArm", name + "LowerArm", name + "Hand"), self.on_arm)]
            if not hangs:
                regions += [((name + "UpperLeg", name + "LowerLeg"), self.on_leg), ((name + "Foot",), self.on_foot)]
            for bones, place in regions:
                part = weights[:, [BONES.index(b) for b in bones]].sum(1)
                used = part > 0.001
                if used.any():
                    result[used] += place(p[used], name) * part[used, None]
                    rest[used] -= part[used]
        rest = np.maximum(rest, 0)
        return result + self.on_trunk(p) * rest[:, None]

    def trouser_weights(self, p: np.ndarray) -> np.ndarray:
        """Hosen: Hüfte und Beine sind zwei Netze. Welcher Teil dem Bein folgt, hängt darum nur vom Ort ab, sonst klafft ein Spalt."""
        def soft(value: np.ndarray, start: float, end: float) -> np.ndarray:
            t = np.clip((value - start) / (end - start), 0, 1)
            return t * t * (3 - 2 * t)

        weights = np.zeros((len(p), len(BONES)))
        leg = soft(-p[:, 2], -(self.old.crotch + 0.03), -(self.old.crotch - 0.03))
        weights[:, BONES.index("Hips")] = 1 - leg
        for name, sign in (("Left", -1), ("Right", 1)):
            weights[:, BONES.index(name + "UpperLeg")] = leg * soft(p[:, 0] * sign, -0.008, 0.008)
        return weights

    # ------------------------------------------------------------------ Nacharbeiten

    @staticmethod
    def regions(weights: np.ndarray) -> list[str]:
        """Suchbaum je Punkt."""
        names = ["", "LeftArm", "RightArm", "LeftLeg", "RightLeg"]
        parts = np.stack([np.full(len(weights), 0.4)] + [weights[:, [BONES.index(side + b) for b in bones]].sum(1) for bones in (
            ("UpperArm", "LowerArm", "Hand"), ("UpperLeg", "LowerLeg", "Foot")) for side in ("Left", "Right")], axis=1)
        return [names[i] for i in parts.argmax(1)]

    def nearest(self, point: np.ndarray, region: str) -> tuple:
        """Nächste Stelle der Haut: Ort, Normale, Nummer der Fläche, Abstand (vor der Haut positiv)."""
        tree, numbers = self.trees[region]
        place, normal, face, _ = tree.find_nearest(Vector(point), 0.09)
        if place is None:
            return None, None, None, 0.0
        return place, normal, numbers[face], (Vector(point) - place).dot(normal)

    def push_out(self, p: np.ndarray, edges: np.ndarray, gap: np.ndarray, regions: list[str], rounds: int = 3) -> np.ndarray:
        """Hebt Punkte, die näher als «gap» (je Punkt) an der Haut oder darunter liegen, weich heraus."""
        p = p.copy()
        degree = np.maximum(np.bincount(edges.ravel(), minlength=len(p)), 1)[:, None]
        for step in range(rounds):
            move = np.zeros_like(p)
            for index, point in enumerate(p):
                _, normal, face, away = self.nearest(point, regions[index])
                if face is not None and away < gap[index]:
                    move[index] = np.array(normal) * (gap[index] - away)
            if step < rounds - 1:                              # Nachbarn gehen mit, sonst entstehen Beulen
                for _ in range(3):
                    total = np.zeros_like(p)
                    np.add.at(total, edges[:, 0], move[edges[:, 1]])
                    np.add.at(total, edges[:, 1], move[edges[:, 0]])
                    size, around = np.linalg.norm(move, axis=1), np.linalg.norm(total / degree, axis=1)
                    move = np.where((around > size)[:, None], total / degree, move)
            p += move
        return p

    def smooth_crotch(self, p: np.ndarray) -> np.ndarray:
        """Hosen: Vorn in der Mitte fällt der Stoff vom Bauch gerade zum Schritt, ohne Zipfel."""
        p, size = p.copy(), self.tall / 1.70
        beside, above = np.abs(p[:, 0]) / size, (p[:, 2] - self.crotch) / size
        front = p[:, 1] > np.median(p[:, 1])
        belly = p[front & (beside < 0.006) & (above > 0.050) & (above < 0.080), 1]
        if len(belly) == 0:
            return p
        limit = belly.min() - 0.10 * np.clip(0.045 - above, 0, 1) * size + 0.030 * size * np.clip(beside / 0.05, 0, 1) ** 2
        for index in np.nonzero(front & (beside < 0.05) & (above > -0.03) & (above < 0.06) & (p[:, 1] > limit))[0]:
            skin = self.trees[""][0].ray_cast(Vector((p[index, 0], p[index, 1] + 0.05, p[index, 2])), Vector((0, -1, 0)), 0.15)[0]
            p[index, 1] = limit[index] if skin is None else max(limit[index], min(skin.y + 0.004, p[index, 1]))
        return p

    def lay_shoulders(self, p: np.ndarray, edges: np.ndarray, gap: np.ndarray, weights: np.ndarray) -> np.ndarray:
        """Rumpf und Ärmel sind zwei Netze. An der Schulter liegen beide glatt auf dem Körper, der Ärmel knapp aussen:
        So entsteht eine Naht, statt dass sich die Netze durchdringen."""
        p, size = p.copy(), self.tall / 1.70
        skin = self.body.points["body"]
        faces = [tuple(int(i) for i in row if i >= 0) for row in TOPOLOGY["body_faces"]]
        tree, out = BVHTree.FromPolygons([Vector(q) for q in skin], faces), normals(skin)
        links = np.array([(face[i - 1], face[i]) for face in faces for i in range(len(face))])
        for _ in range(6):                                    # weiche Richtungen, sonst drückt sich jeder Muskel durch den Stoff
            total = out.copy()
            np.add.at(total, links[:, 0], out[links[:, 1]])
            np.add.at(total, links[:, 1], out[links[:, 0]])
            out = total / np.linalg.norm(total, axis=1, keepdims=True)
        degree = np.maximum(np.bincount(edges.ravel(), minlength=len(p)), 1)[:, None]
        for side in ("Left", "Right"):
            joint = self.body.joints[side + "UpperArm_head"]
            arm = weights[:, [BONES.index(side + bone) for bone in ("UpperArm", "LowerArm", "Hand")]].sum(1)
            near = np.clip((0.128 * size - np.linalg.norm(p - joint, axis=1)) / (0.045 * size), 0, 1)
            near *= np.clip((p[:, 2] - joint[2] + 0.075 * size) / (0.04 * size), 0, 1)         # die Achselhöhle bleibt
            near = near * near * (3 - 2 * near)
            for island in connected(len(p), [tuple(edge) for edge in edges]):
                if len(island) < 400 or near[island].max() < 0.5:
                    continue                                  # Knöpfe, Taschen und Kragen folgen ihrem eigenen Platz
                lift = float(np.median(gap[island])) + (0.0025 if np.median(arm[island]) > 0.5 else 0.0)
                for index in island[near[island] > 0]:
                    place, _, face, _ = tree.find_nearest(Vector(p[index]))
                    ids = list(faces[face])
                    share_of = 1 / (np.linalg.norm(skin[ids] - np.array(place), axis=1) + 0.002)
                    up = (out[ids] * share_of[:, None]).sum(0)
                    p[index] += (np.array(place) + up / np.linalg.norm(up) * lift - p[index]) * near[index]
                inside = np.zeros(len(p))
                inside[island] = near[island]
                for _ in range(3):
                    total = np.zeros_like(p)
                    np.add.at(total, edges[:, 0], p[edges[:, 1]])
                    np.add.at(total, edges[:, 1], p[edges[:, 0]])
                    p += (total / degree - p) * 0.5 * inside[:, None]
        return p

    def tuck_under_collar(self, p: np.ndarray, edges: np.ndarray, weights: np.ndarray) -> np.ndarray:
        """Der Rand des Rumpfs verschwindet rundum unter dem Kragen (eigenes Netz am Hals)."""
        p = p.copy()
        islands = sorted(connected(len(p), [tuple(edge) for edge in edges]), key=len, reverse=True)
        neck = self.body.joints["Neck_head"]
        arm = weights[:, [BONES.index(side + bone) for side in ("Left", "Right") for bone in ("UpperArm", "LowerArm", "Hand")]].sum(1)
        collars = [i for i in islands[1:] if len(i) >= 400 and arm[i].mean() < 0.3 and np.linalg.norm(p[i].mean(0) - neck) < 0.12]
        if not collars:
            return p
        trunk, collar = islands[0], p[collars[0]]
        middle = (collar[:, :2].min(0) + collar[:, :2].max(0)) / 2

        def polar(points: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
            away = points[:, :2] - middle
            return np.arctan2(away[:, 0], away[:, 1]), np.linalg.norm(away, axis=1)

        angles, radii = polar(collar)
        for index in trunk:
            angle, radius = (value[0] for value in polar(p[index][None]))
            if radius > radii.max() + 0.03:
                continue
            beside = np.abs((angles - angle + np.pi) % (2 * np.pi) - np.pi) < 0.14
            if not beside.any():
                continue
            low = collar[beside, 2].min()
            level = beside & (np.abs(collar[:, 2] - max(p[index, 2], low)) < 0.012)
            most = radii[level if level.any() else beside].max() - 0.004
            share_in = np.clip((p[index, 2] - low + 0.002) / 0.006, 0, 1)
            if radius > most and share_in > 0:
                p[index, :2] = middle + (p[index, :2] - middle) * (1 + (most / radius - 1) * share_in)
        return self._lay_collar(p, edges, trunk, collars[0], (angles, radii))

    def _lay_collar(self, p: np.ndarray, edges: np.ndarray, trunk: np.ndarray, collar: np.ndarray, place: tuple[np.ndarray, np.ndarray]) -> np.ndarray:
        """Der umgelegte Kragen liegt überall auf dem Hemd auf, auch auf der schrägen Schulter: Was darin versinkt, wird angehoben."""
        angles, radii = place
        skin = self.body.points["body"]
        faces = [tuple(int(i) for i in row if i >= 0) for row in TOPOLOGY["body_faces"]]
        tree = BVHTree.FromPolygons([Vector(q) for q in skin], faces)
        push = np.zeros_like(p)
        for k, index in enumerate(collar):
            beside = np.abs((angles - angles[k] + np.pi) % (2 * np.pi) - np.pi) < 0.12
            if radii[k] < (radii[beside].min() + radii[beside].max()) / 2:
                continue                                          # Innenseite am Hals
            cloth = p[trunk[np.argmin(np.linalg.norm(p[trunk] - p[index], axis=1))]]
            if np.linalg.norm(cloth - p[index]) > 0.03:
                continue
            out = np.array(tree.find_nearest(Vector(cloth))[1])
            depth = 0.0045 - float((p[index] - cloth) @ out)
            if 0 < depth < 0.02:
                push[index] = out * depth
        degree = np.maximum(np.bincount(edges.ravel(), minlength=len(p)), 1)[:, None]
        for _ in range(4):                                        # Nachbarn gehen mit, sonst entstehen Zacken
            total = np.zeros_like(p)
            np.add.at(total, edges[:, 0], push[edges[:, 1]])
            np.add.at(total, edges[:, 1], push[edges[:, 0]])
            mean = total / degree
            push = np.where((np.linalg.norm(mean, axis=1) > np.linalg.norm(push, axis=1))[:, None], mean, push)
        inside = np.zeros((len(p), 1))
        inside[collar] = 1.0
        return p + push * inside

    def pull_in(self, p: np.ndarray, most: float, regions: list[str]) -> np.ndarray:
        """Legt abstehende Riemen an. Die Sohle (unterhalb des Fussrückens) bleibt."""
        p = p.copy()
        for index, point in enumerate(p):
            if point[2] < 0.028 * self.tall / 1.7:
                continue
            place, normal, _, away = self.nearest(point, regions[index])
            if place is not None and away > most:
                p[index] = np.array(place + normal * most)
        return p

    def body_weights(self, p: np.ndarray, own: np.ndarray, regions: list[str]) -> np.ndarray:
        """Gewichte der Haut unter jedem Punkt, damit sich Stoff und Haut gleich bewegen. Weit weg gelten die eigenen."""
        corners, table = TOPOLOGY["body_faces"], TOPOLOGY["weights"]
        result = own.copy()
        for index, point in enumerate(p):
            place, _, face, distance = self.nearest(point, regions[index])
            if place is None:
                continue
            ids = corners[face][corners[face] >= 0]
            near = 1 / (np.linalg.norm(self.body.points["body"][ids] - np.array(place), axis=1) + 0.002)
            skin = (table[ids] * near[:, None]).sum(0) / near.sum()
            keep = np.clip((distance - 0.045) / 0.04, 0, 1)
            result[index] = skin * (1 - keep) + own[index] * keep
        return result / np.maximum(result.sum(1, keepdims=True), 1e-6)


def follow(obj: bpy.types.Object, before: tuple[np.ndarray, np.ndarray], shirt: bpy.types.Object, stiff: bool) -> bpy.types.Object:
    """Besatz und Abzeichen kleben auf dem Hemd: Jeder Punkt behält seine Lage auf dem Stoff. before: Punkte und Dreiecke
    des Hemds, bevor es angepasst wurde. stiff: Teile bleiben steif (Schulterklappen)."""
    old, triangles = before
    tree = BVHTree.FromPolygons([Vector(p) for p in old], [tuple(int(i) for i in t) for t in triangles])
    places = []
    own = coordinates(obj.data.vertices)
    islands = connected(len(own), [tuple(edge.vertices) for edge in obj.data.edges])
    for point in own:
        spot, normal, face, _ = tree.find_nearest(Vector(point))
        a, b, c = old[triangles[face]]
        parts = np.linalg.lstsq(np.stack([b - a, c - a], 1), np.array(spot) - a, rcond=None)[0]
        places.append((face, 1 - parts.sum(), *parts, max((Vector(point) - spot).dot(normal), 0) + 0.003))
    table = np.array(places)
    corners = triangles[table[:, 0].astype(int)]

    def on(points: np.ndarray) -> np.ndarray:
        a, b, c = (points[corners[:, i]] for i in range(3))
        normal = np.cross(b - a, c - a)
        normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
        loose = a * table[:, 1:2] + b * table[:, 2:3] + c * table[:, 3:4] + normal * table[:, 4:5]
        if not stiff:
            return loose
        result = loose.copy()
        for members in islands:                               # jede Klappe als Ganzes drehen und versetzen, nicht verbiegen
            before_middle, middle = own[members].mean(0), loose[members].mean(0)
            u, sizes, v = np.linalg.svd((own[members] - before_middle).T @ (loose[members] - middle))
            turn = u @ np.diag([1, 1, np.sign(np.linalg.det(u @ v))]) @ v
            result[members] = (own[members] - before_middle) @ turn + middle + normal[members].mean(0) * 0.002
        return result

    if obj.data.shape_keys:
        obj.shape_key_clear()
    obj.data.vertices.foreach_set("co", on(coordinates(shirt.data.vertices)).astype(np.float32).ravel())
    if shirt.data.shape_keys and "sturdy" in shirt.data.shape_keys.key_blocks:
        obj.shape_key_add(name="Basis", from_mix=False)
        moved = on(coordinates(shirt.data.shape_keys.key_blocks["sturdy"].data))
        obj.shape_key_add(name="sturdy", from_mix=False).data.foreach_set("co", moved.astype(np.float32).ravel())
    weights = read_weights(shirt)
    set_weights(obj, sum(weights[corners[:, i]] * table[:, 1 + i:2 + i] for i in range(3)).clip(0, 1))
    return obj


def connected(count: int, edges: list[tuple[int, int]]) -> list[np.ndarray]:
    """Zusammenhängende Teile eines Netzes: je eine Liste von Punkten."""
    group = np.arange(count)
    ends = np.array(edges)
    while True:
        low = np.minimum(group[ends[:, 0]], group[ends[:, 1]])
        after = group.copy()
        np.minimum.at(after, ends[:, 0], low)
        np.minimum.at(after, ends[:, 1], low)
        if (after == group).all():
            return [np.nonzero(group == number)[0] for number in np.unique(group)]
        group = after


def surface_of(obj: bpy.types.Object) -> tuple[np.ndarray, np.ndarray]:
    obj.data.calc_loop_triangles()
    return coordinates(obj.data.vertices), np.array([tuple(t.vertices) for t in obj.data.loop_triangles])


def read_weights(obj: bpy.types.Object) -> np.ndarray:
    result = np.zeros((len(obj.data.vertices), len(BONES)))
    columns = {group.index: BONES.index(group.name) for group in obj.vertex_groups}
    for vertex in obj.data.vertices:
        for entry in vertex.groups:
            result[vertex.index, columns[entry.group]] = entry.weight
    return result / np.maximum(result.sum(1, keepdims=True), 1e-6)


def coordinates(data) -> np.ndarray:
    flat = np.empty(len(data) * 3, dtype=np.float32)
    data.foreach_get("co", flat)
    return flat.reshape(-1, 3).astype(float)


def refit(obj: bpy.types.Object, main: Fitting, sturdy: Fitting | None = None, gap: float = 0.005, hangs: bool = False,
          skin_weights: bool = False, kind: str = "", start: str = "Basis", anchors: np.ndarray | None = None) -> bpy.types.Object:
    """Zieht ein Teil des Baukastens einer Figur an. sturdy: zweiter Körper für die Form «sturdy».
    kind: «trousers», «top» oder «sandals» brauchen eine eigene Behandlung.
    start: Form des Baukastens, die als Grundform gilt (Dorfleute mit Hut: «under_hat», in Stiefeln: «in_boots»).
    anchors: je Punkt die Stelle auf der Mittellinie eines Zopfs (sonst nan): Nur sie wird übertragen, der Zopf behält seine Dicke."""
    mesh = obj.data
    own = read_weights(obj)
    edges = np.array([tuple(edge.vertices) for edge in mesh.edges])
    old = {key.name: coordinates(key.data) for key in mesh.shape_keys.key_blocks} if mesh.shape_keys else {"Basis": coordinates(mesh.vertices)}
    if start != "Basis":
        old = {"Basis": old.get(start, old["Basis"])}
    if kind == "trousers":
        own = main.trouser_weights(old["Basis"])
    regions = main.regions(own)
    # Was beim Schnitt weiter aussen lag (Weste über dem Hemd), bleibt weiter aussen.
    gaps = gap + np.clip(main.old.lift(old["Basis"], regions) * (0.8 if hangs else 0.55), 0, 0.016)
    flat = main.fit(old["Basis"], own, hangs)
    if anchors is not None:
        held = ~np.isnan(anchors[:, 0])
        flat[held] = main.fit(anchors[held], own[held]) + old["Basis"][held] - anchors[held]
        gaps[held] = -1.0
    base = main.push_out(flat, edges, gaps, regions)
    if anchors is not None:
        base[held] = flat[held]
    if kind == "top":
        base = main.tuck_under_collar(main.lay_shoulders(base, edges, gaps, own), edges, own)
    if kind == "sandals":
        base = np.where((flat[:, 2] < 0.024)[:, None], flat, main.pull_in(base, 0.009, regions))
    if kind == "trousers":
        base = main.smooth_crotch(base)
    shapes = {}
    for name, points in old.items():
        if name in ("under_hat", "in_boots"):
            shapes[name] = main.push_out(main.fit(points, own, hangs), edges, np.full(len(points), min(gap, 0.002)), regions, 1)
    if sturdy is not None:
        shapes["sturdy"] = sturdy.push_out(sturdy.fit(old["Basis"], own, hangs), edges, gaps, regions)
        if kind == "trousers":
            shapes["sturdy"] = sturdy.smooth_crotch(shapes["sturdy"])
        if kind == "top":
            shapes["sturdy"] = sturdy.tuck_under_collar(sturdy.lay_shoulders(shapes["sturdy"], edges, gaps, own), edges, own)
    if mesh.shape_keys:
        obj.shape_key_clear()
    mesh.vertices.foreach_set("co", base.astype(np.float32).ravel())
    shapes = {name: points for name, points in shapes.items() if np.abs(points - base).max() > 0.0008}
    if shapes:
        obj.shape_key_add(name="Basis", from_mix=False)
        for name, points in shapes.items():
            obj.shape_key_add(name=name, from_mix=False).data.foreach_set("co", points.astype(np.float32).ravel())
    if skin_weights:
        set_weights(obj, main.body_weights(base, own, regions))
    mesh.update()
    return obj


# So liegt Stoff auf gebeugten Beinen (Meter): Abstand vorn, Abstand seitlich und hinten, Mulde zwischen den Schenkeln …
LAP_FRONT, LAP_SIDE, LAP_SAG = 0.017, 0.024, 0.016
# So viel schärfer als im Schnitt teilt sich der Stoff vorn auf die beiden Beine auf.
LEG_SPLIT = 1.6
# So weit steht die Kniescheibe vor dem Gelenk. Bei gespreizten Beinen zeigt sie zur Seite, darum gilt der Bogen auch dort.
KNEECAP = 0.055


def _follow_thighs(points: np.ndarray, weights: np.ndarray, skin: np.ndarray, arms: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Der Stoff dreht überall mindestens so weit mit den Oberschenkeln mit wie die Haut darunter, sonst stösst der Schenkel durch.
    Ergibt die neuen Gewichte und wie stark sich jeder Punkt mit dem linken und dem rechten Bein verformt (Ärmel und Latz: gar nicht)."""
    columns = [BONES.index(side + "UpperLeg") for side in ("Left", "Right")]
    own = weights[:, columns].sum(1)
    leg_skin = share(*(side + bone for side in ("Left", "Right") for bone in ("UpperLeg", "LowerLeg", "Foot")))
    bare = np.nonzero(arms < 0.2)[0]
    sleeves = weights[:, [i for i, bone in enumerate(BONES) if "Arm" in bone or "Shoulder" in bone]].sum(1) > 0.01
    wanted = own.copy()
    for index in np.nonzero(~sleeves)[0]:
        point = points[index]
        away = np.linalg.norm(skin[bare] - point, axis=1)
        near = np.argpartition(away, 12)[:12]
        wanted[index] = max(own[index], np.average(leg_skin[bare[near]], weights=1 / (away[near] + 0.004)))
    left = np.where(own > 0.05, weights[:, columns[0]] / np.maximum(own, 1e-6), np.clip(0.5 - points[:, 0] / 0.18, 0, 1))
    left = np.clip(0.5 + (left - 0.5) * LEG_SPLIT, 0, 1)
    legs = np.stack([left, 1 - left], axis=1)
    result = weights * ((1 - wanted) / np.maximum(1 - own, 1e-6))[:, None]
    result[:, columns] = wanted[:, None] * legs
    return result / result.sum(1, keepdims=True), legs * np.clip(wanted / 0.1, 0, 1)[:, None]


def hang_from_hips(obj: bpy.types.Object, hips: float) -> None:
    """Rock: Der Stoff fällt vom Bauch und vom Gesäss gerade herunter und wird gleichmässig weiter. Ohne das folgte er dem Umriss der
    Beine: vorn eine Beule, hinten ein Zickzack. hips: Höhe der Hüfte (Meter). Gilt auch für die Formen (kräftige Statur)."""
    mesh = obj.data
    points = coordinates(mesh.vertices)
    levels = np.unique(np.round(points[points[:, 2] < hips + 0.01, 2], 3))
    heights = levels[np.concatenate([[True], np.diff(levels) > 0.004])]      # eine Höhe je Reihe des Netzes
    near = np.abs(points[:, 2:3] - heights[None, :]).argmin(1)
    count = np.bincount(near, minlength=len(heights))
    heights = heights[count > 60]                             # nur ganze Ringe
    near = np.abs(points[:, 2:3] - heights[None, :]).argmin(1)
    whole = points[:, 2] < hips + 0.01
    below = np.clip((hips - points[:, 2]) / 0.03, 0, 1)       # weicher Übergang an der Hüfte
    for data in ([key.data for key in mesh.shape_keys.key_blocks] if mesh.shape_keys else []) + [mesh.vertices]:
        moved = coordinates(data)
        rings = [moved[whole & (near == i)] for i in range(len(heights))]
        middle = np.array([(ring[:, 1].max() + ring[:, 1].min()) / 2 for ring in rings])
        for axis, centre in ((0, np.zeros(len(heights))), (1, middle)):
            half = np.array([np.ptp(ring[:, axis]) / 2 for ring in rings])
            even = np.polyval(np.polyfit(heights, half, 2), heights)
            size = np.interp(points[:, 2], heights, np.maximum(even, half[-1]) / half)
            own = np.interp(points[:, 2], heights, centre)
            wanted = (own if axis == 0 else middle[-1]) + (moved[:, axis] - own) * size
            moved[:, axis] += (wanted - moved[:, axis]) * below
        data.foreach_set("co", moved.astype(np.float32).ravel())


def add_sway(obj: bpy.types.Object, waist: float) -> None:
    """Rock: Zweite UV für das Schwingen im Spiel (ClothSway, player_clothes.gdshader): u = Richtung vom Körper weg (0 = vorn, dann
    über die rechte Seite), v = wie frei der Stoff hängt (0 = Bund, 1 = Saum). waist: ab dieser Höhe hängt er frei (Meter)."""
    mesh = obj.data
    points = coordinates(mesh.vertices)
    hem = points[:, 2].min()
    hang = np.clip((waist - points[:, 2]) / (waist - hem), 0, 1)
    middle = points[:, :2].mean(0)
    turn = np.arctan2(points[:, 0], points[:, 1] - middle[1]) / math.tau % 1.0
    layer = mesh.uv_layers.new(name="Sway")
    for polygon in mesh.polygons:
        around = turn[list(polygon.vertices)]
        around = np.where(np.ptp(around) > 0.5, np.where(around < 0.5, around + 1, around), around)      # Naht bei 0/1
        for loop, u, vertex in zip(polygon.loop_indices, around, polygon.vertices):
            layer.data[loop].uv = (float(u), 1 - float(hang[vertex]))          # glTF dreht v um


def hang_free(obj: bpy.types.Object) -> None:
    """Rock: Der Stoff hängt nur noch an der Hüfte. Wie stark er den Oberschenkeln folgen soll, kommt als dritte UV (u) ins Modell,
    dazu v = 1 für das Futter (die Innenseite). Im Spiel legt ihn player_clothes.gdshader über die Beine (Werte von ClothDrape),
    vorn über das vordere, hinten über das hintere."""
    weights = read_weights(obj)
    columns = [BONES.index(side + "UpperLeg") for side in ("Left", "Right")]
    share_of_legs = weights[:, columns].sum(1)
    weights[:, columns] = 0
    weights[:, BONES.index("Hips")] += share_of_legs
    set_weights(obj, weights)
    layer = obj.data.uv_layers.new(name="Legs")
    vertices = np.array([loop.vertex_index for loop in obj.data.loops])
    points = coordinates(obj.data.vertices)
    out = np.array([vertex.normal[:2] for vertex in obj.data.vertices])
    lining = (out * (points[:, :2] - (points[:, :2].min(0) + points[:, :2].max(0)) / 2)).sum(1) < 0
    # Der Export dreht v um (1 − v), darum hier umgekehrt.
    layer.data.foreach_set("uv", np.stack([share_of_legs[vertices], 1.0 - lining[vertices]], axis=1).astype(np.float32).ravel())


# So viel breiter oder schmaler sind Schultern und oberer Rumpf bei der Form «broad» (Meter je Seite). Arme rücken als Ganzes mit.
BROAD: float = 0.013


# Weiblicher Umriss bei der Form «curvy» (Meter): Stoff an der Brust nach vorn, Taille je Seite nach innen, Hüfte je Seite nach aussen.
# Bewusst zurückhaltend: Man sieht nur, dass die Kleider anders fallen. Wie viel davon zu sehen ist, hängt von der Stufe ab (LookOptions.stage_growth).
CURVY_CHEST, CURVY_WAIST, CURVY_HIPS = 0.017, 0.006, 0.006


def add_build_shape(obj: bpy.types.Object, body: Body) -> None:
    """Formen nach der Geschlechtswahl. Das Spiel stellt sie ein (PlayerVisual); in der Wolfstufe sind beide 0.
    broad    etwas breitere Schultern, im Minus schmalere
    curvy    weiblicher Umriss der Kleider
    Haut, Kleider und Gepäck verschieben sich nach derselben Regel (nur der Ort zählt), darum bleibt alles übereinander."""
    points = coordinates(obj.data.vertices)
    joint, hips = body.joints["LeftUpperArm_head"], body.joints["LeftUpperLeg_head"]
    size = body.height / 1.70
    side, y, z = np.abs(points[:, 0]), points[:, 1], points[:, 2]

    def soft(value: np.ndarray) -> np.ndarray:
        value = np.clip(value, 0, 1)
        return value * value * (3 - 2 * value)

    def hill(value: np.ndarray, middle: float, low: float, high: float) -> np.ndarray:
        """Glocke mit verschieden weiten Seiten."""
        return np.exp(-((value - middle) / np.where(value < middle, low, high)) ** 2)

    chest = soft((z - hips[2] - 0.08) / (joint[2] - 0.10 - hips[2] - 0.08))                      # von der Taille bis zur Achsel
    neck = soft((joint[2] + 0.10 - z) / 0.09)
    trunk = soft(side / 0.15) * chest * neck
    reach = abs(joint[0]) + np.maximum(joint[2] - z, 0) * math.tan(math.radians(ARM_ANGLE))       # Achse des Arms auf dieser Höhe
    arm = soft((side - (reach - 0.085)) / 0.04) * (z > hips[2] - 0.35)
    broad = np.zeros_like(points)
    broad[:, 0] = np.sign(points[:, 0]) * np.maximum(trunk, arm * neck) * BROAD
    _add_shape(obj, "broad", points, broad)

    curvy, free = np.zeros_like(points), 1 - arm
    level = joint[2] - 0.105 * size
    across = np.where(side < 0.070 * size, 0.74 + 0.26 * soft(side / (0.070 * size)), hill(side, 0.070 * size, 1.0, 0.050 * size))      # der Stoff spannt sich über die Mitte
    ahead = soft((y - 0.045 * size) / (0.07 * size))
    curvy[:, 1] = across * hill(z, level, 0.052 * size, 0.075 * size) * ahead * CURVY_CHEST * size * free
    out = np.sign(points[:, 0]) * soft(side / (0.13 * size)) * free
    curvy[:, 0] = out * (hill(z, hips[2] + 0.005, 0.10 * size, 0.055 * size) * CURVY_HIPS - hill(z, hips[2] + 0.175 * size, 0.060 * size, 0.070 * size) * CURVY_WAIST) * size
    _add_shape(obj, "curvy", points, curvy)


def _add_shape(obj: bpy.types.Object, name: str, points: np.ndarray, move: np.ndarray) -> None:
    if np.abs(move).max() < 0.0005:
        return
    if obj.data.shape_keys is None:
        obj.shape_key_add(name="Basis", from_mix=False)
    obj.shape_key_add(name=name, from_mix=False).data.foreach_set("co", (points + move).astype(np.float32).ravel())


def add_lap_shapes(obj: bpy.types.Object, fitting: Fitting, extra: float = 0.0) -> None:
    """Rock und Schürze: Formen für gebeugte Beine, je Seite einzeln (scripts/player/cloth_drape.gd stellt sie ein).
    lap_left, lap_right      Der Stoff liegt am Oberschenkel an, statt als Glocke abzustehen.
    knee_left, knee_right    Was über das Knie hinausreicht, hängt rund um das Schienbein herunter: vorn vor der Kniescheibe, hinten
                             hinter der Wade. Der Stoff knickt darum um das Kniegelenk wie ein Rohr, nicht flach wie ein Blatt.
    extra: zusätzlicher Abstand, wenn darunter eine Hose sitzt."""
    keys = obj.data.shape_keys
    base = coordinates(keys.key_blocks["Basis"].data if keys else obj.data.vertices)
    weights, skin = read_weights(obj), fitting.body.points["body"]
    hip, knee = (float(fitting.body.joints[name][2]) for name in ("LeftUpperLeg_head", "LeftLowerLeg_head"))
    arms = share(*(side + bone for side in ("Left", "Right") for bone in ("UpperArm", "LowerArm", "Hand")))
    weights, legs = _follow_thighs(base, weights, skin, arms)
    set_weights(obj, weights)
    turns = np.linspace(-np.pi, np.pi, 72, endpoint=False)
    rays = np.stack([np.sin(turns), np.cos(turns)], axis=1)       # 0 = vorn (+Y)
    edges = np.concatenate([CORNERS[:, [i, (i + 1) % 4]] for i in range(4)])
    starts, ends = (skin[edges[(arms[edges] < 0.2).all(1)]][:, i] for i in (0, 1))
    lap = base.copy()
    for index, point in enumerate(base):
        level = max(point[2], knee - 0.02)
        cut = (starts[:, 2] - level) * (ends[:, 2] - level) < 0                             # Schnitt durch den Körper auf dieser Höhe
        if not cut.any():
            continue
        part = (level - starts[cut, 2]) / (ends[cut, 2] - starts[cut, 2])
        ring = (starts[cut] + (ends[cut] - starts[cut]) * part[:, None])[:, :2]
        middle = np.array([0.0, (ring[:, 1].min() + ring[:, 1].max()) / 2])
        away = point[:2] - middle
        radius, turn = float(np.linalg.norm(away)), float(np.arctan2(away[0], away[1]))
        facing = np.cos(turn - turns)
        seen = facing > 0.05
        body = float((((ring - middle) @ rays.T).max(0)[seen] / facing[seen]).min())      # Umriss um beide Beine zusammen
        front = max(float(np.cos(turn)), 0.0) ** 2
        lies = body + extra + LAP_SIDE + (LAP_FRONT - LAP_SIDE) * front
        if radius < lies:                                         # ist er schon enger, rückt er erst unterhalb der Hüfte ab
            lies = radius + (lies - radius) * float(np.clip((hip - level) / 0.05, 0, 1))
        lap[index, :2] = middle + away * lies / radius
        if abs(turn) < 1.2 and level < fitting.crotch:                                  # zwischen den Schenkeln sinkt er ein
            lap[index, 1] -= LAP_SAG * np.exp(-(point[0] / 0.035) ** 2) * min((fitting.crotch - level) / 0.08, 1)
    fold = lap.copy()
    ahead = lap[:, 1] - float(fitting.body.joints["LeftLowerLeg_head"][1])               # so weit vor oder hinter dem Gelenk
    round_knee = np.maximum(ahead, np.maximum(KNEECAP + np.minimum(ahead, 0.0), 0.0))   # vorn und seitlich ein Bogen um die Kniescheibe
    corner = knee + np.maximum(-ahead - KNEECAP, 0.0)                                   # hinten eine Ecke in der Kniekehle
    past = np.maximum(corner - lap[:, 2], 0)
    bend = np.minimum(past / np.maximum(round_knee, 0.001), np.pi / 2)
    fold[:, 2] = np.where(past > 0, corner - round_knee * np.sin(bend), lap[:, 2])
    fold[:, 1] -= round_knee * (1 - np.cos(bend)) + np.maximum(past - round_knee * np.pi / 2, 0)
    if not keys:
        obj.shape_key_add(name="Basis", from_mix=False)
    for name, moved in (("lap", lap - base), ("knee", fold - lap)):
        if np.abs(moved).max() < 0.002:
            continue
        for column, side in enumerate(("left", "right")):
            points = base + moved * legs[:, column, None]
            obj.shape_key_add(name=f"{name}_{side}", from_mix=False).data.foreach_set("co", points.astype(np.float32).ravel())


def thin_out(obj: bpy.types.Object, triangles: int) -> None:
    """Vereinfacht ein Teil auf etwa so viele Dreiecke (für Dorfleute, die man selten von ganz nah sieht)."""
    obj.data.calc_loop_triangles()
    count = len(obj.data.loop_triangles)
    if count <= triangles:
        return
    modifier = obj.modifiers.new("Decimate", "DECIMATE")
    modifier.ratio = triangles / count
    while obj.modifiers[0] != modifier:
        obj.modifiers.move(obj.modifiers.find(modifier.name), 0)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def add_moves(rig: bpy.types.Object, elder: bool = False) -> None:
    moves.add_all(rig, moves.hanging_arms(ARM_ANGLE, elder), elder)


# ---------------------------------------------------------------------- Haare und Kleider aus Fotos (humans/build_wear.py)

ARM_BONES: tuple[str, ...] = ("Shoulder", "UpperArm", "LowerArm", "Hand")


class Wear:
    """Ein Stück aus tools/blender/humans/wear/. Jeder Punkt hängt an drei Punkten des Körpers, darum passt es allen."""

    rest: np.ndarray = np.load(BODIES.parent / "wear" / "base.npz")["points"] / 1000.0      # Körper der Vorlage (dm, y nach oben)

    def __init__(self, name: str) -> None:
        self.name = name
        self.data = dict(np.load(BODIES.parent / "wear" / f"{name}.npz"))
        self.hides: set[int] = set(self.data["hides"].tolist())

    @staticmethod
    def to_game(p: np.ndarray) -> np.ndarray:
        """MakeHuman (y oben, z vorn) → Spiel (z oben, y vorn, linke Hand bei −x)."""
        return np.stack([-p[:, 0], p[:, 2], p[:, 1]], axis=1)

    def points(self, body: Body, loose: float = 1.0) -> np.ndarray:
        """Punkte am Körper in Metern. loose: Abstand zur Haut (1 = wie die Vorlage)."""
        every = np.concatenate([body.points["body"], body.points["helper"]])
        on, usual = self.data["on"], body.height / np.ptp(self.rest[:13380, 1])
        scale = []
        for axis, (first, second, size) in zip((0, 2, 1), self.data["scales"]):               # x, y, z der Vorlage im Spiel
            wide = abs(every[int(first), axis] - every[int(second), axis]) / size
            scale.append(np.clip(wide, 0.75 * usual, 1.35 * usual))
        offset = self.to_game(self.data["offset"] * np.array(scale)) * loose
        weights = self.weights()
        turned = offset.copy()
        rest = self.to_game(self.rest) * usual
        for side in ("Left", "Right"):                        # die Arme der Vorlage stehen anders als im Spiel
            for bone in ARM_BONES[1:]:
                part = weights[:, BONES.index(side + bone)]
                mine = np.nonzero(TOPOLOGY["weights"][:, BONES.index(side + bone)] > 0.6)[0]
                a, b = rest[mine] - rest[mine].mean(0), every[mine] - every[mine].mean(0)
                u, _, v = np.linalg.svd(a.T @ b)
                turn = u @ np.diag([1, 1, np.sign(np.linalg.det(u @ v))]) @ v
                turned += (offset @ turn - offset) * part[:, None]
        return (every[on] * self.data["share"][..., None]).sum(1) + turned

    def weights(self) -> np.ndarray:
        table = np.concatenate([TOPOLOGY["weights"], TOPOLOGY["helper_weights"]])
        result = np.maximum((table[self.data["on"]] * self.data["share"][..., None]).sum(1), 0)
        if self.name.startswith("hair") or self.name == "fedora":
            result = np.zeros_like(result)
            result[:, BONES.index("Head")] = 1
        return result / np.maximum(result.sum(1, keepdims=True), 1e-6)

    def build(self, body: Body, material: str, colors: dict[int, tuple[float, float, float]], loose: float = 1.0,
              points: np.ndarray | None = None) -> bpy.types.Object:
        """colors: Nummer des Teils (Hemd, Hose …) → Farbe. Teile ohne Eintrag fehlen; −1 = alle übrigen."""
        faces, parts = self.data["faces"], self.data["parts"]
        first = parts
        shown = np.array([int(part) in colors or -1 in colors for part in first])
        faces, uvs, first = faces[shown], self.data["uvs"][shown], first[shown]
        place = self.points(body, loose) if points is None else points
        used, order = np.unique(faces[faces >= 0], return_inverse=True)
        numbers = np.full(faces.shape, -1)
        numbers[faces >= 0] = order
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([tuple(p) for p in place[used]], [], [tuple(int(i) for i in row if i >= 0) for row in numbers])
        mesh.materials.append(ms.named_material(material))
        mesh.uv_layers.new(name="UVMap").data.foreach_set("uv", uvs[faces >= 0].astype(np.float32).ravel())
        tones = np.array([(*colors.get(int(part), colors.get(-1)), 1.0) for part in first], dtype=np.float32)
        tones = np.repeat(tones, (faces >= 0).sum(1), axis=0)
        mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER").data.foreach_set("color", tones.ravel())
        mesh.shade_smooth()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        set_weights(obj, self.weights()[used])
        return obj


def tree_of(objects: list[bpy.types.Object], no_arms: bool = False) -> BVHTree:
    points, faces = [], []
    for obj in objects:
        start = len(points)
        points += [Vector(v.co) for v in obj.data.vertices]
        arms = np.zeros(len(obj.data.vertices))
        if no_arms:
            table = read_weights(obj)
            arms = table[:, [BONES.index(side + bone) for side in ("Left", "Right") for bone in ARM_BONES[1:]]].sum(1)
        faces += [tuple(start + i for i in polygon.vertices) for polygon in obj.data.polygons if arms[list(polygon.vertices)].max() < 0.5]
    return BVHTree.FromPolygons(points, faces)


def lay_over(obj: bpy.types.Object, under: list[bpy.types.Object], gap: float, reach: float = 0.05, rounds: int = 4, soft: int = 3,
             spread: float = 0.0) -> None:
    """Hebt ein Teil über die Kleider darunter, damit nichts durchsticht. soft: so weit gehen die Nachbarn mit (mehr = weniger Beulen)."""
    tree = tree_of(under)
    p = coordinates(obj.data.vertices)
    edges = np.array([tuple(edge.vertices) for edge in obj.data.edges])
    degree = np.maximum(np.bincount(edges.ravel(), minlength=len(p)), 1)[:, None]
    for _ in range(rounds):
        move = np.zeros_like(p)
        for index, point in enumerate(p):
            place, normal, _, _ = tree.find_nearest(Vector(point), reach)
            if place is not None:
                away = (Vector(point) - place).dot(normal)
                if away < gap:
                    move[index] = np.array(normal) * (gap - away)
        if spread > 0:                                        # beide Seiten eines Tuchs gemeinsam heben, sonst durchdringen sie sich
            far = np.linalg.norm(move, axis=1)
            near_by = KDTree(len(p))
            for index, point in enumerate(p):
                near_by.insert(point, index)
            near_by.balance()
            most = [max((i for _, i, _ in near_by.find_range(point, spread)), key=lambda i: far[i]) for point in p]
            move = move[most]
            for _ in range(8):                                # weiche Übergänge, sonst wird der Rand zackig
                total = np.zeros_like(p)
                np.add.at(total, edges[:, 0], move[edges[:, 1]])
                np.add.at(total, edges[:, 1], move[edges[:, 0]])
                move = (move + total / degree) / 2
        for _ in range(soft):                                 # Nachbarn gehen mit, sonst entstehen Beulen
            total = np.zeros_like(p)
            np.add.at(total, edges[:, 0], move[edges[:, 1]])
            np.add.at(total, edges[:, 1], move[edges[:, 0]])
            size, around = np.linalg.norm(move, axis=1), np.linalg.norm(total / degree, axis=1)
            move = np.where((around > size)[:, None], total / degree, move)
        p += move
    obj.data.vertices.foreach_set("co", p.astype(np.float32).ravel())
    obj.data.update()


def lay_lines(lines: list[np.ndarray], radii: list[np.ndarray], trees: list[BVHTree], gap: float = 0.002) -> list[np.ndarray]:
    """Zöpfe liegen auf den Kleidern auf: So weit muss jede Stelle ihrer Mittellinie nach aussen (Meter), damit der Zopf mit seiner
    ganzen Dicke Platz hat. Nachbarn gehen mit, so bleibt der Zopf ein gleichmässiger Strang."""
    result = []
    for line, radius in zip(lines, radii):
        start = np.clip(np.linspace(0, 1, len(line)) / 0.12, 0, 1)            # der Anfang steckt im Haar
        moved = line.copy()
        for _ in range(6):
            push = np.zeros_like(moved)
            for index, point in enumerate(moved):
                for tree in trees:
                    place, normal, _, _ = tree.find_nearest(Vector(point), 0.12)
                    if place is not None:
                        away = (Vector(point) - place).dot(normal)
                        need = radius[index] + gap - away
                        if need > np.linalg.norm(push[index]):
                            push[index] = np.array(normal) * need
            push *= start[:, None]
            for _ in range(len(line) // 5):
                soft = push.copy()
                soft[1:-1] = (push[:-2] + push[1:-1] * 2 + push[2:]) / 4
                push = np.where((np.linalg.norm(soft, axis=1) > np.linalg.norm(push, axis=1) * 0.92)[:, None], soft, push)
            moved += push
        result.append(moved - line)
    return result


def lay_hair(obj: bpy.types.Object, under: list[bpy.types.Object], gap: float, below: float, cell: float = 0.014, rounds: int = 3,
             skip: np.ndarray | None = None) -> None:
    """Hebt lange Haare über die Kleider. Benachbarte Strähnen werden gemeinsam gehoben, damit die Lagen übereinander bleiben:
    Die Verschiebung wird dazu in Würfeln (Kantenlänge «cell») gesammelt und geglättet. below: nur was tiefer liegt als diese Höhe.
    skip: diese Punkte bleiben (Zöpfe, lay_lines)."""
    tree = tree_of(under)
    p = coordinates(obj.data.vertices)
    chosen = np.flatnonzero((p[:, 2] < below) & (~skip if skip is not None else True))
    if len(chosen) == 0:
        return
    for _ in range(rounds):
        q = p[chosen]
        move = np.zeros_like(q)
        for index, point in enumerate(q):
            place, normal, _, _ = tree.find_nearest(Vector(point), 0.16)
            if place is not None:
                away = (Vector(point) - place).dot(normal)
                if away < gap:
                    move[index] = np.array(normal) * (gap - away)
        low = q.min(0) - 2 * cell
        size = np.ceil((q.max(0) - low) / cell).astype(int) + 3
        place = np.round((q - low) / cell).astype(int)
        field = np.zeros((*size, 3))
        order = np.argsort(np.linalg.norm(move, axis=1))      # die grösste Verschiebung im Würfel gewinnt
        field[tuple(place[order].T)] = move[order]
        for axis in range(3):                                 # auf die Nachbarwürfel ausdehnen …
            for step in (-1, 1):
                other = np.roll(field, step, axis)
                field = np.where((np.linalg.norm(other, axis=-1) > np.linalg.norm(field, axis=-1))[..., None], other, field)
        for axis in range(3):                                 # … und glätten
            field = (np.roll(field, 1, axis) + field + np.roll(field, -1, axis)) / 3
        spot = (q - low) / cell
        base = np.floor(spot).astype(int)
        part = spot - base
        smooth = np.zeros_like(q)
        for corner in np.ndindex(2, 2, 2):
            share_of = np.prod(np.where(corner, part, 1 - part), axis=1)
            smooth += field[tuple((base + corner).T)] * share_of[:, None]
        p[chosen] += smooth * np.clip((below - q[:, 2]) / 0.03, 0, 1)[:, None]
    for index in chosen:                                      # was trotzdem noch im Stoff steckt, einzeln
        place, normal, _, _ = tree.find_nearest(Vector(p[index]), 0.16)
        if place is not None and (Vector(p[index]) - place).dot(normal) < 0.003:
            p[index] = np.array(place + normal * 0.0035)
    obj.data.vertices.foreach_set("co", p.astype(np.float32).ravel())
    obj.data.update()


def clear_eyes(hair: bpy.types.Object, body: Body) -> None:
    """Streicht Strähnen vor den Augen zur Seite. Alle Masse als Vielfache des halben Augenabstands."""
    eye = np.abs(body.points["eyes"]).mean(0)
    unit = eye[0]
    p = coordinates(hair.data.vertices)
    before = p.copy()
    high = np.clip((eye[2] + 2.3 * unit - p[:, 2]) / (1.7 * unit), 0, 1)
    ahead = np.clip((p[:, 1] - eye[1] + 0.9 * unit) / (0.6 * unit), 0, 1)
    front = (high > 0.4) & (ahead > 0.5)
    if not front.any():
        return
    sign = 1.0 if p[front, 0].mean() >= 0 else -1.0
    border = 1.95 * unit * high * high * (3 - 2 * high) * ahead                # so weit aussen beginnen die Haare in dieser Höhe
    side = p[:, 0] * sign
    moved = np.where((side > -1.7 * unit) & (side < border * 1.25), border + 0.2 * side, side)
    fade = np.clip(high / 0.45, 0, 1)                          # oben an der Stirn sanft beginnen, sonst reisst der Scheitel auf
    moved = np.where(border > 0, side + (moved - side) * fade * fade * (3 - 2 * fade), side)
    p[:, 1] -= np.maximum(moved - side, 0) * 0.35
    p[:, 0] = moved * sign
    hair.data.vertices.foreach_set("co", p.astype(np.float32).ravel())
    # Flächen, die dabei stark gezogen wurden, sähen aus wie ein Brett an der Schläfe.
    mesh = bmesh.new()
    mesh.from_mesh(hair.data)
    mesh.verts.index_update()

    def is_torn(face: bmesh.types.BMFace) -> bool:
        pairs = [(edge.verts[0].index, edge.verts[1].index) for edge in face.edges]
        return any(np.linalg.norm(p[a] - p[b]) > 1.7 * np.linalg.norm(before[a] - before[b]) + 0.15 * unit for a, b in pairs)

    bmesh.ops.delete(mesh, geom=[face for face in mesh.faces if is_torn(face)], context="FACES")
    mesh.to_mesh(hair.data)
    mesh.free()
    hair.data.update()


def under_hat(hair: bpy.types.Object, hat: bpy.types.Object) -> None:
    """Entfernt Haare, die im Hut stecken, und holt nach innen, was aussen an ihm klebt."""
    tree, p, cloth = tree_of([hat]), coordinates(hair.data.vertices), coordinates(hat.data.vertices)
    middle = np.median(p[:, :2], axis=0)

    def around(points: np.ndarray) -> np.ndarray:
        """Richtung um den Kopf, in 24 Teile geteilt."""
        return ((np.arctan2(points[:, 0] - middle[0], points[:, 1] - middle[1]) / np.pi + 1) * 12).astype(int) % 24

    where = around(cloth)
    edge = np.array([cloth[where == part, 2].min() if (where == part).any() else np.inf for part in range(24)])      # Hutrand je Richtung
    edge = np.maximum(edge, np.maximum(np.roll(edge, 1), np.roll(edge, -1)))[around(p)]
    gone = []
    for index, point in enumerate(p):
        above = tree.ray_cast(Vector(point), Vector((0, 0, 1)), 0.4)[0] is not None
        near = tree.find_nearest(Vector(point), 0.02)[0]
        gone.append(point[2] > edge[index] + 0.012 and (above or near is not None))
        if near is not None and point[2] > edge[index] - 0.004:
            far, rim = np.linalg.norm(point[:2] - middle), np.linalg.norm(np.array(near)[:2] - middle)
            if far > rim - 0.003:
                p[index, :2] = middle + (point[:2] - middle) * (rim - 0.003) / far
    hair.data.vertices.foreach_set("co", p.astype(np.float32).ravel())
    mesh = bmesh.new()
    mesh.from_mesh(hair.data)
    mesh.faces.ensure_lookup_table()
    bmesh.ops.delete(mesh, geom=[face for face in mesh.faces if all(gone[v.index] for v in face.verts)
                                    or any(gone[v.index] and v.co.z > edge[v.index] + 0.03 for v in face.verts)], context="FACES")
    mesh.to_mesh(hair.data)
    mesh.free()


def flatten_shape(hair: bpy.types.Object, body: Body, name: str) -> None:
    """Form «name»: Die Haare liegen oberhalb der Stirn flach am Kopf an, damit sie nicht durch den Hut stechen."""
    faces = [tuple(int(i) for i in face if i >= 0) for face in TOPOLOGY["body_faces"][TOPOLOGY["pieces"] == HEAD]]
    tree = BVHTree.FromPolygons([tuple(p) for p in body.points["body"]], faces)
    eye = np.abs(body.points["eyes"]).mean(0)
    p = coordinates(hair.data.vertices)
    flat = p.copy()
    for index, point in enumerate(p):
        near, normal, _, far = tree.find_nearest(Vector(point))
        above = np.clip((point[2] - eye[2] - 0.025) / 0.03, 0, 1) * np.clip((0.09 - far) / 0.03, 0, 1)
        flat[index] += (np.array(near + normal * min(far, 0.002 + far * 0.12)) - point) * above
    if hair.data.shape_keys is None:
        hair.shape_key_add(name="Basis")
    hair.shape_key_add(name=name).data.foreach_set("co", flat.astype(np.float32).ravel())


def strap(line: list[Vector], under: list[bpy.types.Object], width: float, color: tuple[float, float, float], bone: str = "Chest") -> bpy.types.Object:
    """Riemen, der einer Linie folgt und flach auf den Kleidern liegt."""
    tree, place = tree_of(under), []
    for index, spot in enumerate(line):
        near, normal, _, _ = tree.find_nearest(spot)
        base = near + normal * 0.006
        ahead = (line[min(index + 1, len(line) - 1)] - line[max(index - 1, 0)]).normalized()
        across = ahead.cross(normal).normalized() * width / 2
        place += [tuple(base + across), tuple(base - across)]
    mesh = bpy.data.meshes.new("Strap")
    mesh.from_pydata(place, [], [(2 * n, 2 * n + 1, 2 * n + 3, 2 * n + 2) for n in range(len(line) - 1)])
    mesh.materials.append(ms.named_material("human_cloth"))
    mesh.uv_layers.new(name="UVMap")
    mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER").data.foreach_set("color", np.tile((*color, 1.0), len(mesh.loops)).astype(np.float32))
    mesh.shade_smooth()
    obj = bpy.data.objects.new("Strap", mesh)
    bpy.context.scene.collection.objects.link(obj)
    set_weights(obj, np.eye(len(BONES))[[BONES.index(bone)] * len(place)])
    return obj


def hang_binoculars(obj: bpy.types.Object, body: Body, under: list[bpy.types.Object]) -> bpy.types.Object:
    """Setzt den Feldstecher als Ganzes vorn auf die Kleider und ersetzt seinen Riemen durch einen, der über die Schultern läuft."""
    islands = connected(len(obj.data.vertices), [tuple(edge.vertices) for edge in obj.data.edges])
    p = coordinates(obj.data.vertices)
    tall, neck = body.height, body.joints["Neck_head"]
    straps = [members for members in islands if np.ptp(p[members, 2]) > 0.06 * tall]
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    mesh.verts.ensure_lookup_table()
    bmesh.ops.delete(mesh, geom=[mesh.verts[i] for members in straps for i in members], context="VERTS")
    mesh.to_mesh(obj.data)
    mesh.free()
    p = coordinates(obj.data.vertices)
    middle = (p.min(0) + p.max(0)) / 2
    tree, goal = tree_of(under), neck[2] - 0.17 * tall
    hits = [tree.ray_cast(Vector((x, 0.6, goal)), Vector((0, -1, 0)))[0] for x in np.linspace(-0.05, 0.05, 7)]
    p += np.array([-middle[0], max(hit.y for hit in hits if hit is not None) + 0.004 - p[:, 1].min(), goal - middle[2]])
    obj.data.vertices.foreach_set("co", p.astype(np.float32).ravel())
    set_weights(obj, np.eye(len(BONES))[[BONES.index("Chest")] * len(p)])
    parts = [obj]
    for sign in (-1, 1):
        low, top = Vector((sign * 0.035, 0.12, goal + 0.03)), Vector((sign * 0.055 * tall, 0.0, neck[2] + 0.02 * tall))
        nape = Vector((0, -0.09, neck[2] + 0.005 * tall))
        line = [low.lerp(top, t) for t in np.linspace(0, 1, 16)] + [top.lerp(nape, t) for t in np.linspace(0.1, 1, 9)]
        parts.append(strap(line, under, 0.014, (0.05, 0.03, 0.02)))
    return fg.join("Binoculars", parts)


def beard_area(p: np.ndarray, kind: str) -> np.ndarray:
    """Dichte des Barts (0–1) je Punkt der Vorlage (dm: Kinn bei y 6.1, Mund 6.6, Nasenspitze 6.9, Ohren bei x 0.75)."""
    def soft(value: np.ndarray, start: float, end: float) -> np.ndarray:
        t = np.clip((value - start) / (end - start), 0, 1)
        return t * t * (3 - 2 * t)

    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    outside = soft(z, 0.05, 0.35) * np.maximum(soft(z, 0.45, 0.95), soft(y, 6.45, 6.75))      # am Hals nur vorn, sonst endet er mit einer Kante
    lips = 1 - soft(np.hypot(x / 0.29, (y - 6.585) / 0.105), 0.85, 1.15)
    lip_hair = soft(y, 6.63 - 0.35 * x, 6.68 - 0.35 * x) * (1 - soft(y, 6.74 - 0.12 * x, 6.83 - 0.12 * x)) * (1 - soft(x, 0.24, 0.36))
    if kind == "moustache":
        return lip_hair * outside * (1 - lips)
    top = np.interp(x, [0.0, 0.30, 0.42, 0.55, 0.68, 0.80], [6.86, 6.84, 6.72, 6.74, 6.95, 7.45])      # Rand des Barts auf der Wange
    under = np.interp(z, [0.3, 0.9, 1.3], [6.25, 6.02, 5.90])                                         # und am Hals
    return (1 - soft(y, top - 0.16, top + 0.06)) * soft(y, under - 0.10, under + 0.10) * outside * (1 - lips)


def beard(body: Body, kind: str, color: tuple[float, float, float], length: float, layers: int = 8) -> bpy.types.Object:
    """Bart aus dünnen Schichten über der Haut. length: Haarlänge am Kinn in Metern. kind: «full», «stubble» oder «moustache»."""
    faces = np.nonzero(TOPOLOGY["pieces"] == HEAD)[0]
    thick = beard_area(Wear.rest[:13380], kind) * ~TOPOLOGY["ears"]
    corners = CORNERS[faces]
    chosen = faces[(thick[corners].max(1) > 0.03) & (Wear.rest[corners].mean(1)[:, 2] > 0.3)]
    table, uvs = TOPOLOGY["body_faces"][chosen], TOPOLOGY["body_uvs"][chosen]
    keep = np.linalg.norm(np.ptp(Wear.rest[CORNERS[chosen]], axis=1), axis=1) > 0.004
    table, uvs = table[keep], uvs[keep]
    used, order = np.unique(table[table >= 0], return_inverse=True)
    numbers = np.full(table.shape, -1)
    numbers[table >= 0] = order
    skin, out = body.points["body"], normals(body.points["body"])
    rest = Wear.rest[used]
    longer = 0.55 + 0.45 * np.clip((6.75 - rest[:, 1]) / 0.5, 0, 1)      # am Kinn länger als an der Wange
    longer = np.where((np.abs(rest[:, 0]) < 0.45) & (rest[:, 1] > 6.62), 0.7, longer) * np.sqrt(thick[used])
    points, polygons, tones, coords = [], [], [], []
    for layer in range(layers):
        high = (layer + 0.4) / layers
        fall = np.array([0, 0.10, -0.62]) * high ** 1.6                   # nach aussen hängen die Haare
        place = skin[used] + (out[used] * high + fall) * (length * longer)[:, None]
        start = len(points)
        points += [tuple(p) for p in place]
        dense = np.clip(thick[used] * 1.25, 0, 1) * (1 - high) ** 0.55 * (0.42 if kind == "stubble" else 1.0)
        for row, corner in zip(numbers, uvs):
            ring = [int(i) for i in row if i >= 0]
            polygons.append(tuple(start + i for i in ring))
            tones += [(*color, float(dense[i])) for i in ring]
            coords += [tuple(c) for c in corner[:len(ring)]]
    mesh = bpy.data.meshes.new("Beard")
    mesh.from_pydata(points, [], polygons)
    mesh.materials.append(ms.named_material("human_beard"))
    mesh.uv_layers.new(name="UVMap").data.foreach_set("uv", np.array(coords, dtype=np.float32).ravel())
    mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER").data.foreach_set("color", np.array(tones, dtype=np.float32).ravel())
    mesh.shade_smooth()
    obj = bpy.data.objects.new("Beard", mesh)
    bpy.context.scene.collection.objects.link(obj)
    set_weights(obj, np.tile(TOPOLOGY["weights"][used], (layers, 1)))
    return obj


def apron(body: Body, under: list[bpy.types.Object], color: tuple[float, float, float], strap: tuple[float, float, float]) -> bpy.types.Object:
    """Schürze mit Latz: Der Stoff liegt vorn auf den Kleidern und hängt unter der Hüfte frei. Bänder um Hals und Taille."""
    tree, tall, j = tree_of(under, True), body.height, body.joints
    waist, chest, hem = j["Spine_head"][2] + 0.02 * tall, j["Neck_head"][2] - 0.085 * tall, 0.30 * tall
    half = 0.105 * tall

    def cover(x: float, z: float, y_from: float = 0.6) -> float | None:
        hit = tree.ray_cast(Vector((x, y_from, z)), Vector((0, -1, 0)))
        return hit[0].y if hit[0] is not None else None

    columns, heights = np.linspace(-1, 1, 33), np.linspace(chest, hem, 54)
    front = np.zeros((len(heights), len(columns)))
    wide = np.interp(heights, [hem, waist - 0.02, waist + 0.05, chest], [half * 1.30, half * 1.18, half * 0.95, half * 0.72])
    for i, z in enumerate(heights):
        for k, c in enumerate(columns):
            hit = cover(c * wide[i], z)
            front[i, k] = np.nan if hit is None else hit
        row = front[i]
        known = ~np.isnan(row)
        front[i] = np.interp(columns, columns[known], row[known]) if known.sum() > 3 else (front[i - 1] if i else 0.1)
    for i in range(1, len(heights)):                          # Stoff hängt: unterhalb des Bauchs fällt er fast senkrecht
        if heights[i] < waist:
            front[i] = np.maximum(front[i], front[i - 1] - 0.0016)
    for _ in range(5):
        front[1:-1] = np.maximum(front[1:-1], (front[:-2] + front[2:]) / 2)
        front[:, 1:-1] = np.maximum(front[:, 1:-1], (front[:, :-2] + front[:, 2:]) / 2)
    low = np.clip((waist - heights) / (waist - hem), 0, 1)[:, None]
    front = front + 0.008 + low * (0.022 + 0.010 * np.cos(columns * 9.0 + 0.6)[None, :])
    points = np.stack([np.outer(wide, columns), front, np.repeat(heights[:, None], len(columns), 1)], axis=2)
    count = len(columns)
    faces = [(i * count + k, (i + 1) * count + k, (i + 1) * count + k + 1, i * count + k + 1)
             for i in range(len(heights) - 1) for k in range(count - 1)]
    place = [tuple(p) for p in points.reshape(-1, 3)]
    shades = [color] * len(faces)
    pocket = [(tuple(points[i, k] + (0, 0.004, 0))) for i in range(22, 34) for k in range(9, 24)]     # aufgesetzte Tasche
    start = len(place)
    place += pocket
    faces += [(start + i * 15 + k, start + (i + 1) * 15 + k, start + (i + 1) * 15 + k + 1, start + i * 15 + k + 1) for i in range(11) for k in range(14)]
    shades += [tuple(c * 0.86 for c in color)] * (11 * 14)

    def band(line: list[Vector], width: float) -> None:
        """Band entlang einer Linie, flach auf den Kleidern."""
        begin = len(place)
        for spot in line:
            near, normal, _, _ = tree.find_nearest(spot)
            base = near + normal * 0.005 if near is not None else spot
            place.append(tuple(base + Vector((0, 0, width / 2))))
            place.append(tuple(base - Vector((0, 0, width / 2))))
        for n in range(len(line) - 1):
            faces.append((begin + 2 * n, begin + 2 * n + 1, begin + 2 * n + 3, begin + 2 * n + 2))
            shades.append(strap)

    level = int(np.abs(heights - waist).argmin())
    side = points[level, -1]
    center, wide_x, deep = Vector((0, 0.0, waist)), side[0] + 0.05, 0.16
    begin_angle = math.atan2(side[1] / deep, side[0] / wide_x)
    band([center + Vector((math.cos(a) * wide_x, math.sin(a) * deep, 0)) for a in np.linspace(begin_angle, -math.pi - begin_angle, 40)], 0.022)
    for sign, corner in ((-1, points[0, 1]), (1, points[0, -2])):      # vom Latz über die Schulter in den Nacken
        top, nape = Vector((sign * 0.052 * tall, 0.0, j["Neck_head"][2] + 0.02 * tall)), Vector((0, -0.09, j["Neck_head"][2] + 0.005 * tall))
        first = Vector(tuple(corner))
        path = [first.lerp(top, t) for t in np.linspace(0, 1, 9)] + [top.lerp(nape, t) for t in np.linspace(0.12, 1, 8)]
        begin = len(place)
        for spot in path:
            near, normal, _, _ = tree.find_nearest(spot)
            base = near + normal * 0.005 if near is not None else spot
            place.append(tuple(base + Vector((-0.009, 0, 0))))
            place.append(tuple(base + Vector((0.009, 0, 0))))
        for n in range(len(path) - 1):
            faces.append((begin + 2 * n, begin + 2 * n + 1, begin + 2 * n + 3, begin + 2 * n + 2))
            shades.append(strap)
    mesh = bpy.data.meshes.new("Apron")
    mesh.from_pydata(place, [], faces)
    mesh.materials.append(ms.named_material("human_cloth"))
    flat = np.array(place)[[i for face in faces for i in face]]
    mesh.uv_layers.new(name="UVMap").data.foreach_set("uv", (flat[:, [0, 2]] * 4).astype(np.float32).ravel())
    tones = np.repeat(np.array([(*c, 1.0) for c in shades], dtype=np.float32), 4, axis=0)
    mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER").data.foreach_set("color", tones.ravel())
    mesh.shade_smooth()
    obj = bpy.data.objects.new("Apron", mesh)
    bpy.context.scene.collection.objects.link(obj)
    weights = np.zeros((len(place), len(BONES)))
    z = np.array(place)[:, 2]
    up = np.clip((z - waist) / (chest - waist), 0, 1)
    down = np.clip((waist - 0.04 - z) / (waist - hem) * 1.6, 0, 1) * 0.85      # der untere Teil schwingt mit den Beinen
    right = np.clip(np.array(place)[:, 0] / 0.05 * 0.5 + 0.5, 0, 1)
    weights[:, BONES.index("Chest")], weights[:, BONES.index("Spine")] = up, np.clip(1 - up, 0, 1) * (z > waist)
    weights[:, BONES.index("Hips")] = (z <= waist) * (1 - down)
    weights[:, BONES.index("RightUpperLeg")], weights[:, BONES.index("LeftUpperLeg")] = down * right, down * (1 - right)
    set_weights(obj, weights / weights.sum(1, keepdims=True))
    return obj
