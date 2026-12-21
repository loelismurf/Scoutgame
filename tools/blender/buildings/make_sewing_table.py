# Nähtisch mit Stoff, Schere, Garnspule und Nadelkissen
# (Auftrag 6, Bild documentation/grafik/bilder/bauten/sewing_table_concept.png). Kollision in scenes/buildings/naehtisch.tscn.
#
# Ausführen: python tools/blender/build_models.py sewing_table --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

LENGTH: float = 1.4
DEPTH: float = 0.7
TOP: float = 0.92               # Höhe der Tischfläche
LINEN: ms.Color = (0.66, 0.52, 0.34)
CUSHION: ms.Color = (0.20, 0.26, 0.07)


def table(part: ms.Part, rng: random.Random) -> None:
    up, x_axis = Vector((0, 0, 1)), Vector((1, 0, 0))
    half_x, half_y = LENGTH / 2 - 0.12, DEPTH / 2 - 0.10
    for x in (-half_x, half_x):
        for y in (-half_y, half_y):
            cs.beam(part, (x, y, 0), (x, y, TOP - 0.06), (0.13, 0.13), rng, chamfer=0.018, segments=4, wobble=0.003)
        for z in (0.30, 0.56):
            cs.beam(part, (x, -half_y, z), (x, half_y, z), (0.09, 0.05), rng, x_axis)
    for side in (-1, 1):
        for z in (TOP - 0.115, TOP - 0.215):    # Zarge aus zwei Brettern mit Schrauben
            cs.beam(part, (-half_x - 0.08, side * (half_y + 0.075), z), (half_x + 0.08, side * (half_y + 0.075), z), (0.097, 0.03), rng, segments=2)
            cs.beam(part, (side * (half_x + 0.075), -half_y - 0.06, z), (side * (half_x + 0.075), half_y + 0.06, z), (0.097, 0.03), rng, x_axis)
            for x in (-half_x, half_x):
                cs.bolt(part, (x, side * (half_y + 0.09), z), (0, side, 0), 0.022)
            for y in (-half_y, half_y):
                cs.bolt(part, (side * (half_x + 0.09), y, z), (side, 0, 0), 0.022)
        for x in (-1, 1):
            cs.beam(part, (x * (half_x - 0.04), side * half_y, 0.42), (x * (half_x - 0.36), side * half_y, TOP - 0.24), (0.08, 0.05), rng)
    cs.beam(part, (-half_x, 0, 0.34), (half_x, 0, 0.34), (0.10, 0.06), rng, segments=2)
    cs.moss(part, 0.16)
    for i in range(4):
        y = (i + 0.5) / 4 * DEPTH - DEPTH / 2
        cs.beam(part, (-LENGTH / 2, y, TOP - 0.03), (LENGTH / 2 - rng.uniform(0, 0.012), y, TOP - 0.03), (DEPTH / 4 - 0.004, 0.06), rng, up, segments=4, wobble=0.003)


def things(part: ms.Part, rng: random.Random) -> None:
    for i in range(4):                          # gefalteter Stoff, rechts (im Bild links)
        turn = Matrix.Translation((-0.43, 0.02, TOP + 0.018 + i * 0.030)) @ Matrix.Rotation(rng.uniform(-0.05, 0.05), 4, "Z")
        flat = turn @ ms.lying_x(0, 0, 0, 0.42) @ Matrix.Rotation(math.pi / 2, 4, "Z")
        shade = rng.uniform(0.86, 1.0)
        ms.board(part, (0.34 - i * 0.006, 0.030, 0.42), flat, 0, rng, chamfer=0.014, color=tuple(c * shade for c in LINEN), segments=4, wobble=0.004, material="cloth")
    metal = ms.Part()                           # Schere
    for side in (-1, 1):
        center = Vector((-0.085, side * 0.040 + 0.05, TOP + 0.010))
        cs.ring(metal, center, Vector((0.036, 0, 0)), Vector((0, 0.028, 0)), 0.007, 10, 5)
        ms.solid(part, (0.23, 0.020, 0.006), Matrix.Translation((0.060, 0.05 - side * 0.012, TOP + 0.010 + side * 0.003)) @ Matrix.Rotation(-side * 0.24, 4, "Z"), "eisen", tip=0.02)
    cs.iron(part, metal)
    spool = Vector((0.27, 0.04, TOP))           # Garnspule
    ms.tube(part, [spool + Vector((0, 0, z)) for z in (0.0, 0.018, 0.020, 0.150, 0.152, 0.170)], [0.055, 0.055, 0.02, 0.02, 0.055, 0.055], 12, "log_peeled", caps=("wood_end", "wood_end"))
    ms.tube(part, [spool + Vector((0, 0, z)) for z in (0.020, 0.030, 0.140, 0.150)], [0.030, 0.042, 0.042, 0.030], 12, "rope", tile=0.12, repeat=2, colors=[(1.5, 1.45, 1.35)] * 4)
    pillow = Vector((0.48, 0.02, TOP))          # Nadelkissen
    ms.tube(part, [pillow + Vector((0, 0, z)) for z in (0.0, 0.03, 0.065, 0.095, 0.115, 0.120)], [0.085, 0.115, 0.112, 0.085, 0.04, 0.004], 14, "cloth", tile=0.6, repeat=2, colors=[CUSHION] * 6)
    for x, y, height, swatch in ((-0.05, 0.02, 0.09, "stoff_rot"), (0.0, -0.02, 0.10, "stoff_weiss"), (0.05, 0.02, 0.08, "stoff_gelb")):
        foot = pillow + Vector((x, y, 0.09))
        head = foot + Vector((x * 0.25, 0, height))
        ms.solid(part, (0.004, 0.004, height), Matrix.Translation(foot.lerp(head, 0.5)), "eisen")
        ball = ms.Part()
        ms.tube(ball, [head + Vector((0, 0, z)) for z in (-0.014, -0.009, 0.0, 0.009, 0.014)], [0.002, 0.012, 0.015, 0.012, 0.002], 8, "rope")
        cs.iron(part, ball, swatch)


mx.new_scene()
shape = ms.Part()
table(shape, random.Random(61))
things(shape, random.Random(611))
shape.build("Model", smooth_angle=40.0)
mx.export_model("sewing_table", "buildings")
