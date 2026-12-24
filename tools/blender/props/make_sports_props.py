# Spiel und Sport (Auftrag 8, Bilder documentation/grafik/bilder/requisiten/): Zielscheibe fürs Bogenschiessen, kleines
# Fussballtor mit Seilnetz und Kletterwand.
#
# Ausführen: python tools/blender/build_models.py make_sports_props --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

AHEAD: Vector = Vector((0, 1, 0))


def archery_target() -> None:
    rng = random.Random(140)
    stage = bs.Stage("archery_target")
    part = stage.part
    center = Vector((0, 0.10, 1.12))
    face = Matrix.Translation(center) @ Matrix.Rotation(math.radians(-90 + 8), 4, "X")     # Scheibe schaut nach +Y, leicht nach oben
    radius, sides = 0.56, 24
    tone = (1.0, 0.95, 0.85)
    pp.lathe(part, face, [(radius * 0.97, -0.07), (radius, -0.03), (radius, 0.04), (radius * 0.95, 0.075), (0.46, 0.082)], "straw", sides, 0.8, tone)
    pp.lathe(part, face, [(0.0, -0.075), (radius * 0.6, -0.085), (radius * 0.97, -0.07)], "straw", sides, 0.5, (0.8, 0.75, 0.66))
    for k in range(18):                         # Strohwulst mit Schnur umwickelt
        a = k / 18 * math.tau
        spot = face @ Vector((math.cos(a) * radius, math.sin(a) * radius, 0))
        out = (face.to_3x3() @ Vector((math.cos(a), math.sin(a), 0))) * 0.052
        cs.ring(part, spot - out * 0.75, out, face.to_3x3() @ Vector((0, 0, 0.092)), 0.009, 8, 4)
    rings = ((0.475, hs.paint(0.93, 0.89, 0.80)), (0.36, hs.paint(0.17, 0.27, 0.42)), (0.24, hs.paint(0.70, 0.19, 0.15)), (0.11, hs.paint(0.90, 0.60, 0.15)))
    for k, (r, color) in enumerate(rings):
        inner = rings[k + 1][0] if k < 3 else 0.0
        rows = [(r, 0.086)] + ([(inner, 0.086)] if inner else [])
        if inner:
            pp.lathe(part, face, rows, "cloth", sides, 0.7, color)
        else:
            pp.disc(part, face @ at(0, 0, 0.086), r, "cloth", sides, 0.7, color)
    for a in (0.8, 2.3, 3.9, 5.5):
        cs.bolt(part, face @ Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, 0.086)), face.to_3x3() @ UP, 0.013)
    apex = Vector((0, -0.08, 1.92))
    for side in (-1, 1):
        hs.wood_beam(part, NONE, (side * 0.52, 0.12, 0), apex + Vector((side * 0.055, 0, 0)), (0.085, 0.06), WARM, rng, AHEAD, 0.012, 2)
    hs.wood_beam(part, NONE, (0, -0.72, 0), apex + Vector((0, -0.03, -0.02)), (0.085, 0.06), WARM, rng, AHEAD, 0.012, 2)
    hs.wood_beam(part, NONE, (-0.44, 0.13, 0.48), (0.44, 0.13, 0.48), (0.085, 0.05), WARM, rng, AHEAD, 0.010, 1)
    for x in (-0.38, 0.38):
        cs.bolt(part, (x, 0.156, 0.48), AHEAD, 0.016)
    cs.bolt(part, apex + Vector((0, 0.045, -0.05)), AHEAD, 0.02)
    cs.moss(part, 0.14)
    stage.hulls.append([center + (face.to_3x3() @ Vector((math.cos(k / 8 * math.tau) * radius, math.sin(k / 8 * math.tau) * radius, z))) for k in range(8) for z in (-0.08, 0.09)])
    stage.hulls.append([Vector(p) for p in ((-0.56, 0.12, 0), (0.56, 0.12, 0), (0, -0.74, 0), (0, -0.08, 1.95))])
    pp.finish(stage)


def football_goal() -> None:
    """Kleines Tor; die Öffnung schaut nach vorne (+Y). 2.4 m breit, 1.6 m hoch."""
    rng = random.Random(141)
    stage = bs.Stage("football_goal")
    part, half, tall, deep = stage.part, 1.2, 1.6, 0.95
    for x in (-half, half):
        cs.log(part, (x, 0.35, 0), (x, 0.35, tall + 0.06), 0.055, rng, 8, foot=0.2)
        cs.log(part, (x, 0.40, 0.055), (x, 0.35 - deep - 0.05, 0.055), 0.05, rng, 8)
        cs.log(part, (x, 0.35 - deep, 0.03), (x, 0.32, tall - 0.02), 0.045, rng, 8)
        cs.wrap(part, (x, 0.35, tall - 0.04), UP, 0.06, 3, 0.011, 1.15)
        cs.wrap(part, (x, 0.35 - deep + 0.04, 0.06), AHEAD, 0.055, 3, 0.011)
    cs.log(part, (-half - 0.10, 0.35, tall), (half + 0.10, 0.35, tall), 0.055, rng, 8)
    cs.log(part, (-half - 0.08, 0.35 - deep, 0.06), (half + 0.08, 0.35 - deep, 0.06), 0.045, rng, 8)
    low, high = Vector((0, 0.35 - deep, 0.08)), Vector((0, 0.33, tall - 0.04))

    def net(points: list[Vector]) -> None:
        cs.rope(part, points, 0.007, 3)
    columns, rows = 13, 8
    for i in range(1, columns):
        x = -half + 2 * half * i / columns
        net([Vector((x, 0, 0)) + low, Vector((x, -0.05, 0)) + low.lerp(high, 0.5), Vector((x, 0, 0)) + high])
    for j in range(1, rows):
        t = j / rows
        spot = low.lerp(high, t) + Vector((0, -0.05 * math.sin(t * math.pi), 0))
        net([spot + SIDEWAYS * -half, spot, spot + SIDEWAYS * half])
        for x in (-half, half):                 # Seitennetz: waagrecht bis zum Pfosten
            net([Vector((x, spot.y, spot.z)), Vector((x, 0.35, spot.z))])
    for x in (-half, half):
        for t in (0.25, 0.5, 0.75):
            y = low.y + (0.33 - low.y) * t
            net([Vector((x, y, 0.08)), Vector((x, y, low.lerp(high, t).z))])
        stage.box((x - 0.06, 0.29, 0), (x + 0.06, 0.41, tall))
        stage.slope((x, 0.35 - deep, 0.03), (x, 0.32, tall), 0.10, 0.06, 0.06)
    stage.box((-half, 0.29, tall - 0.06), (half, 0.41, tall + 0.06))
    stage.hulls.append([Vector((x, y, z)) for x in (-half, half) for y, z in ((0.35 - deep - 0.04, 0.0), (0.35 - deep + 0.04, 0.0), (0.28, tall), (0.34, tall))])
    pp.finish(stage)


def climbing_wall() -> None:
    """Freistehende Kletterwand (2.4 × 3.4 m), leicht geneigt, mit bunten Griffen und Matten davor."""
    rng = random.Random(142)
    stage = bs.Stage("climbing_wall")
    part, half, tall = stage.part, 1.2, 3.4
    lean = Matrix.Translation((0, 0.42, 0)) @ Matrix.Rotation(math.radians(9), 4, "X")

    def spot(x: float, y: float, z: float) -> Vector:
        return lean @ Vector((x, y, z))
    rows, columns = 4, 2                        # Sperrholzplatten
    for r in range(rows):
        for c in range(columns):
            z0, x0 = 0.12 + r * (tall - 0.2) / rows, -half + c * half
            tall_r, wide = (tall - 0.2) / rows, half
            frame = lean @ at(x0 + wide / 2, 0, z0 + tall_r / 2)
            hs.box(part, (wide - 0.008, 0.04, tall_r - 0.008), frame, hs.Wood("planks_fresh", (1.05, 0.96, 0.84)), rng)
            for a in (-0.42, 0.42):
                for b in (-0.38, 0.38):
                    cs.bolt(part, frame @ Vector((a * wide, 0.02, b * tall_r)), lean.to_3x3() @ AHEAD, 0.010)
    for x in (-half - 0.05, half + 0.05):
        hs.wood_beam(part, NONE, spot(x, -0.02, 0.0), spot(x, -0.02, tall + 0.08), (0.13, 0.13), WARM, rng, AHEAD, 0.016, 3)
        hs.wood_beam(part, NONE, (x, -0.98, 0.08), spot(x, -0.06, tall * 0.70), (0.11, 0.10), WARM, rng, AHEAD, 0.014, 2)
        hs.wood_beam(part, NONE, (x, -1.05, 0.06), (x, 0.50, 0.06), (0.12, 0.12), WARM, rng, SIDEWAYS, 0.014, 1)
        cs.bolt(part, spot(x + math.copysign(0.068, x), -0.02, tall * 0.70), (x, 0, 0), 0.022)
        stage.slope(spot(x, 0, 0), spot(x, 0, tall), 0.14, 0.0, 0.10)
        stage.slope((x, -1.0, 0.02), spot(x, -0.05, tall * 0.70), 0.11, 0.06, 0.06)
    for z in (0.10, tall):
        hs.wood_beam(part, NONE, spot(-half - 0.16, -0.02, z), spot(half + 0.16, -0.02, z), (0.13, 0.12), WARM, rng, AHEAD, 0.016, 2)
    hs.wood_beam(part, NONE, (-half - 0.1, -0.98, 0.06), (half + 0.1, -0.98, 0.06), (0.11, 0.10), WARM, rng, UP, 0.014, 2)
    for z in (1.1, 2.2):
        hs.wood_beam(part, NONE, spot(-half, -0.05, z), spot(half, -0.05, z), (0.10, 0.06), WARM, rng, AHEAD, 0.010, 2)
    colors = [hs.paint(*c) for c in ((0.14, 0.42, 0.50), (0.86, 0.58, 0.13), (0.42, 0.50, 0.20), (0.76, 0.28, 0.17))]
    for r in range(7):                          # Griffe
        for c in range(4):
            x = (-0.9 + c * 0.6) + (0.25 if r % 2 else 0) - 0.12 + rng.uniform(-0.08, 0.08)
            z = 0.42 + r * 0.43 + rng.uniform(-0.09, 0.09)
            source = ms.Part()
            wide, high = rng.uniform(0.15, 0.22), rng.uniform(0.11, 0.15)
            hs.ball(source, Vector((0, 0, 0)), (wide, 0.15, high), "eisen", 7, 4)
            hold = ms.Part()
            pp.recolor(hold, source, rng.choice(colors), tile=0.4)
            hs.merge(part, hold, lean @ at(x, 0.045, z) @ Matrix.Rotation(rng.uniform(-0.6, 0.6), 4, "Y"))
            cs.bolt(part, spot(x, 0.115, z), lean.to_3x3() @ AHEAD, 0.014)
    mat = hs.paint(0.36, 0.42, 0.24)
    for k in range(3):
        x = -0.86 + 0.86 * k
        for size, z, light in (((0.84, 1.10, 0.10), 0.05, 0.8), ((0.80, 1.06, 0.06), 0.13, 1.0)):
            pp.painted_box(part, size, at(x, 1.10, z), tuple(v * light * rng.uniform(0.95, 1.05) for v in mat), "cloth")
    stage.hulls.append([spot(x, y, z) for x in (-half, half) for y in (-0.02, 0.03) for z in (0, tall)])
    stage.box((-1.29, 0.55, 0), (1.29, 1.65, 0.16))
    pp.finish(stage)


for make in (archery_target, football_goal, climbing_wall):
    mx.new_scene()
    make()
