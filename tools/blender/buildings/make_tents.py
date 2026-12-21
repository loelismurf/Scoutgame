# Zweierzelt aus Blachen (gut und schlecht aufgestellt) und rundes Gruppenzelt
# (Auftrag 6, Bilder documentation/grafik/bilder/bauten/tent_2p_concept.png und tent_group_concept.png).
# Kollision in scenes/buildings/camp/tent_*.tscn. Der Eingang schaut nach +Y (in Godot −Z).
#
# Ausführen: python tools/blender/build_models.py tents --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "buildings"

# --- Zweierzelt
LENGTH: float = 2.2
HALF_WIDTH: float = 0.9
RIDGE: float = 1.35             # Höhe des Firsts
POLE: float = 0.032

# --- Gruppenzelt
PANELS: int = 16                # Stoffbahnen rundum
WALL_RADIUS: float = 3.3
WALL_HEIGHT: float = 1.35
EAVE_RADIUS: float = 3.45
APEX: float = 4.4
PEG_RADIUS: float = 4.15


def fold(value: float, count: float, depth: float) -> float:
    return math.sin(value * count * math.tau) * depth


def tent_2p(part: ms.Part, rng: random.Random) -> None:
    half = LENGTH / 2

    def side_sheet(side: int):
        def shape(s: float, t: float) -> Vector:
            y = (s - 0.5) * LENGTH * side
            sag = 4.0 * s * (1.0 - s)
            top = RIDGE - 0.07 * sag
            inward = 0.05 * math.sin(math.pi * t) * (0.4 + sag * 0.6)
            return Vector((side * (HALF_WIDTH * t - inward), y, top * (1.0 - t) + 0.015 - inward * 0.6))
        return shape

    def shade(s: float, t: float) -> float:
        return cs.hem(s, 0.03) * cs.hem(t, 0.05) * (1.0 - 0.12 * t)

    for side in (-1, 1):
        cs.sheet(part, side_sheet(side), 14, 8, (LENGTH, 1.6), shade=shade, flip=True)
        cs.log(part, (side * HALF_WIDTH, -half - 0.05, 0.02), (side * HALF_WIDTH, half + 0.05, 0.02), 0.022, rng, 6)

    def back(s: float, t: float) -> Vector:
        return Vector(((s - 0.5) * 2.0 * HALF_WIDTH * t, -half + 0.05 * math.sin(math.pi * t) * math.sin(math.pi * s), RIDGE * (1.0 - t) + 0.015))
    cs.sheet(part, back, 6, 7, (1.6, 1.4), shade=lambda s, t: 0.8 if abs(s - 0.5) < 0.01 else cs.hem(t, 0.06), flip=True)

    def flap(side: int):
        def shape(s: float, t: float) -> Vector:
            # Aussenkante auf der Zeltkante, Innenkante auf halber Höhe zusammengebunden, unten wieder weiter.
            tie = 0.60
            width = 0.62 * t * (1.0 - t / tie) + 0.10 * min(t / tie, 1.0) if t < tie else 0.10 + 0.24 * (t - tie) / (1.0 - tie)
            outer = HALF_WIDTH * t
            x = outer - width * s
            y = half + fold(s, 2.0, 0.035 * min(1.0, t * 2.0)) + 0.02 * s
            return Vector((side * x, y, RIDGE * (1.0 - t) + 0.02))
        return shape if side < 0 else (lambda s, t: shape(1.0 - s, t))
    for side in (-1, 1):
        cs.sheet(part, flap(side), 9, 12, (0.6, 1.5), shade=lambda s, t: 0.92 + fold(s, 2.0, 0.10))
        knot = Vector((side * (HALF_WIDTH * 0.60 - 0.05), half + 0.01, RIDGE * 0.40 + 0.02))
        cs.wrap(part, knot, (side * 0.25, 0, -1), 0.062, 3, 0.009)
        cs.rope(part, [knot + Vector((-side * 0.05, 0.05, 0)), knot + Vector((-side * 0.07, 0.07, -0.14))], 0.009, 4)
    ground = [Vector((-HALF_WIDTH, -half, 0.012)), Vector((HALF_WIDTH, -half, 0.012)), Vector((HALF_WIDTH, half, 0.012)), Vector((-HALF_WIDTH, half, 0.012))]
    part.face(ground, [(p.x / cs.CANVAS_TILE, p.y / cs.CANVAS_TILE) for p in ground], "canvas", (0.7, 0.7, 0.7))

    slope = Vector((HALF_WIDTH, 0, -RIDGE)).normalized()
    for y in (-half - 0.03, half + 0.03):
        for side in (-1, 1):
            down = Vector((side * slope.x, 0, slope.z))
            top = Vector((0, y + side * POLE * 0.9, RIDGE + 0.03))
            cs.log(part, top + down * ((RIDGE + 0.03) / -slope.z), top - down * 0.17, POLE, rng, 8)
        cs.cross(part, (0, y, RIDGE + 0.03), (slope.x, 0, slope.z), (-slope.x, 0, slope.z), POLE * 2.0, POLE * 2.0, 3, 0.010)
    cs.log(part, (0, half - 0.05, 0), (0, half - 0.05, RIDGE - 0.02), 0.03, rng, 8)
    for side in (-1, 1):
        for y, out in ((-half + 0.03, -0.25), (0.0, 0.0), (half - 0.03, 0.25)):
            spot = Vector((side * HALF_WIDTH * 0.52, y, RIDGE * 0.48 + 0.02))
            normal = Vector((side * RIDGE, 0, HALF_WIDTH)).normalized()
            down = Vector((side * slope.x, 0, slope.z))
            frame = Matrix((Vector((0, side, 0)), normal, -down)).transposed().to_4x4()
            ms.board(part, (0.11, 0.02, 0.17), Matrix.Translation(spot + down * 0.08 + normal * 0.004) @ frame, 1, rng, chamfer=0.004,
                     color=(0.62, 0.66, 0.40))
            cs.bolt(part, spot + down * 0.02 + normal * 0.014, normal, 0.02)
            cs.guy_line(part, spot + down * 0.02 + normal * 0.02, (side * (HALF_WIDTH + 0.38), y + out, 0), rng)


def tent_2p_bad(part: ms.Part, rng: random.Random) -> None:
    """Schlecht aufgestellt: hängt durch, steht schief, die Stoffbahnen schlagen Falten."""
    tent_2p(part, rng)
    half = LENGTH / 2
    for point in part.points:
        height = max(point.z, 0.0) / RIDGE
        middle = max(0.0, 1.0 - (point.y / half) ** 2) * min(max(1.0 - abs(point.x) / HALF_WIDTH, 0.0) * 2.0, 1.0)
        crumple = math.sin(point.y * 9.0 + point.x * 5.0) * math.sin(point.x * 7.0 - point.y * 3.0)
        inside = 1.0 if abs(point.x) < HALF_WIDTH and abs(point.y) < half - 0.04 else 0.0
        point.z = max(point.z * (1.0 - 0.34 * middle * height) + 0.035 * crumple * height * inside, min(point.z, 0.0))
        point.z *= 0.90 - 0.10 * point.y / half     # vorne eingesunken
        point.x += (0.20 + 0.10 * point.y / half) * height + 0.03 * crumple * inside
        point.y += 0.16 * height


def tent_group(part: ms.Part, rng: random.Random) -> None:
    step = math.tau / PANELS
    door = PANELS // 4                          # diese Bahn (und je eine halbe daneben) liegt bei +Y

    def around(angle: float, radius: float, z: float) -> Vector:
        return Vector((math.cos(angle) * radius, math.sin(angle) * radius, z))

    def seam(s: float) -> float:
        return 0.74 if s < 0.03 or s > 0.97 else 1.0

    for i in range(PANELS):
        start = (i - 0.5) * step                # Mitte der Bahn i liegt beim Winkel i · step

        def roof(s: float, t: float, start: float = start) -> Vector:
            t = 1.0 - t                         # t = 1 oben
            sag = math.sin(math.pi * s) * math.sin(math.pi * min(t * 1.1, 1.0))
            radius = EAVE_RADIUS + (0.10 - EAVE_RADIUS) * t
            z = WALL_HEIGHT + (APEX - WALL_HEIGHT) * (0.80 * t + 0.20 * t * t) - 0.10 * sag
            return around(start + s * step, radius * (1.0 - 0.02 * sag), z)

        def edges(s: float) -> float:           # Spalten ungleich verteilt: schmale Naht am Rand jeder Bahn
            return (0.0, 0.05, 0.35, 0.65, 0.95, 1.0)[round(s * 5)]
        cs.sheet(part, lambda s, t: roof(edges(s), t), 5, 7, (1.35, 4.4), shade=lambda s, t: seam(edges(s)) * (1.0 - 0.10 * t), flip=True)

        def valance(s: float, t: float) -> Vector:
            return around(start + s * step, EAVE_RADIUS + 0.015 + 0.02 * t, WALL_HEIGHT + 0.01 - 0.17 * t)
        cs.sheet(part, valance, 3, 1, (1.35, 0.17), shade=lambda s, t: 0.86 if t < 0.5 else 0.72, flip=True)
        if i != door:
            def wall(s: float, t: float) -> Vector:
                bulge = 0.05 * math.sin(math.pi * s) * math.sin(math.pi * t)
                return around(start + s * step, WALL_RADIUS + bulge, WALL_HEIGHT * (1.0 - t) + 0.01)
            cs.sheet(part, wall, 4, 3, (1.35, 1.35), shade=lambda s, t: seam(s) * (0.95 - 0.16 * t), flip=True)
        corner = start
        cs.guy_line(part, around(corner, EAVE_RADIUS, WALL_HEIGHT - 0.02), around(corner, PEG_RADIUS, 0.0), rng)
        cs.bolt(part, around(corner, EAVE_RADIUS + 0.035, WALL_HEIGHT - 0.07), around(corner, 1.0, 0.0), 0.028)
    # Eingang: zwei zurückgebundene Vorhänge und das aufgerollte Mittelstück
    for side in (-1, 1):
        hinge = door * step + side * step / 2

        def curtain(s: float, t: float) -> Vector:
            width = 0.34 - 0.20 * math.sin(math.pi * min(t / 0.62, 1.0) * 0.5) if t < 0.62 else 0.14 + 0.16 * (t - 0.62) / 0.38
            s = s if side > 0 else 1.0 - s
            angle = hinge - side * (1.0 - s) * width / WALL_RADIUS
            return around(angle, WALL_RADIUS + 0.03 + fold(s, 2.0, 0.045), WALL_HEIGHT * (1.0 - t) + 0.01)
        cs.sheet(part, curtain, 9, 8, (0.5, 1.35), shade=lambda s, t: 0.9 + fold(s, 2.0, 0.10), flip=True)
        cs.wrap(part, around(hinge - side * 0.028, WALL_RADIUS + 0.03, WALL_HEIGHT * 0.38), (0, 0, 1), 0.085, 3, 0.012)
    roll = [around(door * step + (k / 6 - 0.5) * step * 0.98, EAVE_RADIUS + 0.09, WALL_HEIGHT - 0.06) for k in range(7)]
    ms.tube(part, roll, [0.09] * 7, 9, "canvas", tile=cs.CANVAS_TILE, colors=[(0.85, 0.85, 0.85)] * 7)
    for end, neighbour in ((roll[0], roll[1]), (roll[-1], roll[-2])):
        cs.wrap(part, end.lerp(neighbour, 0.5), neighbour - end, 0.092, 3, 0.012)
    cs.log(part, (0, 0, 0), (0, 0, APEX + 0.10), 0.075, rng, 10)
    cs.wrap(part, (0, 0, APEX + 0.01), (0, 0, 1), 0.095, 4, 0.014)


for name, builder, seed in (("tent_2p", tent_2p, 62), ("tent_2p_bad", tent_2p_bad, 62), ("tent_group", tent_group, 63)):
    mx.new_scene()
    shape = ms.Part()
    builder(shape, random.Random(seed))
    shape.build("Model", smooth_angle=60.0)
    mx.export_model(name, AREA)
