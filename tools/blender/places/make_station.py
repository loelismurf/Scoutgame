# Bahnhof Lindwil (Auftrag 7d, Bilder orte/station_building_concept.png, rail_track_kit_style.png, train_regional_concept.png):
# Stationshaus mit offener Wartehalle, Gleis-Baukasten und Regionalzug mit zwei Wagen (erfundene Bahn, ohne Schrift).
#
# Ausführen: python tools/blender/build_models.py make_station --import
#
# Gleis-Baukasten: Gleise liegen entlang X, Spurweite 1.5 m, Schienenoberkante RAIL_TOP. Das Schotterbett ist ein Kiesweg der
# Welt. Die Weiche beginnt bei x = 0; ihr Ast führt nach +Y und geht mit «rail_curve» ins Nebengleis (SIDING) über.

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import annex_shapes as ax  # noqa: E402
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from house_model import House  # noqa: E402
from house_shapes import OUT, SIDEWAYS, UP, WARM, Opening, WindowStyle  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "places"
NONE: Matrix = Matrix()
YELLOW: hs.Wood = hs.Wood("planks_painted", hs.paint(0.93, 0.70, 0.36))
RED: hs.Wood = hs.Wood("planks_painted", hs.paint(0.62, 0.20, 0.11))
RUBBLE: tuple[str, ms.Color] = ("rubble", (1.02, 0.98, 0.92))
RAIL_TOP: float = 0.32
GAUGE: float = 1.5
SIDING: float = 4.5             # Abstand des Nebengleises
SWITCH_LENGTH: float = 16.0
BRANCH_LENGTH: float = 28.0     # Weiche und Bogen zusammen


# ---------------------------------------------------------------------------------------------- Stationshaus

def station() -> None:
    house = House("station_building", 130, (2.7, 2.4), 3.0, 4.75, overhang=(0.55, 0.6))
    part, rng, front = house.part, house.rng, house.frame("front")
    arched = WindowStyle(trim=RED, sash=WARM, flowers=False)
    house.door("front", -1.35, 1.05, 2.1, 0.15, rise=0.0, wood=WARM, trim=RED)
    house.window("front", 1.05, 1.15, 1.05, 1.05, arched)
    house.window("front", 0.0, 3.35, 0.70, 0.70, WindowStyle(trim=RED, sash=WARM, shutters=RED))
    house.window("left", 0.0, 1.15, 0.95, 1.05, arched)
    base = 0.45
    house.wall(0.0, base, RUBBLE, moss=1.0)
    house.wall(base, house.eave, YELLOW, upright=True, out=-0.05)
    house.fill_holes()
    house.belt(base + 0.02, RED, 0.16, thickness=0.12)
    house.belt(2.78, RED, 0.18, thickness=0.12)
    house.posts(base, house.eave, RED, 0.20)
    house.roof(RED, rafters=0.55)
    house.chimney(-1.5, -0.7, 0.45, 0.62)
    hs.wood_beam(part, front, (0.45, -0.16, 1.06), (1.65, -0.16, 1.06), (0.26, 0.06), WARM, rng, UP)
    for x in (0.62, 1.48):
        hs.wood_beam(part, front, (x, -0.02, 0.80), (x, -0.24, 1.03), (0.08, 0.08), WARM, rng, SIDEWAYS)
    # Wartehalle rechts neben dem Haus: Rückwand und Seite aus Brettern, vorne offen
    x0, x1, deep, eave, ridge = 2.7, 7.0, 4.2, 2.55, 3.65
    ms.slab(part, (x1 - x0 + 0.1, deep, 0.22), front @ Matrix.Translation(((x0 + x1) / 2, deep / 2 + 0.2, 0.05)), rng, 0.02, moss=0.5, color=hs.STONE, jitter=0.01)
    hs.solid_box(house, front, (x0, 0.2, 0.0), (x1, deep + 0.2, 0.16))
    house.slope(front @ Vector(((x0 + x1) / 2, -0.4, 0.0)), front @ Vector(((x0 + x1) / 2, 0.25, 0.16)), x1 - x0, 0.2)     # unsichtbare Rampe auf die Platte
    back = front @ Matrix.Translation((0, deep + 0.05, 0))
    hs.flat_wall(part, back, (x0, x1), (0.0, base), *("rubble", (), (0.9, 0.87, 0.80), None, 0.6))
    hs.board_wall(part, back, (x0, x1), (base, eave + 0.1), YELLOW, rng, (), None, True)
    hs.solid_box(house, back, (x0, -0.08, 0), (x1, 0.12, eave))
    side = front @ Matrix.Translation((x1, 0, 0)) @ Matrix.Rotation(math.radians(90), 4, "Z")
    for z0, z1, half_deep in ((base, eave, deep + 0.1),):
        hs.board_wall(part, side, (0.3 + 1.7, half_deep), (z0, z1), YELLOW, rng, (), None, True)
        hs.flat_wall(part, side, (0.3 + 1.7, half_deep), (0.0, z0), "rubble", (), (0.9, 0.87, 0.80), None, 0.6)
    outer = back @ Matrix.Rotation(math.pi, 4, "Z")
    hs.board_wall(part, outer @ Matrix.Translation((0, -0.08, 0)), (-x1, -x0), (0.1, eave + 0.1), YELLOW, rng, (), None, True)
    outer_side = side @ Matrix.Translation((0, -0.08, 0)) @ Matrix.Rotation(math.pi, 4, "Z")
    hs.board_wall(part, outer_side, (-deep - 0.1, -2.0), (0.1, eave), YELLOW, rng, (), None, True)
    hs.solid_box(house, side, (2.0, -0.1, 0), (deep + 0.1, 0.1, eave))
    for x, y in ((x1 - 0.1, 0.35), (x0 + 0.14, 0.35), (x1 - 0.1, 2.0), (x1 - 0.1, deep + 0.1)):
        hs.wood_beam(part, front, (x, y, 0.1), (x, y, eave + 0.05), (0.18, 0.18), WARM, rng, OUT, 0.02)
        hs.solid_box(house, front, (x - 0.09, y - 0.09, 0), (x + 0.09, y + 0.09, eave))
    hs.wood_beam(part, front, (x0, 0.35, eave), (x1 + 0.1, 0.35, eave), (0.20, 0.20), WARM, rng, OUT)
    for x, reach in ((x0 + 0.2, 0.8), (x1 - 0.18, -0.8)):
        hs.wood_beam(part, front, (x, 0.35, eave - 0.75), (x + reach, 0.35, eave - 0.05), (0.12, 0.12), WARM, rng, OUT)
    ax.bench(part, house, front @ Matrix.Translation((4.9, deep - 0.05, 0.16)), 1.9, rng)
    board = front @ Matrix.Translation((3.35, deep + 0.0, 1.55))         # Fahrplankasten ohne Schrift
    hs.box(part, (0.85, 0.06, 1.0), board, RED, rng)
    for i, swatch in enumerate(("papier", "stoff_gelb", "papier")):
        part.face([board @ Vector((sx * 0.12 - 0.26 + 0.26 * i, -0.04, sz * 0.40)) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))],
                  [mx.swatch_uv(swatch)] * 4, mx.PALETTE_MATERIAL_NAME)
    roof = ms.Part()
    half_deep = deep / 2 + 0.15
    ends = (-(x1 - x0) / 2 + 0.05, (x1 - x0) / 2 + 0.4)
    slope = (ridge - eave) / half_deep
    low, high, half = eave - 0.5 * slope + 0.12, ridge + 0.12, half_deep + 0.5
    hs.gable_roof(roof, half, ends, low, high, rng, cs.ROOF_TILES, RED, half_deep, (False, True), 0.55)
    turn = front @ Matrix.Translation(((x0 + x1) / 2, deep / 2 + 0.2, 0)) @ Matrix.Rotation(-math.pi / 2, 4, "Z")
    hs.merge(part, roof, turn)
    hs.roof_hull(house, half, ends, low, high, turn)
    gable = side @ Matrix.Translation((deep / 2 + 0.2, 0, 0))
    hs.board_wall(part, gable, (-half_deep, half_deep), (eave, eave + 0.01), YELLOW, rng, (), lambda x: ridge - abs(x) * slope, True)
    gable_out = gable @ Matrix.Translation((0, -0.08, 0)) @ Matrix.Rotation(math.pi, 4, "Z")
    hs.board_wall(part, gable_out, (-half_deep, half_deep), (eave, eave + 0.01), YELLOW, rng, (), lambda x: ridge - abs(x) * slope, True)
    ax.lamp(part, front @ Matrix.Translation((-0.45, -0.06, 1.95)), rng)
    ax.barrel(part, front @ Vector((-2.35, -0.45, 0)), 0.26, 0.55, rng)
    house.export()


# ---------------------------------------------------------------------------------------------- Gleise

RAIL_PROFILE: list[tuple[float, float]] = [(0.065, 0.0), (0.065, 0.02), (0.014, 0.035), (0.014, 0.09), (0.035, 0.10), (0.035, 0.14), (-0.035, 0.14), (-0.035, 0.10),
                                           (-0.014, 0.09), (-0.014, 0.035), (-0.065, 0.02), (-0.065, 0.0)]


def rail(part: ms.Part, line: list[Vector]) -> None:
    """Schiene entlang einer Linie (Höhe = Schienenfuss)."""
    sections = []
    for i, point in enumerate(line):
        ahead = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
        side = ahead.cross(UP)
        sections.append([point + side * a + UP * b for a, b in RAIL_PROFILE])
    count = len(RAIL_PROFILE)
    for a, b in zip(sections, sections[1:]):
        for k in range(count - 1):
            swatch = "stahl" if k == 5 else "rinde"
            part.face([a[k], b[k], b[k + 1], a[k + 1]], [mx.swatch_uv(swatch)] * 4, mx.PALETTE_MATERIAL_NAME)
    for section, flip in ((sections[0], False), (sections[-1], True)):
        part.face(section[::-1] if flip else section, [mx.swatch_uv("rinde")] * count, mx.PALETTE_MATERIAL_NAME)


def sleeper(part: ms.Part, x: float, y: float, turn: float, length: float, rng: random.Random) -> None:
    frame = Matrix.Translation((x, y, 0.105)) @ Matrix.Rotation(turn + rng.uniform(-0.02, 0.02), 4, "Z")
    hs.box(part, (0.24, length + rng.uniform(-0.06, 0.06), 0.15), frame, hs.BROWN if rng.random() < 0.6 else hs.GRAY, rng)


def branch(x: float) -> float:
    t = min(max(x / BRANCH_LENGTH, 0.0), 1.0)
    return SIDING * t * t * (3 - 2 * t)


def branch_turn(x: float) -> float:
    return math.atan2(branch(x + 0.05) - branch(x - 0.05), 0.1)


def track(part: ms.Part, start: float, end: float, y, turn, steps: int) -> None:
    for side in (-1, 1):
        points = []
        for k in range(steps + 1):
            x = start + (end - start) * k / steps
            points.append(Vector((x - math.sin(turn(x)) * side * GAUGE / 2, y(x) + math.cos(turn(x)) * side * GAUGE / 2, RAIL_TOP - 0.14)))
        rail(part, points)


def flat(_x: float) -> float:
    return 0.0


def rail_straight() -> None:
    """16 m gerades Gleis, Mitte im Ursprung."""
    rng, stage = random.Random(131), bs.Stage("rail_straight")
    track(stage.part, -8.0, 8.0, flat, flat, 1)
    for k in range(25):
        sleeper(stage.part, -7.68 + 0.64 * k, 0, 0, 2.3, rng)
    stage.box((-8, -1.15, 0), (8, 1.15, 0.18))
    stage.build()
    mx.export_model(stage.name, AREA)


def rail_switch() -> None:
    """Weiche: gerades Gleis von x = 0 bis 16 und ein Ast nach +Y, mit Stellhebel."""
    rng, stage = random.Random(132), bs.Stage("rail_switch")
    part = stage.part
    track(part, 0.0, SWITCH_LENGTH, flat, flat, 1)
    track(part, 0.6, SWITCH_LENGTH, branch, branch_turn, 14)
    for k in range(25):
        x = 0.32 + 0.64 * k
        sleeper(part, x, branch(x) / 2, 0, 2.3 + branch(x), rng)
    lever = Vector((1.0, -1.75, 0.18))
    hs.box(part, (0.5, 1.2, 0.12), Matrix.Translation(lever - UP * 0.06 + Vector((0, 0.25, 0))), hs.GRAY, rng)
    hs.box(part, (0.26, 0.20, 0.24), Matrix.Translation(lever + UP * 0.12), WARM, rng, "eisen")
    hs.pipe(part, [lever + UP * 0.2, lever + Vector((-0.28, 0, 0.85))], 0.022, "eisen", 6)
    hs.pipe(part, [lever + Vector((-0.28, 0, 0.85)), lever + Vector((-0.34, 0, 1.02))], 0.035, "holz_mittel", 7)
    hs.pipe(part, [lever + Vector((0, 0.1, 0.06)), Vector((1.0, 0.75, 0.24))], 0.018, "eisen", 5)
    stage.box((0, -1.15, 0), (SWITCH_LENGTH, 1.15 + branch(SWITCH_LENGTH), 0.18))
    stage.box(lever + Vector((-0.4, -0.15, 0)), lever + Vector((0.15, 0.15, 1.0)))
    stage.build()
    mx.export_model(stage.name, AREA)


def rail_curve() -> None:
    """Bogen nach der Weiche (gleicher Ursprung wie die Weiche): x = 16 bis 28, endet im Nebengleis bei y = SIDING."""
    rng, stage = random.Random(133), bs.Stage("rail_curve")
    track(stage.part, SWITCH_LENGTH, BRANCH_LENGTH, branch, branch_turn, 10)
    for k in range(19):
        x = SWITCH_LENGTH + 0.32 + 0.63 * k
        sleeper(stage.part, x, branch(x), branch_turn(x), 2.3, rng)
    for k in range(3):
        a, b = Vector((SWITCH_LENGTH + 4 * k, branch(SWITCH_LENGTH + 4 * k), 0.17)), Vector((SWITCH_LENGTH + 4 * k + 4, branch(SWITCH_LENGTH + 4 * k + 4), 0.17))
        stage.slope(a, b, 2.3, 0.17)
    stage.build()
    mx.export_model(stage.name, AREA)


def rail_buffer() -> None:
    """Prellbock am Gleisende; der Puffer zeigt nach +X."""
    rng, stage = random.Random(134), bs.Stage("rail_buffer")
    part = stage.part
    hs.wood_beam(part, NONE, (0, -1.15, 1.02), (0, 1.15, 1.02), (0.36, 0.40), WARM, rng, UP, 0.03)
    for side in (-1, 1):
        y = side * GAUGE / 2
        hs.wood_beam(part, NONE, (-0.05, y, 0.0), (-0.05, y, 0.86), (0.26, 0.26), WARM, rng, SIDEWAYS, 0.02)
        for x in (-0.95, 0.75):
            hs.wood_beam(part, NONE, (x, y, 0.05), (-0.05, y, 0.80), (0.22, 0.20), WARM, rng, SIDEWAYS, 0.02)
        hs.box(part, (0.40, 0.13, 0.44), Matrix.Translation((0, side * 0.82, 1.02)), WARM, rng, "eisen")
        for z in (0.92, 1.12):
            cs.bolt(part, (0.2, side * 0.82, z), (1, 0, 0), 0.03)
    stage.box((-1.0, -1.15, 0), (0.8, 1.15, 1.22))
    stage.build()
    mx.export_model(stage.name, AREA)


# ---------------------------------------------------------------------------------------------- Zug

BODY: str = "rot"
CREAM: str = "creme"
DARK: str = "dach"
PAINT: dict[str, ms.Color] = {"rot": hs.paint(0.60, 0.12, 0.09), "creme": hs.paint(0.95, 0.84, 0.62), "dach": hs.paint(0.30, 0.28, 0.27)}
CAR: float = 12.6               # Länge eines Wagens
HALF: float = 1.32
SILL, WAIST, HEAD, CREST = 0.95, 1.95, 3.15, 3.72


def panel(part: ms.Part, points: list[Vector], swatch: str) -> None:
    """Fläche in Lackfarbe (PAINT) oder aus der Palette."""
    if swatch in PAINT:
        part.face(points, [((p.x + p.y) / 3.0, p.z / 3.0) for p in points], "smooth", PAINT[swatch])
    else:
        part.face(points, [mx.swatch_uv(swatch)] * len(points), mx.PALETTE_MATERIAL_NAME)


def pane(part: ms.Part, corners: list[Vector], frame_width: float = 0.07, trim: str = "stoff_schwarz", deep: float = 0.05) -> None:
    """Fenster in einer Wand: Rahmen und zurückgesetztes Glas. corners: gegen den Uhrzeigersinn, von aussen gesehen."""
    normal = (corners[1] - corners[0]).cross(corners[3] - corners[0]).normalized()
    middle = sum(corners, Vector()) / 4
    size = (corners[1] - corners[0]).length, (corners[3] - corners[0]).length
    inner = [middle + (corners[1] - corners[0]).normalized() * sx * (size[0] / 2 - frame_width) + (corners[3] - corners[0]).normalized() * sz * (size[1] / 2 - frame_width)
             for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    back = [p - normal * deep for p in inner]
    for k in range(4):
        n = (k + 1) % 4
        panel(part, [corners[k], corners[n], inner[n], inner[k]], trim)
        panel(part, [inner[k], inner[n], back[n], back[k]], trim)
    part.face(back, [(0, 0), (1, 0), (1, 1), (0, 1)], "window_glass")


def car(rng: random.Random) -> ms.Part:
    """Ein Wagen mit Führerstand bei +X. Ursprung: Mitte des Wagens auf Schienenoberkante-Höhe 0."""
    part = ms.Part()
    back, nose = -CAR / 2 + 0.25, CAR / 2 - 0.55
    cells = [(back, back + 0.35, "")]           # Seitenwand von hinten nach vorne: Fenster, Türe, Fenster
    for kind, width in (("w", 1.35), ("w", 1.35), ("w", 1.35), ("d", 1.25), ("w", 1.35), ("w", 1.35), ("w", 0.95)):
        start = cells[-1][1]
        cells.append((start, start + width, kind))
        cells.append((start + width, start + width + 0.28, ""))
    scale = (nose - back) / (cells[-1][1] - back)
    cells = [(back + (a - back) * scale, back + (b - back) * scale, kind) for a, b, kind in cells]
    for side in (-1, 1):
        def wall(a: float, b: float, low: float, high: float, out: float = 0.0) -> list[Vector]:
            points = [Vector((x, side * (HALF + out), z)) for x, z in ((a, low), (b, low), (b, high), (a, high))]
            return points if side < 0 else [points[1], points[0], points[3], points[2]]
        for a, b, kind in cells:
            if kind == "d":
                panel(part, wall(a, b, SILL - 0.12, HEAD + 0.02, -0.07), DARK)
                for left, right in ((a, (a + b) / 2), ((a + b) / 2, b)):
                    panel(part, wall(left, right, SILL - 0.12, WAIST, -0.03), BODY)
                    panel(part, wall(left, right, WAIST, WAIST + 0.12, -0.03), CREAM)
                    pane(part, wall(left + 0.08, right - 0.08, WAIST + 0.12, HEAD - 0.22), 0.05)
                    panel(part, wall(left, right, HEAD - 0.22, HEAD, -0.03), CREAM)
                    for edge in (left, right):
                        panel(part, wall(edge - 0.08, edge + 0.08, WAIST + 0.1, HEAD - 0.2, -0.02), CREAM)
                for low, out in ((0.72, 0.08), (0.42, 0.16)):      # Trittstufen an zwei Bügeln
                    hs.box(part, (1.25, 0.26, 0.035), Matrix.Translation(((a + b) / 2, side * (HALF + out - 0.03), low)), WARM, rng, "stein_dunkel")
                for shift in (-0.58, 0.58):
                    hs.box(part, (0.035, 0.05, 0.42), Matrix.Translation(((a + b) / 2 + shift, side * (HALF + 0.05), 0.60)), WARM, rng, "eisen")
                for shift in (-0.10, 0.10):
                    hs.box(part, (0.035, 0.05, 0.35), Matrix.Translation(((a + b) / 2 + shift, side * (HALF + 0.01), 1.75)), WARM, rng, "stahl")
                continue
            panel(part, wall(a, b, SILL - 0.12, WAIST), BODY)
            if kind == "w":
                panel(part, wall(a, b, WAIST, WAIST + 0.14), CREAM)
                pane(part, wall(a, b, WAIST + 0.14, HEAD - 0.20))
                panel(part, wall(a, b, HEAD - 0.20, HEAD), CREAM)
                hs.box(part, (b - a - 0.1, 0.025, 0.025), Matrix.Translation(((a + b) / 2, side * (HALF - 0.03), HEAD - 0.44)), WARM, rng, "stahl")
            else:
                panel(part, wall(a, b, WAIST, HEAD), CREAM)
        hs.box(part, (nose - back, 0.03, 0.04), Matrix.Translation(((nose + back) / 2, side * (HALF + 0.01), WAIST)), WARM, rng, "stahl")
        for x in (back + 3.0, nose - 2.2):      # Lüftungsgitter
            for k in range(4):
                hs.box(part, (0.55, 0.03, 0.04), Matrix.Translation((x, side * (HALF + 0.005), 1.30 + 0.09 * k)), WARM, rng, "ziegel_dunkel")
    # Front: im Grundriss gerundet, oben zurückgeneigt. Drei Frontfenster über je drei Streifen, dazwischen Säulen
    turns = [k / 12 for k in range(13)]
    plan = [(-math.cos(t * math.pi) * HALF, math.sin(t * math.pi) ** 0.75 * 0.50) for t in turns]
    lean = {SILL - 0.12: -0.05, SILL + 0.25: 0.0, WAIST: 0.0, WAIST + 0.14: -0.03, HEAD - 0.12: -0.30, HEAD: -0.38}
    heights = list(lean)

    def nose_at(i: int, z: float, out: float = 0.0) -> Vector:
        y, x = plan[i]
        return Vector((nose + x * (1.0 + out) + lean[z] * min(x / 0.36, 1.0) + out, y * (1.0 + out), z))

    for i in range(12):
        for low, high in zip(heights, heights[1:]):
            corners = [nose_at(i, low), nose_at(i + 1, low), nose_at(i + 1, high), nose_at(i, high)]
            if low == WAIST + 0.14 and 2 <= i < 10:
                continue
            panel(part, corners, BODY if high <= WAIST else CREAM)
    low, high = WAIST + 0.14, HEAD - 0.12
    for first, last in ((2, 5), (5, 7), (7, 10)):
        pane(part, [nose_at(first, low), nose_at(last, low), nose_at(last, high), nose_at(first, high)], 0.055, "stoff_schwarz", 0.02)
    for i in range(12):                         # Zierleiste rund um die Front
        hs.pipe(part, [nose_at(i, WAIST, 0.008), nose_at(i + 1, WAIST, 0.008)], 0.018, "stahl", 6)
    for y in (-0.80, 0.80):                     # Scheinwerfer und Schlusslichter, oben in der Mitte ein dritter
        lamp(part, Vector((nose + 0.43, y, 1.52)), 0.125, rng)
        lamp(part, Vector((nose + 0.475, y * 0.66, 1.50)), 0.060, rng, "stoff_rot")
    lamp(part, Vector((nose + 0.10, 0.0, HEAD + 0.17)), 0.115, rng)
    for first, last in ((2, 5), (7, 10)):       # Scheibenwischer mit Arm und Blatt
        a, b, d = nose_at(first, low, 0.02), nose_at(last, low, 0.02), nose_at(last, high, 0.02)
        foot = a.lerp(b, 0.25)
        tip = foot.lerp(d, 0.55)
        hs.pipe(part, [foot, tip], 0.009, "stoff_schwarz", 5)
        hs.pipe(part, [tip.lerp(foot, 0.35) + Vector((0.004, 0.02, -0.04)), tip + Vector((0.004, 0.03, 0.10))], 0.011, "stoff_schwarz", 5)
    for side in (-1, 1):                        # Griffstangen und Rückspiegel am Führerstand
        hs.pipe(part, [Vector((nose - 0.10, side * (HALF + 0.05), z)) for z in (1.15, 1.75, 2.35)], 0.014, "stahl", 8)
        for z in (1.17, 2.33):
            hs.pipe(part, [Vector((nose - 0.10, side * (HALF - 0.02), z)), Vector((nose - 0.10, side * (HALF + 0.05), z))], 0.012, "stahl", 6)
        hs.pipe(part, [Vector((nose - 0.02, side * (HALF - 0.05), 2.90)), Vector((nose + 0.06, side * (HALF + 0.16), 2.88))], 0.010, "stoff_schwarz", 6)
        hs.box(part, (0.035, 0.13, 0.24), Matrix.Translation((nose + 0.06, side * (HALF + 0.18), 2.76)), WARM, rng, "stoff_schwarz")
    # Dach: flacher Bogen mit Quernähten, vorne abgerundet
    ribs = [back - 0.02 + (nose - 0.6 - back) * k / 9 for k in range(10)]
    rows = [(x, 1.0) for x in ribs] + [(nose - 0.32, 0.985), (nose - 0.1, 0.93), (nose + 0.04, 0.82), (nose + 0.12, 0.64), (nose + 0.16, 0.38)]
    arc = [(math.cos(k / 18 * math.pi) * (HALF + 0.05), math.sin(k / 18 * math.pi) ** 0.85 * (CREST - HEAD)) for k in range(19)]
    sections = [[Vector((x, y * (0.55 + 0.45 * size), HEAD - 0.02 + z * size)) for y, z in arc] for x, size in rows]
    for a, b in zip(sections, sections[1:]):
        for k in range(18):
            panel(part, [a[k], b[k], b[k + 1], a[k + 1]][::-1], DARK)
    panel(part, sections[-1], DARK)
    panel(part, sections[0][::-1], DARK)
    for section in sections[1:9]:
        hs.pipe(part, [p + Vector((0, 0, 0.004)) for p in section[1:-1]], 0.013, "stein_dunkel", 5)
    for side in (-1, 1):                        # Regenrinne über den Fenstern
        hs.pipe(part, [Vector((back, side * (HALF + 0.045), HEAD + 0.02)), Vector((nose - 0.12, side * (HALF + 0.045), HEAD + 0.02))], 0.022, "stein_dunkel", 6)
    panel(part, [Vector((back, y, z)) for y, z in ((HALF, SILL - 0.12), (-HALF, SILL - 0.12), (-HALF, HEAD), (HALF, HEAD))], CREAM)
    for x in (back + 1.6, nose - 2.4):          # Dachaufbauten: Lüfter mit Lamellen
        hs.box(part, (1.5, 0.95, 0.16), Matrix.Translation((x, 0, CREST + 0.05)), WARM, rng, "stein_dunkel")
        hs.box(part, (1.42, 0.87, 0.03), Matrix.Translation((x, 0, CREST + 0.145)), WARM, rng, "stein")
        for k in range(9):
            for side in (-1, 1):
                hs.box(part, (0.09, 0.02, 0.09), Matrix.Translation((x - 0.60 + k * 0.15, side * 0.48, CREST + 0.05)), WARM, rng, "stoff_schwarz")
    for x in (back + 4.1, back + 5.4, back + 6.7):
        hs.turned(part, Vector((x, 0, CREST - 0.05)), [(0.13, 0.0), (0.13, 0.10), (0.21, 0.12), (0.20, 0.19), (0.10, 0.23), (0.02, 0.24)], "stein_dunkel", 16)
    hs.pipe(part, [Vector((nose - 0.9, 0.42, CREST - 0.08)), Vector((nose - 0.48, 0.42, CREST - 0.06))], 0.035, "messing", 10)      # Signalhorn
    # Untergestell mit Kästen, Drehgestelle, Räder
    hs.box(part, (nose - back, 2.2, 0.24), Matrix.Translation(((nose + back) / 2, 0, 0.76)), WARM, rng, "eisen")
    for x, size, deep in ((-1.15, 1.1, 1.9), (0.15, 1.2, 1.7), (1.30, 0.7, 1.9)):
        hs.box(part, (size, deep, 0.42), Matrix.Translation((x, 0, 0.48)), WARM, rng, "eisen")
        for side in (-1, 1):
            hs.box(part, (size - 0.12, 0.02, 0.30), Matrix.Translation((x, side * (deep / 2 + 0.005), 0.48)), WARM, rng, "stein_dunkel")
            hs.box(part, (0.10, 0.03, 0.025), Matrix.Translation((x, side * (deep / 2 + 0.02), 0.56)), WARM, rng, "stahl")
    for center in (back + 2.0, nose - 1.7):
        bogie(part, center, rng)
    # Puffer mit gewölbtem Teller, Schraubenkupplung, Bremsschläuche, Bahnräumer
    turn = Matrix.Rotation(math.pi / 2, 4, "Y")
    for y in (-0.78, 0.78):
        hs.pipe(part, [Vector((nose + 0.10, y, 0.86)), Vector((nose + 0.42, y, 0.86))], 0.095, "eisen", 14)
        hs.pipe(part, [Vector((nose + 0.42, y, 0.86)), Vector((nose + 0.68, y, 0.86))], 0.060, "stahl", 14)
        lathe(part, Matrix.Translation((nose + 0.66, y, 0.86)) @ turn, [(0.06, 0.0), (0.20, 0.015), (0.205, 0.045), (0.14, 0.065), (0.0, 0.072)], "stein_dunkel", 20)
    for z in (0.80, 0.70, 0.60):
        hs.pipe(part, [Vector((nose + 0.30, -0.05, z)), Vector((nose + 0.52, -0.05, z - 0.03)), Vector((nose + 0.52, 0.05, z - 0.03)), Vector((nose + 0.30, 0.05, z))], 0.020, "eisen", 6)
    for y in (-0.32, 0.32):
        hs.pipe(part, [Vector((nose + 0.32, y, 0.82)), Vector((nose + 0.50, y, 0.74)), Vector((nose + 0.52, y * 0.9, 0.52)), Vector((nose + 0.44, y * 0.8, 0.44))], 0.022, "stoff_schwarz", 7)
    for i in range(1, 11):
        a, b = nose_at(i, SILL - 0.12), nose_at(i + 1, SILL - 0.12)
        a, b = a - Vector((0.10, 0, 0)), b - Vector((0.10, 0, 0))
        down = Vector((0.03, 0, -0.50))
        corners = [a + down, b + down, b, a]
        panel(part, corners, "eisen")
        panel(part, corners[::-1], "eisen")
    return part


def lathe(part: ms.Part, frame: Matrix, rows: list[tuple[float, float]], swatch: str, sides: int) -> None:
    """Gedrehte Form um die Z-Achse von frame; rows: (Radius, Höhe) von unten nach oben."""
    source = ms.Part()
    hs.turned(source, Vector((0, 0, 0)), rows, swatch, sides)
    hs.merge(part, source, frame)


def bogie(part: ms.Part, center: float, rng: random.Random) -> None:
    """Drehgestell: Rahmen, zwei Achsen mit Spurkranzrädern, Achslager und Blattfedern."""
    hs.box(part, (0.5, 1.9, 0.18), Matrix.Translation((center, 0, 0.56)), WARM, rng, "eisen")
    for side in (-1, 1):
        y = side * 1.02
        hs.box(part, (2.5, 0.09, 0.16), Matrix.Translation((center, y, 0.62)), WARM, rng, "eisen")
        for k in range(5):                      # Tragfeder über der Mitte
            hs.box(part, (0.95 - 0.16 * k, 0.09, 0.022), Matrix.Translation((center, side * 1.12, 0.36 + 0.024 * k)), WARM, rng, "stein_dunkel")
        hs.box(part, (0.12, 0.13, 0.20), Matrix.Translation((center, side * 1.11, 0.50)), WARM, rng, "eisen")
        for shift in (-0.78, 0.78):
            out = Matrix.Translation((center + shift, side * 0.74, 0.40)) @ Matrix.Rotation(-side * math.pi / 2, 4, "X")
            # Rad von innen nach aussen: Spurkranz, Lauffläche, Felge, vertiefte Scheibe, Nabe
            lathe(part, out, [(0.0, -0.075), (0.435, -0.075), (0.445, -0.055), (0.405, -0.030), (0.395, 0.065), (0.335, 0.070), (0.325, 0.030), (0.13, 0.015), (0.12, 0.085), (0.0, 0.09)], "stahl", 22)
            hs.pipe(part, [out @ Vector((0, 0, -0.74)), out @ Vector((0, 0, 0.30))], 0.065, "eisen", 10)
            hs.box(part, (0.24, 0.15, 0.24), Matrix.Translation((center + shift, side * 1.06, 0.42)), WARM, rng, "eisen")
            lathe(part, Matrix.Translation((center + shift, side * 1.13, 0.42)) @ Matrix.Rotation(-side * math.pi / 2, 4, "X"), [(0.095, 0.0), (0.095, 0.04), (0.06, 0.055), (0.0, 0.058)], "stein_dunkel", 14)
            for spring in (-0.17, 0.17):        # Schraubenfedern neben dem Achslager
                lathe(part, Matrix.Translation((center + shift + spring, side * 1.06, 0.32)), [(0.045 if k % 2 else 0.060, 0.032 * k) for k in range(8)], "stein_dunkel", 7)
            hs.box(part, (0.10, 0.10, 0.30), Matrix.Translation((center + shift - math.copysign(0.44, shift), side * 0.76, 0.42)), WARM, rng, "eisen")     # Bremsklotz


def lamp(part: ms.Part, at: Vector, radius: float, rng: random.Random, glass: str = "papier") -> None:
    """Lampe nach vorne (+X): Gehäuse mit Ring und gewölbtem Glas."""
    turn = Matrix.Translation(at) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    lathe(part, turn, [(radius * 0.9, -0.22), (radius * 1.02, 0.0), (radius * 1.12, 0.035), (radius * 1.10, 0.060), (radius * 0.94, 0.062), (radius * 0.92, 0.030)], "stahl", 20)
    lathe(part, turn, [(radius * 0.93, 0.030), (radius * 0.80, 0.048), (radius * 0.45, 0.060), (0.0, 0.064)], glass, 20)


def train() -> None:
    """Zwei Wagen Rücken an Rücken, Führerstand an beiden Enden. Ursprung: Zugmitte auf Bodenhöhe."""
    rng, stage = random.Random(135), bs.Stage("train_regional")
    part = stage.part
    for side in (1, -1):
        turn = Matrix.Identity(4) if side > 0 else Matrix.Rotation(math.pi, 4, "Z")
        hs.merge(part, car(rng), Matrix.Translation((side * CAR / 2, 0, RAIL_TOP)) @ turn)
        stage.box((min(side * 0.1, side * (CAR + 0.2)), -HALF, RAIL_TOP + 0.3), (max(side * 0.1, side * (CAR + 0.2)), HALF, RAIL_TOP + CREST))
    for k in range(5):                          # Faltenbalg zwischen den Wagen
        hs.box(part, (0.07, 1.9 if k % 2 else 1.75, 2.35 if k % 2 else 2.2), Matrix.Translation((-0.2 + 0.1 * k, 0, RAIL_TOP + 2.0)), WARM, rng, "stoff_schwarz")
    stage.build(smooth_angle=30.0)
    mx.export_model(stage.name, "vehicles")


for build in (station, rail_straight, rail_switch, rail_curve, rail_buffer, train):
    mx.new_scene()
    build()
