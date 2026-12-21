# Bausatz «kit_zaun»: Pfosten, Zaunelement und Tor aus verwittertem Holz
# (Auftrag 5, Bild documentation/grafik/bilder/bausatz/kit_zaun_style.png).
# Aussenmasse und Pivot wie bei den früheren Platzhaltern; Kollision in scenes/buildings/kits/kit_zaun/*.tscn.
#
# Ausführen: python tools/blender/build_models.py kit_zaun --import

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

GRAY_STRIPS: tuple = (1, 3, 5)          # verwitterte Bretter der Textur
WOOD: ms.Color = (1.05, 0.97, 0.88)


def tone(rng: random.Random) -> ms.Color:
    factor = rng.uniform(0.9, 1.05)
    return tuple(c * factor for c in WOOD)


def rail(part: ms.Part, x: float, y: float, z: float, length: float, height: float, depth: float, rng: random.Random) -> None:
    """Krumme, von Hand gespaltene Latte entlang x; (x, y, z) = Mitte."""
    ms.board(part, (height, depth, length), ms.lying_x(x, y, z, length), rng.choice(GRAY_STRIPS), rng, chamfer=0.018,
             color=tone(rng), segments=5, wobble=0.012)


def fence(part: ms.Part, rng: random.Random) -> None:
    for z in (0.45, 0.88):
        rail(part, 0, 0.026, z, 2.0, 0.12, 0.05, rng)
    ms.board(part, (0.10, 0.045, 1.0), ms.upright(0, -0.024, 0), 3, rng, color=tone(rng), segments=5, wobble=0.004)
    ms.mossy_foot(part, 0.2, 0.7)
    ms.settle(part)


def fence_post(part: ms.Part, rng: random.Random) -> None:
    ms.post(part, 0.12, 1.1, 0, 0, 1, rng, WOOD)


def gate(part: ms.Part, rng: random.Random) -> None:
    """Tor mit vier Latten, Strebe und Eisenbeschlägen; Pivot an der Angel (links)."""
    front = 0.045
    for x in (0.07, 1.93):
        ms.board(part, (0.10, 0.05, 0.92), ms.upright(x, 0, 0.14), rng.choice(GRAY_STRIPS), rng, color=tone(rng))
    for z in (0.22, 0.47, 0.72, 0.97):
        rail(part, 1.0, -0.002, z, 1.78, 0.10, 0.04, rng)
    low, high = Vector((0.12, front, 0.24)), Vector((1.88, front, 0.96))
    length = (high - low).length
    brace = Matrix.Translation(low) @ Matrix.Rotation(math.atan2(high.x - low.x, high.z - low.z), 4, "Y")
    ms.board(part, (0.10, 0.035, length), brace, 3, rng, color=tone(rng))
    for z in (0.22, 0.97):      # Bänder und Angeln
        ms.solid(part, (0.46, 0.012, 0.05), Matrix.Translation((0.25, front + 0.022, z)), "eisen", tip=0.05)
        ms.solid(part, (0.03, 0.05, 0.14), Matrix.Translation((0.015, front, z)), "eisen")
    ms.solid(part, (0.26, 0.02, 0.025), Matrix.Translation((1.87, front - 0.005, 0.72)), "eisen")      # Riegel
    ms.solid(part, (0.03, 0.03, 0.15), Matrix.Translation((0.02, 0, 0.075)), "eisen")                 # Zapfen am Boden
    ms.settle(part, center_x=False)


PARTS: dict[str, Builder] = {
    "fence_2m": fence,
    "post": fence_post,
    "gate_2m": gate,
}

for index, (name, build_part) in enumerate(PARTS.items()):
    mx.new_scene()
    shape = ms.Part()
    build_part(shape, random.Random(400 + index))
    shape.build("Model", smooth_angle=35.0)
    mx.export_model(f"kit_zaun_{name}", AREA)
