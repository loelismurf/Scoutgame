# Feuerstelle: Steinring, Asche, verkohlte Scheite
# (Stil-Test, Bild documentation/grafik/bilder/stiltest/feuerstelle_concept.png).
# Flamme und Licht gehören zur Szene scenes/buildings/feuerstelle.tscn (an- und ausschaltbar).
#
# Ausführen: python tools/blender/build_models.py feuerstelle --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

NAME: str = "feuerstelle"
AREA: str = "buildings"

RING_RADIUS: float = 0.64       # Mitte der Steine (Kollision der Szene: Radius 0,8 m)
STONES: int = 10
STONE_SIZE: tuple[float, float, float] = (0.30, 0.42, 0.30)
LOG_LENGTH: float = 0.72
LOG_RADIUS: float = 0.06
SEED: int = 6

ASH: tuple = (0.42, 0.40, 0.38)
ASH_EDGE: tuple = (0.20, 0.18, 0.17)
CHAR: tuple = (0.07, 0.06, 0.06)
SCORCHED: tuple = (0.50, 0.36, 0.26)
FRESH: tuple = (0.95, 0.80, 0.62)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    for i in range(STONES):
        size = tuple(s * rng.uniform(0.88, 1.1) for s in STONE_SIZE)
        warm = rng.uniform(0.0, 0.12)
        frame = (Matrix.Rotation(i / STONES * math.tau, 4, "Z") @ Matrix.Translation((RING_RADIUS, 0, size[2] * 0.36))
                 @ Matrix.Rotation(rng.uniform(-0.2, 0.2), 4, "Z"))
        ms.stone(part, size, frame, rng, detail=2, cuts=12, tile=0.7, color=(1.0, 1.0 - warm * 0.5, 1.0 - warm))
    # Aschebett: flache Scheibe, in der Mitte leicht gewölbt.
    rim = [Vector((math.cos(k / 14 * math.tau) * 0.6, math.sin(k / 14 * math.tau) * 0.6, 0.02)) for k in range(14)]
    for k in range(14):
        points = [Vector((0, 0, 0.07)), rim[k], rim[(k + 1) % 14]]
        part.face(points, [(p.x, p.y) for p in points], "rock", [ASH, ASH_EDGE, ASH_EDGE])
    # Drei Scheite übereinander: in der Mitte verkohlt, an den Enden noch hell.
    for angle, height, tilt in ((0.35, 0.12, 0.05), (1.5, 0.19, -0.08), (2.6, 0.13, 0.1)):
        direction = Vector((math.cos(angle), math.sin(angle), tilt)).normalized()
        path = [direction * LOG_LENGTH * s + Vector((0, 0, height)) for s in (-0.5, -0.36, -0.2, 0.2, 0.36, 0.5)]
        ms.tube(part, path, [LOG_RADIUS * f for f in (1.0, 0.98, 0.86, 0.86, 0.98, 1.0)], 8, "bark_fir", tile=0.35,
                colors=[FRESH, SCORCHED, CHAR, CHAR, SCORCHED, FRESH], caps=("wood_end", "wood_end"),
                bumps=0.1, rng=rng)
    for _ in range(9):  # Kohlestücke
        angle, radius, size = rng.uniform(0, math.tau), rng.uniform(0.2, 0.46), rng.uniform(0.04, 0.075)
        place = Matrix.Translation((math.cos(angle) * radius, math.sin(angle) * radius, 0.055))
        ms.stone(part, (size, size * 1.3, size), place @ Matrix.Rotation(angle, 4, "Z"), rng, detail=1, cuts=6,
                 color=(0.1, 0.1, 0.11))
    part.build("FirePit", smooth_angle=24.0)
    mx.export_model(NAME, AREA)


build()
