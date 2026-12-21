# Pilzgruppe (Auftrag 3, Bild documentation/grafik/bilder/vegetation/mushroom_cluster_concept.png).
# Ein Fliegenpilz und drei kleine braune Pilze auf einem Moospolster.
#
# Ausführen: python tools/blender/build_models.py mushroom_cluster --import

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
NAME: str = "mushroom_cluster"
SEED: int = 5
RED: ms.Color = (1.0, 0.13, 0.08)
BROWN: ms.Color = (0.85, 0.50, 0.32)
PALE: ms.Color = (1.0, 0.95, 0.85)
SPOTS: int = 13


def add_spots(part: ms.Part, at: Vector, height: float, cap: float, rng: random.Random) -> None:
    for i in range(SPOTS):
        t = (i + 0.5) / SPOTS
        radius = cap * 0.92 * math.sqrt(t)
        out = ps.around(i * 2.39996)
        lift = 0.60 - 0.50 * (radius / cap) ** 2.2
        place = at + out * radius + ps.UP * (height + cap * lift)
        normal = (out * radius / cap * 1.1 + ps.UP * 0.8).normalized()
        size = cap * rng.uniform(0.07, 0.13)
        ms.tube(part, [place - normal * size * 0.3, place + normal * size * 0.45], [size, size * 0.55], 5, "bark_birch", tile=1.0, colors=[PALE] * 2,
                caps=("", "bark_birch"))


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ps.cushion(part, Vector((0, 0, -0.015)), 0.15, 0.03, rng)
    ps.mushroom(part, Vector((0, 0, 0)), 0.095, 0.075, RED, 12)
    add_spots(part, Vector((0, 0, 0)), 0.095, 0.075, rng)
    for x, y, height, cap in ((-0.095, 0.03, 0.05, 0.030), (0.085, 0.05, 0.042, 0.026), (-0.05, 0.09, 0.033, 0.024)):
        ps.mushroom(part, Vector((x, y, 0.005)), height, cap, BROWN, 8)
    part.build("MushroomCluster", smooth_angle=60.0)
    mx.export_model(NAME, AREA)


build()
