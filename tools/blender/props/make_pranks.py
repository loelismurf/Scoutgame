# Sachen für die Streiche (E-174): Zahnpasta für die Türklinke, Kuhglocke für den Rücken, Schnauz aus schwarzer Wolle.
# Die Zahnpasta sitzt schon am Türring (Ursprung = Schwelle unter der Türmitte, +Y = vom Haus weg), Glocke und Schnauz an einer
# stehenden Figur (Ursprung zwischen den Füssen, +Y = Blickrichtung). Masse der Türen: house_shapes.door.
#
# Ausführen: python tools/blender/build_models.py make_pranks --import

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import SIDEWAYS  # noqa: E402
from mathutils import Vector  # noqa: E402

PASTE: ms.Color = hs.paint(0.93, 0.96, 0.95)
MINT: ms.Color = hs.paint(0.35, 0.72, 0.68)
WOOL: ms.Color = hs.paint(0.07, 0.06, 0.06)
RING: Vector = Vector((-0.47, -0.02, 1.03))      # Türring: von aussen gesehen rechts


def squeeze(part: ms.Part, points: list, radii: list[float], color: ms.Color) -> None:
    """Wurst aus der Tube, mit runden Enden."""
    points = [Vector(p) for p in points]
    first, last = (points[1] - points[0]).normalized(), (points[-1] - points[-2]).normalized()
    path = [points[0] - first * radii[0] * 0.7, *points, points[-1] + last * radii[-1] * 0.7]
    ms.tube(part, path, [radii[0] * 0.3, *radii, radii[-1] * 0.3], 10, "tinted", 0.5, colors=[color] * len(path), caps=("tinted", "tinted"))


def toothpaste() -> None:
    stage = bs.Stage("toothpaste")
    circle = [RING + Vector((math.cos(a) * 0.055, 0.004 + 0.007 * math.sin(a * 5), math.sin(a) * 0.055)) for a in [math.radians(200 - 22 * k) for k in range(14)]]
    squeeze(stage.part, circle, [0.017 + 0.004 * math.sin(k * 1.9) for k in range(14)], PASTE)
    squeeze(stage.part, [p + Vector((0, 0.014, 0.004)) for p in circle[1:-1]], [0.0055] * 12, MINT)
    for x, top, low in ((-0.035, -0.045, -0.135), (0.012, -0.055, -0.20), (0.048, -0.03, -0.10)):      # läuft hinunter
        squeeze(stage.part, [RING + Vector((x, 0.004, top)), RING + Vector((x + 0.004, 0.002, (top + low) / 2)), RING + Vector((x + 0.002, 0.004, low))], [0.012, 0.008, 0.013], PASTE)
    pp.finish(stage)


def back_bell() -> None:
    stage = bs.Stage("back_bell")
    top = Vector((0, -0.155, 1.33))
    for side in (-1, 1):                          # Riemen über die Schultern
        pp.leather(stage.part, [(side * 0.085, -0.02, 1.455), (side * 0.07, -0.095, 1.42), (side * 0.035, -0.125, 1.37), top], 0.028, SIDEWAYS)
    pp.bell(stage.part, top, 0.17)
    pp.finish(stage)


def moustache() -> None:
    stage = bs.Stage("moustache")
    for side in (-1, 1):
        points = [(side * 0.003, 0.146, 1.514), (side * 0.016, 0.146, 1.513), (side * 0.032, 0.138, 1.506), (side * 0.047, 0.125, 1.506), (side * 0.056, 0.114, 1.516), (side * 0.054, 0.113, 1.525)]
        squeeze(stage.part, points, [0.0055, 0.0075, 0.0065, 0.0045, 0.0028, 0.0016], WOOL)
    pp.finish(stage)


for make in (toothpaste, back_bell, moustache):
    mx.new_scene()
    make()
