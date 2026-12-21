# Bergahorn (Auftrag 3, Bild documentation/grafik/bilder/vegetation/tree_maple_concept.png).
# Einzelbaum auf der Alpweide: kurzer dicker Stamm, weit ausladende runde Krone.
#
# Ausführen: python tools/blender/build_models.py tree_maple --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Vector  # noqa: E402

NAME: str = "tree_maple"
AREA: str = "vegetation"
FAR_FROM: float = 100.0         # ab hier zeigt das Spiel das Fernbild
SEED: int = 12

HEIGHT: float = 15.0
CARD: float = 1.8
BARK: ms.Color = (1.02, 0.96, 0.86)
TRUNK: list[tuple] = [(0, 0, 0), (0, 0, 0.6), (0.05, 0, 2.0), (0.0, 0.05, 4.0), (0.05, 0.0, 6.2), (0.0, 0, 9.0), (0, 0, 11.5)]
TRUNK_RADII: list[float] = [0.85, 0.62, 0.52, 0.48, 0.34, 0.20, 0.08]
CROWN_MIDDLE: tuple = (0.0, 0.0, 8.2)
CROWN: list[ps.Blob] = [
    ps.Blob((0.0, 0.0, 12.6), (2.8, 2.8, 1.6)),
    ps.Blob((3.1, 0.9, 10.3), (2.4, 2.3, 1.6)), ps.Blob((-2.4, 2.3, 10.4), (2.4, 2.3, 1.6)), ps.Blob((-0.9, -3.1, 10.2), (2.5, 2.3, 1.6)),
    ps.Blob((4.9, -1.4, 7.6), (2.2, 2.2, 1.4)), ps.Blob((2.4, 4.0, 7.5), (2.3, 2.2, 1.4)), ps.Blob((-3.0, 4.0, 7.3), (2.1, 2.1, 1.3)),
    ps.Blob((-4.9, -0.6, 7.7), (2.3, 2.3, 1.4)), ps.Blob((-2.6, -4.2, 7.3), (2.1, 2.1, 1.3)), ps.Blob((2.3, -4.2, 7.4), (2.2, 2.1, 1.4))]
BRANCHES: list[tuple] = [      # (Punkt am Stamm, Laubballen, Dicke)
    (5, 0, 0.18), (4, 1, 0.18), (4, 2, 0.18), (4, 3, 0.18), (3, 4, 0.24), (3, 5, 0.22), (3, 6, 0.20), (3, 7, 0.24), (3, 8, 0.20), (3, 9, 0.22)]


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ms.tube(part, [Vector(p) for p in TRUNK], TRUNK_RADII, 12, "bark_beech", tile=1.8, repeat=1,
            colors=[(0.8, 0.88, 0.62)] + [BARK] * (len(TRUNK) - 1), bumps=0.09, rng=rng)
    ps.roots(part, TRUNK_RADII[1], 8, 1.0, "bark_beech", rng, color=(0.66, 0.72, 0.5), height=0.55)
    for start, blob, radius in BRANCHES:
        ps.limb(part, Vector(TRUNK[start]), Vector(CROWN[blob].center), radius, "bark_beech", color=BARK)
    ps.crown(part, "maple", CROWN, CARD, Vector(CROWN_MIDDLE), rng, density=1.7)
    near = part.build("Near")
    impostor.add_far_stage([near], NAME, width=15.0, height=HEIGHT, far_from=FAR_FROM)
    mx.export_model(NAME, AREA)


build()
