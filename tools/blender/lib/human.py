# Realistische Figuren (läuft IN Blender): Körper aus tools/blender/humans/bodies/ plus Kleider und Haare aus dem Baukasten.
#
# Die Kleider (player_clothes.py) und Haare (player_hair.py) sind für den Körper aus player_kit.py gebaut, den «Schnitt».
# Fitting überträgt jeden Punkt auf einen anderen Körper: Die Höhe wird zwischen Merkpunkten umgerechnet (Sohle, Schritt,
# Schulter, Kinn, Augen, Scheitel). Quer dazu bleibt der Abstand zur Haut gleich. Danach wird jeder Punkt, der trotzdem
# im Körper steckt, herausgeschoben. So passen alle Kleider allen Figuren, vom Kind bis zum Grossvater.
#
# Alles in Metern: x zur Seite (linke Hand bei −x), y nach vorn, z nach oben.

from pathlib import Path

import bpy
import figure as fg
import figure_moves as moves
import model_shapes as ms
import numpy as np
import player_hair
import player_shape as ps
from mathutils import Vector
from mathutils.bvhtree import BVHTree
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
PARTS: tuple[str, ...] = ("body", "eyes", "brows", "lashes")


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
             shapes: dict[str, np.ndarray] | None = None) -> bpy.types.Object:
        return self.mesh(name, "body", np.nonzero(np.isin(TOPOLOGY["pieces"], pieces))[0], material, color, None, shapes)

    def face_parts(self, brows: int, hair_color: tuple = (1, 1, 1), shapes: dict[str, dict[str, np.ndarray]] | None = None) -> list[bpy.types.Object]:
        """Augen, Brauen und Wimpern. brows: Nummer der Brauen (1–12). Deckkraft der Eckenfarbe 1 = Haarfarbe, 0 = Wimpern."""
        shapes = shapes or {}
        whole = {key: np.arange(len(TOPOLOGY[key + "_faces"])) for key in PARTS[1:]}
        row, column = divmod(brows - 1, 4)
        lash_row, lash_column = divmod(LASH_FIELD - 1, 4)
        return [self.mesh("Body_Eyes", "eyes", whole["eyes"], EYES, shapes=shapes.get("eyes")),
                fg.join("Body_Brows", [
                    self.mesh("Body_Brows", "brows", whole["brows"], BROWS, (*hair_color, 1.0), (column, row), shapes.get("brows")),
                    self.mesh("Lashes", "lashes", whole["lashes"], BROWS, (1, 1, 1, 0.0), (lash_column, lash_row), shapes.get("lashes"))])]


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
          skin_weights: bool = False, kind: str = "", start: str = "Basis") -> bpy.types.Object:
    """Zieht ein Teil des Baukastens einer Figur an. sturdy: zweiter Körper für die Form «sturdy».
    kind: «trousers» oder «sandals» brauchen eine eigene Behandlung.
    start: Form des Baukastens, die als Grundform gilt (Dorfleute mit Hut: «under_hat», in Stiefeln: «in_boots»)."""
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
    base = main.push_out(flat, edges, gaps, regions)
    if kind == "sandals":
        base = np.where((flat[:, 2] < 0.024)[:, None], flat, main.pull_in(base, 0.009, regions))
    if kind == "trousers":                                    # Saum der Hüfte und Ansatz der Beine liegen eng übereinander
        hem = np.abs(old["Basis"][:, 2] - main.old.crotch) < 0.02
        middle = (np.abs(old["Basis"][:, 0]) < 0.075) & (old["Basis"][:, 2] < main.old.crotch + 0.012) & (own[:, BONES.index("Hips")] > 0.02)
        middle = (middle & (old["Basis"][:, 2] > main.old.crotch - 0.045))[:, None]     # Schritt: gerade hängen lassen
        base = np.where(hem[:, None], main.pull_in(base, gap + 0.003, regions), base)
        base = np.where(middle, flat, base)
        # … aber gleich weit vor dem Körper wie der Stoff darüber, sonst läge er als dunkle Mulde im Schatten.
        above = np.nonzero(~middle[:, 0] & (own[:, BONES.index("Hips")] > 0.8) & (old["Basis"][:, 2] < main.old.crotch + 0.07))[0]
        if len(above):
            for index in np.nonzero(middle[:, 0])[0]:
                point = old["Basis"][index]
                same_side = above[(old["Basis"][above, 1] > 0) == (point[1] > 0)]
                if len(same_side):
                    near = same_side[np.linalg.norm((old["Basis"][same_side] - point) * (1, 1, 0.3), axis=1).argmin()]
                    outward = 1 if point[1] > 0 else -1
                    base[index, 1] = outward * max(outward * base[index, 1], outward * base[near, 1] - 0.004)
    shapes = {}
    for name, points in old.items():
        if name in ("under_hat", "in_boots"):
            shapes[name] = main.push_out(main.fit(points, own, hangs), edges, np.full(len(points), min(gap, 0.002)), regions, 1)
    if sturdy is not None:
        shapes["sturdy"] = sturdy.push_out(sturdy.fit(old["Basis"], own, hangs), edges, gaps, regions)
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
