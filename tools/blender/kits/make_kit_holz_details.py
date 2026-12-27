# Ergänzungen zum Bausatz «kit_holz»: Tür, Geländer, Leiter und Blumenkiste
# (Auftrag 5, Bild documentation/grafik/bilder/bausatz/kit_holz_details_style.png).
# Kollision in scenes/buildings/kits/kit_holz/*.tscn.
#
# Ausführen: python tools/blender/build_models.py kit_holz_details --import

import math
import random
import sys
from collections.abc import Callable
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "kits"
Builder = Callable[[ms.Part, random.Random], None]

WARM_STRIPS: tuple = (0, 2, 4)
GRAY_STRIPS: tuple = (1, 3, 5)
WOOD: ms.Color = (1.05, 0.95, 0.84)
DOOR_WIDTH: float = 1.16        # passt in die Öffnung von kit_holz_wall_door_2m (1,2 m)
DOOR_HEIGHT: float = 1.97       # steht auf dem 0,2 m hohen Boden kit_holz_floor_2x2


def tone(rng: random.Random, amount: float = 0.1) -> ms.Color:
    factor = rng.uniform(1.0 - amount, 1.0 + amount * 0.5)
    return tuple(c * factor for c in WOOD)


def door(part: ms.Part, rng: random.Random) -> None:
    """Türblatt aus Brettern mit Eisenbändern; Pivot an der Angel (links), Vorderseite +Y."""
    count = 6
    width = DOOR_WIDTH / count
    for i in range(count):
        ms.board(part, (width, 0.04, DOOR_HEIGHT), ms.upright((i + 0.5) * width, 0, 0), rng.choice(WARM_STRIPS), rng,
                 chamfer=0.007, color=tone(rng), segments=6)
    for z in (0.35, 1.62):      # Querleisten innen
        ms.board(part, (0.14, 0.03, DOOR_WIDTH - 0.1), ms.lying_x(DOOR_WIDTH / 2, -0.034, z, DOOR_WIDTH - 0.1), 2, rng, color=tone(rng))
    for z in (0.35, 1.62):      # Bänder mit Spitze und Angel aussen
        ms.solid(part, (0.74, 0.012, 0.055), Matrix.Translation((0.40, 0.026, z)), "eisen", tip=0.06)
        ms.solid(part, (0.035, 0.035, 0.18), Matrix.Translation((0.018, 0.03, z)), "eisen")
        ms.solid(part, (0.10, 0.012, 0.13), Matrix.Translation((0.70, 0.024, z)) @ Matrix.Rotation(math.radians(45), 4, "Y"), "eisen")
    ms.solid(part, (0.05, 0.012, 0.20), Matrix.Translation((1.06, 0.026, 0.98)), "eisen")
    ms.solid(part, (0.20, 0.022, 0.028), Matrix.Translation((1.0, 0.045, 1.0)), "eisen")
    ms.mossy_foot(part, 0.18, 0.35)
    ms.settle(part, center_x=False)


def railing(part: ms.Part, rng: random.Random) -> None:
    for x in (-0.93, 0.93):
        ms.post(part, 0.14, 1.0, x, 0, 0, rng, tone(rng), moss=0.5)
    for z, radius in ((0.86, 0.05), (0.45, 0.04)):
        ms.tube(part, [Vector((x, 0, z)) for x in (-0.93, -0.3, 0.3, 0.93)], [radius] * 4, 8, "log_peeled", tile=1.6, repeat=1,
                colors=[(0.92, 0.88, 0.84)] * 4)
    for x in (-0.93, 0.93):
        ms.solid(part, (0.035, 0.16, 0.035), Matrix.Translation((x, 0, 0.86)), "eisen")


def ladder(part: ms.Part, rng: random.Random) -> None:
    height, count = 3.0, 9
    for x in (-0.23, 0.23):
        ms.board(part, (0.06, 0.08, height), ms.upright(x, 0, 0), 0, rng, chamfer=0.012, color=tone(rng), segments=6, wobble=0.004)
    for i in range(count):
        z = 0.3 + 0.3 * i
        ms.tube(part, [Vector((-0.22, 0, z)), Vector((0.22, 0, z))], [0.024, 0.024], 7, "log_peeled", tile=1.0,
                colors=[(0.95, 0.9, 0.85)] * 2)
        for x in (-0.23, 0.23):
            ms.solid(part, (0.022, 0.092, 0.022), Matrix.Translation((x, 0, z)), "eisen")
    ms.mossy_foot(part, 0.3, 0.4)


def flower_box(part: ms.Part, rng: random.Random) -> None:
    """Blumenkiste 1 m auf zwei Konsolen. Hängt vor einem Fenster: Rückseite an die Wand, Oberkante unter das Sims."""
    low, high, depth = 0.10, 0.30, 0.22
    for side in (-1, 1):
        for row in range(2):
            ms.board(part, (0.10, 0.025, 1.0), ms.lying_x(0, side * (depth / 2 - 0.0125), low + 0.05 + 0.10 * row, 1.0),
                     rng.choice(GRAY_STRIPS), rng, chamfer=0.006, color=tone(rng))
        ms.board(part, (depth - 0.05, 0.025, high - low), Matrix.Translation((side * 0.485, 0, low)) @ Matrix.Rotation(math.pi / 2, 4, "Z"), 3, rng, chamfer=0.004, color=tone(rng))
        ms.board(part, (0.06, 0.16, low + 0.01), ms.upright(side * 0.34, -0.03, 0), 1, rng, chamfer=0.02, color=tone(rng))
    ms.solid(part, (0.96, depth - 0.05, 0.02), Matrix.Translation((0, 0, high - 0.03)), "erde")
    before = len(part.points)
    for i in range(6):          # Geranien in zwei Reihen
        place = Vector(((i % 3 - 1) * 0.27 + rng.uniform(-0.04, 0.04), -0.04 if i < 3 else 0.06, high - 0.02))
        ps.crossed(part, ["geraniums"], 1, rng.uniform(0.50, 0.60), 0.02, 0.4, turn=rng.uniform(-0.35, 0.35), at=place, bend=0.05 if i < 3 else -0.12)
    leaves = part.points[before:]
    middle = (min(p.y for p in leaves) + max(p.y for p in leaves)) / 2
    for point in leaves:        # die Blätter hängen vorne und hinten gleich weit über, sonst sässe das Teil neben seinem Pivot
        point.y -= middle


PARTS: dict[str, Builder] = {
    "door": door,
    "railing_2m": railing,
    "ladder_3m": ladder,
    "flower_box": flower_box,
}

for index, (name, build_part) in enumerate(PARTS.items()):
    mx.new_scene()
    shape = ms.Part()
    build_part(shape, random.Random(150 + index))
    shape.build("Model", smooth_angle=35.0)
    mx.export_model(f"kit_holz_{name}", AREA)
