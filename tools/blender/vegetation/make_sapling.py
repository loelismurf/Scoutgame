# Setzling mit Pfahl (Auftrag 3, Bild documentation/grafik/bilder/vegetation/sapling_concept.png).
# Junger Ahorn, mit einer Schnur an einen Holzpfahl gebunden (Aufgabe «Waldstück renaturieren»).
#
# Ausführen: python tools/blender/build_models.py sapling --import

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
NAME: str = "sapling"
SEED: int = 9
CARD: float = 0.30
STAKE: tuple[float, float, float] = (0.045, 0.045, 0.66)
TIE_HEIGHT: float = 0.50
ROPE: ms.Color = (0.95, 0.80, 0.55)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    trunk = [Vector((0, 0, -0.03)), Vector((0.005, 0, 0.3)), Vector((-0.01, 0, 0.6)), Vector((0, 0, 0.92))]
    ms.tube(part, trunk, [0.020, 0.016, 0.013, 0.005], 6, "bark_birch", tile=0.8, colors=[(0.8, 0.72, 0.6)] * 4)
    crown = [ps.Blob((0, 0, 0.86), (0.13, 0.13, 0.10)), ps.Blob((0.17, 0.05, 0.72), (0.12, 0.12, 0.08)),
             ps.Blob((-0.16, 0.06, 0.74), (0.12, 0.12, 0.08)), ps.Blob((0.0, -0.17, 0.70), (0.12, 0.12, 0.08))]
    for blob in crown[1:]:
        ps.limb(part, Vector((0, 0, 0.58)), Vector(blob.center), 0.007, "bark_birch", color=(0.8, 0.72, 0.6), sag=0.05)
    ps.crown(part, "maple", crown, CARD, Vector((0, 0, 0.72)), rng, density=2.2, shade=(0.65, 1.12))
    ms.board(part, STAKE, ms.upright(0.075, 0, -0.03), 2, rng, chamfer=0.006)
    for z in (-0.012, 0.0, 0.012):          # Schnur um Stamm und Pfahl
        loop = [Vector((0.036 + math.cos(a) * 0.068, math.sin(a) * 0.030, TIE_HEIGHT + z)) for a in (i / 10 * math.tau for i in range(11))]
        ms.tube(part, loop, [0.006] * 11, 4, "wood_end", tile=0.5, colors=[ROPE] * 11)
    ps.crossed(part, ["grass"], 2, 0.22, sway=0.5)
    part.build("Sapling")
    mx.export_model(NAME, AREA)


build()
