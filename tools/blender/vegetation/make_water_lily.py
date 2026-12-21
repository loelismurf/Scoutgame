# Seerose (Auftrag 3, Bild documentation/grafik/bilder/vegetation/water_lily_concept.png).
# Blätter flach auf dem Wasser (Ursprung = Wasseroberfläche), darüber eine Blüte aus gekreuzten Karten.
#
# Ausführen: python tools/blender/build_models.py water_lily --import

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
NAME: str = "water_lily"
WIDTH: float = 1.7              # Breite der ganzen Blattgruppe
STRETCH: float = 2.1            # das Bild zeigt die Blätter schräg von oben – so werden sie wieder rund
FLOWER_AT: tuple[float, float] = (0.24, 0.06)
FLOWER_SIZE: float = 0.42


def build() -> None:
    mx.new_scene()
    part = ms.Part()
    depth = WIDTH * STRETCH
    start = Vector((0, -depth * 0.22, 0.015))
    ms.leaf_card(part, "lily_top", [start, start + Vector((0, depth, 0))], Vector((1, 0, 0)), WIDTH, lambda _p: ps.UP,
                 sway=(0.05, 0.05), shade=(1.0, 1.0))
    ps.crossed(part, ["lily_flower"], 3, FLOWER_SIZE, sink=0.0, sway=0.05, shade=(0.95, 1.05), at=Vector((*FLOWER_AT, 0.0)), bend=0.0)
    part.build("WaterLily")
    mx.export_model(NAME, AREA)


build()
