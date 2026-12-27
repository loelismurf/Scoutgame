# Bausatz «kit_stein»: Mauer, Eckpfeiler, Sockel, Treppe, Kamin, Brunnen, Bahnsteig
# (Auftrag 5, Bild documentation/grafik/bilder/bausatz/kit_stein_style.png).
# Bruchstein mit Mörtel (Textur «rubble»), Deckplatten und Stufen aus behauenen Platten (Textur «rock»).
# Aussenmasse und Pivot wie bei den früheren Platzhaltern; Kollision in scenes/buildings/kits/kit_stein/*.tscn.
#
# Ausführen: python tools/blender/build_models.py kit_stein --import

import math
import random
import sys
from collections.abc import Callable
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "kits"
Builder = Callable[[ms.Part, random.Random], None]

WARM: ms.Color = (1.0, 0.92, 0.84)      # behauene Platten, etwas wärmer als Feldstein
COOL: ms.Color = (0.86, 0.87, 0.90)
WALL_HEIGHT: float = 1.0
CAP: float = 0.12                       # Dicke der Deckplatten
STEP_HEIGHT: float = 0.25
STEP_DEPTH: float = 0.3


def tone(rng: random.Random, amount: float = 0.10) -> ms.Color:
    base = WARM if rng.random() < 0.7 else COOL
    factor = rng.uniform(1.0 - amount, 1.0)
    return tuple(c * factor for c in base)


def at(x: float, y: float, z: float) -> Matrix:
    return Matrix.Translation((x, y, z))


def row_of_slabs(part: ms.Part, length: float, count: int, depth: float, height: float, y: float, z: float, rng: random.Random,
                 moss: float = 0.0, chamfer: float = 0.02) -> None:
    """Platten nebeneinander entlang x, zusammen genau «length» lang; z = Unterseite."""
    cuts = [0.0] + [(i + rng.uniform(-0.18, 0.18)) / count for i in range(1, count)] + [1.0]
    for a, b in zip(cuts, cuts[1:]):
        ms.slab(part, ((b - a) * length, depth, height), at((a + b - 1.0) / 2 * length, y, z + height / 2), rng, chamfer,
                moss=moss * rng.uniform(0.2, 1.0), color=tone(rng))


def wall(part: ms.Part, rng: random.Random) -> None:
    ms.rubble(part, (2.0, 0.4, WALL_HEIGHT - CAP + 0.01), Vector((0, 0, 0)), rng, flush_ends=True)
    row_of_slabs(part, 2.0, 3, 0.46, CAP, 0.0, WALL_HEIGHT - CAP, rng, moss=0.8)


def pillar(part: ms.Part, rng: random.Random) -> None:
    ms.rubble(part, (0.5, 0.5, 0.97), Vector((0, 0, 0)), rng, step=0.25)
    ms.slab(part, (0.58, 0.58, 0.14), at(0, 0, 1.03), rng, 0.03, moss=0.8, color=tone(rng))


def plinth(part: ms.Part, rng: random.Random) -> None:
    row_of_slabs(part, 2.0, 4, 0.5, 0.4, 0.0, 0.0, rng, chamfer=0.03)
    ms.mossy_foot(part, 0.12, 0.7)


def stairs(part: ms.Part, rng: random.Random) -> None:
    tread, overhang = 0.08, 0.03
    for i in range(3):          # Aufstieg nach −Y (Godot +Z)
        front = 0.45 - STEP_DEPTH * i
        depth = front + 0.45
        low = STEP_HEIGHT * i
        ms.rubble(part, (1.16, depth - overhang, STEP_HEIGHT - tread + 0.01), Vector((0, (front - overhang - 0.45) / 2, low)), rng)
        cover = STEP_DEPTH if i == 2 else STEP_DEPTH + 0.06
        row_of_slabs(part, 1.2, 2, cover, tread, front - cover / 2, low + STEP_HEIGHT - tread, rng, moss=0.5)


def chimney(part: ms.Part, rng: random.Random) -> None:
    ms.rubble(part, (0.6, 0.6, 4.4), Vector((0, 0, 0)), rng, step=0.4)
    ms.slab(part, (0.72, 0.72, 0.12), at(0, 0, 4.44), rng, 0.025, color=tone(rng))
    for x in (-0.24, 0.24):     # vier Stützen, dazwischen zieht der Rauch ab
        for y in (-0.24, 0.24):
            ms.slab(part, (0.15, 0.15, 0.4), at(x, y, 4.68), rng, 0.015, color=tone(rng))
    ms.slab(part, (0.75, 0.75, 0.14), at(0, 0, 4.93), rng, 0.03, moss=0.6, color=tone(rng))


def fountain(part: ms.Part, rng: random.Random) -> None:
    middle, wall_width, height = 0.1625, 0.14, 0.7      # Trog 2,4 × 1,2 m, Mitte vor dem Brunnenstock
    for side in (-1, 1):
        ms.slab(part, (2.4, wall_width, height), at(0, middle + side * (0.6 - wall_width / 2), height / 2), rng, 0.03,
                moss=0.5, color=tone(rng))
        ms.slab(part, (wall_width, 1.2 - wall_width, height - 0.01), at(side * (1.2 - wall_width / 2), middle, height / 2 - 0.005),
                rng, 0.03, color=tone(rng))
    ends = [(-1.08, -0.48), (1.08, -0.48), (1.08, 0.48), (-1.08, 0.48)]
    part.face([Vector((x, middle + y, 0.61)) for x, y in ends], [(x, middle + y + 0.02) for x, y in ends], "water_basin")     # Abstand vom Strahl
    part.face([Vector((x, middle + y, 0.12)) for x, y in ends], [(x / 1.2, y / 1.2) for x, y in ends], "rock", (0.42, 0.42, 0.40))
    ms.slab(part, (0.33, 0.33, 1.42), at(0, -0.5875, 0.71), rng, 0.035, color=tone(rng))      # Brunnenstock
    ms.slab(part, (0.40, 0.35, 0.12), at(0, -0.5875, 1.46), rng, 0.02, color=tone(rng))
    ms.slab(part, (0.30, 0.30, 0.10), at(0, -0.5875, 1.55), rng, 0.04, moss=0.7, color=tone(rng))
    iron = mx.swatch_uv("eisen")
    spout = [Vector((0, y, z)) for y, z in ((-0.45, 1.22), (-0.15, 1.24), (-0.08, 1.21), (-0.06, 1.16))]
    first = len(part.uvs)
    ms.tube(part, spout, [0.03, 0.028, 0.028, 0.03], 7, mx.PALETTE_MATERIAL_NAME, caps=("", mx.PALETTE_MATERIAL_NAME))
    part.uvs[first:] = [iron] * (len(part.uvs) - first)
    ms.tube(part, [Vector((0, y, z)) for y, z in ((-0.06, 1.17), (-0.05, 1.10), (-0.04, 0.98), (-0.03, 0.84), (-0.02, 0.72), (-0.02, 0.60))],
            [0.026, 0.025, 0.023, 0.024, 0.027, 0.034], 10,
            "water_basin")      # Wasserstrahl
    ms.mossy_foot(part, 0.12, 0.7)


def platform(part: ms.Part, rng: random.Random) -> None:
    slab_height = 0.1
    ms.rubble(part, (4.0, 2.94, 0.5 - slab_height + 0.01), Vector((0, 0, 0)), rng, step=0.5, moss=0.5, flush_ends=True)
    rows, edge = 3, 0.4         # Plattenbelag, vorne (Gleisseite, −Y) eine Reihe schwere Kantensteine
    row_of_slabs(part, 4.0, 4, edge, slab_height, -1.5 + edge / 2, 0.5 - slab_height, rng, chamfer=0.012)
    depth = (3.0 - edge) / rows
    for i in range(rows):
        row_of_slabs(part, 4.0, 5, depth, slab_height, -1.5 + edge + depth * (i + 0.5), 0.5 - slab_height, rng, chamfer=0.01)
    ms.solid(part, (4.0, 0.15, 0.02), at(0, -1.02, 0.502), "markierung_weiss")


PARTS: dict[str, Builder] = {
    "wall_2m": wall,
    "pillar": pillar,
    "plinth_2m": plinth,
    "stairs": stairs,
    "chimney": chimney,
    "fountain": fountain,
    "platform_4m": platform,
}

for index, (name, build_part) in enumerate(PARTS.items()):
    mx.new_scene()
    shape = ms.Part()
    build_part(shape, random.Random(200 + index))
    shape.build("Model", smooth_angle=35.0)
    mx.export_model(f"kit_stein_{name}", AREA)
