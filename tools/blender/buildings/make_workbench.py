# Werkbank mit Schraubstock, Hobel, Holzhammer und Brettern
# (Auftrag 6, Bild documentation/grafik/bilder/bauten/workbench_concept.png). Kollision in scenes/interactables/workbench.tscn.
#
# Ausführen: python tools/blender/build_models.py workbench --import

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

LENGTH: float = 2.0
DEPTH: float = 0.8
HEIGHT: float = 0.9
TOP: float = 0.11               # Dicke der Platte
LEG: float = 0.13
LEG_X: float = 0.80
LEG_Y: float = 0.28


def frame(part: ms.Part, rng: random.Random) -> None:
    count = 5
    for i in range(count):
        y = (i + 0.5) * DEPTH / count - DEPTH / 2
        cs.beam(part, (-LENGTH / 2, y, HEIGHT - TOP / 2), (LENGTH / 2 + rng.uniform(-0.01, 0.0), y, HEIGHT - TOP / 2),
                (DEPTH / count - 0.008, TOP), rng, Vector((0, 0, 1)), segments=4, wobble=0.004)
    under = HEIGHT - TOP
    for x in (-LEG_X, LEG_X):
        for y in (-LEG_Y, LEG_Y):
            cs.beam(part, (x, y, 0), (x, y, under), (LEG, LEG), rng, chamfer=0.016, segments=6, wobble=0.003)
            for z in (0.24, 0.60):
                cs.bolt(part, (x, y + math.copysign(LEG / 2, y), z), (0, y, 0))
                cs.bolt(part, (x + math.copysign(LEG / 2, x), y, z), (x, 0, 0))
        cs.beam(part, (x, -DEPTH / 2 + 0.05, under - 0.05), (x, DEPTH / 2 - 0.05, under - 0.05), (0.10, 0.09), rng, Vector((1, 0, 0)))
        cs.beam(part, (x, -LEG_Y, 0.24), (x, LEG_Y, 0.24), (0.11, 0.06), rng, Vector((1, 0, 0)))
    for y in (-LEG_Y, LEG_Y):
        cs.beam(part, (-LEG_X, y, 0.24), (LEG_X, y, 0.24), (0.12, 0.07), rng, segments=3, wobble=0.004)
        for side in (-1, 1):
            cs.beam(part, (side * (LEG_X - 0.03), y, 0.46), (side * (LEG_X - 0.36), y, under), (0.09, 0.06), rng)
    cs.moss(part, 0.16)


def vise(part: ms.Part, rng: random.Random) -> None:
    """Schraubstock an der linken Vorderkante (von vorne gesehen; vorne ist +Y, links also +X)."""
    x, y, z = 0.72, DEPTH / 2, HEIGHT - 0.10
    for side in (-1, 1):
        cs.beam(part, (x + side * 0.13, y + 0.05, z - 0.10), (x + side * 0.13, y + 0.05, z + 0.09), (0.10, 0.10), rng, chamfer=0.01)
        ms.solid(part, (0.022, 0.115, 0.22), Matrix.Translation((x + side * 0.195, y + 0.055, z)), "eisen")
        for dz in (-0.07, 0.07):
            cs.bolt(part, (x + side * 0.206, y + 0.055, z + dz), (side, 0, 0), 0.014)
    ms.solid(part, (0.40, 0.03, 0.03), Matrix.Translation((x, y + 0.03, z + 0.05)), "eisen")
    spindle = [Vector((x - 0.09 + 0.02 * i, y + 0.06, z)) for i in range(10)]
    metal = ms.Part()
    ms.tube(metal, spindle, [0.026 if i % 2 else 0.017 for i in range(10)], 8, mx.PALETTE_MATERIAL_NAME)
    ms.tube(metal, [Vector((x - 0.17, y + 0.13, z - 0.13)), Vector((x + 0.17, y + 0.13, z - 0.13))], [0.012] * 2, 6, mx.PALETTE_MATERIAL_NAME)
    ms.tube(metal, [Vector((x, y + 0.02, z - 0.13)), Vector((x, y + 0.16, z - 0.13))], [0.024, 0.024], 8, mx.PALETTE_MATERIAL_NAME, caps=("", mx.PALETTE_MATERIAL_NAME))
    cs.iron(part, metal)
    for side in (-1, 1):
        ms.solid(part, (0.036, 0.036, 0.036), Matrix.Translation((x + side * 0.18, y + 0.13, z - 0.13)) @ Matrix.Rotation(0.78, 4, "Y"), "eisen")


def tools(part: ms.Part, rng: random.Random) -> None:
    top = HEIGHT
    # Holzhammer
    cs.log(part, (0.62, 0.06, top + 0.075), (0.62, -0.12, top + 0.075), 0.075, rng, 12)
    cs.log(part, (0.58, -0.03, top + 0.07), (0.24, 0.02, top + 0.022), 0.02, rng, 8)
    # Hobel
    turn = Matrix.Translation((-0.05, 0.06, top)) @ Matrix.Rotation(0.12, 4, "Z")
    ms.board(part, (0.075, 0.07, 0.38), turn @ ms.lying_x(0, 0, 0.035, 0.38) @ Matrix.Rotation(math.pi / 2, 4, "Z"), 2, rng, color=(0.9, 0.72, 0.55))
    ms.solid(part, (0.012, 0.055, 0.17), turn @ Matrix.Translation((0.0, 0, 0.12)) @ Matrix.Rotation(math.radians(-35), 4, "Y"), "stahl")
    ms.board(part, (0.055, 0.03, 0.13), turn @ Matrix.Translation((-0.10, 0, 0.06)) @ Matrix.Rotation(math.radians(-18), 4, "Y"), 0, rng, color=(0.9, 0.72, 0.55))
    cs.log(part, turn @ Vector((0.13, 0, 0.06)), turn @ Vector((0.13, 0, 0.125)), 0.024, rng, 8)
    # Brettstapel
    for x, y, z, angle in ((-0.62, -0.10, 0.0, 0.04), (-0.64, 0.05, 0.0, -0.02), (-0.60, 0.17, 0.0, 0.05), (-0.62, 0.02, 0.05, -0.12)):
        place = Matrix.Translation((x, y, top + z + 0.025)) @ Matrix.Rotation(angle, 4, "Z")
        ms.board(part, (0.10, 0.048, 0.46), place @ ms.lying_x(0, 0, 0, 0.46) @ Matrix.Rotation(math.pi / 2, 4, "Z"), rng.choice((0, 2, 4)), rng,
                 chamfer=0.006, color=(1.0, 0.98, 0.95), material="planks_fresh")


mx.new_scene()
bench = ms.Part()
numbers = random.Random(61)
frame(bench, numbers)
vise(bench, numbers)
tools(bench, numbers)
bench.build("Model", smooth_angle=35.0)
mx.export_model("workbench", AREA)
