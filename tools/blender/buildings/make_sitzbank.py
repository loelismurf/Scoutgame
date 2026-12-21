# Sitzbank aus einem halbierten Stamm auf zwei Rugeln
# (Stil-Test, Bild documentation/grafik/bilder/stiltest/sitzbank_concept.png).
#
# Ausführen: python tools/blender/build_models.py sitzbank --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

NAME: str = "sitzbank"
AREA: str = "buildings"

LENGTH: float = 1.8
DEPTH: float = 0.46
SEAT_HEIGHT: float = 0.47       # Oberkante (Sitzhöhe nach Produktionsstandard 0,45 m)
SEAT_THICKNESS: float = 0.17
LOG_RADIUS: float = 0.165
LOG_OFFSET: float = 0.60        # Abstand der Rugel von der Mitte
SEED: int = 2


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    # Zwei breite Hälften nebeneinander: der Riss in der Mitte ist im Bild gut zu sehen.
    seat_z = SEAT_HEIGHT - SEAT_THICKNESS / 2
    for side, strip in ((-1, 2), (1, 0)):
        lying = ms.lying_x(0.0, side * DEPTH / 4, seat_z, LENGTH) @ Matrix.Rotation(math.pi / 2, 4, "Z")
        ms.board(part, (DEPTH / 2 - 0.004, SEAT_THICKNESS, LENGTH), lying, strip, rng, chamfer=0.03, segments=6,
                 wobble=0.008, end_material="wood_end")
    half = DEPTH / 2 + 0.02
    for x in (-LOG_OFFSET, LOG_OFFSET):
        ms.tube(part, [Vector((x, -half, LOG_RADIUS - 0.015)), Vector((x, half, LOG_RADIUS - 0.015))],
                [LOG_RADIUS, LOG_RADIUS], 12, "bark_fir", tile=0.8, repeat=1, colors=[(1.15, 1.12, 1.1)] * 2,
                caps=("wood_end", "wood_end"), bumps=0.05, rng=rng)
    part.build("Bench")
    mx.export_model(NAME, AREA)


build()
