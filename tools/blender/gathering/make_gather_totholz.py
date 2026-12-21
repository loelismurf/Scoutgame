# Totholz (Auftrag 4, Bild documentation/grafik/bilder/sammeln/gather_totholz_concept.png).
# Haufen aus dürren Ästen. Beim Sammeln bleiben drei Zweige liegen.
#
# Objekte jeder Sammelstelle (scripts/world/gather_point.gd schaltet sie um):
#   Full      nur sichtbar, wenn es etwas zu sammeln gibt
#   Depleted  nur sichtbar, wenn abgesammelt ist
#   Base      immer sichtbar
#
# Ausführen: python tools/blender/build_models.py gather_totholz --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Vector  # noqa: E402

AREA: str = "gathering"
SEED: int = 6
NAME: str = "gather_totholz"
BRANCHES: int = 20
GRAY: ms.Color = (0.62, 0.57, 0.52)
BROWN: ms.Color = (0.80, 0.76, 0.70)
FRESH: ms.Color = (1.0, 0.78, 0.52)     # helles Holz an den Bruchstellen


def add_branch(part: ms.Part, middle: Vector, angle: float, tilt: float, length: float, radius: float, rng: random.Random, twigs: int = 2) -> None:
    """Krummer Ast um die Mitte «middle», mit abgebrochenem Ende und kleinen Zweigen."""
    along = ps.around(angle) * math.cos(tilt) + ps.UP * math.sin(tilt)
    side = ps.around(angle + math.pi / 2)
    path = [middle + along * length * t + (side * rng.uniform(-0.05, 0.05) + ps.UP * rng.uniform(-0.02, 0.04)) * length for t in (-0.5, -0.15, 0.2, 0.5)]
    for point in path:
        point.z = max(point.z, radius * 0.8)
    material, color = ("wood_dead", GRAY) if rng.random() < 0.6 else ("bark_fir", BROWN)
    ms.tube(part, path, [radius, radius * 0.92, radius * 0.7, radius * 0.35], 5, material, tile=0.7, colors=[color] * 4, caps=("wood_end", ""))
    for _ in range(twigs):
        start = path[2].lerp(path[3], rng.uniform(0.0, 0.8))
        out = (along * 0.7 + side * rng.choice((-1, 1)) * rng.uniform(0.5, 1.0) + ps.UP * rng.uniform(0.0, 0.7)).normalized()
        ms.tube(part, [start, start + out * length * rng.uniform(0.16, 0.3)], [radius * 0.4, radius * 0.08], 4, material, tile=0.7, colors=[color] * 2)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    base, full = ms.Part(), ms.Part()
    for x, y, angle, length in ((0.05, 0.05, 0.3, 0.62), (0.38, -0.22, -0.5, 0.40), (-0.42, -0.18, 1.0, 0.30)):
        add_branch(base, Vector((x, y, 0.02)), angle, 0.0, length, 0.018, rng)
    for k in range(BRANCHES):
        t = k / (BRANCHES - 1)          # unten lange dicke Äste, oben kürzere
        place = ps.around(rng.uniform(0, math.tau)) * rng.uniform(0.0, 0.20) * (1 - t * 0.6) + ps.UP * (0.05 + 0.30 * t)
        add_branch(full, place, k * 2.1 + rng.uniform(-0.4, 0.4), rng.uniform(-0.28, 0.28), rng.uniform(0.95, 1.2) * (1 - 0.3 * t),
                   rng.uniform(0.020, 0.040) * (1 - 0.35 * t), rng, twigs=3)
    for angle in (0.6, 2.4):            # aufragende Bruchstücke
        start = ps.around(angle) * 0.12 + ps.UP * 0.15
        end = start + ps.around(angle) * 0.24 + ps.UP * 0.26
        ms.tube(full, [start, end], [0.045, 0.038], 6, "wood_dead", tile=0.7, colors=[GRAY] * 2)
        ms.tube(full, [end, end + (end - start) * 0.28], [0.034, 0.004], 4, "wood_dead", tile=0.7, colors=[FRESH] * 2)
    base.build("Base")
    full.build("Full")
    mx.export_model(NAME, AREA)


build()
