# Gewachsene Stämme und Äste für das Profil Ultra: ersetzt model_shapes.tube durch eine feinere Fassung mit gleichem Aufruf.
#
# Aus dem eckigen Rohr wird ein runder, unregelmässiger Stamm: mehr Seiten, weich gebogene Linie, Wülste und Dellen,
# am Fuss Rippen, die in die Wurzeln übergehen, und weiche Normalen (sonst sieht man jede Fläche einzeln).
# Lage, Dicke und Zufallsfolge bleiben gleich. Kollision, Krone und Dinge am Stamm passen also weiterhin.
#
# Benutzen: grown_wood.install() vor dem Bauen; is_fine = False lässt die mittlere Detailstufe einfach.

import math
import random

import model_shapes as ms
from mathutils import Vector, noise

LEAST_SIDES: int = 6            # dünnere Zweige bleiben, wie sie sind
MOST_SIDES: int = 22
RING_STEP: float = 0.45         # Meter zwischen zwei Ringen
MOST_RINGS: int = 34
THICK: float = 0.45             # ab diesem Radius (m) so fein wie ein Stamm
BRANCH_SIDES: float = 0.8       # Äste: Seiten × so viel (Stamm: 1.9). Zusammen mit BRANCH_STEP hält das die Bäume unter
BRANCH_STEP: float = 1.7        # 8000 Dreiecken (data/art/polygon_budgets.tres); rund wirken sie durch die weichen Normalen.
KNOBS: float = 0.055            # Wülste und Dellen (Anteil am Radius)
RIBS: float = 0.13              # Rippen am Stammfuss (Anteil am Radius)

is_fine: bool = True
_simple_tube = ms.tube


def install() -> None:
    ms.tube = tube


def _curve(points: list[Vector], place: float) -> Vector:
    """Weiche Linie durch alle Punkte (Catmull-Rom); place = Nummer des Punktes mit Bruchteil."""
    i = min(int(place), len(points) - 2)
    t = place - i
    a, b, c, d = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
    return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)


def tube(part: ms.Part, path: list[Vector], radii: list[float], sides: int, material: str, tile: float = 1.0,
         repeat: int = 1, colors: list[ms.Color] | None = None, caps: tuple[str, str] = ("", ""),
         bumps: float = 0.0, rng: random.Random | None = None) -> None:
    if sides < LEAST_SIDES or not is_fine:
        _simple_tube(part, path, radii, sides, material, tile, repeat, colors, caps, bumps, rng)
        return
    if rng:
        for _ in range(sides):
            rng.uniform(-bumps, bumps)      # gleich viele Zufallszahlen wie die einfache Fassung
    path = [Vector(p) for p in path]
    colors = colors or [ms.WHITE] * len(path)
    is_trunk = abs(path[0].x) + abs(path[0].y) < 0.01 and path[-1].z - path[0].z > 2.0 and radii[0] > radii[-1] * 1.4
    is_thick = is_trunk or max(radii) >= THICK
    around = min(round(sides * (1.9 if is_thick else BRANCH_SIDES)), MOST_SIDES)
    step = RING_STEP if is_thick else BRANCH_STEP
    lobes = 5 + len(path) % 3

    places: list[float] = [0.0]             # Ringe: überall etwa gleich weit auseinander
    for i, (a, b) in enumerate(zip(path, path[1:])):
        pieces = max(1, min(math.ceil((b - a).length / step), max(2, MOST_RINGS // (len(path) - 1))))
        places += [i + (k + 1) / pieces for k in range(pieces)]

    centers = [_curve(path, place) for place in places]
    rings: list[list[Vector]] = []
    lengths = [0.0]
    tints: list[ms.Color] = []
    side = None
    for i, (place, center) in enumerate(zip(places, centers)):
        direction = (centers[min(i + 1, len(centers) - 1)] - centers[max(i - 1, 0)]).normalized()
        if side is None:
            side = direction.cross(Vector((0, 1, 0)) if abs(direction.y) < 0.9 else Vector((1, 0, 0)))
        side = (side - direction * side.dot(direction)).normalized()     # mitführen, damit sich das Rohr nicht verdreht
        other = side.cross(direction)
        low = min(int(place), len(path) - 2)
        share = place - low
        radius = radii[low] + (radii[low + 1] - radii[low]) * share
        tints.append(tuple(a + (b - a) * share for a, b in zip(colors[low], colors[low + 1])))
        foot = math.exp(-max(center.z, 0.0) / (radii[min(2, len(radii) - 1)] * 2.2)) if is_trunk else 0.0
        ring = []
        for k in range(around):
            turn = k / around * math.tau
            out = side * math.cos(turn) + other * math.sin(turn)
            spot = center + out * radius
            knobs = noise.noise(Vector((spot.x * 2.6, spot.y * 2.6, spot.z * 0.9))) + 0.5 * noise.noise(spot * 5.5)
            ribs = math.cos(turn * lobes + math.sin(turn * 2) * 0.8) * foot
            ring.append(center + out * radius * (1.0 + KNOBS * knobs + RIBS * ribs))
        rings.append(ring)
        if i > 0:
            lengths.append(lengths[-1] + (center - centers[i - 1]).length)

    def normal(i: int, k: int) -> Vector:
        up = rings[min(i + 1, len(rings) - 1)][k] - rings[max(i - 1, 0)][k]
        across = rings[i][(k + 1) % around] - rings[i][k - 1]
        found = across.cross(up)
        away = rings[i][k] - centers[i]
        return (found if found.dot(away) > 0 else -found).normalized()

    normals = [[normal(i, k) for k in range(around)] for i in range(len(rings))]
    for i in range(len(rings) - 1):
        for k in range(around):
            n = (k + 1) % around
            u0, u1 = k / around * repeat, (k + 1) / around * repeat
            v0, v1 = lengths[i] / tile, lengths[i + 1] / tile
            part.face([rings[i][n], rings[i][k], rings[i + 1][k], rings[i + 1][n]], [(u1, v0), (u0, v0), (u0, v1), (u1, v1)], material,
                      [tints[i], tints[i], tints[i + 1], tints[i + 1]],
                      [normals[i][n], normals[i][k], normals[i + 1][k], normals[i + 1][n]])
    disc = [(0.5 + 0.48 * math.cos(k / around * math.tau), 0.5 + 0.48 * math.sin(k / around * math.tau)) for k in range(around)]
    if caps[0]:
        part.face(rings[0], disc, caps[0], colors[0])
    if caps[1]:
        part.face(list(reversed(rings[-1])), list(reversed(disc)), caps[1], colors[-1])
