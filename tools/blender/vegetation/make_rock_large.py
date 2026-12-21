# Findling (Auftrag 3, Bild documentation/grafik/bilder/vegetation/rock_large_concept.png).
# Grosser Felsblock mit Flechten und Moos, 2,5 m hoch.
#
# Ausführen: python tools/blender/build_models.py rock_large --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Matrix  # noqa: E402

AREA: str = "vegetation"
NAME: str = "rock_large"
SEED: int = 33
SIZE: tuple[float, float, float] = (3.1, 2.4, 2.75)     # davon stecken 25 cm im Boden
SECOND: tuple[float, float, float] = (1.5, 1.3, 1.2)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ms.stone(part, SIZE, Matrix.Translation((0, 0, SIZE[2] / 2 - 0.25)), rng, detail=3, cuts=18, tile=1.8, moss=1.0)
    ms.stone(part, SECOND, Matrix.Translation((1.35, 0.55, 0.32)), rng, detail=2, cuts=14, tile=1.6, moss=0.8, color=(0.9, 0.9, 0.9))
    rock = part.build("RockLarge", smooth_angle=24.0)
    shape = rock.copy()                     # Kollision: konvexe Hülle in der Form des Steins
    shape.data = rock.data.copy()
    shape.name = "Rock" + mx.CONVEX_COLLISION_SUFFIX
    rock.users_collection[0].objects.link(shape)
    mx.export_model(NAME, AREA)


build()
