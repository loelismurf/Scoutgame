# Buche (Auftrag 3, Bild documentation/grafik/bilder/vegetation/tree_leaf_concept.png).
# Glatter grauer Stamm, der sich oben teilt, breite Krone aus Laubballen, ein tiefer Seitenast.
#
# Ausführen: python tools/blender/build_models.py tree_leaf --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Vector  # noqa: E402

NAME: str = "tree_leaf"
AREA: str = "vegetation"
FAR_FROM: float = 85.0         # ab hier zeigt das Spiel das Fernbild
SEED: int = 6

HEIGHT: float = 16.0
CARD: float = 1.55              # Kantenlänge einer Blattkarte
BARK: ms.Color = (1.12, 1.12, 1.08)
TRUNK: list[tuple] = [(0, 0, 0), (0.03, 0, 0.5), (0.12, 0, 2.2), (0.0, 0.05, 4.6), (-0.25, 0.1, 7.0), (-0.1, 0.05, 9.6), (0.1, 0, 12.0)]
TRUNK_RADII: list[float] = [0.55, 0.40, 0.31, 0.27, 0.22, 0.15, 0.07]
CROWN_MIDDLE: tuple = (0.0, 0.0, 10.2)
CROWN: list[ps.Blob] = [
    ps.Blob((0.2, 0.0, 13.7), (2.4, 2.4, 1.5)),
    ps.Blob((2.6, 0.7, 11.6), (2.1, 2.1, 1.5)), ps.Blob((-2.3, 1.4, 11.9), (2.2, 2.1, 1.5)), ps.Blob((-0.5, -2.5, 11.7), (2.2, 2.0, 1.5)),
    ps.Blob((3.6, -1.3, 9.3), (1.9, 1.9, 1.2)), ps.Blob((1.2, 3.1, 9.4), (2.1, 1.9, 1.3)), ps.Blob((-3.5, 0.1, 9.5), (2.0, 2.0, 1.3)),
    ps.Blob((0.9, -3.0, 9.0), (1.7, 1.7, 1.1)), ps.Blob((2.9, 0.6, 5.9), (1.5, 1.4, 0.8))]
BRANCHES: list[tuple] = [      # (Punkt am Stamm, Laubballen, Dicke)
    (5, 0, 0.13), (4, 1, 0.13), (4, 2, 0.14), (5, 3, 0.11), (4, 4, 0.12), (4, 5, 0.12), (4, 6, 0.13), (4, 7, 0.10), (3, 8, 0.11)]


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ms.tube(part, [Vector(p) for p in TRUNK], TRUNK_RADII, 12, "bark_beech", tile=1.8, repeat=1,
            colors=[(0.85, 0.92, 0.7)] + [BARK] * (len(TRUNK) - 1), bumps=0.07, rng=rng)
    ps.roots(part, TRUNK_RADII[1], 7, 0.8, "bark_beech", rng, color=(0.72, 0.8, 0.56), height=0.45)
    for start, blob, radius in BRANCHES:
        ps.limb(part, Vector(TRUNK[start]), Vector(CROWN[blob].center), radius, "bark_beech", color=BARK)
    ps.crown(part, "beech", CROWN, CARD, Vector(CROWN_MIDDLE), rng)
    near = part.build("Near")
    impostor.add_far_stage([near], NAME, width=12.0, height=HEIGHT, far_from=FAR_FROM)
    mx.export_model(NAME, AREA)


build()
