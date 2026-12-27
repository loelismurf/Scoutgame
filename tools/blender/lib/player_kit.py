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
import player_sculpt as sculpt
import player_shape as ps
from mathutils import Vector
from mathutils.kdtree import KDTree
from person import Face, Look, Person

SKIN, HAIR, CLOTHES = "player_skin", "player_hair", "player_clothes"
TRIM, EMBLEM = "player_uniform_trim", "player_uniform_emblem"      # Farbe und Bild setzt das Spiel je Stufe
CELLS: dict[str, dict] = json.loads((mx.REPO_ROOT / "tools/blender/characters/player_cells.json").read_text(encoding="utf-8"))
ATLAS: tuple[int, int] = ps.CLOTHES_ATLAS
FLAT_SKIN = (0.9985, 0.5)                        # Stelle in player_faces.png mit reiner Hautfarbe
WHITE_CELL = (16 / ATLAS[0], 1 - 16 / ATLAS[1])        # weisses Feld in player_clothes.png
HEAD_SIDES: int = 96                             # Ecken rund um den Kopf, vorn dichter (player_shape.face_angle)
EAR_TRIANGLES, HAND_TRIANGLES, FOOT_TRIANGLES = 1600, 3600, 2200      # je Seite
WRIST_FREE: float = 0.95                         # lange Ärmel enden kurz vor dem Handgelenk

Shift = Callable[[np.ndarray], np.ndarray]


def denser(values: np.ndarray, axis: int, closed: bool = False) -> np.ndarray:
    """Fügt zwischen zwei Reihen (axis 0) oder Spalten (axis 1) eine weitere ein, auf einer weichen Kurve durch die Nachbarn."""
    v = np.moveaxis(np.asarray(values, dtype=float), axis, 0)
    before = np.concatenate([v[-2:-1] if closed else 2 * v[:1] - v[1:2], v[:-2]])
    after = np.concatenate([v[2:], v[1:2] if closed else 2 * v[-1:] - v[-2:-1]])
    bow = (v[:-1] + v[1:] - before - after) / 16
    limit = np.abs(v[1:] - v[:-1]).max(axis=-1, keepdims=True) * 0.12        # an Kanten nicht überschiessen
    result = np.zeros((len(v) * 2 - 1, *v.shape[1:]))
    result[::2], result[1::2] = v, (v[:-1] + v[1:]) / 2 + np.clip(bow, -limit, limit)
    return np.moveaxis(result, 0, axis)


@dataclass
class Zone:
    weights: Callable[[Vector], fg.Weights]
    shift: Shift
    fit: Shift | None = None             # rückt fertige Punkte an ihren Platz (Kopf: ps.head_fit)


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

    def skin(self, points: np.ndarray, tones: np.ndarray, base: float = sculpt.SKIN_UV, flip: bool = False) -> None:
        """Netz aus Reihen × Spalten mit Hautporen; tones: Farbe je Ecke (sculpt.tinted)."""
        for i in range(points.shape[0] - 1):
            for k in range(points.shape[1] - 1):
                cells = [(i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)]
                if flip:
                    cells.reverse()
                corners = np.array([points[c] for c in cells])
                self.part.face([self.kit.point(*c) for c in corners], sculpt.skin_uvs(corners, base), self.material,
                               [tuple(tones[c]) for c in cells])

    def clay(self, points: np.ndarray, faces: np.ndarray, tones: np.ndarray) -> None:
        """Fertig modelliertes, geschlossenes Teil aus player_sculpt.py; points schon in Bildpixeln."""
        a, b, c = (np.array([tuple(self.kit.point(*p)) for p in points])[faces[:, i]] for i in range(3))
        if float((a * np.cross(b, c)).sum()) < 0:            # Aussenseite nach aussen drehen (gespiegelte Seite)
            faces = faces[:, ::-1]
        for order in faces:
            corners = points[order]
            self.part.face([self.kit.point(*c) for c in corners], sculpt.skin_uvs(corners), self.material, [tuple(tones[i]) for i in order])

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
        if any(zone.fit is not None for _, zone in self.zones):
            def fitted(points: list) -> list:
                return [zone.fit(p) if zone.fit is not None else p for zone, p in zip(found, points)]
            pixels, moved = fitted(pixels), {name: fitted(points) for name, points in moved.items()}
            for vertex, p in zip(obj.data.vertices, pixels):
                vertex.co = self.kit.point(*p)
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
        super().__init__("player", Look("char_base_teen_a_concept", 1.70, Face(ps.CHIN_Y)))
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
        return Zone(lambda p: {"Head": 1.0}, lambda p: p, ps.head_fit)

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
        return self.ring(y, side * self.leg_center(y), half, deep, deep, sides, square) + (0, 0, z)

    # ------------------------------------------------------------------ Körper

    def build_head_piece(self) -> Piece:
        piece = Piece(self, "Body_Head", SKIN).zone(self.head_zone())
        ys = np.concatenate([[12.2, 13, 15, 18], np.linspace(23, 61, 9), np.linspace(64, 72, 6), np.linspace(73, 124, 56), np.linspace(126, 135.5, 8)])
        piece.grid(*head_skin(ys, HEAD_SIDES), caps=(True, True), flip=True)
        self._add_ears(piece)
        self._add_neck(piece)
        return piece

    def _add_ears(self, piece: Piece) -> None:
        points, faces, tones = sculpt.ear(EAR_TRIANGLES)
        for side in (-1, 1):
            piece.clay(ear_on_head(points, side), faces, tones)

    def _add_neck(self, piece: Piece) -> None:
        piece.zone(Zone(self.head_weights, self.torso_zone().shift))
        piece.skin(*neck_skin(np.linspace(106, 172, 20), 48))

    def build_limb_pieces(self) -> list[Piece]:
        arms, hands = Piece(self, "Body_Arms", SKIN), Piece(self, "Body_Hands", SKIN)
        legs, feet = Piece(self, "Body_Legs", SKIN), Piece(self, "Body_Feet", SKIN)
        hand = sculpt.Hand(self.sheet.height * 0.108, 17.6)
        hand_mesh, foot_mesh = hand.build(HAND_TRIANGLES), sculpt.foot(FOOT_TRIANGLES)
        for side in (-1, 1):
            stations = np.concatenate([np.linspace(0.12, 0.42, 9), np.linspace(0.45, 0.56, 7), np.linspace(0.60, 1.03, 12)])
            arms.zone(self.arm_zone(side)).skin(*self._arm_skin(side, stations, 0.0))
            hands.zone(self.arm_zone(side)).skin(*self._arm_skin(side, np.linspace(0.84, 1.02, 6), 0.4))    # Handgelenk unter dem Ärmel
            hands.zone(self.hand_zone(side))
            self._add_hand(hands, side, hand, hand_mesh)
            angles = np.linspace(0, math.tau, 29)
            rows, tones = [], []
            for y in np.concatenate([np.linspace(520, 575, 6), np.linspace(582, 634, 11), np.linspace(644, 755, 11), np.linspace(760, 772, 3)]):
                half = np.interp(y, [520, 566, 600, 640, 680, 720, 750, 760, 772], [35, 29, 23.5, 25.0, 22, 17.5, 15.6, 14.7, 8.0])
                deep = np.interp(y, [520, 566, 600, 640, 680, 720, 750, 760, 772], [40, 34, 27, 27, 23.5, 20, 17.0, 15.2, 8.0])
                size, red = sculpt.leg_muscles(y, angles, side)
                ring = self.leg_ring(side, y, half, deep, 28)
                middle = np.array([side * self.leg_center(y), y, self.leg_depth(y)])
                rows.append(middle + (ring - middle) * size[:, None])
                tones.append(sculpt.tinted(np.ones(29), (red, sculpt.RED)))
            legs.zone(self.leg_zone(side)).skin(np.array(rows), np.array(tones))
            self._add_foot(feet.zone(self.leg_zone(side, 1.05)), side, foot_mesh)
        return [arms, hands, legs, feet]

    def _arm_skin(self, side: int, stations: np.ndarray, thinner: float) -> tuple[np.ndarray, np.ndarray]:
        name = "Right" if side < 0 else "Left"
        angles = np.linspace(0, math.tau, 25)
        rows, tones = [], []
        for s in stations:
            size, red = sculpt.arm_muscles(s, angles, side)
            middle = self.joints[name + "Shoulder"] + self.joints[name + "Along"] * s * self.length[side]
            middle = np.array([middle[0], middle[1], 0.0])
            ring = self.arm_ring(side, s, self.arm_radius(s) - thinner, 24)
            rows.append(middle + (ring - middle) * size[:, None])
            tones.append(sculpt.tinted(np.ones(25), (red, sculpt.RED)))
        return np.array(rows), np.array(tones)

    def _add_hand(self, piece: Piece, side: int, hand: "sculpt.Hand", mesh: tuple) -> None:
        name = "Right" if side < 0 else "Left"
        along, across = self.joints[name + "Along"], self.joints[name + "Across"]
        outward, wrist = (across if across[0] * side > 0 else -across), self.joints[name + "Wrist"]

        def place(p: np.ndarray) -> np.ndarray:
            """a entlang des Arms, b nach vorn (Daumenseite), c zur Handfläche hin."""
            flat = wrist + p[..., :1] * along - p[..., 2:] * outward
            return np.concatenate([flat, p[..., 1:2]], axis=-1)

        points, faces, tones = mesh
        turned = float(np.linalg.det(np.array([place(axis) - place(np.zeros(3)) for axis in np.eye(3)]))) < 0
        piece.clay(place(points), faces, tones)
        for plate in hand.nails():
            self._add_nail(piece, place(plate), not turned)

    def _add_nail(self, piece: Piece, plate: np.ndarray, flip: bool) -> None:
        t, u = np.meshgrid(np.linspace(0, 1, plate.shape[0]), np.linspace(-1, 1, plate.shape[1]), indexing="ij")
        moon = np.clip((0.30 - t - 0.16 * u * u) / 0.08, 0, 1)[..., None]
        edge = np.clip((t - 0.88 + 0.05 * u * u) / 0.05, 0, 1)[..., None]
        tone = sculpt.NAIL + (sculpt.LUNULA - sculpt.NAIL) * np.maximum(moon * 0.8, edge)
        tone = tone * np.where((t == 0) | (np.abs(u) == 1), 0.78, 1.0)[..., None]
        piece.skin(plate, np.clip(tone / sculpt.TONE_GAIN, 0, 1), sculpt.NAIL_UV, flip)

    def _add_foot(self, piece: Piece, side: int, mesh: tuple) -> None:
        def place(p: np.ndarray) -> np.ndarray:
            x = side * (p[..., 0] + np.interp(p[..., 1], [760, 831], [65, 71]) + 5 * np.clip(p[..., 2] / 80, 0, 1))
            return np.stack([x, p[..., 1], p[..., 2]], axis=-1)
        points, faces, tones = mesh
        piece.clay(place(points), faces, tones)
        for plate in sculpt.toe_nails():
            self._add_nail(piece, place(plate), side > 0)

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


def head_skin(ys: np.ndarray, sides: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Kopf mit Gesicht als Reihen ys × Ecken: Punkte, Texturkoordinaten im ersten Gesicht und Schatten."""
    t = np.linspace(0, 1, sides + 1)
    angles = ps.face_angle(t)
    points, uvs, shades = [], [], []
    for y in ys:
        half, front, back = ps.head_size(y)
        c, s = np.sin(angles), np.cos(angles)                # Winkel 0 = vorn
        x = np.sign(c) * np.abs(c) ** (2 / 2.1) * half
        z = np.sign(s) * np.abs(s) ** (2 / 2.1) * np.where(s > 0, front, back)
        z = z + sculpt.face_relief(x, y) * np.clip(s * 1.6, 0, 1)
        shades.append(np.where(s > 0, sculpt.face_shade(x, y), 1.0))
        points.append(np.stack([x, np.full_like(x, y), z], axis=1))
        v = (y - ps.FACE_TOP) / (ps.CHIN_Y - ps.FACE_TOP)
        uvs.append(np.stack([(3 + t * (ps.FACE_CELL[0] - 6)) / ps.FACE_ATLAS[0],
                             np.full_like(t, 1 - np.clip(v, 0.006, 0.994) * ps.FACE_CELL[1] / ps.FACE_ATLAS[1])], axis=1))
    return np.array(points), np.array(uvs), np.array(shades)[..., None]


def ear_on_head(points: np.ndarray, side: int) -> np.ndarray:
    """Setzt die Ohrmuschel aus sculpt.ear an den Kopf."""
    lean = math.radians(21)                                  # hinten steht die Muschel vom Kopf ab
    u, v, w = points.T
    out = 40.2 + u * math.sin(lean) + w * math.cos(lean) - np.clip(v - 4, 0, 20) * 0.20
    depth = 1.0 - u * math.cos(lean) + w * math.sin(lean) - v * 0.10
    return np.stack([side * out, 86.0 + v * 0.90, depth], axis=1)


def neck_skin(ys: np.ndarray, sides: int) -> tuple[np.ndarray, np.ndarray]:
    """Hals mit Muskeln als Reihen ys × Ecken: Punkte und Hautton."""
    angles = np.linspace(0, math.tau, sides + 1)
    rows, tones = [], []
    for y in ys:
        half, front, back = (float(np.interp(y, [108, 122, 138, 148, 156, 170], marks)) for marks in (
            (21.5, 22.5, 23.5, 24.5, 26, 27), (17.5, 18, 17, 13.5, 10, 8), (24, 25.5, 26, 25.5, 25, 25)))
        lift, shade = sculpt.neck_muscles(y, angles)
        ring = Person.ring(y, 0, half, front, back, sides)
        ring[:, 0] += np.cos(angles) * lift
        ring[:, 2] += np.sin(angles) * lift
        rows.append(ring)
        tones.append(sculpt.tinted(shade * float(np.interp(y, [108, 118, 134, 150], [0.62, 0.74, 0.95, 1.0]))))
    return np.array(rows), np.array(tones)


def cell(name: str, view: str, x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """UV-Koordinaten einer Stelle in einer Ansicht eines Kleidungsstücks (x und y als Anteil 0–1)."""
    left, top, wide, high = CELLS[name][view]["cell"]
    x, y = np.broadcast_arrays(np.clip(x, 0.004, 0.996), np.clip(y, 0.004, 0.996))
    return np.stack([(left + x * wide) / ATLAS[0], 1 - (top + y * high) / ATLAS[1]], axis=-1)
