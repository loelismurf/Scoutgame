# Fell, Haut, Augen und Federn der Tiere: rechnet für jeden Bildpunkt der Textur Farbe und Relief aus dem Ort am Tier.
# Die Farben je Tierart stehen in animals/coats.py. Läuft IN Blender.
#
# Haare: Jede Stelle der Haut weiss, wohin das Haar wächst (grow). Weisses Rauschen, entlang dieser Richtung verwischt, ergibt feine
# Strähnen (streaks). Federn: viele einzelne Federn, von hinten nach vorn übereinandergelegt (feathers).
#
# Alle Orte in Bildpunkten wie in animal_body.py: s = vorn, y = unten, l = seitlich.

import math
from dataclasses import dataclass

import animal_body as body
import bpy
import numpy as np
from animal_body import Skin
from mathutils import Vector

EYE_CORNER: float = 1.0 / 16.0          # so gross ist das Feld des Auges oben rechts in der Textur
EYE_PART: int = -3                      # tube_of der Augäpfel
WING_PART: int = -2
Color = tuple[float, float, float]


def ramp(values: np.ndarray, start: float, end: float) -> np.ndarray:
    t = np.clip((values - start) / (end - start), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def bump(values: np.ndarray, middle: float, wide: float) -> np.ndarray:
    """1 in der Mitte, 0 ab «wide»."""
    return ramp(1.0 - np.abs(values - middle) / wide, 0.0, 1.0)


def unit(vectors: np.ndarray) -> np.ndarray:
    return vectors / np.maximum(np.linalg.norm(vectors, axis=-1, keepdims=True), 1e-9)


def _hash(cells: np.ndarray, seed: int) -> np.ndarray:
    x = cells.astype(np.int64)
    mixed = (x[..., 0] * 374761393 + x[..., 1] * 668265263 + x[..., 2] * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
    mixed = ((mixed ^ (mixed >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((mixed ^ (mixed >> 16)) & 0xFFFF) / 65535.0


LATTICE: np.ndarray = np.random.default_rng(11).random((64, 64, 64), dtype=np.float32).ravel()


def noise3(points: np.ndarray, size: float, seed: int = 0, octaves: int = 2) -> np.ndarray:
    """Weiches Rauschen im Raum, −1 bis 1. size: Grösse der Flecken in Bildpunkten."""
    total, weight, result = 0.0, 1.0, np.zeros(len(points), dtype=np.float32)
    for octave in range(octaves):
        at = (points / (size / 2 ** octave)).astype(np.float32) + np.float32(200.0 + seed * 7.31 + octave * 3.7)
        cell = np.floor(at)
        t = at - cell
        t = t * t * (3 - 2 * t)
        low = cell.astype(np.int32) & 63
        high = (low + 1) & 63
        x0, x1 = low[:, 0] * 4096, high[:, 0] * 4096
        y0, y1 = low[:, 1] * 64, high[:, 1] * 64
        z0, z1 = low[:, 2], high[:, 2]
        tx, ty, tz = t[:, 0], t[:, 1], t[:, 2]

        def edge(x: np.ndarray, y: np.ndarray) -> np.ndarray:
            first = LATTICE[x + y + z0]
            return first + (LATTICE[x + y + z1] - first) * tz
        near = edge(x0, y0)
        near += (edge(x0, y1) - near) * ty
        far = edge(x1, y0)
        far += (edge(x1, y1) - far) * ty
        result += (near + (far - near) * tx) * (2 * weight) - weight
        total += weight
        weight *= 0.5
    return result / total * 1.6


def cells3(points: np.ndarray, size: float, seed: int = 0) -> np.ndarray:
    """Abstand zum nächsten von verstreuten Punkten (0 = auf dem Punkt, rund 1 = weit weg). Für Locken und Flecken."""
    at = points / size + 100.0
    cell = np.floor(at)
    best = np.full(len(points), 9.0)
    for offset in np.ndindex(3, 3, 3):
        near = cell + np.array(offset) - 1
        spot = near + np.stack([_hash(near, seed + k) for k in range(3)], axis=1)
        best = np.minimum(best, np.linalg.norm(at - spot, axis=1))
    return best


# ------------------------------------------------------------------------------------------------ Augen

@dataclass
class Eye:
    """Ein echtes Auge: Augapfel mit Lidern. spot: Ort in der Seitenansicht, radius: halbe Länge der Lidspalte."""
    spot: tuple[float, float]
    radius: float
    iris: Color
    pupil: str = "round"            # round, wide (Huftiere), tall (Katze, Fuchs)
    open: float = 0.72              # Höhe der Lidspalte gegenüber der Länge
    tilt: float = 12.0              # Augenwinkel vorn tiefer (Grad)
    white: float = 0.0              # so viel Weiss sieht man am Rand


def add_eyes(skin: Skin, eye: Eye) -> list[tuple[int, np.ndarray]]:
    """Setzt links und rechts Augapfel und Lider auf die Haut. Gibt je Auge die erste Ecke und die Lage im Augenfeld zurück."""
    tree = body.tree_of(skin)
    result = []
    r = eye.radius
    ball = r * 1.18
    for sign in (1, -1):
        hit, normal, _index, _far = tree.ray_cast(Vector((eye.spot[0], eye.spot[1], 500.0 * sign)), Vector((0, 0, -sign)))
        hit, n = np.array(hit), unit(np.array(normal))
        head_part = skin.tube_of[np.linalg.norm(skin.points - hit, axis=1).argmin()]
        if n[2] * sign < 0:
            n = -n
        ahead = np.array([math.cos(math.radians(eye.tilt)), math.sin(math.radians(eye.tilt)), 0.0])
        ahead = unit(ahead - n * ahead.dot(n))
        up = np.cross(n, ahead)
        up = up if up[1] < 0 else -up
        center = hit - n * ball * 0.62
        # Augapfel: nach aussen gewölbte Kappe
        rows, spots = [], []
        for ring in np.linspace(0.0, 1.35, 7):
            for angle in np.linspace(0, 2 * math.pi, 16, endpoint=False):
                flat = np.array([math.cos(angle), math.sin(angle)]) * math.sin(ring)
                rows.append(center + (ahead * flat[0] + up * flat[1] + n * math.cos(ring)) * ball)
                spots.append(flat)
        rows, spots = np.array(rows), np.array(spots)
        first = len(skin.points)
        body.add_points(skin, rows, rows - center, _grid(7, 16, first), [{"Head": 1.0}] * len(rows))
        skin.tube_of[first:] = EYE_PART
        result.append((first, spots))
        # Lider: vom Rand der Lidspalte weich hinaus auf die Haut
        steps = ((0.90, 0.02), (1.0, 0.16), (1.22, 0.20), (1.6, 0.10), (2.1, 0.0), (2.5, -0.10))
        points = []
        for grow, lift in steps:
            for angle in np.linspace(0, 2 * math.pi, 20, endpoint=False):
                c, s = math.cos(angle), math.sin(angle)
                high = eye.open + (0.94 - eye.open) * min(max((grow - 1.0) / 1.0, 0.0), 1.0)
                flat = ahead * c * abs(c) ** 0.12 * r * grow + up * s * r * grow * high
                out = math.sqrt(max(ball ** 2 - float(flat.dot(flat)), 0.0)) - ball * 0.62
                spot, _n, _i, _d = tree.ray_cast(Vector(hit + flat + n * ball * 4), Vector(-n))
                ground = float((np.array(spot) - hit).dot(n)) if spot is not None else 0.0
                share = min(max((grow - 1.0) / 1.1, 0.0), 1.0)
                share = share * share * (3 - 2 * share)
                points.append(hit + flat + n * (out * (1 - share) + ground * share + lift * r * (1.25 if s > 0 else 0.8)))
        points = np.array(points)
        grid = points.reshape(len(steps), 20, 3)
        around = np.roll(grid, -1, axis=1) - np.roll(grid, 1, axis=1)
        outward = np.gradient(grid, axis=0)
        normals = unit(np.cross(around, outward).reshape(-1, 3))
        normals *= np.where((normals @ n) < 0, -1.0, 1.0)[:, None]
        normals[-20:] = n
        first = len(skin.points)
        body.add_points(skin, points, normals, _grid(len(steps), 20, first), [{"Head": 1.0}] * len(points))
        skin.tube_of[first:] = head_part
    return result


def _grid(rows: int, columns: int, first: int) -> np.ndarray:
    result = []
    for i in range(rows - 1):
        for k in range(columns):
            a, b = first + i * columns + k, first + i * columns + (k + 1) % columns
            result += [(a, b, a + columns), (b, b + columns, a + columns)]
    return np.array(result)


def eye_picture(eye: Eye, size: int) -> np.ndarray:
    """Das Auge von vorn: Iris mit feinen Fasern, Pupille, dunkler Rand."""
    y, x = np.mgrid[0:size, 0:size]
    x, y = (x + 0.5) / size * 2 - 1, 1 - (y + 0.5) / size * 2
    r, angle = np.hypot(x, y), np.arctan2(y, x)
    flat = np.stack([angle.ravel() * 14, r.ravel() * 3, np.zeros(size * size)], axis=1)
    fibre = noise3(flat, 1.0, 3).reshape(size, size)
    iris = np.array(eye.iris) / 255.0
    color = iris * (0.75 + 0.35 * fibre + 0.35 * bump(r, 0.45, 0.25))[..., None]
    shape = {"round": np.hypot(x, y) / 0.34, "wide": np.hypot(x / 0.56, y / 0.24), "tall": np.hypot(x / 0.13, y / 0.50)}[eye.pupil]
    color = color * ramp(shape, 0.86, 1.08)[..., None] + 0.008
    color *= (1 - 0.85 * bump(r, 0.80, 0.14))[..., None]
    edge = ramp(r, 0.76, 0.86)[..., None]
    rim = np.array([0.55, 0.50, 0.46]) * eye.white + np.array([0.035, 0.026, 0.022]) * (1 - eye.white)
    return np.clip(color * (1 - edge) + rim * edge, 0, 1)


# ------------------------------------------------------------------------------------------------ Wuchsrichtung

def grow(skin: Skin, tubes: list) -> np.ndarray:
    """Je Ecke: Richtung, in die Haare und Federn liegen (in der Haut)."""
    parts = body.all_tubes(tubes)
    result = np.zeros((len(skin.points), 3))
    for _index, rows, bones, _borders in parts:
        away = skin.points[:, None, :] - rows[None, :, :3]
        size = np.maximum(np.linalg.norm(rows[:, 3:6], axis=1), np.linalg.norm(rows[:, 6:], axis=1)) + 1e-6
        distance = np.linalg.norm(away, axis=2) / size
        best = distance.argmin(axis=1)
        along = unit(np.gradient(rows[:, :3], axis=0))[best]
        if bones[0] in ("Hips", "Chest", "Head") and not bones[-1].startswith("Tail"):
            along = -along                                             # Rumpf, Hals und Kopf: vom Maul nach hinten
        if bones[0] == "Hips":
            along = along + np.array([0.0, 0.45, 0.0])                  # an den Flanken auch nach unten
        result += unit(along) * (1.0 / np.maximum(distance[np.arange(len(best)), best], 0.3) ** 6)[:, None]
    result = unit(result)
    edges = np.vstack([skin.triangles[:, [0, 1]], skin.triangles[:, [1, 2]], skin.triangles[:, [2, 0]]])
    for _ in range(12):
        total = result.copy()
        np.add.at(total, edges[:, 0], result[edges[:, 1]])
        np.add.at(total, edges[:, 1], result[edges[:, 0]])
        total -= skin.normals * (total * skin.normals).sum(axis=1, keepdims=True)
        result = unit(total)
    return result


def shade(skin: Skin, reach: float) -> np.ndarray:
    """Licht in Falten und unter dem Bauch: 1 = frei, 0 = ganz verdeckt."""
    tree = body.tree_of(skin)
    rng = np.random.default_rng(3)
    ways = unit(rng.normal(size=(28, 3)))
    result = np.ones(len(skin.points))
    for i, (point, normal) in enumerate(zip(skin.points, skin.normals)):
        facing = ways * np.where(ways @ normal < 0, -1.0, 1.0)[:, None]
        start = Vector(point + normal * 2.0)
        blocked = sum(1 for way in facing if tree.ray_cast(start, Vector(way), reach)[0] is not None)
        result[i] = 1.0 - blocked / len(ways)
    return result


# ------------------------------------------------------------------------------------------------ Textur

@dataclass
class Texels:
    """Alle Bildpunkte der Textur, die auf der Haut liegen."""
    size: int
    x: np.ndarray
    y: np.ndarray
    triangle: np.ndarray
    share: np.ndarray           # (n, 3) Anteil der drei Ecken

    def blend(self, skin: Skin, values: np.ndarray) -> np.ndarray:
        corners = skin.triangles[self.triangle]
        return sum(values[corners[:, k]] * (self.share[:, k:k + 1] if values.ndim > 1 else self.share[:, k]) for k in range(3))

    def picture(self, values: np.ndarray) -> np.ndarray:
        result = np.zeros((self.size, self.size) + values.shape[1:], dtype=np.float32)
        result[self.y, self.x] = values
        return result


def texels(uvs: np.ndarray, size: int) -> Texels:
    found = []
    for index, uv in enumerate(uvs):
        spots = np.column_stack([uv[:, 0] * size - 0.5, (1 - uv[:, 1]) * size - 0.5])
        x0, y0 = np.floor(spots.min(axis=0) - 1).astype(int)
        x1, y1 = np.ceil(spots.max(axis=0) + 2).astype(int)
        gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, size)), np.arange(max(y0, 0), min(y1, size)))
        (ax, ay), (bx, by), (cx, cy) = spots
        area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(area) < 1e-6 or gx.size == 0:
            continue
        v = ((gx - ax) * (cy - ay) - (cx - ax) * (gy - ay)) / area
        w = ((bx - ax) * (gy - ay) - (gx - ax) * (by - ay)) / area
        inside = (v > -0.04) & (w > -0.04) & (v + w < 1.04)
        if inside.any():
            v, w = v[inside], w[inside]
            found.append((gx[inside], gy[inside], np.full(len(v), index), np.column_stack([1 - v - w, v, w])))
    return Texels(size, *(np.concatenate([part[k] for part in found]) for k in range(4)))


def pixel_ways(skin: Skin, uvs: np.ndarray, spots: Texels, ways: np.ndarray) -> np.ndarray:
    """Rechnet Richtungen am Tier in Richtungen auf der Textur um (Bildpunkte nach rechts und unten)."""
    corners = skin.points[skin.triangles]
    pixel = np.stack([uvs[..., 0] * spots.size, (1 - uvs[..., 1]) * spots.size], axis=2)
    across = np.stack([corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]], axis=2)       # (n, 3, 2)
    flat = np.stack([pixel[:, 1] - pixel[:, 0], pixel[:, 2] - pixel[:, 0]], axis=2)                 # (n, 2, 2)
    turned = np.einsum("nij,njk->nik", flat, np.linalg.pinv(across))                                # (n, 2, 3)
    return unit(np.einsum("nij,nj->ni", turned[spots.triangle], ways))


def streaks(spots: Texels, ways: np.ndarray, length: int, grain: int, seed: int) -> np.ndarray:
    """Haarsträhnen als Bild, −1 bis 1: Rauschen, entlang der Haare verwischt. grain: Breite einer Strähne in Bildpunkten."""
    size = spots.size
    rng = np.random.default_rng(seed)
    coarse = rng.random((size // grain + 1, size // grain + 1)).astype(np.float32)
    start = np.repeat(np.repeat(coarse, grain, axis=0), grain, axis=1)[:size, :size]
    if grain > 1:
        start = smooth(start, grain // 2)
    field_x, field_y = spots.picture(ways[:, 0]), spots.picture(ways[:, 1])
    total = start[spots.y, spots.x].copy()
    for sign in (1.0, -1.0):
        x, y = spots.x.astype(np.float32), spots.y.astype(np.float32)
        for _ in range(length // 2):
            ix, iy = np.clip(x + 0.5, 0, size - 1).astype(np.int32), np.clip(y + 0.5, 0, size - 1).astype(np.int32)
            x += field_x[iy, ix] * sign * max(grain * 0.7, 1.0)
            y += field_y[iy, ix] * sign * max(grain * 0.7, 1.0)
            ix, iy = np.clip(x + 0.5, 0, size - 1).astype(np.int32), np.clip(y + 0.5, 0, size - 1).astype(np.int32)
            total += start[iy, ix]
    total = (total - total.mean()) / total.std()
    return np.clip(total / 2.2, -1, 1)


def smooth(values: np.ndarray, radius: int) -> np.ndarray:
    for axis in (0, 1):
        values = sum(np.roll(values, k, axis=axis) for k in range(-radius, radius + 1)) / (2 * radius + 1)
    return values


def relief(height: np.ndarray, strength: float) -> np.ndarray:
    """Normalenbild (OpenGL) aus einem Höhenbild."""
    dx = np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)
    dy = np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)
    result = unit(np.stack([-dx * strength, dy * strength, np.ones_like(height)], axis=2))
    return result * 0.5 + 0.5


class Coat:
    """Leinwand für animals/coats.py: Ort jedes Punktes und die Farbe, die dort entsteht.
    s, y, l: Ort am Tier. hs, hy, hl: am Kopf, bevor er verkleinert wurde (gleiche Zahlen wie in make_animals.py)."""

    def __init__(self, points: np.ndarray, normals: np.ndarray, part: np.ndarray, head: tuple[float, float], scale: float,
                 eye: Eye) -> None:
        self.normals, self.part, self.head, self.scale, self.eye = normals, part, head, scale, eye
        self.eye_spot = tuple(head[k] + (eye.spot[k] - head[k]) / scale for k in (0, 1))
        self.eye_radius = eye.radius / scale
        self.move_to(points)
        self.rgb = np.zeros((len(points), 3))
        self.soft = np.ones(len(points))            # 1 = Fell oder Federn, 0 = nackte Haut, Horn, Schnabel
        self.hair = np.ones(len(points))            # Länge des Fells gegenüber der Länge der Tierart
        self.feather = np.full(len(points), 26.0)   # Länge einer Feder
        self.lace = np.zeros((len(points), 3))      # Farbe des Federrands
        self.laced = np.zeros(len(points))          # Stärke des Federrands
        self.mark = np.zeros(len(points))           # dunkler Fleck in der Federmitte
        self.fluff = np.zeros(len(points))          # 1 = weiches Gefieder, einzelne Federn kaum zu sehen

    def move_to(self, points: np.ndarray) -> None:
        (s, y), scale = self.head, self.scale
        self.points = points
        self.s, self.y, self.l = points[:, 0], points[:, 1], points[:, 2]
        self.hs, self.hy, self.hl = s + (self.s - s) / scale, y + (self.y - y) / scale, self.l / scale
        self.side = np.abs(self.l)

    def noise(self, size: float, seed: int = 0, octaves: int = 2) -> np.ndarray:
        return noise3(self.points, size, seed, octaves)

    def fill(self, color: Color) -> None:
        self.rgb[:] = np.array(color) / 255.0

    def paint(self, color: Color, mask, soft: float | None = None, hair: float | None = None) -> None:
        mask = np.clip(np.asarray(mask, dtype=float), 0, 1)
        self.rgb = self.rgb * (1 - mask[:, None]) + np.array(color) / 255.0 * mask[:, None]
        if soft is not None:
            self.soft = self.soft * (1 - mask) + soft * mask
        if hair is not None:
            self.hair = self.hair * (1 - mask) + hair * mask

    def of(self, *parts: int) -> np.ndarray:
        return np.isin(self.part, parts).astype(float)

    def spot(self, s: float, y: float, rs: float, ry: float, soft: float = 0.35, head: bool = True) -> np.ndarray:
        """Ovaler Fleck in der Seitenansicht mit weichem Rand."""
        at_s, at_y = (self.hs, self.hy) if head else (self.s, self.y)
        return ramp(-np.hypot((at_s - s) / rs, (at_y - y) / ry), -1.0 - soft, -1.0 + soft)

    def line(self, points: list[tuple[float, float]], wide: float) -> np.ndarray:
        """Linie in der Seitenansicht am Kopf (Maul)."""
        best = np.full(len(self.s), 1e9)
        for (a, b), (c, d) in zip(points, points[1:]):
            t = np.clip(((self.hs - a) * (c - a) + (self.hy - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2), 0, 1)
            best = np.minimum(best, np.hypot(self.hs - a - t * (c - a), self.hy - b - t * (d - b)))
        return ramp(-best, -wide, -wide * 0.35)


SATURATION: float = 0.80                # echte Tiere sind matter als ihre Beschreibung


def muted(color: np.ndarray) -> np.ndarray:
    grey = color @ np.array([0.30, 0.55, 0.15])
    return np.clip(grey[:, None] + (color - grey[:, None]) * SATURATION, 0, 1)


def paint_fur(canvas: Coat, animal, spots: Texels, ways: np.ndarray, way_on_skin: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Fell: Farbe (n, 3) und Höhe (n)."""
    dye, fray, curls = animal.dye, animal.fray, animal.curls
    long = min(animal.fur / 0.016, 1.0)         # kurzes Fell: kurze Striche und kaum Büschel
    strands = (animal.strands[0], animal.strands[1] * long ** 1.5)
    fine = streaks(spots, ways, 8 + int(18 * long), 1, 1)
    clump = streaks(spots, ways, 6 + int(14 * long), 4, 2)
    broad = streaks(spots, ways, 4 + int(10 * long), 11, 5)
    canvas.move_to(canvas.points + way_on_skin * ((fine * 0.6 + clump * 0.8) * fray)[:, None])
    dye(canvas)
    soft = canvas.soft
    hairs = fine * strands[0] + clump * strands[1] + broad * strands[1] * 0.6
    color = canvas.rgb * (1 + hairs * soft)[:, None]
    warm = noise3(canvas.points, 60, 41)
    color *= 1 + warm[:, None] * np.array([0.035, 0.02, -0.01])
    pores = noise3(canvas.points, 5, 9, 3)
    color *= (1 + pores * 0.10 * (1 - soft))[:, None]
    height = (fine * 0.35 + (clump * 0.65 + broad * 0.6) * long) * soft + pores * 0.35 * (1 - soft)
    if curls > 0.0:
        ball = cells3(canvas.points + np.stack([noise3(canvas.points, 14, k) for k in (5, 6, 7)], axis=1) * 4, curls, 8)
        fluff = noise3(canvas.points, curls * 0.45, 11, 3)
        height = height * 0.35 + (1.2 - ball * 1.5 + fluff * 0.7) * canvas.hair * soft
        color *= (1 + (0.22 - ball * 0.42 + fluff * 0.10) * canvas.hair * soft)[:, None]
    return muted(color), height


def feathers(canvas: Coat, animal, skin: Skin, ways: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Federn: von hinten nach vorn übereinander. Jede hat eine Farbe, einen Rand, einen Schaft und feine Äste."""
    dye, density = animal.dye, animal.feathering
    dye(canvas)
    color, height = canvas.rgb.copy(), noise3(canvas.points, 5, 9, 3) * 0.2 * (1 - canvas.soft)
    rng = np.random.default_rng(6)
    usable = np.flatnonzero(skin.tube_of[skin.triangles[:, 0]] >= 0)
    a, b, c = (skin.points[skin.triangles[usable, k]] for k in range(3))
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
    count = int(area.sum() / 60)
    chosen = usable[rng.choice(len(usable), count, p=area / area.sum())]
    share = rng.dirichlet((1, 1, 1), count)
    corners = skin.triangles[chosen]

    def at(values: np.ndarray) -> np.ndarray:
        return sum(values[corners[:, k]] * share[:, k:k + 1] for k in range(3))
    roots, normals, along = at(skin.points), unit(at(skin.normals)), unit(at(ways))
    base = Coat(roots, normals, skin.tube_of[corners[:, 0]], canvas.head, canvas.scale, canvas.eye)
    dye(base)
    keep = _spread(roots, base.feather * density) & (base.soft > 0.5)
    order = np.flatnonzero(keep)
    order = order[np.argsort(roots[order, 0] - 0.6 * roots[order, 1])]
    print(f"[animal] {len(order)} Federn")
    cell = 40.0
    grid: dict[tuple, np.ndarray] = {}
    ids = np.floor(canvas.points / cell).astype(int)
    sort = np.lexsort(ids.T)
    edges = np.flatnonzero(np.any(np.diff(ids[sort], axis=0) != 0, axis=1)) + 1
    for group in np.split(sort, edges):
        grid[tuple(ids[group[0]])] = group
    barbs = noise3(np.stack([canvas.s, canvas.y, canvas.l], axis=1), 2.2, 12)
    for i in order:
        long = base.feather[i] * rng.uniform(0.9, 1.12)
        wide = long * 0.42
        tip = roots[i] + along[i] * long
        low = np.floor((np.minimum(roots[i], tip) - wide) / cell).astype(int)
        high = np.floor((np.maximum(roots[i], tip) + wide) / cell).astype(int)
        near = [grid[key] for key in ((x, y, z) for x in range(low[0], high[0] + 1) for y in range(low[1], high[1] + 1)
                                      for z in range(low[2], high[2] + 1)) if key in grid]
        if not near:
            continue
        near = np.concatenate(near)
        away = canvas.points[near] - roots[i]
        t = away @ along[i] / long
        across = away @ np.cross(normals[i], along[i]) / wide
        t = t + across ** 2 * 0.10
        edge = np.sqrt(np.clip(1 - np.clip((t - 0.5) / 0.5, 0, 1) ** 2.2, 0, 1)) + barbs[near] * 0.06
        hit = (t > -0.15) & (t < 1.0) & (np.abs(across) < edge) & (canvas.normals[near] @ normals[i] > 0.25) \
            & (canvas.soft[near] > 0.5) & (np.abs(away @ normals[i]) < long * 0.6)
        if not hit.any():
            continue
        near, t, across, edge = near[hit], t[hit], across[hit], edge[hit]
        rim = ramp(np.maximum(np.abs(across) / np.maximum(edge, 0.05), t * 1.02), 0.74, 0.93)
        shaft = np.exp(-(across / 0.07) ** 2) * ramp(-t, -0.92, -0.5)
        barb = np.sin((t * 1.0 - np.abs(across) * 0.55) * long * 1.9 + i) * 0.5 + barbs[near] * 0.5
        soft = base.fluff[i]
        shade_ = 1.0 - (1 - 0.8 * soft) * (0.30 - 0.34 * ramp(t, 0.1, 0.75))
        tone = base.rgb[i] * rng.uniform(0.92 + 0.05 * soft, 1.08 - 0.05 * soft)
        value = tone * (shade_ * (1 + 0.09 * barb + 0.10 * shaft))[:, None]
        middle = ramp(-np.hypot(across * 1.1, (t - 0.62) * 1.7), -0.75, -0.35) * base.mark[i]
        value *= (1 - 0.72 * middle)[:, None]
        strength = (rim * base.laced[i])[:, None]
        value = value * (1 - strength) + base.lace[i] * strength
        color[near] = value
        height[near] = (t * 0.9 + (1 - np.abs(across)) * 0.35 + shaft * 0.12) * (1 - 0.8 * soft) + barb * (0.05 + 0.10 * soft)
    return muted(color), height


def _spread(points: np.ndarray, gaps: np.ndarray) -> np.ndarray:
    """Behält nur Punkte, die genug Abstand voneinander haben."""
    cell = max(float(np.median(gaps)), 1.0)
    taken: dict[tuple, list[int]] = {}
    keep = np.zeros(len(points), dtype=bool)
    for i, point in enumerate(points):
        reach = int(math.ceil(gaps[i] / cell))
        base = np.floor(point / cell).astype(int)
        crowded = False
        for offset in np.ndindex(*(2 * reach + 1,) * 3):
            for other in taken.get(tuple(base + np.array(offset) - reach), ()):
                if np.linalg.norm(points[other] - point) < gaps[i]:
                    crowded = True
                    break
            if crowded:
                break
        if not crowded:
            keep[i] = True
            taken.setdefault(tuple(base), []).append(i)
    return keep


def paint_wings(canvas: Coat, place: np.ndarray, look: dict) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Ausgebreitete Flügel: vorn kurze Deckfedern, hinten lange Schwungfedern. place = (u nach aussen, v nach hinten)."""
    mask = canvas.part == WING_PART
    u, v = place[mask, 0], place[mask, 1]
    fan = u * 15 + v * 1.4
    index, across = np.floor(fan), np.abs(fan - np.floor(fan) - 0.5) * 2
    flight = np.array(look["flight"]) / 255.0
    cover = np.array(look["cover"]) / 255.0
    flat = np.stack([u * 60, v * 60, np.zeros_like(u)], axis=1)
    fine = noise3(flat * np.array([4.0, 1.0, 1.0]), 1.0, 5)
    color = flight * (0.86 + 0.16 * _hash(np.stack([index, index, index], axis=1), 4) + 0.10 * fine)[:, None]
    color = color * (1 - 0.5 * ramp(across, 0.80, 0.98))[:, None] + 0.05 * np.exp(-(across / 0.12) ** 2)[:, None]
    for start, end, tint, inner, outer in look.get("bands", ()):
        band = ramp(v, start - 0.015, start + 0.015) * ramp(-v, -end - 0.015, -end + 0.015) * ramp(u, inner - 0.02, inner + 0.02) * ramp(-u, -outer - 0.02, -outer + 0.02)
        color = color * (1 - band[:, None]) + np.array(tint) / 255.0 * (0.85 + 0.15 * fine + 0.1 * (1 - across))[:, None] * band[:, None]
    row = np.floor(v * 14)
    side = np.abs((u * 26 + row * 0.5) % 1.0 - 0.5) * 2
    along = v * 14 - row
    scale = cover * (0.72 + 0.34 * along + 0.10 * fine - 0.25 * ramp(np.maximum(side, along), 0.80, 1.0))[:, None]
    front = ramp(-v, -look.get("cover_to", 0.42) - 0.02, -look.get("cover_to", 0.42) + 0.02)
    color = color * (1 - front[:, None]) + scale * front[:, None]
    height = (1 - across) * 0.6 * (1 - front) + (along + (1 - side) * 0.4) * front
    return mask, np.clip(color, 0, 1), height


def dyed_vertices(skin: Skin, animal) -> Coat:
    """Haarlänge je Ecke. An der Schnauze und an den Füssen ist das Fell überall kurz."""
    canvas = Coat(skin.points.copy(), skin.normals, skin.tube_of, animal.spine[3], animal.head, animal.eye)
    animal.dye(canvas)
    eye, nose = animal.eye.spot[0], animal.spine[4][0]
    on_head = np.isin(skin.tube_of, [i for i, tube in enumerate(animal.tubes) if tube.bones == ["Head"]])
    canvas.hair *= 1 - 0.80 * on_head * ramp(skin.points[:, 0], eye - (nose - eye) * 0.2, eye + (nose - eye) * 0.55)
    on_leg = np.isin(skin.tube_of, [i for i, tube in enumerate(animal.tubes) if tube.bones[0].startswith(("Front", "Hind"))])
    low = max(joints[2][1] for _l, joints in animal.legs.values())
    canvas.hair *= 1 - 0.65 * on_leg * ramp(skin.points[:, 1], low - (animal.ground - low), animal.ground)
    return canvas
