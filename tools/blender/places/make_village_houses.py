# Die Häuser von Lindwil (Auftrag 7, Bilder documentation/grafik/bilder/orte/lw_*_concept.png).
# Geschlossene Häuser: Alles, was man tun kann, liegt davor. Jede Funktion ist ein Haus, die Masse stehen in ihrer ersten
# Zeile (halbe Breite und Tiefe, Traufhöhe, Firsthöhe). x bei Fenstern und Türen ist von aussen gesehen nach rechts.
#
# Ausführen: python tools/blender/build_models.py village_houses --import
# Nur einzelne Häuser: Umgebungsvariable HOUSES="bakery,shop" setzen.

import math
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import annex_shapes as ax  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from house_model import House  # noqa: E402
from house_shapes import BLUE, BROWN, DARK, GREEN, HONEY, WARM, WindowStyle  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

# Etwas grössere Ziegel für grosse Dächer, damit die Modelle im Dreiecks-Budget bleiben.
LARGE_TILES: cs.Covering = cs.ROOF_TILES._replace(tile=2.80, tile_x=2.275, column=0.284375)

PLASTER: tuple[str, ms.Color] = ("plaster", (0.97, 0.88, 0.72))
RUBBLE: tuple[str, ms.Color] = ("rubble", (1.02, 0.98, 0.92))
GABLES: tuple[str, ...] = ("front", "back")
FLANKS: tuple[str, ...] = ("left", "right")


def move(x: float, y: float, z: float = 0.0, turn: float = 0.0) -> Matrix:
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")


def shop_window(house: House, o: hs.Opening, wood: hs.Wood, goods: list[list[str]]) -> None:
    """Schaufenster an der Vorderseite: Kasten mit Tablaren und Ware hinter Sprossen. goods: Ware je Tablar, von unten."""
    part, rng, frame, deep = house.part, house.rng, house.frame("front"), 0.45
    for corners in ([(o.left, deep, o.z), (o.right, deep, o.z), (o.right, deep, o.top), (o.left, deep, o.top)],
                    [(o.left, 0.1, o.z), (o.left, deep, o.z), (o.left, deep, o.top), (o.left, 0.1, o.top)],
                    [(o.right, deep, o.z), (o.right, 0.1, o.z), (o.right, 0.1, o.top), (o.right, deep, o.top)],
                    [(o.left, 0.1, o.top), (o.left, deep, o.top), (o.right, deep, o.top), (o.right, 0.1, o.top)]):
        part.face([frame @ Vector(p) for p in corners], [((p[0] + p[1]) / 1.2, p[2] / 1.5) for p in corners], "planks", (0.45, 0.36, 0.28))
    for level, row in enumerate(goods):
        height = o.z + 0.03 + level * o.height / len(goods)
        hs.box(part, (o.width, deep, 0.04), frame @ Matrix.Translation((o.x, deep / 2 + 0.05, height)), WARM, rng)
        for i, kind in enumerate(row):
            spot = o.x + ((i + 0.5) / len(row) - 0.5) * o.width
            ax.produce(part, frame @ Matrix.Translation((spot, 0.27, height + 0.02)), (o.width / len(row) - 0.12, 0.32), kind, rng)
    for i in range(1, 3):
        hs.box(part, (0.05, 0.05, o.height), frame @ Matrix.Translation((o.left + o.width * i / 3, 0.05, o.z + o.height / 2)), wood, rng)
    hs.box(part, (o.width, 0.05, 0.05), frame @ Matrix.Translation((o.x, 0.05, o.z + o.height / 2 + 0.02)), wood, rng)
    for side in (o.left - 0.06, o.right + 0.06):
        hs.wood_beam(part, frame, (side, -0.03, o.z - 0.05), (side, -0.03, o.top + 0.1), (0.13, 0.14), wood, rng)
    hs.wood_beam(part, frame, (o.left - 0.2, -0.03, o.top + 0.08), (o.right + 0.2, -0.03, o.top + 0.08), (0.15, 0.15), wood, rng)
    hs.wood_beam(part, frame, (o.left - 0.22, -0.11, o.z - 0.06), (o.right + 0.22, -0.11, o.z - 0.06), (0.12, 0.34), wood, rng)
    for side in (o.left + 0.1, o.right - 0.1):
        hs.wood_beam(part, frame, (side, 0.0, o.z - 0.42), (side, -0.20, o.z - 0.12), (0.10, 0.10), wood, rng, hs.SIDEWAYS)


def potted_plant(house: House, at: Vector, plants: tuple[str, ...] = ("geraniums",)) -> None:
    """Blumentopf neben einer Tür; at = Mitte am Boden (Haus-Koordinaten)."""
    pot = ms.Part()
    ms.tube(pot, [at, at + Vector((0, 0, 0.30)), at + Vector((0, 0, 0.36))], [0.13, 0.19, 0.21], 10, "x")
    cs.iron(house.part, pot, "ziegel")
    for turn in range(3):
        ps.crossed(house.part, [house.rng.choice(plants)], 2, 0.55, 0.02, 0.4, turn=turn * 1.1, at=at + Vector((0, 0, 0.30)))


# ---------------------------------------------------------------------------------------------- Dorfplatz

def bakery() -> None:
    """Bäckerei Gisler: Fachwerk im Obergeschoss, Schaufenster mit Brot unter der rot-weissen Markise."""
    house = House("lw_bakery", 71, (4.0, 3.6), 4.1, 6.3)
    floor = 2.95
    plain = WindowStyle(trim=DARK, sash=DARK)
    house.door("front", -2.2, 1.25, 2.35, rise=0.35, trim=DARK)
    display = hs.Opening(1.1, 0.95, 2.9, 1.35)
    house.gaps.append(("front", display))
    for x in (-1.25, 1.25):
        house.window("front", x, 3.35, 0.85, 1.0, plain._replace(flowers=True))
        house.window("back", x, 3.35, 0.85, 1.0, plain)
        house.window("back", x * 1.3, 1.2, 0.8, 0.95, plain)
    for side in FLANKS:
        house.window(side, 1.0, 3.18, 0.7, 0.72, plain)
    house.wall(0.0, house.eave, PLASTER)
    house.fill_holes(PLASTER)
    shop_window(house, display, DARK, [["bread", "bread"], ["bread", "bread"]])
    for side in GABLES:
        frame = house.frame(side)
        hs.timbers(house.part, frame, [(0.0, floor, 0.0, 6.0), (-2.35, 4.72, 2.35, 4.72), (-3.0, 4.5, -1.95, floor + 0.1), (3.0, 4.5, 1.95, floor + 0.1)],
                   DARK, house.rng, bolts=True)
        hs.purlins(house.part, frame, [(x, floor - 0.02) for x in (-3.86, 0.0, 3.86)], 0.2, DARK, house.rng, 0.26, brace=False)
    for side in FLANKS:
        hs.timbers(house.part, house.frame(side), [(-0.1, floor, -0.1, 4.0), (-2.4, floor + 0.1, -1.1, 4.0), (2.2, floor, 2.2, 4.0)], DARK, house.rng)
    house.posts(floor, house.eave, DARK)
    house.belt(floor, DARK)
    house.belt(house.eave - 0.10, DARK, 0.2, FLANKS, 0.12)
    hs.field_stones(house.part, house.half, house.rng)
    house.roof(DARK, gutters=False)
    house.chimney(-2.4, -1.6)
    ax.awning(house.part, house.frame("front"), (-0.6, 2.8), 2.86, 0.95, 0.42, (ax.AWNING_RED, ax.CREAM), house.rng, 0.26)
    house.export()


def shop() -> None:
    """Dorfladen Imhof: Holzläden, grüne Markise, Gemüsekisten."""
    house = House("lw_shop", 72, (3.9, 3.5), 4.5, 6.6)
    style = WindowStyle(shutters=WARM)
    small = WindowStyle()
    house.door("front", -2.3, 1.2, 2.3)
    display = hs.Opening(1.15, 1.0, 2.9, 1.2)
    house.gaps.append(("front", display))
    for x in (-1.6, 1.6):
        house.window("front", x, 3.25, 0.9, 1.05, style)
        house.window("back", x, 3.25, 0.9, 1.05, style)
        house.window("back", x, 1.25, 0.8, 0.85, small)
    for side in FLANKS:
        house.window(side, 0.0, 3.15, 0.8, 0.95, style)
        house.window(side, 0.0, 1.3, 0.8, 0.95, style)
    house.wall(0.0, house.eave, PLASTER)
    house.fill_holes(PLASTER)
    shop_window(house, display, WARM, [["apples", "tomatoes", "cabbage"], ["bread", "cheese", "potatoes"]])
    house.plinth(0.42)
    hs.field_stones(house.part, house.half, house.rng, 1.2, 4)
    house.posts(0.5, house.eave, WARM, 0.22, GABLES)
    hs.timbers(house.part, house.frame("front"), [(-3.9, 2.72, 3.9, 2.72)], WARM, house.rng, 0.22, 0.12, bolts=True)
    house.roof(WARM)
    house.chimney(-2.3, -1.5)
    front = house.frame("front")
    ax.awning(house.part, front, (-0.6, 2.95), 3.0, 1.0, 0.66, (ax.AWNING_GREEN,), house.rng, 0.30)
    for x, width, kind in ((-0.15, 0.95, "carrots"), (1.05, 1.2, "cabbage"), (2.35, 0.95, "beets")):
        ax.crate_of(house.part, house, front @ Matrix.Translation((x, -0.48, 0)), (width, 0.62, 0.48), kind, house.rng)
    house.export()


def town_hall() -> None:
    """Gemeindehaus: Schieferdach mit Walm und Frontgiebel, Uhrturm, Bogentür mit Steintreppe."""
    house = House("lw_town_hall", 73, (5.0, 3.8), 5.0, 7.0, across=True, covering=cs.SLATE)
    part, rng, half_x, half_y = house.part, house.rng, *house.half
    olive = hs.Wood("planks_painted", hs.paint(0.50, 0.47, 0.29))
    style = WindowStyle(shutters=olive, stone=True)
    peak = 6.75                                 # Höhe des Frontgiebels
    house.door("front", 0.0, 1.9, 2.5, z=0.72, rise=0.95, surround="stone", leaves=2)
    house.window("front", 0.0, 3.95, 0.8, 0.85, style)
    for x in (-3.2, 3.2):
        for side in GABLES:
            house.window(side, x, 3.55, 0.85, 0.95, style)
            house.window(side, x, 1.55, 0.85, 0.95, style)
    for side in FLANKS:
        house.window(side, 0.0, 3.55, 0.85, 0.95, style)
        house.window(side, 0.0, 1.55, 0.85, 0.95, style)
    house.wall(0.0, house.eave - 0.02, PLASTER, moss=0.0)
    house.fill_holes(PLASTER)
    house.plinth(0.75)
    hs.quoins(part, house.half, (0.78, 4.85), rng)
    hs.steps(part, house, house.frame("front"), 0.0, 2.4, 0.72, rng)

    def gable(x: float) -> float:
        return peak - abs(x) / half_x * (peak - house.eave)

    for side in GABLES:                         # Giebelfeld vorne und hinten mit Balken
        hs.flat_wall(part, house.frame(side), (-half_x, half_x), (house.eave - 0.02, 9.0), "plaster", (), PLASTER[1], gable, 0.0)
        hs.timbers(part, house.frame(side), [(-3.4, 5.42, 3.4, 5.42), (0.0, 5.42, 0.0, 6.6), (-1.7, 5.42, -1.7, 6.0), (1.7, 5.42, 1.7, 6.0)], WARM, rng, 0.16)
        hs.purlins(part, house.frame(side), [(0.0, peak - 0.2), (-2.6, gable(2.6) - 0.18), (2.6, gable(2.6) - 0.18), (-4.85, 4.86), (4.85, 4.86)], 0.42, WARM, rng, brace=False)
    slope = (peak - house.eave) / half_x        # Querdach (First nach vorne) und Walmdach (First quer) durchdringen sich
    low, high = house.eave - 0.55 * slope + 0.12, peak + 0.12
    ends = (-half_y - 0.5, half_y + 0.5)
    hs.gable_roof(part, half_x + 0.55, ends, low, high, rng, cs.SLATE, WARM, half_x)
    hs.roof_hull(house, half_x + 0.55, ends, low, high)
    hip_roof(house, (half_x + 0.5, half_y - 0.02), house.eave - 0.1, house.ridge + 0.2, 3.0)
    clock_tower(house, half_y - 0.85, 6.1, 8.3)
    house.export()


def hip_roof(house: House, half: tuple[float, float], base: float, ridge: float, ridge_half: float) -> None:
    """Walmdach mit First quer; ridge_half: halbe Länge des Firstes."""
    part, rng, covering = house.part, house.rng, house.covering
    left, right = Vector((-ridge_half, 0, ridge)), Vector((ridge_half, 0, ridge))
    corner = {(sx, sy): Vector((sx * half[0], sy * half[1], base)) for sx in (-1, 1) for sy in (-1, 1)}
    for a, b, top_a, top_b in (((1, 1), (-1, 1), right, left), ((-1, -1), (1, -1), left, right), ((-1, 1), (-1, -1), left, left), ((1, -1), (1, 1), right, right)):
        cs.shingle_slope(part, corner[a], corner[b], top_a, rng, covering, top_b)
    hs.ridge_caps(part, left, right, rng, covering)
    for (sx, _sy), point in corner.items():
        hs.ridge_caps(part, point + Vector((0, 0, 0.05)), left if sx < 0 else right, rng, covering, 0.10)


def clock_tower(house: House, y: float, low: float, high: float, half: float = 0.85) -> None:
    """Uhrturm aus Holz mit Pyramidendach; y = Mitte."""
    part, rng, center = house.part, house.rng, move(0, y)
    for side in hs.SIDE_TURN:
        frame = center @ hs.wall_frame(side, half)
        hs.board_wall(part, frame, (-half, half), (low, high), WARM, rng, upright=True)
        edge = half - 0.05
        hs.timbers(part, frame, [(-edge, low, -edge, high), (edge, low, edge, high), (-half - 0.1, high - 0.08, half + 0.1, high - 0.08)], WARM, rng, 0.18, 0.14)
    clock_face(part, center @ hs.wall_frame("front", half) @ Matrix.Translation((0, 0, high - 0.95)), rng)
    tip, edge = Vector((0, y, high + 1.0)), half + 0.42
    corners = [Vector((sx * edge, y + sy * edge, high - 0.05)) for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))]
    for a, b in zip(corners, corners[1:] + corners[:1]):
        cs.shingle_slope(part, a, b, tip, rng, cs.SLATE, tip)
        hs.ridge_caps(part, a + Vector((0, 0, 0.04)), tip, rng, cs.SLATE, 0.08)
    hs.pipe(part, [tip - Vector((0, 0, 0.1)), tip + Vector((0, 0, 0.22))], 0.05, "holz_dunkel")
    hs.ball(part, tip + Vector((0, 0, 0.34)), (0.32, 0.32, 0.32), "holz_mittel", 10, 6)
    house.box((-half, y - half, low), (half, y + half, high + 0.4))


def clock_face(part: ms.Part, face: Matrix, rng) -> None:
    """Zifferblatt an einer Wand; face = Mitte (Wand-Koordinaten). Die Zeiger stehen auf zehn nach zehn."""
    for radius, out, swatch in ((0.66, 0.10, "holz_dunkel"), (0.58, 0.125, "stoff_weiss")):
        rim = [Vector((math.cos(k / 24 * math.tau) * radius, -out, math.sin(k / 24 * math.tau) * radius)) for k in range(24)]
        part.face([face @ p for p in rim], [mx.swatch_uv(swatch)] * 24, mx.PALETTE_MATERIAL_NAME)
        for a, b in zip(rim, rim[1:] + rim[:1]):
            corners = [a, Vector((a.x, 0, a.z)), Vector((b.x, 0, b.z)), b]
            part.face([face @ p for p in corners], [mx.swatch_uv("holz_dunkel")] * 4, mx.PALETTE_MATERIAL_NAME)
    for k in range(12):
        turn = Matrix.Rotation(k / 12 * math.tau, 4, "Y")
        hs.box(part, (0.035, 0.01, 0.12 if k % 3 == 0 else 0.07), face @ turn @ Matrix.Translation((0, -0.13, 0.49)), WARM, rng, "stoff_schwarz")
    for turn, length, wide in ((-55.0, 0.32, 0.06), (50.0, 0.45, 0.045)):
        hand = Matrix.Rotation(math.radians(turn), 4, "Y") @ Matrix.Translation((0, -0.145, length / 2 - 0.05))
        hs.box(part, (wide, 0.012, length), face @ hand, WARM, rng, "stoff_schwarz")


# ---------------------------------------------------------------------------------------------- Gasthaus, Hotel, Pflegeheim

def inn() -> None:
    """Gasthaus: verputztes Erdgeschoss, dunkles Holz darüber, Terrasse mit Tischen und Sonnenschirmen."""
    house = House("lw_inn", 74, (5.0, 4.4), 4.9, 7.3)
    part, rng, floor = house.part, house.rng, 2.75
    green = WindowStyle(shutters=GREEN, flowers=True)
    small = WindowStyle()
    house.door("front", 0.0, 1.25, 2.3, z=0.12)
    for x in (-2.7, 0.0, 2.7):
        house.window("front", x, 3.6, 0.9, 1.05, green)
        if x:
            house.window("front", x, 1.15, 0.9, 1.05, green)
            house.window("back", x, 3.6, 0.9, 1.05, green)
            house.window("back", x, 1.2, 0.9, 1.0, small)
    for side in FLANKS:
        house.window(side, 0.0, 3.45, 0.85, 0.95, green)
        for x in (-1.6, 1.6):
            house.window(side, x, 1.2, 0.8, 0.95, small)
    house.wall(0.0, floor, PLASTER)
    house.wall(floor, house.eave, BROWN)
    house.fill_holes(PLASTER)
    house.plinth(0.30)
    hs.quoins(part, house.half, (0.32, floor - 0.12), rng)
    house.belt(floor, BROWN, 0.28, thickness=0.2)
    house.posts(floor, house.eave, BROWN, 0.24)
    house.roof(BROWN)
    house.chimney(-2.9, -1.8)
    ax.porch(part, house, house.frame("front"), 0.0, 2.3, 1.15, 2.6, rng, WARM)
    terrace(house, 3.1, 0.20)
    house.export()


def terrace(house: House, depth: float, height: float) -> None:
    """Holzterrasse vor dem Gasthaus mit Geländer, Tischen und Sonnenschirmen; in der Mitte offen."""
    part, rng, front, half = house.part, house.rng, house.frame("front"), house.half[0]
    rows = round(depth / 0.24)
    for i in range(rows):
        hs.box(part, (2 * half, depth / rows - 0.008, 0.06), front @ Matrix.Translation((0, -(i + 0.5) * depth / rows, height - 0.03)), WARM, rng)
    level = height / 2 - 0.03
    hs.wood_beam(part, front, (-half, -depth, level), (half, -depth, level), (height - 0.06, 0.10), WARM, rng)
    for side in (-1, 1):
        hs.wood_beam(part, front, (side * half, 0, level), (side * half, -depth, level), (height - 0.06, 0.10), WARM, rng, hs.SIDEWAYS)
        edge, gap = side * (half - 0.08), side * 1.1
        ax.balustrade(part, front @ Vector((edge, -depth + 0.08, height)), front @ Vector((gap, -depth + 0.08, height)), rng, WARM, 0.85, posts=3, flat=False)
        ax.balustrade(part, front @ Vector((edge, -0.1, height)), front @ Vector((edge, -depth + 0.08, height)), rng, WARM, 0.85, posts=2, flat=False)
        hs.solid_box(house, front, (edge - 0.06, 0, 0), (edge + 0.06, -depth, 1.05))
        hs.solid_box(house, front, (edge, -depth, 0), (gap, -depth + 0.14, 1.05))
        ax.table(part, house, front @ Matrix.Translation((side * 3.2, -1.65, height)), (1.1, 0.9), rng, 4, ax.CREAM if side < 0 else ax.AWNING_RED)
    edge = house.half[1]
    house.box((-half, edge, 0), (half, edge + depth, height))
    house.slope((0, edge + depth + 0.5, 0), (0, edge + depth, height), 2.0, 0.2)


def hotel() -> None:
    """Hotel Gubler: drei Stockwerke, zwei Balkone über die ganze Breite, Holzgiebel."""
    house = House("lw_hotel_gubler", 75, (5.2, 4.2), 7.6, 9.9, covering=LARGE_TILES)
    part, rng = house.part, house.rng
    first, second = 2.75, 5.2
    style = WindowStyle(flowers=True, curtains=True)
    house.door("front", 0.0, 1.3, 2.35, rise=0.3, z=0.12)
    for x in (-3.0, 0.0, 3.0):
        for z in (3.45, 5.95):
            house.window("front", x, z, 0.95, 1.2, style._replace(flowers=False))
            house.window("back", x, z, 0.9, 1.15, style._replace(curtains=False))
        house.window("back", x, 1.1, 0.9, 1.1, WindowStyle())
        if x:
            house.window("front", x, 1.1, 0.9, 1.15, style)
    for side in FLANKS:
        for z in (1.1, 3.45, 5.95):
            house.window(side, 0.0, z, 0.9, 1.1, style)
    house.wall(0.0, first, RUBBLE)
    house.wall(first, 7.45, PLASTER, moss=0.0)
    house.wall(7.45, house.eave, HONEY, upright=True)
    house.fill_holes(RUBBLE)
    for level in (first, second):
        house.belt(level, WARM, 0.22)
    house.belt(7.5, WARM, 0.26)
    house.posts(first, 7.5, WARM, 0.22)
    for side in GABLES:
        hs.timbers(part, house.frame(side), [(0.0, 7.6, 0.0, 9.6), (-1.9, 7.6, -1.9, 8.95), (1.9, 7.6, 1.9, 8.95), (-1.5, 7.7, -0.1, 9.0), (1.5, 7.7, 0.1, 9.0)], WARM, rng, 0.17)
    house.roof(WARM)
    house.chimney(-3.0, -1.5)
    front = house.frame("front")
    for level in (first, second):
        ax.balcony(part, house, front, (-4.7, 4.7), level + 0.2, 1.05, rng, WARM, 3, brackets=5)
    ax.porch(part, house, front, 0.0, 2.3, 1.75, 2.2, rng, WARM, lantern=False)
    house.export()


def care_home() -> None:
    """Pflegeheim: lang und hell, Vordach mit Rampe, Bänke und Blumenbeete."""
    house = House("lw_care_home", 76, (7.4, 4.0), 5.0, 7.2, across=True, covering=LARGE_TILES)
    part, rng = house.part, house.rng
    upper = WindowStyle(shutters=WARM, curtains=True)
    wide = WindowStyle(curtains=True, stone=True)
    house.door("front", -1.6, 1.9, 2.3, z=0.22, leaves=2)
    for x in (-6.1, -3.9, -1.6, 0.8, 3.2, 5.8):
        house.window("front", x, 3.3, 0.95, 1.1, upper)
        house.window("back", x, 3.3, 0.95, 1.1, WindowStyle())
        house.window("back", x, 1.15, 1.25, 1.15, WindowStyle(stone=True))
    for x in (-5.6, 1.5, 3.7, 5.9):
        house.window("front", x, 1.15, 1.35, 1.15, wide)
    for side in FLANKS:
        for x in (-1.7, 1.7):
            house.window(side, x, 3.3, 0.95, 1.1, upper)
            house.window(side, x, 1.2, 0.95, 1.1, upper)
    house.wall(0.0, house.eave, PLASTER, moss=0.0)
    house.fill_holes(PLASTER)
    house.plinth(0.85)
    house.roof(WARM)
    house.chimney(1.5, -0.8)
    front = house.frame("front")
    ax.porch(part, house, front, -1.6, 3.3, 2.3, 2.65, rng, WARM)
    ramp(house, front, -1.6, 0.22)
    for x in (2.6, 5.0):
        ax.bench(part, house, front @ Matrix.Translation((x, -0.35, 0)), 1.5, rng)
    y = house.half[1]
    for low, high in ((-3.4, -1.7), (-6.9, -4.2), (4.0, 7.0)):      # Haus-Koordinaten: von vorne gesehen ist +x links
        ax.flower_bed(part, [(low, y + 1.3), (high, y + 1.3), (high, y + 2.2), (low, y + 2.2)], ("geraniums", "geraniums", "round_a", "meadow_a"), rng, 12)
    house.export()


def ramp(house: House, front: Matrix, x: float, height: float, width: float = 2.4, depth: float = 2.2, run: float = 2.6) -> None:
    """Steinpodest vor der Tür und flache Rampe davor, mit Handlauf auf beiden Seiten."""
    part, rng, pieces = house.part, house.rng, 6
    ms.slab(part, (width + 0.3, depth, height), front @ Matrix.Translation((x, -depth / 2 + 0.05, height / 2)), rng, 0.02, moss=0.3, color=hs.STONE, jitter=0.01)
    hs.solid_box(house, front, (x - width / 2 - 0.15, 0, 0), (x + width / 2 + 0.15, -depth, height))
    tilt = Matrix.Rotation(math.atan2(height, run), 4, "X")
    for i in range(pieces):
        t = (i + 0.5) / pieces
        spot = Matrix.Translation((x, -depth - run * (1 - t) + 0.05, height * t - 0.06)) @ tilt
        ms.slab(part, (width, run / pieces - 0.01, 0.12), front @ spot, rng, 0.012, color=hs.STONE, jitter=0.008)
    house.slope(front @ Vector((x, -depth - run, 0)), front @ Vector((x, -depth, height)), width, 0.3)
    for side in (-1, 1):
        a, b = Vector((x + side * width / 2, -depth - run + 0.15, 0.02)), Vector((x + side * width / 2, -depth - 0.05, height))
        for t in (0.0, 0.5, 1.0):
            foot = a.lerp(b, t)
            hs.wood_beam(part, front, foot, foot + Vector((0, 0, 0.92)), (0.09, 0.09), WARM, rng)
        for lift in (0.5, 0.92):
            hs.wood_beam(part, front, a + Vector((0, 0, lift)), b + Vector((0, 0, lift)), (0.09, 0.07), WARM, rng, hs.SIDEWAYS)


# ---------------------------------------------------------------------------------------------- Wohnhäuser

def woodshed(house: House, side: str, x: tuple[float, float], depth: float = 1.1) -> None:
    """Holzlager unter einem Pultdach an der Hauswand."""
    frame = house.frame(side)
    ax.lean_to(house.part, house, frame, x, depth, (1.75, 2.25), house.rng, solid=True)
    ax.firewood(house.part, frame, (x[0] + 0.22, x[1] - 0.22), (0.12, 1.50), depth - 0.18, house.rng)
    hs.box(house.part, (x[1] - x[0] - 0.2, depth - 0.2, 0.08), frame @ Matrix.Translation(((x[0] + x[1]) / 2, -depth / 2, 0.06)), WARM, house.rng)


def house_aunt() -> None:
    """Haus der Tante: Steingeschoss, Holzgeschoss mit Gaube, Laube an der Ecke, Kräuterbeet."""
    house = House("lw_house_aunt", 77, (4.0, 3.5), 4.7, 7.2, across=True)
    part, rng, floor = house.part, house.rng, 2.55
    green = WindowStyle(shutters=GREEN, flowers=True, curtains=True)
    plain = WindowStyle(curtains=True, stone=True)
    house.door("front", -2.0, 1.2, 2.2, rise=0.25, z=0.2)
    house.window("front", 1.9, 1.05, 0.95, 1.05, green)
    for x in (-2.6, 0.2, 2.6):
        house.window("front", x, 3.2, 0.85, 1.05, green)
    for x in (-1.6, 1.6):
        house.window("back", x, 3.2, 0.85, 1.05, green)
        house.window("back", x, 1.1, 0.8, 0.9, plain)
    for side in FLANKS:
        house.window(side, 0.0, 3.3, 0.9, 1.1, green)
    house.window("left", -1.0, 1.1, 0.8, 0.9, plain)
    house.window("right", 1.6, 1.1, 0.8, 0.9, plain)
    house.wall(0.0, floor, RUBBLE)
    house.wall(floor, house.eave, HONEY, upright=True)
    house.fill_holes(RUBBLE)
    house.belt(floor, HONEY)
    house.posts(floor, house.eave, HONEY)
    house.roof(HONEY)
    house.dormer(1.4, 1.7, HONEY, WindowStyle(curtains=True), trim=HONEY)
    house.chimney(1.8, -0.7, 0.6)
    front = house.frame("front")
    ms.slab(part, (2.7, 1.75, 0.2), front @ Matrix.Translation((-2.0, -0.85, 0.1)), rng, 0.02, moss=0.5, color=hs.STONE, jitter=0.012)
    hs.solid_box(house, front, (-3.35, 0, 0), (-0.65, -1.7, 0.2))
    ax.porch(part, house, front, -2.0, 2.7, 1.65, 2.5, rng, HONEY)
    ax.balustrade(part, front @ Vector((-3.2, -0.1, 0.2)), front @ Vector((-3.2, -1.5, 0.2)), rng, HONEY, 0.85)
    potted_plant(house, front @ Vector((-0.85, -1.1, 0.2)))
    y = house.half[1]
    ax.flower_bed(part, [(-3.9, y + 0.12), (-0.4, y + 0.12), (-0.4, y + 1.25), (-3.9, y + 1.25)], ("meadow_a", "meadow_b", "round_a", "alpine_a", "alpine_b"), rng, 16)
    woodshed(house, "right", (-3.2, -0.9))
    house.export()


def house_imhof() -> None:
    """Haus Imhof: langes Bauernhaus, unten Stein, oben Holz, Geranien, Bank und Holzlager."""
    house = House("lw_house_imhof", 78, (5.2, 3.3), 4.1, 6.5, across=True, overhang=(0.8, 0.6))
    part, rng, floor = house.part, house.rng, 2.35
    small = WindowStyle(shutters=WARM)
    flowered = small._replace(flowers=True)
    house.door("front", 0.0, 1.2, 2.05, surround="stone", z=0.12)
    house.window("front", 0.0, 2.95, 0.75, 0.8, WindowStyle())
    for x in (-4.0, -2.4, 2.4, 4.0):
        house.window("front", x, 2.85, 0.75, 0.8, flowered)
    for x in (-2.8, 2.8):
        house.window("front", x, 1.05, 0.75, 0.75, small)
        house.window("back", x, 1.05, 0.75, 0.75, small)
    house.window("back", 0.0, 1.05, 0.75, 0.75, small)
    for side in FLANKS:
        for x in (-1.4, 1.4):
            house.window(side, x, 2.95, 0.85, 0.9, small)
        house.window(side, 1.4, 1.05, 0.75, 0.75, small)
    house.wall(0.0, floor, RUBBLE)
    house.wall(floor, house.eave, HONEY, upright=True)
    house.fill_holes(RUBBLE)
    house.belt(floor, HONEY)
    house.posts(floor, house.eave, HONEY)
    hs.timbers(part, house.frame("back"), [(x, floor, x, 4.0) for x in (-1.7, 1.7)], HONEY, rng)
    house.roof(HONEY, gutters=False)
    house.dormer(0.0, 2.1, HONEY, flowered, setback=0.55, trim=HONEY)
    house.chimney(-2.2, -0.6, 0.5)
    ax.bench(part, house, house.frame("front") @ Matrix.Translation((-2.8, -0.05, 0)), 1.7, rng, back=False)
    woodshed(house, "right", (-3.2, -0.4), 1.3)
    house.export()


def house_a() -> None:
    """Fachwerkhäuschen: ein Stockwerk, grüne Läden, Geranien."""
    house = House("lw_house_a", 79, (3.1, 2.8), 2.95, 5.5)
    part, rng = house.part, house.rng
    green = WindowStyle(trim=DARK, sash=DARK, shutters=GREEN, flowers=True)
    house.door("front", 0.0, 1.1, 2.15, wood=DARK, trim=DARK)
    for x in (-1.85, 1.85):
        house.window("front", x, 1.2, 0.72, 0.9, green)
    for side in FLANKS:
        house.window(side, 0.2, 1.2, 0.8, 0.9, green)
    house.window("back", 0.0, 1.2, 0.8, 0.9, green._replace(flowers=False))
    house.wall(0.0, house.eave, PLASTER)
    house.fill_holes(PLASTER)
    house.plinth(0.36)
    for side in GABLES:
        hs.timbers(part, house.frame(side), [(0.0, 2.8, 0.0, 5.2), (-0.1, 2.95, -1.15, 4.35), (0.1, 2.95, 1.15, 4.35)], DARK, rng, bolts=True)
    for side in FLANKS:
        hs.timbers(part, house.frame(side), [(-2.6, 1.6, -1.3, 2.8)], DARK, rng)
    house.posts(0.4, house.eave, DARK)
    house.belt(2.78, DARK)
    house.roof(DARK, gutters=False)
    house.chimney(-1.7, -1.2, 0.5, 0.6)
    house.export()


def house_b() -> None:
    """Holzhaus mit blauen Läden und Balkon aus Rundholz auf einem Steinsockel."""
    house = House("lw_house_b", 80, (3.1, 2.9), 3.9, 6.4)
    part, rng, base = house.part, house.rng, 0.72
    blue = WindowStyle(shutters=BLUE)
    house.door("front", -1.4, 1.25, 2.3)
    house.window("front", 1.25, 1.55, 0.8, 0.95, blue)
    house.window("front", 0.0, 4.15, 0.8, 1.0, blue)
    house.window("back", 0.0, 1.55, 0.8, 0.95, blue)
    house.window("back", 0.0, 4.15, 0.8, 1.0, blue)
    for side in FLANKS:
        house.window(side, 0.0, 1.55, 0.8, 0.95, blue)
    house.wall(0.0, base, RUBBLE)
    house.wall(base, house.eave, HONEY)
    house.fill_holes()
    house.plinth(base)
    house.posts(base, house.eave, HONEY, 0.24)
    house.roof(HONEY, gutters=False)
    house.chimney(1.7, -1.0, 0.5, 0.7)
    ax.balcony(part, house, house.frame("front"), (-1.7, 1.7), 3.55, 1.0, rng, WARM, flat=False, brackets=3)
    house.export()


def house_c() -> None:
    """Niedriges Bruchsteinhaus mit Gaube und Vordach aus Schindeln."""
    house = House("lw_house_c", 81, (5.0, 3.1), 2.95, 5.4, across=True)
    part, rng = house.part, house.rng
    green = WindowStyle(shutters=GREEN)
    small = WindowStyle()
    house.door("front", 0.0, 1.2, 2.1)
    house.window("front", -3.1, 1.15, 0.9, 0.95, green._replace(flowers=True))
    house.window("front", 3.2, 1.2, 0.75, 0.8, small)
    for x in (-2.4, 2.6):
        house.window("back", x, 1.2, 0.8, 0.8, small)
    for side in FLANKS:
        house.window(side, 0.0, 1.25, 0.9, 0.95, green)
    house.wall(0.0, house.eave, PLASTER)
    house.fill_holes(PLASTER)
    house.plinth(0.40)
    hs.quoins(part, house.half, (0.42, 2.75), rng, 0.38)
    hs.field_stones(part, house.half, rng, 1.0, 5)
    house.roof(WARM, gutters=False)
    house.dormer(0.0, 1.8, WARM, small, setback=0.7)
    house.chimney(-2.6, -0.7, 0.5)
    front = house.frame("front")
    ax.lean_to(part, house, front, (-1.75, 1.75), 1.45, (2.25, 2.72), rng, covering=cs.SHINGLES)
    spot = front @ Vector((1.15, -0.55, 0))
    ax.barrel(part, spot, 0.26, 0.62, rng, ("geraniums", "meadow_a"))
    house.box((spot.x - 0.25, spot.y - 0.25, 0), (spot.x + 0.25, spot.y + 0.25, 0.62))
    house.export()


HOUSES = {
    "bakery": bakery, "shop": shop, "town_hall": town_hall, "inn": inn, "hotel": hotel, "care_home": care_home, "house_aunt": house_aunt,
    "house_imhof": house_imhof, "house_a": house_a, "house_b": house_b, "house_c": house_c,
}


def main() -> None:
    wanted = [name for name in os.environ.get("HOUSES", "").split(",") if name]
    for name, build in HOUSES.items():
        if not wanted or name in wanted:
            mx.new_scene()
            build()


main()
