# Bausatz «kit_pionier»: geschälte Rundhölzer, Kreuzbund, Pflock, Blache
# (Auftrag 5, Bild documentation/grafik/bilder/bausatz/kit_pionier_style.png).
# Aussenmasse und Pivot wie bei den früheren Platzhaltern; Kollision in scenes/buildings/kits/kit_pionier/*.tscn.
#
# Ausführen: python tools/blender/build_models.py kit_pionier --import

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

LOG_RADIUS: float = 0.08
LOG_COLOR: ms.Color = (0.95, 0.92, 0.88)
ROPE_RADIUS: float = 0.012
ROPE_TILE: float = 0.36         # Meter Seil pro Wiederholung der Textur
TARP_SIZE: float = 3.0
HEM: float = 0.07               # Breite des Saums der Blache


def log(length: float) -> Builder:
    def build(part: ms.Part, rng: random.Random) -> None:
        half, bevel = length / 2, 0.012
        xs = [-half, -half + bevel, -length / 6, length / 6, half - bevel, half]
        radii = [LOG_RADIUS - bevel, LOG_RADIUS, LOG_RADIUS * 0.98, LOG_RADIUS, LOG_RADIUS, LOG_RADIUS - bevel]
        path = [Vector((x, 0, LOG_RADIUS)) for x in xs]
        ms.tube(part, path, radii, 10, "log_peeled", tile=1.6, repeat=2, colors=[LOG_COLOR] * len(xs), caps=("wood_end", "wood_end"))
    return build


def loop(part: ms.Part, points: list[Vector]) -> None:
    """Geschlossene Seilwindung durch die Punkte."""
    ms.tube(part, points + [points[0]], [ROPE_RADIUS] * (len(points) + 1), 5, "rope", tile=ROPE_TILE, repeat=2)


def lashing(part: ms.Part, rng: random.Random) -> None:
    """Kreuzbund für ein stehendes Rundholz und eines quer davor (entlang X): zwei schräge Lagen und Würgewindungen."""
    corners = 12
    for layer, direction in enumerate((1, -1)):
        along = Vector((1, 0, direction)).normalized()
        across = Vector((1, 0, -direction)).normalized()
        grow = layer * ROPE_RADIUS * 1.6            # zweite Lage liegt auf der ersten
        half, deep = 0.128 + grow, 0.172 + grow
        for i in range(4):
            shift = across * (i - 1.5) * ROPE_RADIUS * 2.1
            points = []
            for k in range(corners):
                c, s = math.cos(k / corners * math.tau), math.sin(k / corners * math.tau)
                # Oval mit flachen Seiten: Das Seil liegt am Holz an.
                points.append(shift + along * half * math.copysign(abs(c) ** 0.6, c) + Vector((0, 1, 0)) * deep * math.copysign(abs(s) ** 0.6, s))
            loop(part, points)
    for i in range(3):
        y = (i - 1) * ROPE_RADIUS * 2.1
        loop(part, [Vector((math.cos(k / corners * math.tau) * 0.142, y, math.sin(k / corners * math.tau) * 0.142)) for k in range(corners)])
    shift = ms.settle(part)
    print(f"[kit_pionier] Kreuzbund: Mitte der Kreuzung {shift.z:.3f} m über dem Pivot")


def stake(part: ms.Part, rng: random.Random) -> None:
    heights = [0.0, 0.14, 0.16, 0.42, 0.45]
    radii = [0.003, 0.032, 0.035, 0.035, 0.027]
    ms.tube(part, [Vector((0, 0, z)) for z in heights], radii, 8, "log_peeled", tile=1.2, repeat=1,
            colors=[ms.WHITE, ms.WHITE, LOG_COLOR, LOG_COLOR, LOG_COLOR], caps=("", "wood_end"))


def tarp(part: ms.Part, rng: random.Random) -> None:
    """Blache mit Saum, Ösen und leichten Falten, von beiden Seiten sichtbar."""
    half = TARP_SIZE / 2
    inner = 7
    lines = [-half] + [-half + HEM + (TARP_SIZE - 2 * HEM) * i / inner for i in range(inner + 1)] + [half]

    def height(x: float, y: float) -> float:
        middle = max(0.0, 1.0 - (max(abs(x), abs(y)) / half) ** 3)
        return 0.02 + 0.045 * middle * (0.5 + 0.3 * math.sin(2.1 * x + 1.3 * y) + 0.2 * math.sin(3.4 * y - 1.7 * x))

    def shade(i: int, j: int) -> ms.Color:
        edge = min(i, j, len(lines) - 2 - i, len(lines) - 2 - j) == 0
        value = 0.80 if edge else 1.0
        return (value, value, value)

    for i in range(len(lines) - 1):
        for j in range(len(lines) - 1):
            spots = [(lines[i], lines[j]), (lines[i + 1], lines[j]), (lines[i + 1], lines[j + 1]), (lines[i], lines[j + 1])]
            uvs = [(x / 1.2, y / 1.2) for x, y in spots]
            top = [Vector((x, y, height(x, y))) for x, y in spots]
            part.face(top, uvs, "canvas", shade(i, j))
            part.face([p - Vector((0, 0, 0.012)) for p in reversed(top)], list(reversed(uvs)), "canvas", tuple(c * 0.85 for c in shade(i, j)))
    uv = mx.swatch_uv("messing")
    for x in (-1, 1):           # Ösen in den Ecken
        for y in (-1, 1):
            center = Vector((x * (half - 0.09), y * (half - 0.09), height(half - 0.09, half - 0.09) + 0.004))
            for k in range(8):
                a, b = k / 8 * math.tau, (k + 1) / 8 * math.tau
                ring = [center + Vector((math.cos(t), math.sin(t), 0)) * r for t, r in ((a, 0.018), (a, 0.04), (b, 0.04), (b, 0.018))]
                part.face(ring, [uv] * 4, mx.PALETTE_MATERIAL_NAME)
    ms.settle(part)


PARTS: dict[str, Builder] = {
    "log_2m": log(2.0),
    "log_4m": log(4.0),
    "lashing": lashing,
    "stake": stake,
    "tarp_3x3": tarp,
}

for index, (name, build_part) in enumerate(PARTS.items()):
    mx.new_scene()
    shape = ms.Part()
    build_part(shape, random.Random(300 + index))
    shape.build("Model", smooth_angle=50.0)
    mx.export_model(f"kit_pionier_{name}", AREA)
