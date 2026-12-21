# Felswand-Baukasten (Auftrag 3, Bild documentation/grafik/bilder/vegetation/rock_cliff_kit_style.png).
# Fünf Module im Raster 4 × 4 m: gerade, Aussenecke, Innenecke, Überhang, Absatz. Alle passen an den Rändern aneinander.
#
# Ausführen: python tools/blender/build_models.py rock_cliff --import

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
SEED: int = 3
SIZE: float = 4.0               # Breite und Höhe eines Moduls
ROWS: int = 16                  # Unterteilung in der Höhe
STEP: float = 0.5               # Unterteilung in der Breite
TOP_DEPTH: float = 1.2          # so weit reicht die bewachsene Oberseite nach hinten
STRATA: list[tuple] = [         # Gesteinsbänke: (Höhe, wie weit sie vorstehen) – überall gleich, darum passen die Module
    (0.0, 0.10), (0.5, 0.22), (0.75, 0.02), (1.25, 0.16), (1.5, -0.04), (2.25, 0.18), (2.5, 0.0), (3.0, 0.20), (3.25, 0.02), (3.75, 0.14), (4.0, 0.0)]
SUNK: float = 0.5               # so weit reicht die Wand in den Boden (für Hänge)
GROUND: ms.Color = (0.72, 0.72, 0.68)


def strata(z: float) -> float:
    for (z0, d0), (z1, d1) in zip(STRATA, STRATA[1:]):
        if z <= z1:
            return d0 + (d1 - d0) * (z - z0) / (z1 - z0)
    return STRATA[-1][1]


def add_wall(part: ms.Part, corners: list[tuple], extra, rng: random.Random) -> None:
    """Felswand entlang einer Linie im Grundriss (corners). extra(z): zusätzlicher Vorsprung in Metern (Überhang, Absatz)."""
    points, outs, lengths = [], [], []
    walked = 0.0
    for i in range(len(corners) - 1):
        a, b = Vector((*corners[i], 0)), Vector((*corners[i + 1], 0))
        along = (b - a).normalized()
        count = round((b - a).length / STEP)
        for k in range(count + (i == len(corners) - 2)):
            out = Vector((-along.y, along.x, 0))
            if k == 0 and i > 0:            # Ecke: Mitte zwischen beiden Richtungen, länger wegen der Gehrung
                before = (a - Vector((*corners[i - 1], 0))).normalized()
                out = (out + Vector((-before.y, before.x, 0)))
                out = out / out.length * (1.0 / (out.length / 2))
            points.append(a + along * k * STEP)
            outs.append(out)
            lengths.append(walked + k * STEP)
        walked += (b - a).length
    last = len(points) - 1
    grid = []
    for row in range(ROWS + 1):
        z = SIZE * row / ROWS
        line = []
        for i, point in enumerate(points):
            free = 0.0 if i in (0, last) else 1.0   # am Rand des Moduls kein Zufall
            rough = rng.uniform(-0.10, 0.10) * free
            rise = rng.uniform(-0.07, 0.07) * free * (0 < row < ROWS)
            line.append(point + outs[i] * (strata(z) + extra(z) + rough) + ps.UP * (z + rise if row else -SUNK))
        grid.append(line)
    for row in range(ROWS):
        shade = [tuple(c + (1 - c) * min(SIZE * r / ROWS / 0.8, 1.0) for c in GROUND) for r in (row, row + 1)]
        for i in range(last):
            corners4 = [grid[row][i + 1], grid[row][i], grid[row + 1][i], grid[row + 1][i + 1]]
            uvs = [(lengths[j] / 4.0, (SIZE * r / ROWS + extra(SIZE * r / ROWS)) / 2.0) for j, r in ((i + 1, row), (i, row), (i, row + 1), (i + 1, row + 1))]
            part.face(corners4, uvs, "cliff", [shade[0], shade[0], shade[1], shade[1]])
    for i in range(last):                   # Oberseite mit Moos und Gras
        front = [grid[ROWS][i], grid[ROWS][i + 1]]
        back = [points[i + 1] - outs[i + 1] * TOP_DEPTH + ps.UP * (SIZE + 0.08), points[i] - outs[i] * TOP_DEPTH + ps.UP * (SIZE + 0.08)]
        corners4 = [front[1], front[0], back[1], back[0]]
        part.face(corners4, [(p.x / 1.2, p.y / 0.6) for p in corners4], "moss", (0.85, 0.9, 0.75))
    for i in range(1, last, 2):             # Grasbüschel an der Kante
        place = grid[ROWS][i] - outs[i] * rng.uniform(0.15, 0.6)
        ps.crossed(part, ["grass"], 2, rng.uniform(0.35, 0.55), sway=0.6, at=place, turn=rng.uniform(0, 3))


def add_grass_ledge(part: ms.Part, z: float, out: float, rng: random.Random) -> None:
    for x in (-1.5, -0.6, 0.5, 1.4):
        ps.crossed(part, ["fern" if x == 0.5 else "grass"], 2, rng.uniform(0.3, 0.5), sway=0.5, at=Vector((x, out, z)), turn=rng.uniform(0, 3))


def build(name: str, corners: list[tuple], boxes: list[tuple], extra=lambda _z: 0.0, ledge: tuple | None = None) -> None:
    """boxes: Kollision, je (Grösse, Mitte der Unterseite)."""
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    add_wall(part, corners, extra, rng)
    if ledge:
        add_grass_ledge(part, *ledge, rng)
    part.build(name.title().replace("_", ""), smooth_angle=28.0)
    for i, (size, place) in enumerate(boxes):
        mx.add_collision_box(f"Rock{i}", size, place)
    mx.export_model(name, AREA)


H: float = SIZE / 2
WALL: tuple = ((SIZE, TOP_DEPTH, SIZE), (0, -TOP_DEPTH / 2 + 0.1, 0))
# Die Wand schaut nach +Y (in Godot −Z). Eine Linie von rechts nach links ergibt die Vorderseite in Richtung +Y.
build("rock_cliff_straight", [(-H, 0), (H, 0)], [WALL])
build("rock_cliff_corner_out", [(-H, 0), (0, 0), (0, -H)], [((H, H, SIZE), (-H / 2 + 0.05, -H / 2 + 0.05, 0))])
build("rock_cliff_corner_in", [(-H, 0), (0, 0), (0, H)],
      [((H + TOP_DEPTH, TOP_DEPTH, SIZE), (-H / 2 + TOP_DEPTH / 2, -TOP_DEPTH / 2 + 0.1, 0)), ((TOP_DEPTH, H, SIZE), (TOP_DEPTH / 2 - 0.1, H / 2, 0))])
build("rock_cliff_overhang", [(-H, 0), (H, 0)], [WALL, ((SIZE, 1.5, 1.2), (0, 0.75, 2.8))],
      extra=lambda z: 1.5 * min(max((z - 2.0) / 1.0, 0.0), 1.0) ** 1.5)
build("rock_cliff_ledge", [(-H, 0), (H, 0)], [WALL, ((SIZE, 1.1, 2.0), (0, 0.55, 0))],
      extra=lambda z: 1.1 if z <= 2.0 else 0.0, ledge=(2.03, 0.6))
