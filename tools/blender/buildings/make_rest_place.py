# Picknicktisch mit angebauten Bänken und Unterstand für Wandernde
# (Auftrag 6, Bilder documentation/grafik/bilder/bauten/picnic_table_concept.png und shelter_concept.png).
# Kollision in scenes/buildings/camp/. Der Unterstand ist nach +Y offen (in Godot −Z).
#
# Ausführen: python tools/blender/build_models.py rest_place --import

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

# --- Picknicktisch
TABLE_LENGTH: float = 2.0
TABLE_TOP: float = 0.76
SEAT_TOP: float = 0.45
SEAT_Y: float = 0.72

# --- Unterstand
SHELTER_HALF: float = 1.35      # Pfosten von der Mitte
FRONT_Y: float = 0.85
BACK_Y: float = -0.80
FRONT_TOP: float = 2.38
BACK_TOP: float = 1.78


def picnic_table(part: ms.Part, rng: random.Random) -> None:
    half, up = TABLE_LENGTH / 2, Vector((0, 0, 1))
    for i in range(6):
        y = (i + 0.5) / 6 * 0.80 - 0.40
        cs.beam(part, (-half, y, TABLE_TOP - 0.035), (half + rng.uniform(-0.012, 0), y, TABLE_TOP - 0.035), (0.122, 0.07), rng, up, segments=4, wobble=0.004)
    for side in (-1, 1):
        for i in range(2):
            y = side * (SEAT_Y + (i - 0.5) * 0.148)
            cs.beam(part, (-half, y, SEAT_TOP - 0.03), (half + rng.uniform(-0.012, 0), y, SEAT_TOP - 0.03), (0.136, 0.06), rng, up, segments=4, wobble=0.004)
    for x in (-0.68, 0.68):
        out = math.copysign(1.0, x)
        cs.beam(part, (x, -0.38, TABLE_TOP - 0.115), (x, 0.38, TABLE_TOP - 0.115), (0.09, 0.07), rng, Vector((1, 0, 0)))
        cs.beam(part, (x, -0.86, SEAT_TOP - 0.105), (x, 0.86, SEAT_TOP - 0.105), (0.09, 0.07), rng, Vector((1, 0, 0)))
        for side in (-1, 1):
            foot, head = Vector((x + out * 0.07, side * 0.66, -0.02)), Vector((x + out * 0.07, side * 0.24, TABLE_TOP - 0.07))
            cs.beam(part, foot, head, (0.11, 0.07), rng, Vector((1, 0, 0)), segments=6, wobble=0.003)
            for z in (SEAT_TOP - 0.105, TABLE_TOP - 0.115):
                y = foot.y + (head.y - foot.y) * z / head.z
                cs.bolt(part, (x + out * 0.105, y, z), (out, 0, 0), 0.02)
    cs.beam(part, (-0.70, 0, SEAT_TOP - 0.105), (0.70, 0, SEAT_TOP - 0.105), (0.10, 0.06), rng)
    cs.moss(part, 0.16)
    for point in part.points:   # schräge Füsse eben auf den Boden stellen
        point.z = max(point.z, 0.0)


def shelter(part: ms.Part, rng: random.Random) -> None:
    for x in (-SHELTER_HALF, SHELTER_HALF):
        side = math.copysign(1.0, x)
        cs.log(part, (x, FRONT_Y, 0), (x, FRONT_Y, FRONT_TOP - 0.08), 0.095, rng, 11, foot=0.35)
        cs.log(part, (x, BACK_Y + 0.12, 0), (x, BACK_Y + 0.12, BACK_TOP), 0.075, rng, 9, foot=0.3)
        cs.log(part, (x - side * 0.04, FRONT_Y, 1.78), (x - side * 0.50, FRONT_Y, FRONT_TOP - 0.16), 0.055, rng, 8)
        cs.log(part, (x, FRONT_Y - 0.03, 1.72), (x, FRONT_Y - 0.50, FRONT_TOP - 0.30), 0.055, rng, 8)
        cs.log(part, (x, FRONT_Y + 0.30, FRONT_TOP + 0.045), (x, BACK_Y - 0.18, BACK_TOP - 0.035), 0.075, rng, 9)
        for z in (1.86, FRONT_TOP - 0.13):
            cs.bolt(part, (x, FRONT_Y + 0.094, z), (0, 1, 0), 0.026)
    cs.log(part, (-SHELTER_HALF - 0.18, FRONT_Y, FRONT_TOP - 0.14), (SHELTER_HALF + 0.18, FRONT_Y, FRONT_TOP - 0.14), 0.085, rng, 10)
    count = 9                   # Rückwand aus liegenden Rundhölzern
    height = BACK_TOP / count
    first = len(part.points)
    for i in range(count):
        z = (i + 0.5) * height
        shift, shade = rng.uniform(-0.03, 0.03), rng.uniform(0.50, 0.80)
        path = [Vector((x + shift, BACK_Y, z)) for x in (-1.46, -0.5, 0.5, 1.46)]
        ms.tube(part, path, [height * 0.52] * 4, 9, "log_peeled", tile=1.6, repeat=2,
                colors=[(shade, shade * 0.90, shade * 0.80)] * 4, caps=("wood_end", "wood_end"))
    cs.moss(part, 0.24, first)
    boards = 12                 # Dachbretter von vorne nach hinten
    run = BACK_Y - 0.32 - (FRONT_Y + 0.42)
    slope = Vector((0, run, run * (FRONT_TOP - BACK_TOP) / (FRONT_Y - BACK_Y)))
    normal = Vector((0, slope.z, -slope.y)).normalized()
    for i in range(boards):
        x = ((i + 0.5) / boards - 0.5) * 3.1
        start = Vector((x, FRONT_Y + 0.42 + rng.uniform(-0.02, 0.02), FRONT_TOP + 0.20)) + normal * (0.012 if i % 2 else 0.0)
        cs.beam(part, start, start + slope, (3.1 / boards - 0.004, 0.045), rng, normal, strips=(0, 1, 2, 3, 4, 5), segments=3, wobble=0.004)
    for i in range(2):          # Bank vor der Rückwand
        y = BACK_Y + 0.27 + i * 0.19
        cs.beam(part, (-1.0, y, 0.45), (1.0, y, 0.45), (0.182, 0.06), rng, Vector((0, 0, 1)), segments=3, wobble=0.004)
    for x in (-0.78, 0.78):
        cs.log(part, (x, BACK_Y + 0.36, 0), (x, BACK_Y + 0.36, 0.42), 0.10, rng, 10, foot=0.15)


for name, builder, seed in (("picnic_table", picnic_table, 72), ("shelter", shelter, 73)):
    mx.new_scene()
    shape = ms.Part()
    builder(shape, random.Random(seed))
    shape.build("Model", smooth_angle=40.0)
    mx.export_model(name, AREA)
