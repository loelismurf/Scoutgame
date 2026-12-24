# Baumstrünke (Auftrag 3, Bild documentation/grafik/bilder/vegetation/tree_stump_concept.png).
# Vier Varianten: tree_stump_fresh (frisch gesägt), tree_stump (mit Moos), tree_stump_fungus (mit Baumpilzen), tree_stump_broken (abgebrochen).
#
# Ausführen: python tools/blender/build_models.py tree_stump --import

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
SEED: int = 7
HEIGHT: float = 0.50
RADIUS: float = 0.36
BARK: ms.Color = (1.0, 0.95, 0.85)
FRESH: ms.Color = (1.0, 0.85, 0.62)


def add_splinters(part: ms.Part, rng: random.Random) -> None:
    """Zackiger Bruch: stehen gebliebene Holzsplitter, auf einer Seite hoch."""
    for k in range(13):
        angle = k / 13 * math.tau
        out = ps.around(angle)
        tall = 0.10 + 0.42 * max(math.cos(angle), 0.0) ** 2 + rng.uniform(0.0, 0.10)
        base = out * RADIUS * rng.uniform(0.55, 0.82) + ps.UP * (HEIGHT * 0.62)
        ms.tube(part, [base, base + out * 0.02 + ps.UP * tall * 0.6, base + out * 0.04 + ps.UP * tall], [0.085, 0.06, 0.008], 4, "wood_dead", tile=0.8,
                colors=[(0.75, 0.6, 0.42), FRESH, FRESH])


def build(name: str, variant: str) -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    top = HEIGHT * (0.66 if variant == "broken" else 1.0)
    ms.tube(part, [Vector((0, 0, -0.05)), Vector((0, 0, 0.14)), Vector((0, 0, top * 0.6)), Vector((0, 0, top))],
            [RADIUS * f for f in (1.35, 1.1, 0.98, 0.92)], 14, "bark_fir", tile=1.0, repeat=2, colors=[(0.65, 0.65, 0.55), BARK, BARK, BARK],
            caps=("", "wood_end"), bumps=0.08, rng=rng)
    ps.roots(part, RADIUS, 8, 0.38, "bark_fir", rng, color=(0.9, 0.88, 0.74), height=0.26)
    if variant == "moss":
        ps.moss_strip(part, [Vector((0, 0, z)) for z in (0.02, 0.18, 0.34, 0.51)], [0.46, 0.40, 0.355, 0.34], Vector((-0.5, 1, 0)), 150, rng, thick=0.035)
        ps.cushion(part, Vector((-0.13, 0.17, HEIGHT - 0.015)), 0.20, 0.05, rng)
    elif variant == "fungus":
        for z, angle, size in ((0.17, 0.9, 0.10), (0.24, 1.35, 0.13), (0.32, 0.95, 0.12), (0.39, 1.3, 0.09), (0.44, 0.8, 0.07)):
            out = ps.around(angle)
            ps.shelf_fungus(part, out * RADIUS * 0.93 + ps.UP * z, out, size)
    elif variant == "broken":
        add_splinters(part, rng)
    part.build(name.title().replace("_", ""))
    mx.export_model(name, AREA)


build("tree_stump", "moss")
build("tree_stump_fungus", "fungus")
build("tree_stump_broken", "broken")
build("tree_stump_fresh", "")               # frisch gefällt (HarvestField)
