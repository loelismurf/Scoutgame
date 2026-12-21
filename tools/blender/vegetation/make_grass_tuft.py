# Grasbüschel (Stil-Test, Bild documentation/grafik/bilder/stiltest/grass_tuft_concept.png):
# drei gekreuzte Karten mit dem Grasbüschel aus dem Laub-Atlas. Bewusst sehr wenige Dreiecke – es gibt Tausende.
#
# Ausführen: python tools/blender/build_models.py grass_tuft --import

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Vector  # noqa: E402

NAME: str = "grass_tuft"
AREA: str = "vegetation"

HEIGHT: float = 0.55
WIDTH: float = 0.75
CARDS: int = 3
SINK: float = 0.03     # so tief steckt das Büschel im Boden (keine Lücke auf Hängen)


def build() -> None:
    mx.new_scene()
    part = ms.Part()
    up = Vector((0, 0, 1))  # wie der Boden beleuchtet, damit das Gras farblich hineinpasst
    for card in range(CARDS):
        angle = card / CARDS * math.pi
        across = Vector((math.cos(angle), math.sin(angle), 0.0))
        lean = across.cross(up) * 0.06
        path = [Vector((0, 0, -SINK)), lean * 0.4 + up * HEIGHT * 0.45, lean + up * HEIGHT]
        ms.leaf_card(part, "grass", path, across, WIDTH, lambda _point: up, sway=(0.0, 0.8), shade=(0.62, 1.12))
    part.build("GrassTuft")
    mx.export_model(NAME, AREA)


build()
