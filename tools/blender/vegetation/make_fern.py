# Farn (Stil-Test, Bild documentation/grafik/bilder/stiltest/fern_concept.png): gebogene Wedel aus dem Laub-Atlas.
#
# Ausführen: python tools/blender/build_models.py fern --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Vector  # noqa: E402

NAME: str = "fern"
AREA: str = "vegetation"

FRONDS: int = 9
LENGTH: float = 0.95        # Länge eines Wedels
RISE: float = 0.62          # höchster Punkt des Bogens
WIDTH: float = 0.62         # Kartenbreite (der Wedel füllt gut die Hälfte)
SEED: int = 5


def outward(point: Vector) -> Vector:
    return (Vector((point.x, point.y, 0.0)) * 0.6 + Vector((0, 0, 0.9))).normalized()


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    for i in range(FRONDS):
        angle = (i + rng.uniform(-0.2, 0.2)) / FRONDS * math.tau
        direction = Vector((math.cos(angle), math.sin(angle), 0.0))
        size = rng.uniform(0.78, 1.08)
        reach, rise = LENGTH * size * 0.78, RISE * size * rng.uniform(0.85, 1.15)
        path = [direction * reach * s + Vector((0, 0, rise * (2.6 * s - 1.95 * s * s) - 0.02))
                for s in (0.0, 0.3, 0.6, 0.82, 1.0)]
        ms.leaf_card(part, "fern", path, direction.cross(Vector((0, 0, 1))), WIDTH * size, outward,
                     sway=(0.0, 0.55), shade=(0.55, 1.1), fold=0.035)
    part.build("Fern")
    mx.export_model(NAME, AREA)


build()
