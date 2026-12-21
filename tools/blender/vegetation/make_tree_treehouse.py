# Baumhaus-Baum: kräftige, tief gegabelte Buche (Auftrag 6, Bild documentation/grafik/bilder/bauten/treehouse_concept.png).
# Die beiden Hauptäste lassen in der Mitte Platz für das Baumhaus (tools/blender/buildings/make_treehouse.py, gleicher Ursprung).
#
# Ausführen: python tools/blender/build_models.py tree_treehouse --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Vector  # noqa: E402

NAME: str = "tree_treehouse"
AREA: str = "vegetation"
FAR_FROM: float = 110.0         # ab hier zeigt das Spiel das Fernbild
SEED: int = 6

HEIGHT: float = 11.0
CARD: float = 1.5
CELL: str = "maple"             # gelapptes Laub wie im Bild
BARK: ms.Color = (0.84, 0.66, 0.47)
ROOT_MOSS: ms.Color = (0.46, 0.54, 0.15)
TRUNK: list[tuple] = [(0, 0, 0), (0, 0, 0.5), (0, 0, 1.2), (0, 0, 2.2), (0, 0, 2.95), (0, 0, 3.25)]
TRUNK_RADII: list[float] = [1.30, 1.08, 0.94, 0.90, 0.98, 0.80]
# Hauptäste: Verlauf und Dicke. Sie laufen links und rechts am Häuschen vorbei (halbe Breite 1,0 m, Dach 1,22 m).
LIMBS: list[tuple[list[tuple], list[float]]] = [
    ([(-0.45, -0.35, 2.4), (-1.55, -0.95, 3.35), (-1.72, -1.10, 4.4), (-1.85, -1.10, 5.6), (-2.35, -1.0, 7.2)], [0.55, 0.36, 0.31, 0.27, 0.13]),
    ([(0.45, -0.35, 2.4), (1.55, -1.05, 3.35), (1.72, -1.25, 4.4), (1.95, -1.30, 5.6), (2.45, -1.2, 7.0)], [0.55, 0.36, 0.30, 0.26, 0.13])]
CROWN_MIDDLE: tuple = (0.0, -0.6, 7.0)
CROWN: list[ps.Blob] = [
    ps.Blob((-2.5, -0.9, 8.6), (2.1, 2.0, 1.15)), ps.Blob((2.5, -1.1, 8.5), (2.1, 2.0, 1.15)), ps.Blob((0.0, -1.0, 9.5), (2.1, 2.0, 1.0)),
    ps.Blob((-4.0, 0.4, 7.4), (1.6, 1.7, 0.95)), ps.Blob((4.0, 0.2, 7.3), (1.6, 1.7, 0.95)),
    ps.Blob((-3.3, -2.8, 7.5), (1.6, 1.5, 0.95)), ps.Blob((3.2, -3.0, 7.4), (1.6, 1.5, 0.95)),
    ps.Blob((-1.6, 1.4, 8.6), (1.7, 1.5, 0.9)), ps.Blob((1.7, 1.3, 8.6), (1.7, 1.5, 0.9)), ps.Blob((0.0, -3.1, 8.3), (1.9, 1.5, 1.0))]
BRANCHES: list[tuple[int, int, int, float]] = [   # (Hauptast, Punkt, Laubballen, Dicke)
    (0, 4, 0, 0.13), (1, 4, 1, 0.13), (0, 3, 3, 0.17), (1, 3, 4, 0.17), (0, 2, 5, 0.17), (1, 2, 6, 0.17),
    (0, 4, 7, 0.10), (1, 4, 8, 0.10), (0, 4, 2, 0.11), (1, 3, 9, 0.13)]


def buttresses(part: ms.Part, rng: random.Random) -> None:
    """Wurzelanläufe wie im Bild: am Stamm steil, dann flach auslaufend, die Enden bemoost und gegabelt."""
    count = 11
    for k in range(count):
        angle = (k + rng.uniform(-0.2, 0.2)) / count * math.tau
        out = ps.around(angle)
        thick, reach = rng.uniform(0.27, 0.36), rng.uniform(0.9, 1.45)
        path = [out * 0.72 + ps.UP * rng.uniform(1.5, 1.9), out * 0.86 + ps.UP * 0.95, out * 1.10 + ps.UP * 0.42, out * 1.55 + ps.UP * 0.14]
        ms.tube(part, path, [thick * 0.55, thick * 0.9, thick, thick * 0.8], 8, "bark_beech", tile=1.0, colors=[BARK, BARK, (0.72, 0.66, 0.36), ROOT_MOSS])
        for side in (-1, 1):
            tip = ps.around(angle + side * rng.uniform(0.10, 0.30)) * (1.55 + reach * rng.uniform(0.6, 1.0)) - ps.UP * 0.10
            ms.tube(part, [out * 1.45 + ps.UP * 0.13, path[3].lerp(tip, 0.5) + ps.UP * 0.02, tip], [thick * 0.72, thick * 0.5, thick * 0.18], 7,
                    "bark_beech", tile=1.0, colors=[ROOT_MOSS, ROOT_MOSS, (0.60, 0.52, 0.28)])


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ms.tube(part, [Vector(p) for p in TRUNK], TRUNK_RADII, 14, "bark_beech", tile=1.6, repeat=2,
            colors=[BARK] * len(TRUNK), caps=("", "bark_beech"), bumps=0.09, rng=rng)
    buttresses(part, rng)
    for path, radii in LIMBS:
        ms.tube(part, [Vector(p) for p in path], radii, 9, "bark_beech", tile=1.4, colors=[BARK] * len(path), bumps=0.06, rng=rng)
    for limb, point, blob, radius in BRANCHES:
        ps.limb(part, Vector(LIMBS[limb][0][point]), Vector(CROWN[blob].center), radius, "bark_beech", color=BARK)
    ps.crown(part, CELL, CROWN, CARD, Vector(CROWN_MIDDLE), rng, density=1.9, shade=(0.55, 1.12))
    ps.moss_strip(part, [Vector((0, 0, z)) for z in (0.5, 1.1, 1.8)], [1.18, 1.0, 0.95], Vector((-0.6, 1, 0)), 70, rng)
    near = part.build("Near")
    impostor.add_far_stage([near], NAME, width=13.0, height=HEIGHT, far_from=FAR_FROM)
    mx.export_model(NAME, AREA)


build()
