# Moospolster (Auftrag 3, Bild documentation/grafik/bilder/vegetation/moss_patch_concept.png).
# Drei flache Kissen, die ineinander übergehen.
#
# Ausführen: python tools/blender/build_models.py moss_patch --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Vector  # noqa: E402

AREA: str = "vegetation"
NAME: str = "moss_patch"
SEED: int = 2
CUSHIONS: list[tuple] = [       # (x, y, Radius, Höhe)
    (0.0, 0.0, 0.48, 0.17), (0.42, 0.12, 0.34, 0.11), (-0.38, 0.16, 0.36, 0.12), (0.08, 0.38, 0.30, 0.08)]


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    for x, y, radius, height in CUSHIONS:
        ps.cushion(part, Vector((x, y, -0.02)), radius, height, rng)
    part.build("MossPatch", smooth_angle=80.0)
    mx.export_model(NAME, AREA)


build()
