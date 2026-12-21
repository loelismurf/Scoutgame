# Bausatz «kit_holz»: alle 12 Teile (Stil-Test, Bild documentation/grafik/bilder/stiltest/kit_holz_style.png).
# Einzelne Bretter, Balken und Schindeln mit gefasten Kanten und der Brettertextur; ein Material für alles.
# Aussenmasse und Pivot sind genau wie bei den früheren Platzhaltern – Gebäude bleiben unverändert.
# Kollision und Name stehen in den Szenen scenes/buildings/kits/kit_holz/*.tscn.
#
# Ausführen: python tools/blender/build_models.py kit_holz --import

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

WALL_HEIGHT: float = 3.0
BOARD_WIDTH: float = 0.25           # ungefähre Brettbreite der Wände
SILL_HEIGHT: float = 0.2            # Schwelle unten
GABLE_WIDTH: float = 4.0
GABLE_HEIGHT: float = 1.4004        # Dachneigung 35°
ROOF_ANGLE: float = 0.6109
ROOF_LENGTH: float = 2.8078         # Länge einer Dachseite
ROOF_CENTER: tuple[float, float] = (1.1787, 0.8462)  # Mitte einer Dachseite (Tiefe, Höhe)
SHINGLE_ROWS: int = 10
SHINGLE_WIDTH: float = 0.29

# Farbfaktoren auf die Brettertextur (1 = Textur unverändert)
WALL: tuple = (0.92, 0.86, 0.80)
BEAM: tuple = (1.02, 0.95, 0.86)      # Balken heller und wärmer als die Wand
DARK: tuple = (0.62, 0.55, 0.50)
FLOOR: tuple = (1.05, 1.0, 0.92)
SHUTTER: tuple = (0.42, 0.60, 0.88)   # blaue Läden wie im Stilbild
SHINGLE: tuple = (0.78, 0.66, 0.58)
TILE_RED: tuple = (1.15, 0.48, 0.36)  # Dorfdächer: rotbraun wie bisher «ziegel»

WARM_STRIPS: tuple = (0, 2, 4)        # Bretter der Textur: gerade = warm, ungerade = grau verwittert
GRAY_STRIPS: tuple = (1, 3, 5)

Builder = Callable[[ms.Part, random.Random], None]


def vary(color: tuple, rng: random.Random, amount: float = 0.08) -> tuple:
    factor = rng.uniform(1.0 - amount, 1.0 + amount)
    return tuple(c * factor for c in color)


def boards_between(part: ms.Part, x0: float, x1: float, z0: float, z1: float, rng: random.Random,
                   thickness: float = 0.16, color: tuple = WALL, top: Callable[[float], float] | None = None) -> None:
    """Senkrechte Bretter nebeneinander von x0 bis x1. Zwei von drei Brettern sind verwittert (grau)."""
    count = max(1, round((x1 - x0) / BOARD_WIDTH))
    width = (x1 - x0) / count
    for i in range(count):
        x = x0 + (i + 0.5) * width
        strip = rng.choice(GRAY_STRIPS if i % 3 else WARM_STRIPS)
        local_top = None if top is None else (lambda local, center=x: max(top(center + local), 0.012))
        ms.board(part, (width, thickness * rng.uniform(0.9, 1.0), z1 - z0), ms.upright(x, 0.0, z0), strip, rng,
                 chamfer=0.014, color=vary(color, rng), top=local_top)


def beam_x(part: ms.Part, x: float, y: float, z: float, length: float, height: float, depth: float,
           rng: random.Random, color: tuple = BEAM, chamfer: float = 0.02, strips: tuple = WARM_STRIPS) -> None:
    """Waagrechter Balken; (x, y, z) = Mitte. Dicke Balken zeigen am Ende Jahrringe."""
    ms.board(part, (height, depth, length), ms.lying_x(x, y, z, length), rng.choice(strips), rng, chamfer=chamfer,
             color=vary(color, rng, 0.05), end_material="wood_end" if min(height, depth) > 0.12 else "planks")


def sill_and_plate(part: ms.Part, length: float, rng: random.Random) -> None:
    """Schwelle unten und Rähm oben – die waagrechten Balken jeder Wand."""
    beam_x(part, 0, 0, SILL_HEIGHT / 2, length, SILL_HEIGHT, 0.24, rng, DARK)
    beam_x(part, 0, 0, WALL_HEIGHT - 0.09, length, 0.18, 0.22, rng, BEAM)


def wall(length: float) -> Builder:
    def build(part: ms.Part, rng: random.Random) -> None:
        boards_between(part, -length / 2, length / 2, SILL_HEIGHT - 0.01, WALL_HEIGHT - 0.17, rng)
        sill_and_plate(part, length, rng)
    return build


def wall_window(part: ms.Part, rng: random.Random) -> None:
    low, high = SILL_HEIGHT - 0.01, WALL_HEIGHT - 0.17
    boards_between(part, -1.0, -0.5, low, high, rng)
    boards_between(part, 0.5, 1.0, low, high, rng)
    boards_between(part, -0.5, 0.5, low, 1.0, rng)
    boards_between(part, -0.5, 0.5, 2.0, high, rng)
    sill_and_plate(part, 2.0, rng)
    for x in (-0.47, 0.47):  # Rahmen
        ms.board(part, (0.08, 0.2, 1.0), ms.upright(x, 0, 1.0), 0, rng, color=BEAM)
    beam_x(part, 0, 0, 2.02, 1.16, 0.12, 0.24, rng)
    beam_x(part, 0, 0, 0.97, 1.2, 0.07, 0.36, rng)  # Fensterbank
    ms.board(part, (0.04, 0.06, 1.0), ms.upright(0, 0, 1.0), 2, rng, color=BEAM, chamfer=0.006)  # Sprossen
    beam_x(part, 0, 0, 1.5, 0.9, 0.04, 0.06, rng, chamfer=0.006)
    corners = [(-0.45, 1.0), (0.45, 1.0), (0.45, 2.0), (-0.45, 2.0)]
    uvs = [(0, 0), (1, 0), (1, 1), (0, 1)]
    part.face([Vector((-x, 0.012, z)) for x, z in corners], uvs, "window_glass")
    part.face([Vector((x, -0.012, z)) for x, z in corners], uvs, "window_glass")
    for side in (-1, 1):  # Fensterläden auf der Vorderseite (+Y), offen
        for k in range(2):
            ms.board(part, (0.16, 0.035, 1.02), ms.upright(side * (0.60 + 0.165 * k), 0.115, 0.99),
                     rng.choice(GRAY_STRIPS), rng, color=vary(SHUTTER, rng, 0.06), chamfer=0.006)
        for z in (1.2, 1.8):
            beam_x(part, side * 0.682, 0.14, z, 0.33, 0.07, 0.02, rng, SHUTTER, 0.004, GRAY_STRIPS)


def wall_door(part: ms.Part, rng: random.Random) -> None:
    high = WALL_HEIGHT - 0.17
    boards_between(part, -1.0, -0.68, 0.0, high, rng)
    boards_between(part, 0.68, 1.0, 0.0, high, rng)
    boards_between(part, -0.68, 0.68, 2.3, high, rng)
    for x in (-0.65, 0.65):  # Türpfosten; Öffnung 1,2 m
        ms.board(part, (0.10, 0.24, 2.2), ms.upright(x, 0, 0), 2, rng, color=BEAM, chamfer=0.02)
    beam_x(part, 0, 0, 2.27, 1.4, 0.14, 0.26, rng)
    beam_x(part, 0, 0, WALL_HEIGHT - 0.09, 2.0, 0.18, 0.22, rng)


def corner(part: ms.Part, rng: random.Random) -> None:
    ms.board(part, (0.3, 0.3, WALL_HEIGHT), ms.upright(0, 0, 0), 0, rng, chamfer=0.035, color=BEAM,
             end_material="wood_end")


def beam(part: ms.Part, rng: random.Random) -> None:
    beam_x(part, 0, 0, 0.1, 2.0, 0.2, 0.2, rng, chamfer=0.025)


def floor(part: ms.Part, rng: random.Random) -> None:
    for i in range(8):
        lying = ms.lying_y(-0.875 + 0.25 * i, 0, 0.1, 2.0)
        ms.board(part, (0.25, 0.2, 2.0), lying, rng.choice(WARM_STRIPS), rng, color=vary(FLOOR, rng), chamfer=0.008)


def gable(part: ms.Part, rng: random.Random) -> None:
    def edge(x: float) -> float:
        return GABLE_HEIGHT * (1.0 - abs(x) / (GABLE_WIDTH / 2))

    boards_between(part, -2.0, 2.0, 0.0, GABLE_HEIGHT, rng, thickness=0.14, top=edge)
    trim_length, trim_x = 2.06, 0.93
    for side in (-1, 1):  # Zierbrett entlang der Schräge, auf beiden Seiten des Giebels sichtbar
        lie = (Matrix.Translation((side * trim_x, 0, edge(trim_x) - 0.08)) @ Matrix.Rotation(side * ROOF_ANGLE, 4, "Y")
               @ Matrix.Translation((-trim_length / 2, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
        ms.board(part, (0.13, 0.2, trim_length), lie, 0, rng, color=BEAM, chamfer=0.015)


def roof(color: tuple, strips: tuple) -> Builder:
    def build(part: ms.Part, rng: random.Random) -> None:
        depth, height = ROOF_CENTER
        for side in (-1, 1):
            # Koordinaten einer Dachseite: x entlang First, y hangabwärts, z senkrecht zur Dachfläche
            turn = Matrix.Rotation(0.0 if side > 0 else math.pi, 4, "Z")
            slope = turn @ Matrix.Translation((0, depth, height)) @ Matrix.Rotation(-ROOF_ANGLE, 4, "X")
            for i in range(4):  # Unterdach: von innen sichtbare Bretter
                ms.board(part, (0.5, 0.03, ROOF_LENGTH), slope @ ms.lying_y(-0.75 + 0.5 * i, 0, -0.035, ROOF_LENGTH),
                         rng.choice(WARM_STRIPS), rng, color=vary(DARK, rng), chamfer=0.004)
            row_length = ROOF_LENGTH / SHINGLE_ROWS
            for row in range(SHINGLE_ROWS):
                y_low = ROOF_LENGTH / 2 - row * row_length
                y_high = max(y_low - row_length * 1.25, -ROOF_LENGTH / 2)
                edges = shingle_edges(row, rng)
                for x0, x1 in zip(edges, edges[1:]):
                    jitter = rng.uniform(-0.035, 0.0) if row > 0 else 0.0
                    shingle(part, slope, (x0, x1), (y_low + jitter, y_high), vary(color, rng, 0.2),
                            rng.choice(strips), rng)
    return build


def shingle_edges(row: int, rng: random.Random) -> list[float]:
    """Fugen einer Schindelreihe von x = −1 bis 1; jede zweite Reihe ist versetzt."""
    edges = [-1.0]
    while edges[-1] < 1.0:
        first = 0.5 if len(edges) == 1 and row % 2 else 1.0
        edges.append(edges[-1] + SHINGLE_WIDTH * first * rng.uniform(0.8, 1.2))
    edges[-1] = 1.0
    if edges[-1] - edges[-2] < 0.08:
        del edges[-2]
    return edges


def shingle(part: ms.Part, slope: Matrix, x_range: tuple[float, float], y_range: tuple[float, float], color: tuple,
            strip: int, rng: random.Random) -> None:
    """Eine Schindel: Deckfläche (unten angehoben, oben unter der nächsten Reihe), Unterkante und Seiten."""
    gap = 0.005
    left = x_range[0] + (gap if x_range[0] > -1.0 else 0.0)
    right = x_range[1] - (gap if x_range[1] < 1.0 else 0.0)
    y_low, y_high = y_range
    lift = 0.045 + rng.uniform(-0.008, 0.005)
    low_left, low_right = (left, y_low, lift), (right, y_low, lift)
    high_left, high_right = (left, y_high, 0.0), (right, y_high, 0.0)
    base_left, base_right = (left, y_low, lift - 0.04), (right, y_low, lift - 0.04)
    u0 = (strip + 0.09) / ms.PLANK_STRIPS
    u1 = u0 + 0.82 / ms.PLANK_STRIPS
    v0 = rng.random()
    v1 = v0 + (y_low - y_high) / ms.PLANK_TILE

    def add(points: list, uvs: list, shade: float) -> None:
        part.face([slope @ Vector(p) for p in points], uvs, "planks", tuple(c * shade for c in color))

    add([low_left, high_left, high_right, low_right], [(u0, v0), (u0, v1), (u1, v1), (u1, v0)], 1.0)
    add([base_left, low_left, low_right, base_right], [(u0, v0), (u0, v0 + 0.03), (u1, v0 + 0.03), (u1, v0)], 0.7)
    side_uvs = [(u0, v0), (u0 + 0.02, v0), (u0 + 0.02, v1)]
    add([high_left, low_left, base_left], side_uvs, 0.7)
    add([base_right, low_right, high_right], side_uvs, 0.7)


def ridge(part: ms.Part, rng: random.Random) -> None:
    """Firstabdeckung 2 m: zwei Bretter, die sich oben treffen (Grundmass 2 × 0,5 × 0,2 m)."""
    width = 0.25
    height = width * math.tan(ROOF_ANGLE)  # gleiche Neigung wie das Dach, liegt flach auf
    angle = ROOF_ANGLE
    for side in (-1, 1):  # die Brettbreite läuft vom First nach aussen unten
        across = Matrix.Translation((0, side * width / 2, height / 2)) @ Matrix.Rotation(-side * angle, 4, "X")
        frame = across @ ms.lying_x(0, 0, -0.02, 2.0) @ Matrix.Rotation(math.pi / 2, 4, "Z")
        ms.board(part, (math.hypot(width, height) - 0.03, 0.035, 2.0), frame, 1, rng, color=vary(SHINGLE, rng, 0.05),
                 chamfer=0.006)
    lowest = min(p.z for p in part.points)
    for point in part.points:
        point.z -= lowest


PARTS: dict[str, Builder] = {
    "wall_1m": wall(1.0),
    "wall_2m": wall(2.0),
    "wall_4m": wall(4.0),
    "wall_window_2m": wall_window,
    "wall_door_2m": wall_door,
    "corner": corner,
    "beam_2m": beam,
    "floor_2x2": floor,
    "gable_4m": gable,
    "roof_2m": roof(TILE_RED, GRAY_STRIPS),
    "roof_shingle_2m": roof(SHINGLE, WARM_STRIPS + GRAY_STRIPS),
    "roof_ridge_2m": ridge,
}

for index, (name, build_part) in enumerate(PARTS.items()):
    mx.new_scene()
    shape = ms.Part()
    build_part(shape, random.Random(100 + index))
    shape.build("Model", smooth_angle=30.0)
    mx.export_model(f"kit_holz_{name}", AREA)
