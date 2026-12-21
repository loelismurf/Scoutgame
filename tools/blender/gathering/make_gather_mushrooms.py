# Speisepilze (Auftrag 4, Bild documentation/grafik/bilder/sammeln/gather_mushrooms_concept.png).
# Ein Steinpilz und vier Eierschwämme im Moos. Beim Sammeln bleibt das Moos.
#
# Objekte jeder Sammelstelle (scripts/world/gather_point.gd schaltet sie um):
#   Full      nur sichtbar, wenn es etwas zu sammeln gibt
#   Depleted  nur sichtbar, wenn abgesammelt ist
#   Base      immer sichtbar
#
# Ausführen: python tools/blender/build_models.py gather_mushrooms --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Vector  # noqa: E402

AREA: str = "gathering"
SEED: int = 11
NAME: str = "gather_mushrooms"
PORCINI: ms.Color = (0.62, 0.36, 0.22)
YELLOW: ms.Color = (1.0, 0.72, 0.22)
# Eierschwämme: (x, y, Höhe, Radius)
CHANTERELLES: list[tuple] = [(-0.12, 0.02, 0.12, 0.060), (-0.045, 0.085, 0.075, 0.042), (0.13, 0.07, 0.085, 0.044), (0.03, 0.12, 0.045, 0.028)]


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    base, full = ms.Part(), ms.Part()
    for x, y, radius, height in ((0.0, 0.0, 0.20, 0.045), (0.11, 0.03, 0.14, 0.035), (-0.12, 0.02, 0.14, 0.035)):
        ps.cushion(base, Vector((x, y, -0.015)), radius, height, rng)
    ps.crossed(base, ["fern"], 2, 0.24, sway=0.3, at=Vector((-0.06, -0.12, 0.0)))
    ps.crossed(base, ["grass"], 2, 0.16, sway=0.4, at=Vector((0.15, -0.09, 0.0)))
    ps.mushroom(full, Vector((0.05, 0.0, 0.02)), 0.095, 0.072, PORCINI, 12, stem=0.48)
    for x, y, height, radius in CHANTERELLES:
        ps.chanterelle(full, Vector((x, y, 0.025)), height, radius, YELLOW, rng)
    base.build("Base")
    full.build("Full", smooth_angle=60.0)
    mx.export_model(NAME, AREA)


build()
