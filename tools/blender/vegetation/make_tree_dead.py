# Abgestorbene Tanne (Auftrag 3, Bild documentation/grafik/bilder/vegetation/tree_dead_concept.png).
# Grauer, rindenloser Stamm mit abgebrochener Spitze und kahlen Ästen. Ohne Fernbild (wenige Dreiecke, wenige Bäume).
#
# Ausführen: python tools/blender/build_models.py tree_dead --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Vector  # noqa: E402

NAME: str = "tree_dead"
AREA: str = "vegetation"
SEED: int = 17

HEIGHT: float = 12.0
BREAK_HEIGHT: float = 11.0      # hier ist der Stamm abgebrochen
RADIUS: float = 0.36
BRANCHES: int = 22
SPLINTERS: int = 7
GRAY: ms.Color = (0.60, 0.57, 0.53)
FRESH: ms.Color = (1.0, 0.72, 0.45)   # helles Holz an der Bruchstelle


def add_branch(part: ms.Part, z: float, rng: random.Random) -> None:
    """Kahler Ast, am Ende leicht aufgebogen, mit zwei kleinen Seitenästen."""
    direction = ps.around(rng.uniform(0, 6.283))
    length = rng.uniform(0.9, 1.9) * (1.15 - 0.5 * z / HEIGHT)
    start = direction * RADIUS * 0.6 * (1 - 0.5 * z / HEIGHT) + ps.UP * z
    middle = start + direction * length * 0.55 - ps.UP * length * 0.22
    end = start + direction * length - ps.UP * length * 0.18
    ms.tube(part, [start, middle, end], [0.055, 0.035, 0.008], 5, "wood_dead", tile=1.5, colors=[GRAY] * 3)
    for side in (-1, 1):
        twig = middle + direction * length * 0.2 + direction.cross(ps.UP) * side * length * 0.3 - ps.UP * length * 0.1
        ms.tube(part, [middle, twig], [0.022, 0.005], 4, "wood_dead", tile=1.5, colors=[GRAY] * 2)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ms.tube(part, [Vector((0, 0, 0)), Vector((0.02, 0, 0.5)), Vector((0.06, 0, 3.5)), Vector((-0.04, 0.03, 7.5)), Vector((0.05, 0, BREAK_HEIGHT))],
            [RADIUS * f for f in (1.6, 1.15, 0.92, 0.72, 0.52)], 10, "wood_dead", tile=2.2, repeat=1, colors=[(0.48, 0.47, 0.40)] + [GRAY] * 4,
            caps=("", "wood_end"), bumps=0.1, rng=rng)
    for k in range(SPLINTERS):
        out = ps.around(k / SPLINTERS * 6.283)
        base = Vector((0.05, 0, BREAK_HEIGHT - 0.3)) + out * RADIUS * 0.38
        tip = base + out * rng.uniform(-0.05, 0.08) + ps.UP * rng.uniform(0.5, 1.3 if k % 3 else HEIGHT - BREAK_HEIGHT + 0.3)
        ms.tube(part, [base, tip], [0.085, 0.006], 4, "wood_dead", tile=1.5, colors=[FRESH] * 2)
    for i in range(BRANCHES):
        add_branch(part, 2.6 + (BREAK_HEIGHT - 3.0) * i / (BRANCHES - 1) + rng.uniform(-0.2, 0.2), rng)
    ps.roots(part, RADIUS * 1.25, 7, 0.7, "wood_dead", rng, color=GRAY, height=0.45)
    part.build("TreeDead")
    mx.export_model(NAME, AREA)


build()
