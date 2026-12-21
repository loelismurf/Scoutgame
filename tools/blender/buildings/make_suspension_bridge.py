# Hängebrücke aus Seil und Brettern, in Stücken für jede Länge
# (Auftrag 6, Bild documentation/grafik/bilder/bauten/suspension_bridge_concept.png).
# scripts/coop/rope_bridge.gd legt die Stücke zwischen den beiden Ufern aus. Die Brücke läuft entlang X:
#   suspension_bridge_anchor    zwei Pfosten mit Querholz (steht an jedem Ufer)
#   suspension_bridge_section   ein Brett mit Knotenseilen und Handläufen, SECTION Meter lang, Ursprung = Mitte des Bretts
#   suspension_bridge_ropes     nur die Seile: Übergang vom letzten Brett zum Pfosten
#
# Ausführen: python tools/blender/build_models.py suspension_bridge --import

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

SECTION: float = 0.42           # wie PLANK_GAP in rope_bridge.gd
HALF_WIDTH: float = 0.62        # Handlauf von der Mitte
RAIL_HEIGHT: float = 0.92
MIDDLE_HEIGHT: float = 0.50
POST_Y: float = 0.65
POST_HEIGHT: float = 1.95
END_LENGTH: float = 0.60        # Lücke zwischen letztem Brett und Pfosten


def rails(part: ms.Part, half: float) -> None:
    for side in (-1, 1):
        for height, radius in ((RAIL_HEIGHT, 0.022), (MIDDLE_HEIGHT, 0.014)):
            cs.rope(part, [(-half, side * HALF_WIDTH, height), (half, side * HALF_WIDTH, height)], radius, 6)


def section(part: ms.Part, rng: random.Random) -> None:
    cs.beam(part, (0, -0.62, 0), (0, 0.62, 0), (0.34, 0.055), rng, Vector((0, 0, 1)), strips=(1,), segments=3, wobble=0.004)
    rails(part, SECTION / 2 + 0.012)
    for side in (-1, 1):
        y = side * HALF_WIDTH
        cs.rope(part, [(0, y * 0.97, 0.02), (0, y, MIDDLE_HEIGHT), (0, y, RAIL_HEIGHT)], 0.010, 5)
        cs.wrap(part, (0, y, RAIL_HEIGHT), (1, 0, 0), 0.024, 2, 0.009)
        cs.wrap(part, (0, y, MIDDLE_HEIGHT), (1, 0, 0), 0.016, 1, 0.009)
        cs.wrap(part, (0, y * 0.95, 0.0), (0, 1, 0), 0.034, 2, 0.010, 4.6)


def anchor(part: ms.Part, rng: random.Random) -> None:
    for side in (-1, 1):
        y = side * POST_Y
        cs.log(part, (0, y, 0), (0, y, POST_HEIGHT), 0.13, rng, 12, foot=0.35)
        cs.wrap(part, (0, y, 0.35 + RAIL_HEIGHT), (0, 0, 1), 0.132, 4, 0.018)
        cs.wrap(part, (0, y, 0.35 + MIDDLE_HEIGHT), (0, 0, 1), 0.132, 3, 0.018)
        cs.cross(part, (0, y, POST_HEIGHT - 0.20), (0, 0, 1), (0, 1, 0), 0.23, 0.135, 3, 0.017)
    cs.log(part, (0, -POST_Y - 0.10, POST_HEIGHT - 0.20), (0, POST_Y + 0.10, POST_HEIGHT - 0.20), 0.085, rng, 10)


def end_ropes(part: ms.Part, rng: random.Random) -> None:
    rails(part, END_LENGTH / 2)


for index, (name, builder) in enumerate((("anchor", anchor), ("section", section), ("ropes", end_ropes))):
    mx.new_scene()
    shape = ms.Part()
    builder(shape, random.Random(74 + index))
    shape.build("Model", smooth_angle=45.0)
    mx.export_model(f"suspension_bridge_{name}", AREA)
