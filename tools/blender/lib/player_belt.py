# Hosenbund mit Ösen und Gürtel der Spielfigur (läuft IN Blender). Alles entsteht direkt am angezogenen Körper, Schicht über Schicht:
# Hemd (steckt im Bund, Form «tucked») → Bund → Gürtel → Ösen. Der Gürtel läuft darum wirklich durch die Ösen.
#
# Das Spiel zeigt den Bund, sobald kein langes Oberteil darüber fällt (scripts/player/player_visual.gd, GarmentData.waistband).
# Masse in Metern. Winkel: 0 = vorn, positiv = links der Figur (+x im Modell).

import math
from dataclasses import dataclass

import bpy
import human as hm
import model_shapes as ms
import numpy as np
from house_shapes import paint
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from player_kit import CELLS, CLOTHES, cell

LEATHER, METAL = "leather", "player_metal"
BRASS, DARK = paint(0.80, 0.63, 0.32), paint(0.26, 0.19, 0.11)
COLUMNS: int = 108                                   # Ecken rund um die Taille
LOW, HIGH = 0.9135, 0.9525                           # Unter- und Oberkante des Bunds
MIDDLE: float = 0.9335                               # Mitte des Gürtels
HALF_BELT: float = 0.0150                            # halbe Breite des Gürtels
BAND_OUT, BELT_OUT = 0.0010, 0.0042                  # so weit stehen Bund und Gürtel vor dem Stoff darunter


@dataclass
class Waist:
    """Gemalter Bund in der Kleider-Textur, je Ansicht (f = vorn, b = hinten), als Anteile des Bildausschnitts.
    half: halbe Breite; rows: Oberkante und Naht in der Mitte und am Rand; loops: Lage der Ösen; loop_end: wo sie aufhören."""
    half: dict[str, float]
    rows: dict[str, tuple[float, float, float, float]]
    loops: dict[str, tuple[float, ...]]
    loop_end: dict[str, float]


WAISTS: dict[str, Waist] = {
    "wanderhose_lang": Waist({"f": 0.385, "b": 0.375}, {"f": (0.022, 0.064, 0.011, 0.052), "b": (0.006, 0.044, 0.008, 0.051)},
                             {"f": (0.295, 0.7225), "b": (0.185, 0.511, 0.8275)}, {"f": 0.076, "b": 0.058}),
    "jeans": Waist({"f": 0.39, "b": 0.395}, {"f": (0.027, 0.071, 0.012, 0.052), "b": (0.006, 0.043, 0.008, 0.052)},
                   {"f": (0.328, 0.676), "b": (0.105, 0.511, 0.895)}, {"f": 0.084, "b": 0.060}),
    "wanderhose_kurz": Waist({"f": 0.375, "b": 0.37}, {"f": (0.034, 0.130, 0.012, 0.102), "b": (0.009, 0.097, 0.012, 0.116)},
                             {"f": (0.318, 0.709), "b": (0.183, 0.507, 0.828)}, {"f": 0.150, "b": 0.122}),
    "wanderrock": Waist({"f": 0.300, "b": 0.300}, {"f": (0.043, 0.122, 0.017, 0.096), "b": (0.007, 0.086, 0.010, 0.103)},
                        {"f": (0.308, 0.700), "b": (0.235, 0.503, 0.772)}, {"f": 0.136, "b": 0.108}),
}
# Kleidungsstück → gemalter Bund. Wer hier fehlt, hat keine Ösen (Leggings, Badehose …).
WITH_LOOPS: dict[str, str] = {
    "wanderhose_lang": "wanderhose_lang", "cargohose": "wanderhose_lang", "chino": "wanderhose_lang", "dreiviertelhose": "wanderhose_lang",
    "jeans": "jeans", "schlaghose": "jeans", "wanderhose_kurz": "wanderhose_kurz", "wanderrock": "wanderrock", "jeansrock": "wanderrock"}
# Diese Oberteile stecken im Bund. Alle andern fallen darüber (GarmentData.covers_belt).
TUCKED: tuple[str, ...] = ("pfadihemd_kurz", "pfadihemd_lang", "tshirt", "tshirt_lager")


class Ring:
    """Umriss der Taille unter dem Bund, für eine Statur. Liefert Punkte nach Winkel, Höhe und Abstand."""

    def __init__(self, tops: list[bpy.types.Object], trousers: bpy.types.Object, shape: str) -> None:
        self.turns = np.linspace(0, math.tau, COLUMNS, endpoint=False)
        self.trousers = _tree(trousers, shape)
        self.tops = [_tree(top, shape) for top in tops]
        points = _points(trousers, shape)
        near = points[np.abs(points[:, 2] - MIDDLE) < 0.012]
        self.depth = float(near[:, 1].min() + near[:, 1].max()) / 2
        shirt = np.max([self.cast(tree, HIGH) for tree in self.tops], axis=0)
        cloth = self.cast(self.trousers, LOW)
        self.top, self.low = (self._even(np.maximum(line, other) + 0.0006) for line, other in ((shirt, self.cast(self.trousers, HIGH)), (cloth, cloth)))

    def cast(self, tree: BVHTree, z: float) -> np.ndarray:
        """Abstand des Stoffs von der Körpermitte in jeder Richtung."""
        result = np.full(COLUMNS, np.nan)
        for index, turn in enumerate(self.turns):
            hit = tree.ray_cast(Vector((0, self.depth, z)), Vector((math.sin(turn), math.cos(turn), 0)), 0.24)
            if hit[0] is not None:
                result[index] = hit[3]
        known = ~np.isnan(result)
        return np.interp(self.turns, self.turns[known], result[known], period=math.tau)

    @staticmethod
    def _even(line: np.ndarray) -> np.ndarray:
        """Der Bund liegt straff: kleine Wellen im Stoff macht er nicht mit."""
        for _ in range(6):
            line = np.maximum(line, (np.roll(line, 1) + line * 2 + np.roll(line, -1)) / 4)
        for _ in range(3):
            line = (np.roll(line, 1) + line * 2 + np.roll(line, -1)) / 4
        return line + 0.0003

    def radius(self, z: float) -> np.ndarray:
        share = np.clip((z - LOW) / (HIGH - LOW), 0, 1)
        return self.low + (self.top - self.low) * share

    def line(self, z: float, out: float) -> np.ndarray:
        """Ring auf der Höhe z, «out» vor dem Stoff."""
        radius = self.radius(z)
        base = np.stack([np.sin(self.turns) * radius, self.depth + np.cos(self.turns) * radius], axis=1)
        along = np.roll(base, -1, 0) - np.roll(base, 1, 0)
        normal = np.stack([-along[:, 1], along[:, 0]], axis=1)
        normal /= np.linalg.norm(normal, axis=1, keepdims=True)
        normal *= np.sign((normal * (base - [0, self.depth])).sum(1, keepdims=True))
        return np.concatenate([base + normal * out, np.full((COLUMNS, 1), z)], axis=1)

    def at(self, turn: float, z: float, out: float, aside: float = 0.0) -> np.ndarray:
        """Stelle beim Winkel «turn» und «aside» Meter daneben (entlang des Umfangs)."""
        line = self.line(z, out)
        length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.concatenate([line, line[:1]]), axis=0), axis=1))])
        spot = np.interp(turn % math.tau, np.append(self.turns, math.tau), length) + aside
        around = np.concatenate([line, line[:1]])
        return np.array([np.interp(spot % length[-1], length, around[:, c]) for c in range(3)])


def _points(obj: bpy.types.Object, shape: str) -> np.ndarray:
    keys = obj.data.shape_keys
    return hm.coordinates(keys.key_blocks[shape].data if keys and shape in keys.key_blocks else obj.data.vertices)


def _tree(obj: bpy.types.Object, shape: str) -> BVHTree:
    return BVHTree.FromPolygons([Vector(p) for p in _points(obj, shape)], [tuple(polygon.vertices) for polygon in obj.data.polygons])


class Sewing:
    """Näht dasselbe Teil für beide Staturen: gleiche Flächen, zweite Lage der Punkte als Form «sturdy»."""

    def __init__(self, rings: list[Ring]) -> None:
        self.rings = rings
        self.faces: list[tuple[list[list[np.ndarray]], list, str, list]] = []

    def grid(self, rows: list[np.ndarray], uvs: np.ndarray, material: str, colors: np.ndarray, closed: bool = False, flip: bool = False) -> None:
        """rows: je Statur Reihen × Spalten × 3, von oben nach unten und mit wachsendem Winkel. So schauen die Flächen nach aussen; flip: nach innen."""
        high, wide = rows[0].shape[:2]
        for i in range(high - 1):
            for k in range(wide if closed else wide - 1):
                cells = [(i, k), (i, (k + 1) % wide), (i + 1, (k + 1) % wide), (i + 1, k)]
                if flip:
                    cells.reverse()
                look = [tuple(uvs[a, k + 1 if closed and b == 0 and k == wide - 1 else b]) for a, b in cells]
                self.faces.append(([[row[c] for c in cells] for row in rows], look, material, [tuple(colors[c]) for c in cells]))

    def flat(self, corners: list[list[np.ndarray]], material: str, color: ms.Color) -> None:
        self.faces.append((corners, [(0.5, 0.5)] * len(corners[0]), material, [color] * len(corners[0])))

    def build(self, name: str, body: hm.Body, angle: float = 42.0) -> bpy.types.Object:
        part = ms.Part()
        for corners, uvs, material, colors in self.faces:
            part.face([Vector(c) for c in corners[0]], uvs, material, colors)
        other = np.array([c for corners, *_ in self.faces for c in corners[1]])
        source = np.array([tuple(p) for p in part.points])
        obj = part.build(name, angle)
        points = hm.coordinates(obj.data.vertices)
        tree = hm.KDTree(len(source))
        for index, point in enumerate(source):
            tree.insert(point, index)
        tree.balance()
        obj.shape_key_add(name="Basis", from_mix=False)
        moved = np.array([other[tree.find(Vector(p))[1]] for p in points])
        obj.shape_key_add(name="sturdy", from_mix=False).data.foreach_set("co", moved.astype(np.float32).ravel())
        hm.set_weights(obj, _weights(points, body, self.rings[0]))
        return obj


def _weights(points: np.ndarray, body: hm.Body, ring: Ring) -> np.ndarray:
    """Wie die Haut auf Höhe des Gürtels; über die ganze Breite gleich, damit Bund, Gürtel und Ösen aufeinander bleiben."""
    skin, arms = body.points["body"], hm.share(*(side + bone for side in ("Left", "Right") for bone in ("UpperArm", "LowerArm", "Hand")))
    near = np.flatnonzero((np.abs(skin[:, 2] - MIDDLE) < 0.03) & (arms < 0.05))
    table = hm.TOPOLOGY["weights"][near]
    turn = np.arctan2(points[:, 0], points[:, 1] - ring.depth)
    own = np.arctan2(skin[near, 0], skin[near, 1] - ring.depth)
    far = np.abs((turn[:, None] - own[None] + math.pi) % math.tau - math.pi)
    share = np.exp(-(far / 0.18) ** 2 - ((skin[near, 2] - MIDDLE) / 0.015)[None] ** 2) + 1e-9
    result = share @ table
    return result / result.sum(1, keepdims=True)


def _view(turn: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Lage quer im Bild (−1 links bis 1 rechts) und ob vorn. Im Bild von vorn ist die linke Seite der Figur rechts, von hinten links."""
    turn = (turn + math.pi) % math.tau - math.pi
    front = np.abs(turn) <= math.pi / 2 + 1e-6
    return np.where(front, turn / (math.pi / 2), np.where(turn > 0, turn - math.pi, turn + math.pi) / (math.pi / 2)), front


def _row(waist: Waist, view: str, across: np.ndarray, share: float) -> np.ndarray:
    """Zeile im Bild; share: 0 = Oberkante des Bunds, 1 = Naht darunter. Der gemalte Bund ist gebogen."""
    top, seam, top_side, seam_side = waist.rows[view]
    bend = across ** 2
    return (top + (top_side - top) * bend) * (1 - share) + (seam + (seam_side - seam) * bend) * share


def waistband(garment: str, rings: list[Ring], own: list[BVHTree], body: hm.Body) -> bpy.types.Object:
    """Bund eines Kleidungsstücks mit seinen Ösen. own: das Stück selbst je Statur; unten schliesst der Bund daran an."""
    picture = WITH_LOOPS[garment]
    waist, sewing = WAISTS[picture], Sewing(rings)
    levels = ((HIGH - 0.0005, -0.0030, 0.02, 0.45), (HIGH, 0.0002, 0.02, 0.85), (HIGH - 0.0012, BAND_OUT, 0.05, 1.0), (HIGH - 0.010, BAND_OUT, 0.28, 1.0),
              (LOW + 0.010, BAND_OUT, 0.74, 1.0), (LOW + 0.0012, BAND_OUT, 0.97, 0.95), (LOW, 0.0002, 1.0, 0.70))
    under = [np.minimum(ring.cast(tree, LOW - 0.003), ring.radius(LOW)) - ring.radius(LOW) for ring, tree in zip(rings, own)]
    for front in (True, False):
        view = "f" if front else "b"
        half = COLUMNS // 4
        order = np.arange(-half, half + 1) if front else np.arange(half, 3 * half + 1)
        across = order / half if front else (order - 2 * half) / half
        rows, uvs, shades = [[] for _ in rings], [], []
        for z, out, share, light in levels:
            for index, ring in enumerate(rings):
                rows[index].append(ring.line(z, out)[order % COLUMNS])
            uvs.append(cell(picture, view, 0.5 + across * waist.half[view], _row(waist, view, across, share)))
            shades.append(np.full((len(order), 3), light))
        for index, ring in enumerate(rings):                  # unten eingeschlagen bis auf den Stoff
            line = ring.line(LOW, 0.0)
            away = (line - [0, ring.depth, LOW]) / np.linalg.norm(line - [0, ring.depth, LOW], axis=1, keepdims=True)
            rows[index].append((line + away * (under[index] + 0.0002)[:, None] - [0, 0, 0.003])[order % COLUMNS])
        uvs.append(cell(picture, view, 0.5 + across * waist.half[view], _row(waist, view, across, 1.0)))
        shades.append(np.full((len(order), 3), 0.55))
        sewing.grid([np.array(r) for r in rows], np.array(uvs), CLOTHES, np.array(shades))
        for x in waist.loops[view]:
            _loop(sewing, rings, picture, waist, view, x)
    return sewing.build("Bund_" + garment, body)


def _loop(sewing: Sewing, rings: list[Ring], picture: str, waist: Waist, view: str, x: float) -> None:
    """Gürtelöse: oben und unten angenäht, dazwischen steht sie so weit ab, dass der Gürtel hindurchpasst."""
    across = (x - 0.5) / waist.half[view]
    turn = across * math.pi / 2 if view == "f" else math.pi + across * math.pi / 2
    over = BELT_OUT + 0.0011
    path = ((HIGH - 0.0002, 0.0004, 0.0), (HIGH + 0.0002, BAND_OUT + 0.0012, 0.01), (MIDDLE + HALF_BELT + 0.0018, over - 0.0008, 0.06), (MIDDLE + HALF_BELT - 0.0015, over, 0.12),
            (MIDDLE, over + 0.0002, 0.45), (MIDDLE - HALF_BELT + 0.0015, over, 0.80), (MIDDLE - HALF_BELT - 0.0018, over - 0.0008, 0.86), (LOW - 0.0005, BAND_OUT + 0.0012, 0.94),
            (LOW - 0.0045, BAND_OUT + 0.0006, 0.99), (LOW - 0.0050, 0.0, 1.0))
    sides = ((-0.0056, -0.0012, 0.60), (-0.0053, -0.0002, 0.85), (-0.0040, 0.0, 1.0), (0.0, 0.0002, 1.05), (0.0040, 0.0, 1.0), (0.0053, -0.0002, 0.85), (0.0056, -0.0012, 0.60))
    start, end = _row(waist, view, np.array(across), 0.0), waist.loop_end[view]
    for inner in (False, True):
        rows = [np.array([[ring.at(turn, z, max(out + deep, 0.0) - (0.0007 if inner else 0.0), aside) for aside, deep, _ in sides] for z, out, _ in path]) for ring in rings]
        u = np.array([x + (1 if view == "f" else -1) * aside / 0.0056 * 0.020 for aside, _, _ in sides])
        uvs = np.array([cell(picture, view, u, np.full(len(sides), float(start) + (end - float(start)) * share)) for _, _, share in path])
        shades = np.array([[[light * (0.4 if inner else 1.0)] * 3 for _, _, light in sides] for _ in path])
        sewing.grid(rows, uvs, CLOTHES, np.clip(shades, 0, 1), flip=inner)


# ------------------------------------------------------------------------------------------ Gürtel

def belt(name: str, leather: ms.Color, emblem: list, rings: list[Ring], body: hm.Body) -> bpy.types.Object:
    """Lederriemen mit Ziernaht, vorn eine runde Schnalle. Der Riemen ist um die Stege der Schnalle gelegt und mit einer Niete befestigt."""
    sewing = Sewing(rings)
    under = BAND_OUT + 0.0002
    section = ((HALF_BELT, 0.0, 0.50), (HALF_BELT, 0.0019, 0.75), (HALF_BELT - 0.0009, 0.0028, 1.0), (HALF_BELT - 0.0026, 0.0030, 1.0), (HALF_BELT - 0.0031, 0.0026, 0.45),
               (HALF_BELT - 0.0036, 0.0030, 1.0), (0.0, 0.0031, 1.04), (-HALF_BELT + 0.0036, 0.0030, 1.0), (-HALF_BELT + 0.0031, 0.0026, 0.45),
               (-HALF_BELT + 0.0026, 0.0030, 1.0), (-HALF_BELT + 0.0009, 0.0028, 0.95), (-HALF_BELT, 0.0019, 0.70), (-HALF_BELT, 0.0, 0.45))
    rows = [np.array([ring.line(MIDDLE + h, under + out) for h, out, _ in section]) for ring in rings]
    length = float(np.linalg.norm(np.diff(rows[0][6], axis=0), axis=1).sum())
    uvs = np.array([[(k / COLUMNS * round(length * 5), 0.5 + h * 5) for k in range(COLUMNS + 1)] for h, _, _ in section])
    shades = np.array([[np.array(leather) * light] * COLUMNS for _, _, light in section])
    sewing.grid(rows, uvs, LEATHER, shades, closed=True)
    face = under + 0.0031

    def spots(aside: float, h: float, out: float) -> list[np.ndarray]:
        return [ring.at(0.0, MIDDLE + h, out, aside) for ring in rings]

    def plate(shape: list[tuple[float, float]], size: float, back: float, top: float, color: ms.Color, bevel: float = 0.0) -> None:
        """Ebene Platte aus einem Umriss (−1 bis 1); bevel: Anteil, um den die Oberseite kleiner ist."""
        if sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(shape, shape[1:] + shape[:1])) < 0:
            shape = shape[::-1]                               # die Zeichen sind teils rechts-, teils linksherum gezeichnet
        outer = [spots(x * size, y * size, back) for x, y in shape]
        upper = [spots(x * size * (1 - bevel), y * size * (1 - bevel), top) for x, y in shape]
        sewing.flat([[corner[s] for corner in reversed(upper)] for s in range(len(rings))], METAL, color)
        for a, b, c, d in zip(upper, upper[1:] + upper[:1], outer[1:] + outer[:1], outer):
            sewing.flat([[p[s] for p in (a, b, c, d)] for s in range(len(rings))], METAL, tuple(v * 0.85 for v in color))

    def bar(points: list[tuple[float, float]], out: float, thick: float, color: ms.Color, material: str = METAL, closed: bool = True) -> None:
        """Runder Stab durch diese Stellen (Lage neben der Mitte, Höhe)."""
        ends = points[1:] + points[:1] if closed else points[1:]
        for (x0, y0), (x1, y1) in zip(points, ends):
            long = math.hypot(x1 - x0, y1 - y0)
            nx, ny = -(y1 - y0) / long * thick, (x1 - x0) / long * thick
            loop = [(math.cos(a), math.sin(a)) for a in np.linspace(0, math.tau, 8, endpoint=False)]
            first, last = ([spots(x + nx * c, y + ny * c, out + thick * s) for c, s in loop] for x, y in ((x0, y0), (x1, y1)))
            for k in range(8):
                n = (k + 1) % 8
                sewing.flat([[p[s] for p in (last[k], last[n], first[n], first[k])] for s in range(len(rings))], material, color)

    circle = [(math.cos(a), math.sin(a)) for a in np.linspace(0, math.tau, 32, endpoint=False)]
    for side in (-1, 1):
        # Bügel der Schnalle, durch den der Riemen läuft, und das umgelegte Ende mit Niete
        inner, outer, high = side * 0.0165, side * 0.0262, HALF_BELT + 0.0020
        bar([(inner, high), (outer - side * 0.002, high), (outer, high - 0.002), (outer, -high + 0.002), (outer - side * 0.002, -high), (inner, -high)], face + 0.0002, 0.0014, BRASS, closed=False)
        fold = ((0.0225, 0.0008), (0.0245, 0.0027), (0.0275, 0.0031), (0.0300, 0.0024), (0.0520, 0.0021), (0.0535, 0.0014), (0.0537, -0.0004))
        levels = ((HALF_BELT - 0.0006, -0.0010, 0.6), (HALF_BELT - 0.0014, 0.0, 0.95), (0.0, 0.0002, 1.0), (-HALF_BELT + 0.0014, 0.0, 0.95), (-HALF_BELT + 0.0006, -0.0010, 0.6))
        grid = [np.array([[ring.at(0.0, MIDDLE + h, face + max(out + deep, -0.0006), side * aside) for aside, out in fold] for h, deep, _ in levels]) for ring in rings]
        look = np.array([[(aside * 5, 0.5 + h * 5) for aside, _ in fold] for h, _, _ in levels])
        tone = np.array([[np.array(leather) * light * (0.8 if n in (0, 6) else 1.0) for n in range(len(fold))] for _, _, light in levels])
        sewing.grid(grid, look, LEATHER, tone, flip=side < 0)
        for h in (-0.0068, 0.0068):
            plate([(x + side * 0.0455 / 0.0026, y + h / 0.0026) for x, y in circle[::3]], 0.0026, face + 0.0018, face + 0.0030, BRASS)
    plate(circle, 0.0200, under, face + 0.0022, BRASS, 0.04)
    plate(circle, 0.0168, face + 0.0020, face + 0.0024, DARK)
    bar([(x * 0.0182, y * 0.0182) for x, y in circle], face + 0.0022, 0.0013, BRASS)
    for shape in emblem:
        plate(shape, 0.0140, face + 0.0022, face + 0.0036, BRASS, 0.0)
    return sewing.build(name, body, 38.0)


# ------------------------------------------------------------------------------------------ Hemd in der Hose

def tuck_in(top: bpy.types.Object, rings: list[Ring]) -> None:
    """Form «tucked»: Der Saum steckt in der Hose, darüber fällt der Stoff ganz leicht über den Bund."""
    ring = rings[0]
    points = hm.coordinates(top.data.vertices)
    inside = ring.cast(ring.trousers, LOW + 0.01) - 0.0035
    turn = np.arctan2(points[:, 0], points[:, 1] - ring.depth) % math.tau
    far = np.hypot(points[:, 0], points[:, 1] - ring.depth)
    edge, hidden = (np.interp(turn, np.append(ring.turns, math.tau), np.append(line, line[0])) for line in (ring.radius(HIGH) - 0.0006, inside))
    deep = np.clip((HIGH - 0.0005 - points[:, 2]) / 0.006, 0, 1)
    wanted = np.minimum(far, edge) * (1 - deep) + np.minimum(hidden, far) * deep
    above = np.clip((points[:, 2] - HIGH) / 0.038, 0, 1)
    wanted = np.where(points[:, 2] > HIGH, far + 0.0042 * np.sin(above * math.pi) ** 1.2 * (1 - above * 0.4), wanted)
    arms = hm.read_weights(top)[:, [hm.BONES.index(side + bone) for side in ("Left", "Right") for bone in ("UpperArm", "LowerArm", "Hand")]].sum(1)
    change = (wanted - far) * (arms < 0.2) * (points[:, 2] < HIGH + 0.05)
    moved = points.copy()
    moved[:, 0] += points[:, 0] / far * change
    moved[:, 1] += (points[:, 1] - ring.depth) / far * change
    if top.data.shape_keys is None:
        top.shape_key_add(name="Basis", from_mix=False)
    top.shape_key_add(name="tucked", from_mix=False).data.foreach_set("co", moved.astype(np.float32).ravel())


def pull_under(garment: bpy.types.Object, rings: list[Ring]) -> None:
    """Ein Rock steht an der Hüfte etwas ab: Unter dem Bund liegt er an, sonst schaute er darüber hinaus. Gilt für alle Formen gleich."""
    ring = rings[0]
    points = hm.coordinates(garment.data.vertices)
    turn = np.arctan2(points[:, 0], points[:, 1] - ring.depth) % math.tau
    far = np.hypot(points[:, 0], points[:, 1] - ring.depth)
    edge = np.interp(turn, np.append(ring.turns, math.tau), np.append(ring.radius(LOW), ring.radius(LOW)[0])) - 0.0015
    near = np.clip((points[:, 2] - (LOW - 0.035)) / 0.032, 0, 1)
    near = near * near * (3 - 2 * near)
    change = np.minimum(edge - far, 0) * near
    shift = np.stack([points[:, 0] / far * change, (points[:, 1] - ring.depth) / far * change, np.zeros(len(points))], axis=1)
    keys = garment.data.shape_keys
    for data in ([key.data for key in keys.key_blocks] if keys else []) + [garment.data.vertices]:
        data.foreach_set("co", (hm.coordinates(data) + shift).astype(np.float32).ravel())
    garment.data.update()


def dress(objects: dict[str, bpy.types.Object], belts: dict[str, tuple[ms.Color, list]], body: hm.Body) -> list[bpy.types.Object]:
    """Bund für jede Hose mit Ösen, alle Gürtel und das Hemd in der Hose. objects: fertige Kleider nach Namen."""
    tops = [objects[name] for name in TUCKED]
    rings = [Ring(tops, objects["wanderhose_lang"], shape) for shape in ("Basis", "sturdy")]
    result = []
    for garment in WITH_LOOPS:
        if CELLS[WITH_LOOPS[garment]] and garment.endswith("rock"):
            pull_under(objects[garment], rings)
        result.append(waistband(garment, rings, [_tree(objects[garment], shape) for shape in ("Basis", "sturdy")], body))
    result += [belt(name, leather, emblem, rings, body) for name, (leather, emblem) in belts.items()]
    for top in tops:
        tuck_in(top, rings)
    return result
