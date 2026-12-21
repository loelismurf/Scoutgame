# Bachsteine (Auftrag 3, Bild documentation/grafik/bilder/vegetation/stream_stones_concept.png).
# stream_stones: runde Kiesel; stepping_stones: zwei flache Trittsteine zum Queren eines Bachs.
#
# Ausführen: python tools/blender/build_models.py stream_stones --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Matrix  # noqa: E402

AREA: str = "vegetation"
SEED: int = 19
BLUE: ms.Color = (0.62, 0.68, 0.76)
TAN: ms.Color = (0.95, 0.85, 0.74)
# (Grösse, Lage der Mitte, Farbe, Schnitte): 0 Schnitte = vom Wasser rund geschliffen
ROUND: list[tuple] = [((0.52, 0.42, 0.34), (0.0, 0.0, 0.11), BLUE, 0), ((0.36, 0.30, 0.25), (0.42, 0.12, 0.08), TAN, 0),
                      ((0.27, 0.22, 0.17), (0.18, -0.34, 0.05), BLUE, 0), ((0.19, 0.16, 0.12), (-0.33, -0.18, 0.03), TAN, 0)]
FLAT: list[tuple] = [((0.95, 0.72, 0.30), (-0.52, 0.0, 0.02), TAN, 9), ((0.85, 0.70, 0.28), (0.50, 0.14, 0.02), (0.9, 0.86, 0.8), 11)]


def build(name: str, stones: list[tuple], angle: float) -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    for size, place, color, cuts in stones:
        ms.stone(part, size, Matrix.Translation(place), rng, detail=2, cuts=cuts, tile=0.8, color=color)
    part.build(name.title().replace("_", ""), smooth_angle=angle)
    if cuts > 0:
        for i, (size, place, _color, _cuts) in enumerate(stones):   # begehbar
            mx.add_collision_box(f"Stone{i}", (size[0] * 0.85, size[1] * 0.85, size[2]), (place[0], place[1], place[2] - size[2] / 2))
    mx.export_model(name, AREA)


build("stream_stones", ROUND, 75.0)
build("stepping_stones", FLAT, 24.0)
