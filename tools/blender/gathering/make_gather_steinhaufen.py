# Steinhaufen (Auftrag 4, Bild documentation/grafik/bilder/sammeln/gather_steinhaufen_concept.png).
# Runde Bachsteine. Beim Sammeln verschwindet der Haufen, der unterste Ring bleibt liegen.
#
# Objekte jeder Sammelstelle (scripts/world/gather_point.gd schaltet sie um):
#   Full      nur sichtbar, wenn es etwas zu sammeln gibt
#   Depleted  nur sichtbar, wenn abgesammelt ist
#   Base      immer sichtbar
#
# Ausführen: python tools/blender/build_models.py gather_steinhaufen --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "gathering"
SEED: int = 12
NAME: str = "gather_steinhaufen"
COLORS: list[ms.Color] = [(0.66, 0.70, 0.74), (0.90, 0.78, 0.66), (0.76, 0.74, 0.70), (0.72, 0.62, 0.54), (0.60, 0.64, 0.68)]
# Lagen: (Anzahl Steine, Abstand von der Mitte, Höhe der Steinmitte, Breite der Steine)
BASE_RING: tuple = (7, 0.40, 0.07, 0.30)
LAYERS: list[tuple] = [(4, 0.17, 0.12, 0.30), (4, 0.20, 0.27, 0.26), (2, 0.09, 0.42, 0.24), (1, 0.0, 0.55, 0.21)]


def add_ring(part: ms.Part, ring: tuple, rng: random.Random) -> None:
    count, distance, height, width = ring
    for k in range(count):
        place = ps.around((k + rng.uniform(-0.15, 0.15)) / count * math.tau + height * 9) * distance * rng.uniform(0.9, 1.1)
        size = width * rng.uniform(0.82, 1.18)
        frame = Matrix.Translation(place + Vector((0, 0, height))) @ Matrix.Rotation(rng.uniform(0, math.tau), 4, "Z") \
            @ Matrix.Rotation(rng.uniform(-0.25, 0.25), 4, "X")
        ms.stone(part, (size * 1.2, size, size * 0.72), frame, rng, detail=2, cuts=0, tile=0.7, color=rng.choice(COLORS))


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    base, full = ms.Part(), ms.Part()
    add_ring(base, BASE_RING, rng)
    for layer in LAYERS:
        add_ring(full, layer, rng)
    base.build("Base", smooth_angle=75.0)
    full.build("Full", smooth_angle=75.0)
    mx.export_model(NAME, AREA)


build()
