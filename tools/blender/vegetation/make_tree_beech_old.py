# Uralte Buche mit Kerbe (Auftrag 3, Bild documentation/grafik/bilder/vegetation/tree_beech_old_concept.png).
# Mächtiger, knorriger Stamm mit grossen Wurzeln und Moos. Die Kerbe auf der Vorderseite (−Z in Godot) ist ein Quest-Hinweis.
#
# Ausführen: python tools/blender/build_models.py tree_beech_old --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

NAME: str = "tree_beech_old"
AREA: str = "vegetation"
FAR_FROM: float = 140.0         # ab hier zeigt das Spiel das Fernbild
SEED: int = 4

HEIGHT: float = 20.0
CARD: float = 2.0
BARK: ms.Color = (1.05, 1.0, 0.92)
NOTCH_HEIGHT: float = 1.60      # Augenhöhe
NOTCH_DEPTH: float = 0.93       # knapp vor der Rinde
TRUNK: list[tuple] = [(0, 0, 0), (0, 0, 0.8), (0.05, 0, 2.6), (0.0, 0.05, 5.0), (0.0, 0.0, 7.6), (0.2, 0, 11.0), (0, 0, 15.0)]
TRUNK_RADII: list[float] = [1.45, 1.05, 0.88, 0.85, 0.95, 0.45, 0.14]
CROWN_MIDDLE: tuple = (0.0, 0.0, 12.0)
CROWN: list[ps.Blob] = [
    ps.Blob((0.0, 0.0, 17.2), (3.2, 3.2, 1.9)),
    ps.Blob((3.9, 1.0, 14.4), (2.8, 2.7, 1.9)), ps.Blob((-3.0, 2.8, 14.6), (2.8, 2.7, 1.9)), ps.Blob((-1.0, -3.8, 14.3), (2.9, 2.6, 1.9)),
    ps.Blob((5.8, -1.8, 11.2), (2.4, 2.4, 1.6)), ps.Blob((2.8, 4.9, 11.0), (2.5, 2.4, 1.6)), ps.Blob((-3.6, 4.6, 10.8), (2.3, 2.3, 1.5)),
    ps.Blob((-5.9, -0.8, 11.3), (2.5, 2.5, 1.6)), ps.Blob((-3.2, -5.0, 10.8), (2.3, 2.3, 1.5)), ps.Blob((2.7, -5.0, 10.9), (2.4, 2.3, 1.6))]
BRANCHES: list[tuple] = [      # (Punkt am Stamm, Laubballen, Dicke)
    (5, 0, 0.34), (4, 1, 0.38), (4, 2, 0.36), (5, 3, 0.30), (4, 4, 0.42), (4, 5, 0.38), (4, 6, 0.34), (4, 7, 0.42), (4, 8, 0.34), (4, 9, 0.36)]


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ms.tube(part, [Vector(p) for p in TRUNK], TRUNK_RADII, 12, "bark_beech", tile=1.8, repeat=1,
            colors=[(0.7, 0.85, 0.5)] + [BARK] * (len(TRUNK) - 1), bumps=0.13, rng=rng)
    ps.roots(part, TRUNK_RADII[1], 11, 2.3, "bark_beech", rng, color=(0.62, 0.7, 0.45), height=0.95)
    for start, blob, radius in BRANCHES:
        ps.limb(part, Vector(TRUNK[start]), Vector(CROWN[blob].center), radius, "bark_beech", color=BARK)
    ps.crown(part, "beech", CROWN, CARD, Vector(CROWN_MIDDLE), rng, density=1.7, shade=(0.42, 1.0))
    ps.moss_strip(part, [Vector((0, 0, z)) for z in (0.6, 1.4, 2.6, 4.0)], [1.12, 1.0, 0.92, 0.9], Vector((1, -0.4, 0)), 95, rng)
    # Kerbe im Stamm (Hinweis in der Geschichte): zwei helle Schnittflächen als V auf der Vorderseite.
    for side in (-1, 1):
        frame = Matrix.Translation((side * 0.05, NOTCH_DEPTH, NOTCH_HEIGHT)) @ Matrix.Rotation(side * 0.62, 4, "Y")
        ms.board(part, (0.12, 0.05, 0.50), frame, 2, rng, color=(1.5, 1.3, 1.05))
    near = part.build("Near")
    impostor.add_far_stage([near], NAME, width=17.0, height=HEIGHT, far_from=FAR_FROM)
    mx.export_model(NAME, AREA)


build()
