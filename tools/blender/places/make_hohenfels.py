# Ruine Hohenfels im Nebeltal (Kapitel 6 der Geschichte): Turmstumpf, Ringmauer mit Torbogen und Gewölbebogen im Hof.
# Alles aus einzelnen behauenen Blöcken; je höher die Mauer, desto mehr Blöcke fehlen am oberen Rand.
# Ursprung = Mitte des Hofs auf dem Boden. Das Tor schaut nach Süden (Godot +z).
#
# Ausführen: python tools/blender/build_models.py make_hohenfels --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "places"
ROW: float = 0.42               # Höhe einer Steinlage
BLOCK: float = 0.78             # mittlere Länge eines Blocks
THICK: float = 0.62             # Dicke der Mauern
SINK: float = 0.5               # so tief stecken die Mauern im Boden
TOWER: tuple[float, float] = (-5.2, 5.0)
TOWER_RADIUS: float = 3.1


def tint(rng: random.Random) -> ms.Color:
    shade = rng.uniform(0.78, 1.08)
    return shade * 1.04, shade, shade * rng.uniform(0.86, 0.95)


def block(part: ms.Part, at: Vector, turn: float, length: float, height: float, rng: random.Random, top: bool) -> None:
    frame = Matrix.Translation(at) @ Matrix.Rotation(turn + rng.uniform(-0.03, 0.03), 4, "Z")
    ms.slab(part, (length, THICK * rng.uniform(0.94, 1.06), height + 0.035), frame, rng, 0.035, 1.1, 0.95 if top else 0.15, tint(rng), 0.02)


def wall(stage: bs.Stage, start: tuple[float, float], end: tuple[float, float], heights: tuple[float, float], rng: random.Random) -> None:
    """Gerade Mauer; heights = Höhe am Anfang und am Ende, dazwischen bröckelt der Rand."""
    a, b = Vector((*start, 0)), Vector((*end, 0))
    length, turn = (b - a).length, math.atan2(b.y - a.y, b.x - a.x)
    along = (b - a).normalized()
    ragged = [rng.uniform(-0.35, 0.35) for _ in range(12)]

    def top_at(d: float) -> float:
        share = d / length
        return heights[0] + (heights[1] - heights[0]) * share + ragged[min(int(share * 11), 10)]

    row = 0
    while row * ROW < max(heights) + 0.4:
        z = -SINK + (row + 0.5) * ROW
        d = -rng.random() * BLOCK * 0.5 if row % 2 else 0.0
        while d < length:
            size = BLOCK * rng.uniform(0.75, 1.25)
            left, right = max(d, 0.0), min(d + size, length)
            middle = (left + right) / 2
            if right - left > 0.15 and z < top_at(middle):
                block(stage.part, a + along * middle + Vector((0, 0, z)), turn, right - left - 0.015, ROW, rng, z + ROW > top_at(middle))
            d += size
        row += 1
    pieces = max(1, round(length / 2.5))
    for k in range(pieces):         # Kollision folgt grob dem oberen Rand
        p, q = a + along * length * k / pieces, a + along * length * (k + 1) / pieces
        side = along.cross(Vector((0, 0, 1))) * THICK / 2
        high = max(top_at(length * (k + 0.5) / pieces), 0.5)
        stage.hulls.append([corner + side * s + Vector((0, 0, z)) for corner in (p, q) for s in (-1, 1) for z in (-SINK, high)])


def tower(stage: bs.Stage, rng: random.Random) -> None:
    """Runder Stumpf: im Nordwesten noch hoch, zum Hof hin eingestürzt; die Tür schaut zum Hof."""
    center = Vector((*TOWER, 0))
    door = math.radians(-43)
    count = 24

    def top_at(angle: float) -> float:
        return 4.1 + 2.6 * math.cos(angle - math.radians(140)) + 0.35 * math.sin(angle * 5)

    def is_door(angle: float, z: float, reach: float) -> bool:
        away = abs((angle - door + math.pi) % math.tau - math.pi) * TOWER_RADIUS
        return away < 0.75 + reach and z < 2.15

    for row in range(17):
        z = -SINK + (row + 0.5) * ROW
        for k in range(count):
            angle = math.tau * (k + 0.5 * (row % 2)) / count
            high = top_at(angle)
            if z < high and not is_door(angle, z, 0.12):
                at = center + ps.around(angle) * TOWER_RADIUS + Vector((0, 0, z))
                block(stage.part, at, angle + math.pi / 2, math.tau * TOWER_RADIUS / count, ROW, rng, z + ROW > high)
    lintel = center + ps.around(door) * TOWER_RADIUS + Vector((0, 0, 2.33))
    ms.slab(stage.part, (2.3, THICK * 1.15, 0.4), Matrix.Translation(lintel) @ Matrix.Rotation(door + math.pi / 2, 4, "Z"), rng, 0.04, 1.1, 0.3, tint(rng), 0.03)
    for k in range(16):             # Kollision: ein Kranz aus 16 Stücken, die Tür bleibt offen
        angle = math.tau * k / 16
        if is_door(angle, 1.0, 0.0):
            continue
        out, side = ps.around(angle), ps.around(angle + math.pi / 2) * 0.64
        stage.hulls.append([center + out * (TOWER_RADIUS + THICK / 2 * s) + side * t + Vector((0, 0, z)) for s in (-1, 1) for t in (-1, 1) for z in (-SINK, top_at(angle))])


def arch(stage: bs.Stage, center: tuple[float, float], turn: float, half: float, spring: float, rng: random.Random) -> None:
    """Torbogen: zwei Pfeiler und ein Halbkreis aus Keilsteinen."""
    frame = Matrix.Translation((*center, 0)) @ Matrix.Rotation(turn, 4, "Z")
    for side in (-1, 1):
        for row in range(math.ceil((spring + SINK) / ROW)):
            ms.slab(stage.part, (0.78, 0.85, ROW - 0.015), frame @ Matrix.Translation((side * (half + 0.4), 0, -SINK + (row + 0.5) * ROW)), rng, 0.035, 1.1, 0.1, tint(rng), 0.025)
        corners = [frame @ Vector((side * (half + x), y, z)) for x in (0.0, 0.8) for y in (-0.42, 0.42) for z in (-SINK, spring + 1.2)]
        stage.hulls.append(corners)
    stones = 11
    for k in range(stones):
        angle = math.pi * (k + 0.5) / stones
        at = Vector((math.cos(angle) * (half + 0.3), 0, spring + math.sin(angle) * (half + 0.3)))
        ms.slab(stage.part, (0.6, 0.85, math.pi * (half + 0.3) / stones - 0.01), frame @ Matrix.Translation(at) @ Matrix.Rotation(-angle, 4, "Y"), rng, 0.035, 1.1, 0.5, tint(rng), 0.025)


def fallen(stage: bs.Stage, at: tuple[float, float], count: int, spread: float, rng: random.Random) -> None:
    for _ in range(count):
        x, y = at[0] + rng.gauss(0, spread), at[1] + rng.gauss(0, spread)
        size = (rng.uniform(0.45, 0.85), rng.uniform(0.4, 0.62), rng.uniform(0.3, 0.42))
        frame = Matrix.Translation((x, y, size[2] * 0.3)) @ Matrix.Rotation(rng.random() * math.tau, 4, "Z") @ Matrix.Rotation(rng.uniform(-0.35, 0.35), 4, "X")
        ms.slab(stage.part, size, frame, rng, 0.04, 1.1, 0.95, tint(rng), 0.04)


def ruin() -> None:
    rng = random.Random(618)
    stage = bs.Stage("hohenfels_ruin")
    tower(stage, rng)
    wall(stage, (-2.0, 6.4), (7.4, 6.4), (3.6, 2.4), rng)       # Norden
    wall(stage, (7.4, 6.4), (7.4, 0.6), (2.6, 0.7), rng)        # Osten, zur Hälfte eingestürzt
    wall(stage, (7.4, -3.2), (7.4, -6.2), (0.9, 2.0), rng)
    wall(stage, (7.4, -6.2), (2.1, -6.2), (2.0, 2.6), rng)      # Süden rechts vom Tor
    wall(stage, (-2.1, -6.2), (-7.2, -6.2), (2.6, 1.0), rng)    # … und links
    wall(stage, (-7.2, -6.2), (-7.2, 2.4), (1.0, 2.2), rng)     # Westen
    arch(stage, (0, -6.2), 0.0, 1.25, 1.75, rng)
    for spot, count, spread in (((7.8, -1.4), 12, 0.9), ((-1.8, 3.2), 7, 0.7), ((5.6, 4.9), 5, 0.6), ((-5.8, -5.0), 5, 0.5)):
        fallen(stage, spot, count, spread, rng)
    stage.build()
    mx.export_model(stage.name, AREA)


mx.new_scene()
ruin()
