# Feldstein mit Moos (Stil-Test, Bild documentation/grafik/bilder/stiltest/rock_small_concept.png).
# Gleiches Grundmass wie der frühere Platzhalter: Landmarken (Steinmann, Grenzstein …) stapeln diesen Stein.
#
# Ausführen: python tools/blender/build_models.py rock_small --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix  # noqa: E402

NAME: str = "rock_small"
AREA: str = "vegetation"

SIZE: tuple[float, float, float] = (1.5, 1.2, 0.72)
CENTER_HEIGHT: float = 0.19     # der Stein steckt teilweise im Boden
CHIP_SIZE: tuple[float, float, float] = (0.5, 0.6, 0.36)
MOSS: float = 0.9
SEED: int = 21


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ms.stone(part, SIZE, Matrix.Translation((0, 0, CENTER_HEIGHT)), rng, detail=3, cuts=16, moss=MOSS)
    ms.stone(part, CHIP_SIZE, Matrix.Translation((0.62, -0.34, 0.06)), rng, detail=2, cuts=12, color=(0.9, 0.9, 0.9))
    part.build("RockSmall", smooth_angle=22.0)
    mx.export_model(NAME, AREA)


build()
