# Vorräte und Behälter (Auftrag 8, Bilder documentation/grafik/bilder/requisiten/): Fass, Eimer, Sack, Milchkanne,
# Strohballen und Briefkasten.
#
# Ausführen: python tools/blender/build_models.py make_storage_props --import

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
import plant_shapes as ps  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

SACKING: ms.Color = hs.paint(0.86, 0.68, 0.42)


def barrel() -> None:
    stage = bs.Stage("barrel")
    part, tall, sides = stage.part, 0.88, 14

    def wide(z: float) -> float:
        return 0.255 + 0.065 * math.sin(z / tall * math.pi)
    levels = [tall * k / 6 for k in range(7)]
    pp.lathe(part, NONE, [(wide(z), z) for z in levels], "planks", sides, 1.0, WARM.color)
    pp.lathe(part, NONE, [(wide(tall) - 0.022, tall), (wide(tall), tall)], "planks", sides, 1.0, (1.2, 1.05, 0.86), flip=True)
    pp.lathe(part, NONE, [(wide(tall) - 0.025, tall - 0.035), (wide(tall) - 0.022, tall)], "planks", sides, 1.0, (0.7, 0.6, 0.5), flip=True)
    pp.disc(part, at(0, 0, tall - 0.035), wide(tall) - 0.02, "planks", sides, 1.2, (1.0, 0.88, 0.75))
    for z in (0.10, 0.44, 0.78):
        pp.hoop(part, NONE, wide(z) + 0.002, z, 0.055, sides, slope=(wide(z + 0.03) - wide(z - 0.03)))
        for turn in (0.5, 2.0, 3.6, 5.2):
            out = Vector((math.cos(turn), math.sin(turn), 0))
            cs.bolt(part, out * (wide(z) + 0.004) + UP * z, out, 0.014)
    spot = Vector((0.10, wide(0.68) - 0.02, 0.68))
    hs.pipe(part, [spot, spot + Vector((0.02, 0.055, 0))], 0.028, "holz_hell", 8)
    stage.hulls.append([Vector((math.cos(k / 8 * math.tau) * 0.32, math.sin(k / 8 * math.tau) * 0.32, z)) for k in range(8) for z in (0, tall)])
    pp.finish(stage)


def bucket() -> None:
    stage = bs.Stage("bucket")
    part, tall, sides = stage.part, 0.30, 14
    pp.lathe(part, NONE, [(0.115, 0), (0.128, 0.10), (0.142, 0.20), (0.155, tall)], "planks", sides, 0.6, WARM.color)
    pp.lathe(part, NONE, [(0.137, tall), (0.155, tall)], "planks", sides, 0.6, (1.2, 1.05, 0.86), flip=True)
    pp.lathe(part, NONE, [(0.10, 0.03), (0.137, tall)], "planks", sides, 0.6, (0.72, 0.62, 0.52), flip=True)
    pp.disc(part, at(0, 0, 0.03), 0.105, "planks", sides, 0.6, (0.6, 0.5, 0.42))
    pp.hoop(part, NONE, 0.120, 0.04, 0.028, sides, 0.004)
    pp.hoop(part, NONE, 0.150, 0.245, 0.028, sides, 0.004)
    for side in (-1, 1):
        hs.box(part, (0.014, 0.045, 0.085), at(side * 0.162, 0, 0.262), WARM, random.Random(1), "eisen")
        cs.bolt(part, (side * 0.169, 0, 0.275), (side, 0, 0), 0.012)
    arc = [Vector((math.cos(a) * 0.166, 0, 0.275 + math.sin(a) * 0.215)) for a in [math.pi * k / 10 for k in range(11)]]
    hs.pipe(part, arc, 0.0065, "eisen", 5)
    grip = ms.Part()
    ms.tube(grip, [Vector((x, 0, 0.488)) for x in (-0.055, -0.03, 0.03, 0.055)], [0.013, 0.019, 0.019, 0.013], 8, "x", caps=("x", "x"))
    cs.iron(part, grip, "holz_hell")
    stage.box((-0.15, -0.15, 0), (0.15, 0.15, 0.30))
    pp.finish(stage)


def sack() -> None:
    rng = random.Random(83)
    stage = bs.Stage("sack")
    part, sides = stage.part, 14
    rows = [(0.0, 0.02), (0.19, 0.0), (0.245, 0.05), (0.262, 0.16), (0.250, 0.30), (0.205, 0.43), (0.125, 0.53), (0.062, 0.575), (0.075, 0.61), (0.120, 0.665), (0.148, 0.71)]
    folds = [rng.uniform(-1, 1) for _ in range(sides)]
    rings = []
    for i, (r, z) in enumerate(rows):
        fold = [0, 0, 0.01, 0.015, 0.02, 0.04, 0.07, 0.08, 0.09, 0.09, 0.08][i]
        rings.append([Vector((math.cos(k / sides * math.tau) * r * 1.06, math.sin(k / sides * math.tau) * r * 0.84, z + (folds[k] * 0.018 if i > 8 else 0)))
                      * (1 + (fold * (1 if k % 2 else -1) + folds[k] * 0.03 if 1 < i else 0)) if i > 1 else Vector((math.cos(k / sides * math.tau) * r, math.sin(k / sides * math.tau) * r * 0.84, z))
                      for k in range(sides)])
    for ring in rings[2:]:                      # Skalieren oben hat auch z verschoben: Höhe zurücksetzen
        level = sum(p.z for p in ring) / sides
        for k, p in enumerate(ring):
            p.z = level + (p.z - level) * 0.3

    def shade(i: int, j: int) -> float:
        return (0.72 if i in (6, 7) else 1.0) * (1.0 if j % 2 else 0.88) if i > 4 else 1.0 - 0.18 * (i < 2)
    pp.surface(part, rings, "cloth", 0.7, SACKING, closed=True, shade=shade)
    pp.surface(part, rings[8:], "cloth", 0.7, tuple(c * 0.6 for c in SACKING), closed=True, flip=True)
    for shift in (-0.011, 0.011):
        cs.ring(part, Vector((0, 0, 0.575 + shift * 1.3)), Vector((0.080, 0, 0)), Vector((0, 0.068, 0)), 0.014, 12, 5)
    for side in (-1, 1):
        cs.rope(part, [Vector((0.01 * side, 0.068, 0.575)), Vector((0.03 * side, 0.115, 0.53)), Vector((0.035 * side, 0.175, 0.46))], 0.008, 4)
    stage.hulls.append([Vector((math.cos(k / 6 * math.tau) * r, math.sin(k / 6 * math.tau) * r * 0.84, z)) for k in range(6) for r, z in ((0.25, 0), (0.25, 0.32), (0.08, 0.62))])
    pp.finish(stage)


def milk_can() -> None:
    """Alte Milchkanne aus Aluminium (kein Konzeptbild, nach Beschreibung)."""
    stage = bs.Stage("milk_can")
    part = stage.part
    pp.lathe(part, NONE, [(0.0, 0.01), (0.15, 0.0), (0.165, 0.02), (0.165, 0.06), (0.160, 0.065), (0.160, 0.34), (0.165, 0.35), (0.160, 0.36), (0.150, 0.42), (0.095, 0.50), (0.090, 0.565), (0.108, 0.58)], "@stahl", 16)
    pp.lathe(part, NONE, [(0.118, 0.575), (0.120, 0.605), (0.100, 0.625), (0.030, 0.635)], "@stahl", 16)
    pp.lathe(part, NONE, [(0.108, 0.576), (0.118, 0.575)], "@eisen", 16)
    pp.lathe(part, at(0, 0, 0.63), [(0.030, 0), (0.026, 0.03), (0.036, 0.045), (0.0, 0.055)], "@stahl", 8)
    for side in (-1, 1):
        points = [Vector((side * x, 0, z)) for x, z in ((0.148, 0.415), (0.195, 0.44), (0.200, 0.50), (0.165, 0.54), (0.092, 0.54))]
        hs.pipe(part, points, 0.010, "stahl", 6)
    stage.hulls.append([Vector((math.cos(k / 8 * math.tau) * 0.165, math.sin(k / 8 * math.tau) * 0.165, z)) for k in range(8) for z in (0, 0.62)])
    pp.finish(stage)


def hay_bale() -> None:
    stage = bs.Stage("hay_bale")
    pp.straw_bale(stage.part, (0.95, 0.48, 0.42), NONE, random.Random(85), wisps=70)
    stage.box((-0.47, -0.23, 0), (0.47, 0.23, 0.42))
    pp.finish(stage)


def mailbox() -> None:
    rng = random.Random(86)
    stage = bs.Stage("mailbox")
    part, paint = stage.part, pp.METAL_GREEN
    for k, (x, y) in enumerate(((-0.075, 0.07), (0.075, 0.075), (-0.07, -0.075), (0.08, -0.07))):
        ms.slab(part, (0.15, 0.15, 0.13), at(x, y, 0.065), rng, 0.02, moss=0.5, color=hs.STONE, jitter=0.012)
    ms.slab(part, (0.24, 0.24, 0.11), at(0, 0, 0.185), rng, 0.02, moss=0.2, color=hs.STONE, jitter=0.012)
    hs.wood_beam(part, NONE, (0, 0, 0.18), (0, 0, 1.50), (0.095, 0.095), WARM, rng, Vector((0, 1, 0)), 0.014, 2)
    pp.shape(part, at(0, 0.0, 1.50), [(-0.047, 0), (0.047, 0), (0, 0.05)], 0.094, "wood_end", tile=0.2)
    # Blechkasten mit gewölbtem Dach, sitzt vor dem Pfosten
    low, high, half, y0, y1 = 0.80, 1.20, 0.17, 0.05, 0.27
    arch = [(half * math.cos(a), high + 0.12 * math.sin(a)) for a in [math.pi * k / 8 for k in range(9)]]
    outline = [(-half, low), (half, low)] + arch
    pp.shape(part, at(0, (y0 + y1) / 2, 0) @ hs.wall_frame("front", 0).to_3x3().to_4x4(), outline, y1 - y0, "plaster", paint)
    roof = [Vector((x * 1.14, 0, z + 0.012)) for x, z in [(half, high - 0.04)] + arch + [(-half, high - 0.04)]]
    pp.surface(part, [[p + Vector((0, y, 0)) for p in roof] for y in (y1 + 0.035, y0 - 0.02)], "plaster", 0.8, tuple(c * 1.1 for c in paint))
    pp.surface(part, [[p + Vector((0, y, -0.012)) for p in roof] for y in (y1 + 0.035, y0 - 0.02)], "plaster", 0.8, tuple(c * 0.5 for c in paint), flip=True)
    front = [p + Vector((0, y1 + 0.035, 0)) for p in roof]
    pp.surface(part, [front, [p - Vector((0, 0, 0.014)) for p in front]], "plaster", 0.8, tuple(c * 0.7 for c in paint), flip=False)
    face = y1 + 0.006
    hs.box(part, (0.22, 0.006, 0.05), at(0, face, 1.125), WARM, rng, "stoff_schwarz")
    pp.painted_box(part, (0.25, 0.012, 0.055), at(0, face + 0.025, 1.165) @ ms.Matrix.Rotation(0.6, 4, "X"), tuple(c * 1.15 for c in paint))
    pp.painted_box(part, (0.25, 0.010, 0.21), at(0, face, 0.955), tuple(c * 1.1 for c in paint))
    hs.pipe(part, [Vector((0.085, face, 0.955)), Vector((0.085, face + 0.012, 0.955))], 0.020, "messing", 8)
    hs.box(part, (0.007, 0.004, 0.018), at(0.085, face + 0.014, 0.952), WARM, rng, "stoff_schwarz")
    for z in (0.89, 1.02):
        hs.box(part, (0.05, 0.014, 0.03), at(-0.125, face, z), WARM, rng, "eisen")
    for x in (-0.155, 0.155):
        for z in (0.815, 1.20):
            cs.bolt(part, (x, y1, z), (0, 1, 0), 0.009)
    for z in (0.90, 1.12):
        hs.box(part, (0.20, 0.104, 0.035), at(0, 0.0, z), WARM, rng, "eisen")
    ps.crossed(part, ["meadow_a", "meadow_b"], 2, 0.32, 0.02, 0.5, turn=0.4, at=Vector((0.17, 0.10, 0)))
    ps.crossed(part, ["meadow_a"], 2, 0.28, 0.02, 0.5, turn=1.4, at=Vector((-0.18, 0.02, 0)))
    stage.box((-0.16, -0.16, 0), (0.16, 0.16, 0.24))
    stage.box((-0.18, -0.06, 0.8), (0.18, 0.28, 1.32))
    pp.finish(stage)


for make in (barrel, bucket, sack, milk_can, hay_bale, mailbox):
    mx.new_scene()
    make()
