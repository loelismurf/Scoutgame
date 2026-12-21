# Umgestürzter Stamm (Auftrag 3, Bild documentation/grafik/bilder/vegetation/log_fallen_concept.png).
# 10 m lang, mit Wurzelteller, Moos und Baumpilzen. Liegt entlang X, der Wurzelteller bei −X.
#
# Ausführen: python tools/blender/build_models.py log_fallen --import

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
NAME: str = "log_fallen"
SEED: int = 13
LENGTH: float = 10.0
RADIUS: float = 0.36
ROOT_X: float = -4.4            # hier beginnt der Stamm, links davon der Wurzelteller
ROOTS: int = 26
STUBS: int = 9
BARK: ms.Color = (0.82, 0.86, 0.80)
SOIL: ms.Color = (0.66, 0.60, 0.50)


def axis(x: float) -> Vector:
    """Mitte des Stamms an der Stelle x (liegt vorne auf dem Boden auf, hinten vom Wurzelteller angehoben)."""
    t = (x - ROOT_X) / (LENGTH / 2 - ROOT_X)
    return Vector((x, 0.12 * math.sin(t * 2.6), 0.62 - 0.44 * t))


def radius(x: float) -> float:
    t = (x - ROOT_X) / (LENGTH / 2 - ROOT_X)
    return RADIUS * (1.0 - 0.58 * t)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    xs = [ROOT_X - 0.15, ROOT_X + 0.4, -2.0, 0.5, 2.8, LENGTH / 2 - 0.5]
    ms.tube(part, [axis(x) for x in xs], [radius(x) * (1.35 if i == 0 else 1.0) for i, x in enumerate(xs)], 11, "bark_fir", tile=1.4, repeat=2,
            colors=[BARK] * 6, caps=("bark_fir", "wood_end"), bumps=0.08, rng=rng)
    for k in range(ROOTS):                  # Wurzelteller
        a = (k + rng.uniform(-0.3, 0.3)) / ROOTS * math.tau
        out = Vector((0, math.cos(a), math.sin(a)))
        reach = rng.uniform(0.75, 1.35)
        center = axis(ROOT_X)
        path = [center + out * 0.15, center + out * reach * 0.45 - Vector((0.18, 0, 0)), center + out * reach * 0.8 - Vector((0.12 + rng.uniform(0, 0.3), 0, 0)),
                center + out * reach + Vector((rng.uniform(-0.6, 0.1), rng.uniform(-0.25, 0.25), rng.uniform(-0.2, 0.2)))]
        for point in path:
            point.z = max(point.z, -0.05)
        ms.tube(part, path, [0.20, 0.15, 0.08, 0.015], 5, "bark_fir", tile=1.0, colors=[SOIL] * 4)
    for k in range(STUBS):                  # abgebrochene Äste
        x = ROOT_X + 1.2 + k * 0.92
        a = rng.uniform(-0.3, math.pi + 0.3)
        out = Vector((0.45, math.cos(a), math.sin(a))).normalized()
        ms.tube(part, [axis(x) + out * radius(x) * 0.7, axis(x) + out * (radius(x) + rng.uniform(0.18, 0.5))], [0.055, 0.03], 5, "bark_fir",
                colors=[BARK] * 2, caps=("", "wood_end"))
    for k in range(6):                      # Splitter am dünnen Ende
        a = k / 6 * math.tau
        base = axis(LENGTH / 2 - 0.55) + Vector((0, math.cos(a), math.sin(a))) * 0.07
        ms.tube(part, [base, base + Vector((rng.uniform(0.25, 0.55), 0, 0))], [0.05, 0.005], 4, "wood_dead", colors=[(1.0, 0.8, 0.55)] * 2)
    for start, end in ((-3.6, -1.0), (0.2, 2.4)):
        spots = [start + (end - start) * i / 3 for i in range(4)]
        ps.moss_strip(part, [axis(x) for x in spots], [radius(x) * 1.03 for x in spots], Vector((0, 0.25, 1)), 120, rng, thick=0.03)
    for x, size in ((-0.7, 0.16), (-0.35, 0.12), (1.9, 0.13), (3.0, 0.10)):
        ps.shelf_fungus(part, axis(x) + Vector((0, radius(x) * 0.93, 0.03)), Vector((0, 1, 0)), size)
    part.build("LogFallen")
    mx.add_collision_box("Trunk", (LENGTH - 1.0, 0.6, 0.75), (0.3, 0.05, 0.0))
    mx.add_collision_box("RootPlate", (0.6, 1.7, 1.5), (ROOT_X - 0.2, 0, 0))
    mx.export_model(NAME, AREA)


build()
