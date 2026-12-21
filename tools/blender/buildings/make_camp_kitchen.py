# Lagerküche: Dreibein mit Kessel über der Feuerstelle, Abwaschtrog links, Rüsttisch rechts
# (Auftrag 6, Bild documentation/grafik/bilder/bauten/camp_kitchen_concept.png).
# Kollision in scenes/interactables/task_camp_kitchen.tscn. Von vorne (+Y) gesehen liegt der Trog links, also bei +X.
#
# Ausführen: python tools/blender/build_models.py camp_kitchen --import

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

APEX: float = 2.25              # Höhe, in der die drei Stangen zusammenkommen
SPREAD: float = 0.80            # Abstand der Füsse von der Mitte
TUB_X: float = 1.50
TABLE_X: float = -1.50
HALF_DEPTH: float = 0.36


def tripod(part: ms.Part, rng: random.Random) -> None:
    top = Vector((0, 0, APEX))
    for foot in (Vector((SPREAD, 0.12, 0)), Vector((-SPREAD, 0.12, 0)), Vector((0, -0.75, 0))):
        direction = (top - foot).normalized()
        shift = Vector((foot.x * 0.10, foot.y * 0.10, 0))
        cs.log(part, foot, top + shift + direction * 0.22, 0.065, rng, 10, foot=0.25)
    cs.wrap(part, top - Vector((0, 0, 0.04)), (0, 0, 1), 0.145, 5, 0.015)
    cs.cross(part, top - Vector((0, 0.0, 0.04)), (0, 0, 1), (1, 0, 0), 0.17, 0.14, 2, 0.014)
    cs.log(part, (-1.95, 0.20, 0.30), (1.95, 0.20, 0.30), 0.055, rng, 10)
    for side in (-1, 1):
        x = side * SPREAD * (1.0 - 0.30 / APEX)
        cs.cross(part, (x, 0.16, 0.30), (1, 0, 0), (-side * 0.36, 0, 1), 0.13, 0.12, 3, 0.012)


def kettle(part: ms.Part) -> None:
    """Gusseiserner Kessel mit Deckel, Henkel und Kette."""
    pot = ms.Part()
    material = mx.PALETTE_MATERIAL_NAME
    outline = [(0.02, 0.62), (0.15, 0.63), (0.215, 0.70), (0.235, 0.79), (0.215, 0.88), (0.18, 0.93), (0.195, 0.95), (0.185, 0.965),
               (0.10, 0.995), (0.025, 1.005), (0.022, 1.03), (0.03, 1.045), (0.004, 1.055)]
    ms.tube(pot, [Vector((0, 0, z)) for _r, z in outline], [r for r, _z in outline], 14, material)
    bail = [Vector((math.cos(a) * 0.21, 0, 0.92 + math.sin(a) * 0.30)) for a in [math.pi * k / 10 for k in range(11)]]
    ms.tube(pot, bail, [0.010] * 11, 5, material)
    links = 9
    for i in range(links):      # Kette bis zum Dreibein
        z = 1.25 + (APEX - 0.20 - 1.25) * i / (links - 1)
        flat = Vector((0.020, 0, 0)) if i % 2 else Vector((0, 0.020, 0))
        ring = [Vector((0, 0, z)) + flat * math.cos(k / 6 * math.tau) + Vector((0, 0, 0.062)) * math.sin(k / 6 * math.tau) for k in range(7)]
        ms.tube(pot, ring, [0.008] * 7, 4, material)
    cs.iron(part, pot, "stoff_schwarz")


def fireplace(part: ms.Part, rng: random.Random) -> None:
    for k in range(9):
        angle = k / 9 * math.tau + rng.uniform(-0.08, 0.08)
        size = (rng.uniform(0.20, 0.26), rng.uniform(0.16, 0.20), rng.uniform(0.13, 0.17))
        place = Matrix.Translation((math.cos(angle) * 0.42, math.sin(angle) * 0.42 - 0.10, size[2] * 0.42)) @ Matrix.Rotation(angle + math.pi / 2, 4, "Z")
        ms.stone(part, size, place, rng, detail=1, cuts=7, color=(0.92, 0.9, 0.88))
    for k in range(5):
        angle = k / 5 * math.tau + 0.3
        out = Vector((math.cos(angle), math.sin(angle), 0))
        ms.tube(part, [out * 0.27 + Vector((0, -0.10, 0.04)), Vector((0, -0.10, 0.20)) + out * 0.02], [0.038, 0.034], 7, "bark_fir", tile=0.6,
                colors=[(0.9, 0.85, 0.8), (0.25, 0.22, 0.2)], caps=("wood_end", "wood_end"))


def posts(part: ms.Part, rng: random.Random, x: float, half: float, height: float) -> None:
    for dx in (-half, half):
        for y in (-HALF_DEPTH, HALF_DEPTH):
            cs.log(part, (x + dx, y, 0), (x + dx, y, height), 0.055, rng, 9, foot=0.2)
            for z in (0.30, height - 0.12):
                cs.bolt(part, (x + dx, y + math.copysign(0.053, y), z), (0, y, 0), 0.02)
        cs.log(part, (x + dx, -HALF_DEPTH, 0.45), (x + dx, HALF_DEPTH, 0.45), 0.038, rng, 8)


def wash_station(part: ms.Part, rng: random.Random) -> None:
    half, rim = 0.42, 0.86
    posts(part, rng, TUB_X, half, 1.0)
    for y in (-HALF_DEPTH, HALF_DEPTH):
        cs.log(part, (TUB_X - half - 0.08, y * 0.86, 0.52), (TUB_X + half + 0.08, y * 0.86, 0.52), 0.04, rng, 8)
        cs.log(part, (TUB_X - half - 0.08, y * 1.10, 0.80), (TUB_X + half + 0.08, y * 1.10, 0.80), 0.036, rng, 8)

    def outline(x: float, y: float, z: float) -> list[Vector]:
        return [Vector((TUB_X + a * x, b * y, z)) for a, b in ((-1, -0.8), (-0.85, -1), (0.85, -1), (1, -0.8), (1, 0.8), (0.85, 1), (-0.85, 1), (-1, 0.8))]
    # Blechtrog: aussen, Rand, innen, Wasser
    layers = [outline(0.28, 0.21, 0.56), outline(0.35, 0.28, rim), outline(0.385, 0.315, rim + 0.005), outline(0.385, 0.315, rim + 0.025),
              outline(0.34, 0.27, rim + 0.025), outline(0.31, 0.24, 0.76)]
    metal, water = mx.swatch_uv("blech"), mx.swatch_uv("wasser_flach")
    for low, high in zip(layers, layers[1:]):
        for k in range(8):
            n = (k + 1) % 8
            part.face([low[k], low[n], high[n], high[k]], [metal] * 4, mx.PALETTE_MATERIAL_NAME)
    part.face(list(reversed(layers[0])), [metal] * 8, mx.PALETTE_MATERIAL_NAME)
    part.face(layers[-1], [water] * 8, mx.PALETTE_MATERIAL_NAME)


def work_table(part: ms.Part, rng: random.Random) -> None:
    half, top = 0.44, 0.90
    posts(part, rng, TABLE_X, half, top - 0.03)
    count = 5
    for i in range(count):
        y = (i + 0.5) / count * 0.92 - 0.46
        cs.beam(part, (TABLE_X - 0.58, y, top), (TABLE_X + 0.58, y, top), (0.178, 0.05), rng, Vector((0, 0, 1)), segments=3, wobble=0.004)
        for x in (-half, half):
            if i in (0, count - 1):
                cs.bolt(part, (TABLE_X + x, y, top + 0.025), (0, 0, 1), 0.016)
    for i in range(6):          # Tablar
        x = TABLE_X + (i + 0.5) / 6 * 0.78 - 0.39
        cs.beam(part, (x, -HALF_DEPTH - 0.02, 0.50), (x, HALF_DEPTH + 0.02, 0.50), (0.122, 0.03), rng, Vector((0, 0, 1)))


mx.new_scene()
kitchen = ms.Part()
numbers = random.Random(67)
tripod(kitchen, numbers)
kettle(kitchen)
fireplace(kitchen, numbers)
wash_station(kitchen, numbers)
work_table(kitchen, numbers)
kitchen.build("Model", smooth_angle=45.0)
mx.export_model("camp_kitchen", AREA)
