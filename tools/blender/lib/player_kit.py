# Baukasten der Spielfigur (läuft IN Blender): Körper, Skelett und Hilfen für Kleider (player_clothes.py) und
# Haare (player_hair.py). Zusammengebaut wird alles in tools/blender/characters/make_player.py.
#
# Alle Teile sitzen auf demselben Körper (Blatt char_base_teen_a) und demselben Skelett. Jedes Teil ist ein eigenes
# Netz; das Spiel zeigt nur die gewählten (scripts/player/look/figure_look.gd). Formen («Blend Shapes») in den Netzen:
#   sturdy     kräftige Statur wie auf dem Blatt char_base_teen_b
#   under_hat  Haare liegen flach an, damit sie nicht durch den Hut stechen
#   in_boots   Hosenbeine verschwinden in den Gummistiefeln
#
# Masse in Bildpixeln wie in person.py: x zur Seite, y nach unten, z nach vorn. Eine Zone sagt, welche Knochen einen
# Punkt bewegen und wohin er bei kräftiger Statur rückt.

import json
import math
from collections.abc import Callable
from dataclasses import dataclass

import bpy
import figure as fg
import model_export as mx
import model_shapes as ms
import numpy as np
import player_shape as ps
from mathutils import Vector
from mathutils.kdtree import KDTree
from person import Face, Look, Person

SKIN, HAIR, CLOTHES = "player_skin", "player_hair", "player_clothes"
CELLS: dict[str, dict] = json.loads((mx.REPO_ROOT / "tools/blender/characters/player_cells.json").read_text(encoding="utf-8"))
ATLAS: float = 2048.0
FLAT_SKIN = (0.9985, 0.5)                        # Stelle in player_faces.png mit reiner Hautfarbe
WHITE_CELL = (16 / ATLAS, 1 - 16 / ATLAS)        # weisses Feld in player_clothes.png
WRIST_FREE: float = 0.95                         # lange Ärmel enden kurz vor dem Handgelenk

Shift = Callable[[np.ndarray], np.ndarray]


@dataclass
class Zone:
    weights: Callable[[Vector], fg.Weights]
    shift: Shift


class Piece:
    """Ein Netz der Figur. Flächen kommen über grid() oder part.face() dazu und gehören zur aktuellen Zone."""

    def __init__(self, kit: "PlayerKit", name: str, material: str, smooth_angle: float = 70.0) -> None:
        self.kit, self.name, self.material, self.smooth_angle = kit, name, material, smooth_angle
        self.part = ms.Part()
        self.zones: list[tuple[int, Zone]] = []

    def zone(self, zone: Zone) -> "Piece":
        self.zones.append((len(self.part.points), zone))
        return self

    def grid(self, points: np.ndarray, uvs: np.ndarray, color: ms.Color | np.ndarray = ms.WHITE,
             caps: tuple[bool, bool] = (False, False), flip: bool = False) -> None:
        """Netz aus Reihen × Spalten (Pixel) mit UV je Ecke; color: eine Farbe oder je Ecke eine Helligkeit."""
        rows, columns = points.shape[0] - 1, points.shape[1] - 1

        def tint(i: int, k: int) -> ms.Color:
            if isinstance(color, np.ndarray):
                return tuple(np.broadcast_to(color[i, k], 3))
            return color

        def add(cells: list[tuple[int, int]]) -> None:
            if flip:
                cells = cells[::-1]
            self.part.face([self.kit.point(*points[c]) for c in cells], [tuple(uvs[c]) for c in cells], self.material,
                           [tint(*c) for c in cells])

        for i in range(rows):
            for k in range(columns):
                add([(i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)])
        if caps[0]:
            add([(0, k) for k in reversed(range(columns))])
        if caps[1]:
            add([(rows, k) for k in range(columns)])

    def absorb(self, part: ms.Part) -> None:
        """Übernimmt ein fertiges Teil aus person.py oder person_gear.py."""
        for face, material in zip(part.faces, part.face_materials):
            self.part.face([part.points[i] for i in face], [part.uvs[i] for i in face], self.material,
                           [part.colors[i] for i in face])

    def build(self, rig: bpy.types.Object, shapes: dict[str, Shift] | None = None) -> bpy.types.Object:
        obj = self.part.build(self.name, self.smooth_angle)
        tree = KDTree(len(self.part.points))
        for index, point in enumerate(self.part.points):
            tree.insert(point, index)
        tree.balance()
        starts = [start for start, _ in self.zones]

        def zone_at(point: Vector) -> Zone:
            index = tree.find(point)[1]
            return self.zones[int(np.searchsorted(starts, index, side="right")) - 1][1]

        found = [zone_at(vertex.co) for vertex in obj.data.vertices]
        numbers = {tuple(vertex.co): i for i, vertex in enumerate(obj.data.vertices)}
        fg.bind(obj, rig, lambda point: found[numbers[tuple(point)]].weights(point))
        pixels = [self.kit.pixel(vertex.co) for vertex in obj.data.vertices]
        moved = {"sturdy": [zone.shift(p) for zone, p in zip(found, pixels)]}
        for name, shift in (shapes or {}).items():
            moved[name] = [shift(p) for p in pixels]
        obj.shape_key_add(name="Basis", from_mix=False)
        for name, targets in moved.items():
            if max(float(np.abs(a - b).max()) for a, b in zip(targets, pixels)) < 0.05:
                continue
            key = obj.shape_key_add(name=name, from_mix=False)
            for index, target in enumerate(targets):
                key.data[index].co = self.kit.point(*target)
            key.value = 0.0
        return obj


class PlayerKit(Person):
    """Körper und Skelett der Spielfigur samt Massen für alles, was sie trägt."""

    def __init__(self) -> None:
        super().__init__("player", Look("char_base_teen_a_concept", 1.70, Face(ps.CHIN_Y, 42, (71, 104), -7, 11, 14)))
        self.piece: Piece | None = None
        self.extra_lift: float = 0.0
        self.build_torso()                       # misst torso_rows; add_grid unten baut dabei kein Netz
        self.torso_ys, self.torso_grid = self.torso_rows
        self.length = {side: float(np.linalg.norm(self.joints[n + "Wrist"] - self.joints[n + "Shoulder"]))
                       for side, n in ((-1, "Right"), (1, "Left"))}

    # ------------------------------------------------------------------ an person.py angepasste Stellen

    def add_grid(self, *args, **options) -> None:
        pass

    def add(self, part: ms.Part, weights: Callable, smooth_angle: float = 70.0) -> None:
        self.piece.absorb(part)

    def uv(self, region: str, u: float, v: float) -> tuple[float, float]:
        return FLAT_SKIN if region == "skin" else WHITE_CELL

    def surface(self, y: float, angle: float, lift: float) -> np.ndarray:
        return super().surface(y, angle, lift + self.extra_lift)

    def pixel(self, point: Vector) -> np.ndarray:
        return np.array([-point.x / self.scale, self.sheet.height - point.z / self.scale, point.y / self.scale])

    # ------------------------------------------------------------------ Zonen

    def head_zone(self) -> Zone:
        return Zone(lambda p: {"Head": 1.0}, lambda p: p)

    def torso_zone(self, weights: Callable | None = None) -> Zone:
        def shift(p: np.ndarray) -> np.ndarray:
            grow = fg.blend(p[1], 148, 205)
            return p * np.array([1 + 0.16 * grow, 1.0, 1 + 0.14 * grow])
        return Zone(weights or self.torso_weights, shift)

    def arm_zone(self, side: int, thick: float = 1.18, weights: Callable | None = None) -> Zone:
        name = "Right" if side < 0 else "Left"
        start, along = self.joints[name + "Shoulder"], self.joints[name + "Along"]

        def shift(p: np.ndarray) -> np.ndarray:
            flat = p[:2] - start
            on_axis = start + along * (flat @ along)
            wide = on_axis + (p[:2] - on_axis) * thick + np.array([side * 9.0, 0])
            return np.array([wide[0], wide[1], p[2] * thick])
        return Zone(weights or self.arm_weights(name), shift)

    def hand_zone(self, side: int) -> Zone:
        name = "Right" if side < 0 else "Left"
        return self.arm_zone(side, 1.06, lambda p: {name + "Hand": 1.0})

    def leg_zone(self, side: int, thick: float = 1.22) -> Zone:
        def shift(p: np.ndarray) -> np.ndarray:
            x, z = side * self.leg_center(p[1]), self.leg_depth(p[1])
            return np.array([x * 1.07 + (p[0] - x) * thick, p[1], z + (p[2] - z) * (1 + (thick - 1) * 0.9)])
        return Zone(self.leg_weights("Right" if side < 0 else "Left"), shift)

    # ------------------------------------------------------------------ Masse von Rumpf, Armen und Beinen

    def torso(self, y: float, ease: float = 0.0) -> np.ndarray:
        """Ring um den Rumpf in Zeile y (29 Ecken, 0 = rechts im Bild, 7 = vorn), «ease» Pixel Luft."""
        grid = self.torso_grid
        ring = np.array([[np.interp(y, self.torso_ys, grid[:, k, c]) for c in range(3)] for k in range(grid.shape[1])])
        ring[:, 1] = y
        away = ring * np.array([1.0, 0.0, 1.0])
        return ring + away / np.maximum(np.linalg.norm(away, axis=1, keepdims=True), 1e-6) * ease

    def arm_ring(self, side: int, s: float, radius: float, sides: int = 14, flat: float = 1.0) -> np.ndarray:
        """Ring um den Arm. s: 0 = Schulter, 1 = Handgelenk. Ecke 0 zeigt im Bild nach rechts, ein Viertel weiter vorn."""
        name = "Right" if side < 0 else "Left"
        middle = self.joints[name + "Shoulder"] + self.joints[name + "Along"] * s * self.length[side]
        across = self.joints[name + "Across"]
        angles = np.linspace(0, math.tau, sides + 1)
        return np.stack([middle[0] + across[0] * radius * np.cos(angles), middle[1] + across[1] * radius * np.cos(angles),
                         radius * flat * np.sin(angles)], axis=1)

    @staticmethod
    def arm_radius(s: float) -> float:
        return float(np.interp(s, [0, 0.25, 0.5, 0.75, 1.0], [16.5, 15.0, 13.0, 12.2, 9.2]))

    @staticmethod
    def leg_center(y: float) -> float:
        return float(np.interp(y, [440, 479, 566, 600, 640, 700, 765, 820], [42, 43, 49, 53, 58, 62, 64, 73]))

    @staticmethod
    def leg_depth(y: float) -> float:
        """Mitte des Beins in der Tiefe (die Waden liegen hinter der Körperachse)."""
        return float(np.interp(y, [470, 560, 600, 660, 720, 760, 800], [0, -6, -10, -19, -21, -19, -16]))

    def leg_ring(self, side: int, y: float, half: float, deep: float, sides: int = 16, square: float = 2.15) -> np.ndarray:
        z = self.leg_depth(y)
        return self.ring(y, side * self.leg_center(y), half, deep + z, deep - z, sides, square)

    # ------------------------------------------------------------------ Körper

    def build_head_piece(self) -> Piece:
        piece = Piece(self, "Body_Head", SKIN).zone(self.head_zone())
        sides = 36
        t = np.linspace(0, 1, sides + 1)
        angles = ps.face_angle(t)
        ys = np.concatenate([[12.2, 14, 18], np.linspace(24, 71, 7), np.linspace(75, 135.5, 23)])
        points, uvs = [], []
        for y in ys:
            half, front, back = ps.head_size(y)
            c, s = np.sin(angles), np.cos(angles)            # Winkel 0 = vorn
            x = np.sign(c) * np.abs(c) ** (2 / 2.1) * half
            z = np.sign(s) * np.abs(s) ** (2 / 2.1) * np.where(s > 0, front, back)
            ahead = np.clip(s, 0, 1)
            up = np.interp(y, [74, 86, 97, 101, 104], [0.0, 3.5, 8.5, 5.5, 0.0])
            wide = np.interp(y, [74, 90, 97, 104], [4.0, 5.0, 7.5, 7.0])
            z = z + up * np.exp(-(np.abs(x) / wide) ** 2.2) * ahead
            z = z + 1.6 * math.exp(-((y - ps.MOUTH_Y) / 4.0) ** 2) * np.exp(-(x / 12) ** 2) * ahead
            z = z - 2.2 * math.exp(-((y - ps.EYE_Y) / 7.0) ** 2) * np.exp(-((np.abs(x) - ps.EYE_X * 0.8) / 9) ** 2) * ahead
            points.append(np.stack([x, np.full_like(x, y), z], axis=1))
            v = (y - ps.FACE_TOP) / (ps.CHIN_Y - ps.FACE_TOP)
            uvs.append(np.stack([(3 + t * (ps.FACE_CELL[0] - 6)) / ps.FACE_ATLAS[0],
                                 np.full_like(t, 1 - np.clip(v, 0.006, 0.994) * ps.FACE_CELL[1] / ps.FACE_ATLAS[1])], axis=1))
        piece.grid(np.array(points), np.array(uvs), caps=(True, True), flip=True)
        self._add_ears(piece)
        self._add_neck(piece)
        return piece

    def _add_ears(self, piece: Piece) -> None:
        face = self.face
        top, bottom = face.ear
        middle, tall, count = (top + bottom) / 2, (bottom - top) / 2, 14
        for side in (-1, 1):
            root = side * 39.0
            rings = []
            for out, size, depth in ((-4, 0.80, 5), (6, 0.98, 1), (11, 1.0, 0), (11.5, 0.86, 0), (6, 0.62, 1), (4, 0.2, 2)):
                ring = []
                for k in range(count + 1):
                    a = k / count * math.tau
                    egg = 1.0 - 0.18 * max(-math.sin(a), 0)           # unten schmaler (Ohrläppchen)
                    ring.append((root + side * (out - 3.0 * math.cos(a)), middle - math.sin(a) * tall * size,
                                 face.ear_depth + depth + math.cos(a) * face.ear_long * 0.82 * size * egg))
                rings.append(ring)
            shade = np.repeat(np.array([1, 1, 1, 0.92, 0.70, 0.62])[:, None], count + 1, axis=1)[..., None]
            piece.grid(np.array(rings), np.full((6, count + 1, 2), FLAT_SKIN), shade, caps=(False, True), flip=side < 0)

    def _add_neck(self, piece: Piece) -> None:
        piece.zone(Zone(self.head_weights, self.torso_zone().shift))
        rows, shades = [], []
        for y, half, front, back in ((108, 20, 17, 23), (122, 20.5, 17, 24), (138, 21.5, 16, 25), (148, 23, 13, 25), (156, 25, 10, 25),
                                     (170, 27, 8, 25)):
            rows.append(self.ring(y, 0, half, front, back, 20))
            shades.append(0.80 if y < 130 else 0.93 if y < 145 else 1.0)
        shade = np.repeat(np.array(shades)[:, None], 21, axis=1)[..., None]
        piece.grid(np.array(rows), np.full((len(rows), 21, 2), FLAT_SKIN), shade)

    def build_limb_pieces(self) -> list[Piece]:
        arms, hands = Piece(self, "Body_Arms", SKIN), Piece(self, "Body_Hands", SKIN)
        legs, feet = Piece(self, "Body_Legs", SKIN), Piece(self, "Body_Feet", SKIN)
        self.name = SKIN
        for side in (-1, 1):
            name = "Right" if side < 0 else "Left"
            stations = np.linspace(0.12, 1.03, 14)
            rings = np.array([self.arm_ring(side, s, self.arm_radius(s)) for s in stations])
            arms.zone(self.arm_zone(side)).grid(rings, np.full((14, 15, 2), FLAT_SKIN), caps=(True, True))
            stub = np.array([self.arm_ring(side, s, self.arm_radius(s) - 0.4) for s in (0.84, 0.92, 1.03)])
            hands.zone(self.arm_zone(side)).grid(stub, np.full((3, 15, 2), FLAT_SKIN))   # Handgelenk unter dem Ärmel
            hands.zone(self.hand_zone(side))
            self.piece = hands
            along, across = self.joints[name + "Along"], self.joints[name + "Across"]
            self.arm_size[side] = 22.0
            self._build_hand(side, name, along, across if across[0] * side > 0 else -across, self.joints[name + "Wrist"])
            ys = [520, 545, 570, 588, 604, 622, 640, 660, 682, 705, 730, 752, 772, 790]
            half = np.interp(ys, [520, 566, 600, 640, 680, 720, 750, 775, 790], [35, 29, 23.5, 25.5, 22, 17.5, 16, 17, 18])
            deep = np.interp(ys, [520, 566, 600, 640, 680, 720, 750, 775, 790], [40, 34, 27, 28, 24, 20, 19, 20, 22])
            rings = np.array([self.leg_ring(side, y, h, d) for y, h, d in zip(ys, half, deep)])
            legs.zone(self.leg_zone(side)).grid(rings, np.full((len(ys), 17, 2), FLAT_SKIN), caps=(True, True))
            feet.zone(self.leg_zone(side, 1.05)).grid(self.foot_rings(side), np.full((9, 19, 2), FLAT_SKIN), caps=(True, True))
        return [arms, hands, legs, feet]

    def foot_rings(self, side: int) -> np.ndarray:
        """Nackter Fuss (für Sandalen): Reihen (y, hinten, vorn, halbe Breite)."""
        rows = [(768, -40, 0, 17), (780, -44, 6, 18.5), (790, -47, 18, 20), (799, -49, 36, 22), (806, -50, 52, 24),
                (812, -50, 64, 25.5), (817, -49, 70, 26), (821, -48, 71, 25.5), (824, -46, 68, 23)]
        return np.array([self.sole_ring(side, y, a, b, half) for y, a, b, half in rows])

    def sole_ring(self, side: int, y: float, back: float, front: float, half: float, sides: int = 18) -> np.ndarray:
        """Waagrechter Schnitt durch Fuss oder Schuh: vorn und an der Ferse schmaler."""
        middle, deep = (back + front) / 2, (front - back) / 2
        ring = self.ring(y, 0, half, deep, deep, sides, 2.5)
        reach = np.clip((ring[:, 2] + middle - 22) / 60, 0, 1)
        heel = np.clip((-ring[:, 2] - middle - 25) / 34, 0, 1)
        ring[:, 0] *= 1 - 0.28 * reach ** 2 - 0.18 * heel ** 2
        ring[:, 0] += side * (np.interp(y, [760, 831], [65, 71]) + 5 * np.clip((ring[:, 2] + middle) / 80, 0, 1))
        ring[:, 2] += middle
        return ring


def cell(name: str, view: str, x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """UV-Koordinaten einer Stelle in einer Ansicht eines Kleidungsstücks (x und y als Anteil 0–1)."""
    left, top, wide, high = CELLS[name][view]["cell"]
    x, y = np.broadcast_arrays(np.clip(x, 0.004, 0.996), np.clip(y, 0.004, 0.996))
    return np.stack([(left + x * wide) / ATLAS, 1 - (top + y * high) / ATLAS], axis=-1)
