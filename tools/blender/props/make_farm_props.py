# Arbeitsstellen auf dem Bauernhof (E-063): Misthaufen mit Gabel und Futtertrog. Kein Konzeptbild, nach Beschreibung.
#
# Ausführen: python tools/blender/build_models.py make_farm_props --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, STRAW, at  # noqa: E402


def dung_heap() -> None:
    """Flacher Haufen aus altem Stroh, in dem eine Mistgabel steckt."""
    rng = random.Random(41)
    stage = bs.Stage("dung_heap")
    part, sides = stage.part, 18
    rows = []
    for r, z in ((0.92, -0.02), (0.82, 0.10), (0.62, 0.24), (0.38, 0.36), (0.16, 0.42), (0.002, 0.44)):
        rows.append([Vector((math.cos(k / sides * math.tau) * r * rng.uniform(0.90, 1.08), math.sin(k / sides * math.tau) * r * 0.85 * rng.uniform(0.90, 1.08), z + (rng.uniform(-0.025, 0.03) if z > 0 else 0)))
                     for k in range(sides)])
    pp.surface(part, rows, "straw", 0.7, (0.62, 0.48, 0.32), closed=True, shade=lambda i, j: 0.72 + 0.28 * ((i * 7 + j * 5) % 4) / 3)
    for _ in range(110):
        turn, share = rng.uniform(0, math.tau), math.sqrt(rng.random())
        spot = Vector((math.cos(turn) * share * 0.88, math.sin(turn) * share * 0.75, 0.44 * (1 - share ** 1.6) + 0.015))
        along = Vector((math.cos(turn + rng.uniform(0.6, 2.4)), math.sin(turn + rng.uniform(0.6, 2.4)), rng.uniform(-0.15, 0.5))) * rng.uniform(0.06, 0.13)
        pp.painted_tube(part, [spot - along, spot + along], 0.005, hs.paint(*rng.choice(((0.82, 0.66, 0.34), (0.62, 0.48, 0.26), (0.44, 0.33, 0.20)))), 3)
    lean = at(0.18, -0.05, 0.32) @ Matrix.Rotation(0.34, 4, "Y") @ Matrix.Rotation(0.16, 4, "X")
    pp.painted_tube(part, [lean @ Vector((0, 0, z)) for z in (0.10, 0.6, 1.15)], 0.016, hs.paint(0.74, 0.56, 0.34), 8)
    hs.pipe(part, [lean @ Vector((x, 0, 0.10)) for x in (-0.09, 0, 0.09)], 0.009, "eisen", 6)
    for x in (-0.09, -0.03, 0.03, 0.09):
        hs.pipe(part, [lean @ Vector((x, 0, z)) for z in (0.10, -0.04, -0.16)], 0.006, "eisen", 5)
    stage.box((-0.6, -0.5, 0), (0.6, 0.5, 0.30))
    pp.finish(stage)


def feed_trough() -> None:
    """Hölzerner Futtertrog für Schweine mit Rüben, Äpfeln und Schrot."""
    rng = random.Random(42)
    stage = bs.Stage("feed_trough")
    part, long = stage.part, 0.85
    for sign in (-1, 1):                    # schräge Längswände
        hs.box(part, (long * 2, 0.035, 0.30), at(0, sign * 0.155, 0.22) @ Matrix.Rotation(-sign * 0.42, 4, "X"), WARM, rng)
        hs.box(part, (0.045, 0.50, 0.32), at(sign * long, 0, 0.21), WARM, rng)
        for y in (-0.17, 0.17):
            hs.box(part, (0.07, 0.07, 0.16), at(sign * (long - 0.14), y * 0.9, 0.06), WARM, rng)
    hs.box(part, (long * 2, 0.20, 0.03), at(0, 0, 0.09), WARM, rng)
    rows = [[Vector((x, y * (0.17 + 0.0), 0.245 + 0.025 * math.sin(x * 9 + y * 4) + 0.02 * (1 - abs(y)))) for y in (-1, -0.5, 0, 0.5, 1)] for x in [-long + 0.03 + k * (long * 2 - 0.06) / 12 for k in range(13)]]
    pp.surface(part, rows, "straw", 0.5, (0.80, 0.62, 0.40))
    for _ in range(16):
        spot = at(rng.uniform(-0.72, 0.72), rng.uniform(-0.10, 0.10), 0.275)
        color = hs.paint(*rng.choice(((0.76, 0.18, 0.14), (0.88, 0.48, 0.14), (0.86, 0.74, 0.40), (0.70, 0.32, 0.42))))
        r = rng.uniform(0.030, 0.045)
        pp.lathe(part, spot, [(0.001, -r), (r * 0.8, -r * 0.6), (r, 0), (r * 0.8, r * 0.6), (0.001, r * 0.85)], "plaster", 8, 0.3, color)
    stage.box((-long, -0.24, 0), (long, 0.24, 0.36))
    pp.finish(stage)


for make in (dung_heap, feed_trough):
    mx.new_scene()
    make()
