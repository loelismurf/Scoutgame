# Baut aus einem Figurenblatt (lib/person_sheet.py) eine Figur mit Skelett, Textur und Bewegungen (läuft IN Blender).
#
# Jeder Körperteil ist ein Netz aus Reihen und Seiten (Kopf, Hals, Rumpf, Arme, Beine, Schuhe). Seine Masse kommen
# aus den Umrissen von vorn und von der Seite, seine Farben aus allen drei Ansichten. Hände und Ohren sind modelliert (player_sculpt.py).
# Kopf, Ohren, Hals und Haare baut person_head.py. Die Kleider teilen sich eine Textur 1024 × 1024 (REGIONS). Zubehör (Hut, Halstuch, Stock) liegt auf dem weissen
# Feld der Textur und bekommt seine Farbe über Eckenfarben.
#
# Knochennamen wie in lib/figure.py, darum passen alle Bewegungen aus lib/figure_moves.py auf jede Figur.

import math
from collections.abc import Callable
from dataclasses import dataclass, field
from functools import cache
from typing import TYPE_CHECKING

import bpy
import figure as fg
import figure_moves as moves
import model_export as mx
import model_shapes as ms
import numpy as np
import player_sculpt as sculpt
from mathutils import Vector
from person_sheet import PersonSheet, Recolor, mt, smooth

if TYPE_CHECKING:
    import person_head

TEXTURE: int = 1024
# Felder der Textur: Name → (x, y, Breite, Höhe) in Pixeln
REGIONS: dict[str, tuple[int, int, int, int]] = {
    "torso": (0, 0, 768, 560), "leg-1": (0, 560, 384, 464), "leg1": (384, 560, 384, 464), "arm-1": (768, 0, 256, 330), "arm1": (768, 330, 256, 330),
    "shoe-1": (768, 660, 256, 150), "shoe1": (768, 810, 256, 150), "white": (768, 960, 256, 64)}
BODY_SIDES, LIMB_SIDES = 28, 14
HAND_TRIANGLES: int = 2400                      # je Seite; die Spielfigur hat mehr (player_kit.py)
HAND_SIZE, HAND_WIDTH = 90.0, 17.6               # Länge und halbe Breite der Hand, wie sie modelliert ist
NECK_DROP: float = 0.42                          # so weit rückt das Kinn zur Schulter hin (Anteil)
SHOE_SIZE = np.array([0.84, 1.0, 0.88])          # Breite, Höhe, Länge im Verhältnis zum Blatt
MATERIAL_FILE: str = """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://assets/materials/villager.gdshader" id="1_shader"]
[ext_resource type="Texture2D" path="res://assets/textures/models/{name}.png" id="2_albedo"]

[resource]
resource_name = "{name}"
shader = ExtResource("1_shader")
shader_parameter/albedo_texture = ExtResource("2_albedo")
shader_parameter/skin_calm = 0.0
"""


@cache
def sculpted_hand() -> tuple[tuple[np.ndarray, np.ndarray, np.ndarray], list[np.ndarray]]:
    """Eine Hand für alle Leute (nur einmal gerechnet): Netz und Nägel, Nägel mit weniger Ecken als bei der Spielfigur."""
    hand = sculpt.Hand(HAND_SIZE, HAND_WIDTH)
    return hand.build(HAND_TRIANGLES), [plate[::2, ::2] for plate in hand.nails()]


@dataclass
class Face:
    """Von Hand gemessen, in Bildpixeln ab Scheitel."""
    chin: float                     # Unterkante des Kinns


@dataclass
class Look:
    """Eine Figur. extras(person) baut Zubehör dazu und gibt (Part, Gewichte) zurück."""
    sheet: str
    height: float
    face: Face
    recolor: list[Recolor] = field(default_factory=list)
    extras: Callable[["Person"], list] | None = None
    elder: bool = False
    head: "person_head.HeadLook | None" = None
    bare_legs: bool = False                      # Haut an den Beinen (Rock)
    collar: float = 0.25                         # wo der Kragen beginnt: 0 = am gemalten Kinn, 1 = auf Schulterhöhe


class Person:
    def __init__(self, name: str, look: Look) -> None:
        self.name, self.look, self.face = name, look, look.face
        self.sheet = PersonSheet(mt.IMAGES / "figuren" / (look.sheet + ".png"), look.recolor)
        import person_head                                             # erst hier: person_head braucht Person aus dieser Datei
        self.skin, self.hair = name + "_skin", name + "_hair"          # Materialien von Kopf und Händen
        tall = 0.0
        if look.head is not None:                                      # Kopf neu: Der gemalte ist wie bei Trickfiguren zu gross
            share = person_head.head_share(look.height)
            tall = share * (self.sheet.height - self.face.chin) / (1 - share)
        self.scale: float = look.height / self.sheet.height
        self.chin: float = self.face.chin                              # Kinn und Scheitel des gebauten Kopfs in Bildpixeln
        self.crown: float = 0.0
        self.texture = np.ones((TEXTURE, TEXTURE, 3), dtype=np.float32)
        self.parts: list[tuple[ms.Part, Callable[[Vector], fg.Weights], float]] = []
        self._measure_joints()
        if look.head is not None:                                      # Der kleinere Kopf sitzt tiefer, sonst wäre der Hals zu lang
            self.chin += NECK_DROP * max(self.shoulder_y - self.face.chin, 20)
            self.crown = self.chin - tall
            self.scale = look.height / (self.sheet.height - self.crown)
        self.head = person_head.HeadFrame(self, look.head, tall) if look.head is not None else None

    # ------------------------------------------------------------------------------------ Umrechnen

    def point(self, x: float, y: float, z: float) -> Vector:
        return Vector((-x, z, self.sheet.height - y)) * self.scale

    def uv(self, region: str, u: float, v: float) -> tuple[float, float]:
        x, y, width, height = REGIONS[region]
        return (x + 2 + u * (width - 4)) / TEXTURE, 1.0 - (y + 2 + v * (height - 4)) / TEXTURE

    def _paint(self, region: str, pixels: np.ndarray) -> None:
        x, y, width, height = REGIONS[region]
        self.texture[y:y + height, x:x + width] = mt.resize(pixels.astype(np.float32), width, height)

    # ------------------------------------------------------------------------------------ Messen

    def _measure_joints(self) -> None:
        sheet = self.sheet
        self.joints: dict[str, np.ndarray] = {}
        self.arm_size: dict[int, float] = {}
        high = sheet.height
        for side in (-1, 1):
            only = sheet.arms.copy()
            middle = int(sheet.front.center)
            only[:, middle:] &= side > 0
            only[:, :middle] &= side < 0
            rows, columns = np.nonzero(only)
            first, last = sheet.armpit + 12, int(rows.max() - high * 0.13)
            ys = np.arange(first, last, 4)
            centers = np.array([columns[rows == y].mean() for y in ys]) - sheet.front.center
            slope, offset = np.polyfit(ys, centers, 1)
            along = np.array([slope, 1.0]) / math.hypot(slope, 1.0)
            across = np.array([along[1], -along[0]])
            thick = np.median([columns[rows == y].size for y in ys[:len(ys) // 2]]) * along[1] / 2
            reach = np.array([columns - sheet.front.center, rows]).T @ along
            tip = np.array([offset, 0.0])
            tip = tip + along * (reach.max() - tip @ along)
            edge = sheet.body_run(sheet.armpit + 4)[1 if side > 0 else 0]
            column = int(sheet.front.center + edge * 0.96)
            top = next(y for y in range(int(high * 0.12), high) if sheet.front.mask[y, column]
                       and sheet.front.mask[y + 12, column] and y > self.face.chin * 0.98)
            shoulder_y = top + thick * 1.2
            shoulder = np.array([offset + slope * shoulder_y, shoulder_y])
            wrist = tip - along * high * 0.108
            key = "Right" if side < 0 else "Left"
            self.joints[key + "Shoulder"], self.joints[key + "Wrist"], self.joints[key + "Tip"] = shoulder, wrist, tip
            self.joints[key + "Elbow"] = shoulder + (wrist - shoulder) * 0.5
            self.joints[key + "Along"], self.joints[key + "Across"] = along, across
            self.arm_size[side] = thick
        self.shoulder_y = float(min(self.joints["RightShoulder"][1], self.joints["LeftShoulder"][1]))
        self.hip_y = min(sheet.split - 0.02 * high, 0.54 * high)
        self.waist_y = self.hip_y - 0.09 * high
        self.knee_y = 0.725 * high
        self.shoe_y = self._find_shoe()

    def _find_shoe(self) -> float:
        """Oberkante des Schuhs: Dort tritt die Schuhspitze in der Seitenansicht über das Hosenbein hinaus."""
        high, front = self.sheet.height, self.sheet.depth_front
        shin = float(np.min(front[int(max(high * 0.78, self.sheet.split + 6)):int(high * 0.92)]))
        y = high - 4
        while y > high * 0.88 and front[y] > shin + 5:
            y -= 1
        return y

    def bones(self) -> fg.Bones:
        p, j, chin = self.point, self.joints, self.chin
        neck_y = chin + (self.shoulder_y - chin) * 0.45
        bones: fg.Bones = {
            "Hips": ("", p(0, self.hip_y, 0), p(0, self.waist_y, 0)),
            "Spine": ("Hips", p(0, self.waist_y, 0), p(0, (self.waist_y + self.shoulder_y) / 2, 0)),
            "Chest": ("Spine", p(0, (self.waist_y + self.shoulder_y) / 2, 0), p(0, neck_y, -6)),
            "Neck": ("Chest", p(0, neck_y, -6), p(0, chin - 14, -4)),
            "Head": ("Neck", p(0, chin - 14, -4), p(0, self.crown, 0))}
        for side, sign in (("Right", -1), ("Left", 1)):
            shoulder, elbow, wrist, tip = (j[side + key] for key in ("Shoulder", "Elbow", "Wrist", "Tip"))
            bones[side + "Shoulder"] = ("Chest", p(sign * 18, shoulder[1], -4), p(*shoulder, 0))
            bones[side + "UpperArm"] = (side + "Shoulder", p(*shoulder, 0), p(*elbow, 0))
            bones[side + "LowerArm"] = (side + "UpperArm", p(*elbow, 0), p(*wrist, 0))
            bones[side + "Hand"] = (side + "LowerArm", p(*wrist, 0), p(*(wrist + (tip - wrist) * 0.7), 0))
            row = int(max(self.sheet.split + 12, self.hip_y))
            hip_x = float(np.mean(self.sheet.leg_run(row, sign)))
            ankle_y = self.shoe_y - 2
            ankle_x = float(np.mean(self.sheet.leg_run(int(ankle_y) - 14, sign)))
            knee_x = hip_x + (ankle_x - hip_x) * 0.5
            depth = [float(self.sheet.depth_front[int(y)] - self.sheet.depth_back[int(y)]) / 2 for y in
                     (self.hip_y, self.knee_y, self.shoe_y - 14)]
            bones[side + "UpperLeg"] = ("Hips", p(hip_x, self.hip_y, depth[0]), p(knee_x, self.knee_y, depth[1] + 2))
            bones[side + "LowerLeg"] = (side + "UpperLeg", p(knee_x, self.knee_y, depth[1] + 2),
                                        p(ankle_x, ankle_y, depth[2]))
            bones[side + "Foot"] = (side + "LowerLeg", p(ankle_x, ankle_y, depth[2]),
                                    p(ankle_x, self.sheet.height - 10, depth[2] + 55))
        return bones

    # ------------------------------------------------------------------------------------ Netze

    def add(self, part: ms.Part, weights: Callable[[Vector], fg.Weights], smooth_angle: float = 70.0) -> None:
        self.parts.append((part, weights, smooth_angle))

    def add_grid(self, region: str, grid: np.ndarray, weights: Callable[[Vector], fg.Weights], caps: tuple[bool, bool],
                 use_side: bool = True, move: Callable[[np.ndarray], np.ndarray] | None = None, side_from: float = 0.0, inset: float = 0.97) -> None:
        """Netz (Reihen, Seiten + 1, xyz) mit gebackener Textur. move: verschiebt das Netz nach dem Backen."""
        pixels = self.sheet.bake(grid, REGIONS[region][2], REGIONS[region][3], use_side, side_from, inset)
        self._paint(region, pixels)
        if move is not None:
            grid = move(grid)
        part = ms.Part()
        rows, sides = grid.shape[0] - 1, grid.shape[1] - 1
        for i in range(rows):
            for k in range(sides):
                cells = [(i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)]
                part.face([self.point(*grid[c]) for c in cells], [self.uv(region, k_ / sides, i_ / rows) for i_, k_ in cells],
                          self.name)
        for row, wanted in ((0, caps[0]), (rows, caps[1])):
            if wanted:
                order = list(range(sides))
                if row == 0:
                    order.reverse()
                part.face([self.point(*grid[row, k]) for k in order], [self.uv(region, k / sides, row / rows) for k in order],
                          self.name)
        self.add(part, weights)

    @staticmethod
    def ring(y: float, center: float, half: float, front: float, back: float, sides: int, square: float = 2.0,
             square_back: float = 0.0) -> np.ndarray:
        angles = np.linspace(0, math.tau, sides + 1)
        c, s = np.cos(angles), np.sin(angles)
        power = np.where(s >= 0, 2.0 / square, 2.0 / (square_back or square))
        x = np.sign(c) * np.abs(c) ** power * half + center
        z = np.sign(s) * np.abs(s) ** power * np.where(s >= 0, front, back)
        return np.stack([x, np.full_like(x, y), z], axis=1)

    # ------------------------------------------------------------------------------------ Körperteile

    def build_torso(self) -> None:
        sheet = self.sheet
        neck_row = int(self.face.chin) + int(np.argmin((sheet.outline_right - sheet.outline_left)[
            int(self.face.chin) - 12:int(self.face.chin) + 20])) - 12
        if self.look.head is not None:                              # der gemalte dicke Hals fällt weg
            neck_row = int(self.face.chin + max(self.shoulder_y - self.face.chin, 20) * self.look.collar)
        end = sheet.split + 5
        ys = np.concatenate([np.linspace(neck_row, sheet.armpit, 12), np.linspace(sheet.armpit + 8, end, 18)])
        runs_ = np.array([sheet.body_run(int(y)) for y in range(end + 1)])
        left, right = smooth(runs_[:, 0], 2), smooth(runs_[:, 1], 2)
        front, back = smooth(sheet.depth_front, 3), smooth(sheet.depth_back, 3)
        # In Schulterhöhe ragt der Oberarm in der Seitenansicht nicht über den Rumpf: Tiefe höchstens wie die Brust.
        grid = []
        for y in ys:
            i = min(int(y), end)
            slope = np.clip((y - neck_row) / max(self.shoulder_y - neck_row, 1), 0, 1)
            limit = 0.42 + 0.58 * slope ** 0.7
            chest_front = max(front[sheet.armpit], front[i] if y > sheet.armpit else 0) if y < sheet.armpit else front[i]
            chest_back = back[i] if y >= sheet.armpit else min(back[i], back[sheet.armpit] * 1.25)
            deep = min(front[i], chest_front * max(limit, 0.55))
            grid.append(self.ring(y, (left[i] + right[i]) / 2, (right[i] - left[i]) / 2, max(deep, 12), max(chest_back, 14),
                                  BODY_SIDES, 2.35))
        last = grid[-1].copy()
        collar = grid[0].copy()                                     # Kragen: innen nach unten gezogen, damit er offen wirkt
        collar[:, [0, 2]] *= 0.80
        collar[:, 1] += 10
        inner = last.copy()                                         # Saum: innen etwas hochgezogen
        middle = last.mean(axis=0)
        inner[:, [0, 2]] = middle[[0, 2]] + (last[:, [0, 2]] - middle[[0, 2]]) * 0.86
        inner[:, 1] -= 10
        close = None
        if self.look.head is not None:
            def close(rows: np.ndarray) -> np.ndarray:              # Kragen und Schultern laufen zum neuen, schlankeren Hals zusammen
                rows, neck = rows.copy(), self.head.neck_half + 7.0
                for row in rows:
                    half = np.ptp(row[:, 0]) / 2
                    share = np.clip((self.shoulder_y - row[:, 1].mean()) / max(self.shoulder_y - neck_row, 1), 0, 1) ** 1.9
                    row[:, [0, 2]] *= 1 + (min(neck / half, 1) - 1) * share
                return rows
        self.torso_rows = (ys, close(np.array(grid)) if close else np.array(grid))
        self.add_grid("torso", np.array([collar] + grid + [inner]), self.torso_weights, (True, True), use_side=False, inset=0.94, move=close)

    def build_leg(self, side: int) -> None:
        sheet = self.sheet
        start, end = sheet.split - 0.05 * sheet.height, self.shoe_y + 8
        ys = np.linspace(start, end, 14)
        run = {int(y): sheet.leg_run(int(y), side) for y in ys}
        rows = []
        front, back = smooth(sheet.depth_front, 4), smooth(sheet.depth_back, 4)
        for y in ys:
            left, right = run[int(y)]
            above = y < sheet.split + 4
            i = min(int(y), int(self.shoe_y) - 3)
            half = (right - left) / 2
            tuck = 0.97 if above else 1.0
            rows.append(self.ring(y, (left + right) / 2, half * tuck, min(front[i], half * 1.7) * tuck,
                                  min(back[i], half * 1.7) * tuck, LIMB_SIDES, 2.2))
        name = "Right" if side < 0 else "Left"
        self.add_grid(f"leg{side}", np.array(rows), self.leg_weights(name), (True, True), side_from=sheet.hand_bottom + 8.0)

        ys = np.concatenate([[self.shoe_y - 8], np.linspace(self.shoe_y, sheet.height - 1.5, 9)])
        shoe = []
        center = float(np.mean(sheet.leg_run(int(sheet.height * 0.965), side)))
        for y in ys:
            i = min(int(y), sheet.height - 3)
            left, right = sheet.leg_run(max(i, int(self.shoe_y) + 3), side)
            shoe.append(self.ring(y, (left + right) / 2 * 0.5 + center * 0.5, (right - left) / 2, max(sheet.depth_front[i], 8),
                                  max(sheet.depth_back[i], 8), 18, 2.4))
        middle = np.array([center, sheet.height, 0.0])          # gemalt sind die Schuhe klobig
        self.add_grid(f"shoe{side}", np.array(shoe), self.leg_weights(name), (True, True),
                      move=lambda grid: middle + (grid - middle) * SHOE_SIZE)

    def build_arm(self, side: int) -> None:
        name = "Right" if side < 0 else "Left"
        shoulder, wrist = self.joints[name + "Shoulder"], self.joints[name + "Wrist"]
        along = self.joints[name + "Along"]
        across = self.joints[name + "Across"]
        outward = across if across[0] * side > 0 else -across
        length = float(np.linalg.norm(wrist - shoulder))
        size = self.arm_size[side]
        stations = np.concatenate([[-size * 0.96, -size * 0.82, -size * 0.55, -size * 0.2], np.linspace(size * 0.25, length + 6, 13)])
        grid = []
        for s in stations:
            middle = shoulder + along * s
            outer = self.sheet.across(middle, outward, size * 1.8)
            inner = self.sheet.across(middle, -outward, size * 1.8)
            outer = min(max(outer, size * 0.5), size * 1.35) if s > 0 else outer
            if inner > outer * 1.25 or s < size * 1.5:
                inner = outer
            if s < 0:                                           # Schulter rund abschliessen, innen im Rumpf
                round_off = math.sqrt(max(1 - (s / size) ** 2, 0.02))
                outer, inner = min(max(outer - 1, 1), size * round_off), size * round_off
            half = (outer + inner) / 2
            center = middle + outward * (outer - inner) / 2
            angles = np.linspace(0, math.tau, LIMB_SIDES + 1)
            c, sn = np.cos(angles), np.sin(angles)
            grid.append(np.stack([center[0] + across[0] * half * c, center[1] + across[1] * half * c,
                                  half * 0.98 * sn], axis=1))
        self.add_grid(f"arm{side}", np.array(grid), self.arm_weights(name), (True, True), use_side=False)
        self._build_hand(side, name, along, outward, wrist)

    def _build_hand(self, side: int, name: str, along: np.ndarray, outward: np.ndarray, wrist: np.ndarray) -> None:
        """Modellierte Hand aus player_sculpt.py, auf die Grösse der Figur gestreckt; Handfläche zum Körper, Daumen nach vorn."""
        size = self.sheet.height * 0.108
        long, wide = size / HAND_SIZE, min(size * 0.21, self.arm_size[side] * 0.80) / HAND_WIDTH

        def place(p: np.ndarray) -> np.ndarray:
            """a entlang des Arms, b nach vorn (Daumenseite), c zur Handfläche hin."""
            flat = wrist + p[..., :1] * long * along - p[..., 2:] * wide * 1.2 * outward
            return np.concatenate([flat, p[..., 1:2] * wide], axis=-1)

        if side < 0:                                          # Hautfarbe vom Handrücken im Blatt
            spot = wrist + along * size * 0.28
            x, y = np.meshgrid(np.arange(-7, 8, 2) + spot[0], np.arange(-9, 10, 2) + spot[1])
            self._measure_skin(self.sheet.front.color(x, y))
        (points, faces, tones), nails = sculpted_hand()
        part = ms.Part()
        self._skin_clay(part, place(points), faces, tones)
        for plate in nails:
            rows, columns = plate.shape[:2]
            index = np.arange(rows * columns).reshape(rows, columns)
            a, b, c, d = index[:-1, :-1].ravel(), index[:-1, 1:].ravel(), index[1:, 1:].ravel(), index[1:, :-1].ravel()
            triangles = np.concatenate([np.stack([a, b, c], axis=1), np.stack([a, c, d], axis=1)])
            flat = plate.reshape(-1, 3)
            world = np.array([tuple(self.point(*p)) for p in place(flat)])
            corners = world[triangles]
            normal = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]).sum(axis=0)
            middle = rows // 2
            bulge = world[index[middle, columns // 2]] - world[index[middle, [0, -1]]].mean(axis=0)
            if normal @ bulge < 0:                            # der Nagel wölbt sich nach aussen
                triangles = triangles[:, ::-1]
            self._skin_faces(part, place(flat), triangles, np.repeat(sculpt.NAIL[None, :] / sculpt.TONE_GAIN, len(flat), axis=0), sculpt.NAIL_UV)
        self.add(part, lambda p: {name + "Hand": 1.0})

    def _measure_skin(self, samples: np.ndarray) -> None:
        """Gemalte Hautfarbe: Mittel ohne die dunkelsten Stellen (Schatten)."""
        colors = samples.reshape(-1, 3)
        light = mt.luminance(colors)
        self.painted_skin = np.median(colors[light >= np.quantile(light, 0.25)], axis=0)

    def _skin_clay(self, part: ms.Part, points: np.ndarray, faces: np.ndarray, tones: np.ndarray) -> None:
        """Geschlossenes Teil aus player_sculpt.py; dreht die Aussenseite nach aussen (gespiegelte Körperseite)."""
        a, b, c = (np.array([tuple(self.point(*p)) for p in points])[faces[:, i]] for i in range(3))
        self._skin_faces(part, points, faces if float((a * np.cross(b, c)).sum()) > 0 else faces[:, ::-1], tones)

    def _skin_faces(self, part: ms.Part, points: np.ndarray, faces: np.ndarray, tones: np.ndarray, base: float = sculpt.SKIN_UV) -> None:
        """Haut mit Poren (player_skin.gdshader): Schatten, Rötung und helle Stellen aus den Eckenfarben."""
        for order in faces:
            corners = points[order]
            part.face([self.point(*c) for c in corners], sculpt.skin_uvs(corners, base), self.skin, [tuple(map(float, tones[i])) for i in order])

    # ------------------------------------------------------------------------------------ Zubehör

    def surface(self, y: float, angle: float, lift: float) -> np.ndarray:
        """Punkt auf dem Rumpf in Zeile y; angle: 0 = links im Bild rechts, 90° = vorn, 270° = hinten."""
        ys, grid = self.torso_rows
        ring = np.array([[np.interp(y, ys, grid[:, k, c]) for c in range(3)] for k in range(grid.shape[1])])
        turn = (angle % math.tau) / math.tau * (grid.shape[1] - 1)
        k = min(int(turn), grid.shape[1] - 2)
        point = ring[k] + (ring[k + 1] - ring[k]) * (turn - k)
        away = np.array([point[0] - ring[:, 0].mean(), 0.0, point[2]])
        return point + away / max(np.linalg.norm(away), 1e-6) * lift

    def loft(self, part: ms.Part, rings: list[np.ndarray], color: ms.Color = ms.WHITE, caps: tuple[bool, bool] = (True, True)) -> None:
        """Freies Netz aus Ringen (von oben nach unten) in einer Farbe."""
        sides = len(rings[0]) - 1
        uv = self.uv("white", 0.5, 0.5)
        for i in range(len(rings) - 1):
            for k in range(sides):
                cells = [(i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)]
                part.face([self.point(*rings[r][c]) for r, c in cells], [uv] * 4, self.name, color)
        for row, wanted in ((0, caps[0]), (len(rings) - 1, caps[1])):
            if wanted:
                order = list(range(sides))
                if row == 0:
                    order.reverse()
                part.face([self.point(*rings[row][k]) for k in order], [uv] * sides, self.name, color)

    def tube(self, part: ms.Part, path: list, radii: list[float], color: ms.Color, sides: int = 8) -> None:
        first = len(part.uvs)
        ms.tube(part, [self.point(*p) for p in path], [r * self.scale for r in radii], sides, self.name,
                colors=[color] * len(path), caps=(self.name, self.name))
        part.uvs[first:] = [self.uv("white", 0.5, 0.5)] * (len(part.uvs) - first)

    # ------------------------------------------------------------------------------------ Gewichte

    def pixel_y(self, point: Vector) -> float:
        return self.sheet.height - point.z / self.scale

    def head_weights(self, point: Vector) -> fg.Weights:
        chin = self.chin
        return fg.chain_weights(-self.pixel_y(point), ["Chest", "Neck", "Head"], [-(chin + 22), -(chin - 8)], 9)

    def torso_weights(self, point: Vector) -> fg.Weights:
        y = self.pixel_y(point)
        weights = fg.chain_weights(-y, ["Hips", "Spine", "Chest"],
                                   [-self.waist_y, -(self.waist_y + self.shoulder_y) / 2], 0.03 * self.sheet.height)
        hang = 0.72 * fg.blend(y, self.hip_y, max(self.sheet.split, self.hip_y + 1)) \
            if self.sheet.split > self.hip_y + 0.05 * self.sheet.height else 0.0
        if hang > 0:                                            # Rock und Schürze schwingen mit den Beinen
            left = fg.blend(-point.x / self.scale, -40, 40)
            weights = {bone: value * (1 - hang) for bone, value in weights.items()}
            weights["LeftUpperLeg"], weights["RightUpperLeg"] = hang * left, hang * (1 - left)
        return weights

    def leg_weights(self, side: str) -> Callable[[Vector], fg.Weights]:
        names = ["Hips", side + "UpperLeg", side + "LowerLeg", side + "Foot"]
        borders = [self.hip_y + 4, self.knee_y, self.shoe_y - 2]
        return lambda point: fg.chain_weights(self.pixel_y(point), names, borders, 18)

    def arm_weights(self, side: str) -> Callable[[Vector], fg.Weights]:
        shoulder = self.point(*self.joints[side + "Shoulder"], 0)
        wrist = self.point(*self.joints[side + "Wrist"], 0)
        axis = (wrist - shoulder).normalized()
        long = (wrist - shoulder).length
        names = ["Chest", side + "UpperArm", side + "LowerArm", side + "Hand"]
        return lambda point: fg.chain_weights((point - shoulder).dot(axis), names, [-0.02, long * 0.5, long + 0.02], 0.03)

    # ------------------------------------------------------------------------------------ Zusammenbau

    def _natural_skin(self, wanted: tuple[float, float, float]) -> None:
        """Gemalte Haut an Armen, Hals und Beinen bekommt den Hautton von Kopf und Händen; Licht und Schatten bleiben."""
        painted = self.painted_skin
        places = [("arm-1", 0.35, 1.0), ("arm1", 0.35, 1.0), ("torso", 0.0, 0.25)]                    # Feld, von, bis (Anteil der Höhe)
        if self.look.bare_legs:
            places += [("leg-1", 0.0, 1.0), ("leg1", 0.0, 1.0)]
        for region, first, last in places:
            x, y, width, height = REGIONS[region]
            area = self.texture[y + int(height * first):y + int(height * last), x:x + width]
            light = np.maximum(area.max(axis=2, keepdims=True), 0.02)
            distance = np.abs(area / light - painted / painted.max()).max(axis=2, keepdims=True)
            share = np.clip((0.15 - distance) / 0.05, 0, 1) * np.clip((light / painted.max() - 0.42) / 0.15, 0, 1)
            new = np.array(wanted) * np.clip(light / painted.max(), 0.72, 1.08)
            area[:] = area * (1 - share) + new * share

    def build(self) -> bpy.types.Object:
        self.build_torso()
        import person_head
        person_head.build(self, self.look.head)
        for side in (-1, 1):
            self.build_leg(side)
            self.build_arm(side)
        if self.look.extras is not None:
            for part, weights in self.look.extras(self):
                self.add(part, weights, 50.0)
        rig = fg.make_rig(self.bones())
        objects = []
        for index, (part, weights, angle) in enumerate(self.parts):
            obj = part.build(f"Part{index}", angle)
            fg.bind(obj, rig, weights)
            objects.append(obj)
        fg.join("Body", objects)
        self._natural_skin(self.look.head.skin)
        x, y, width, height = REGIONS["white"]
        self.texture[y:y + height, x:x + width] = 1.0
        mt.save(self.name, self.texture)
        material = mx.REPO_ROOT / "assets" / "materials" / "models" / f"{self.name}.tres"
        material.write_text(MATERIAL_FILE.format(name=self.name), encoding="utf-8", newline="\n")
        slope = self.joints["LeftAlong"]
        arm_angle = math.degrees(math.atan2(abs(slope[0]), slope[1]))
        moves.add_all(rig, moves.hanging_arms(arm_angle, self.look.elder), self.look.elder)
        return rig


def make(name: str, look: Look) -> None:
    mx.new_scene()
    Person(name, look).build()
    mx.export_model(name, "characters")
