# Pfadiheim Falkennest (Auftrag 7, Bilder scout_hut_falkennest_concept.png und scout_hut_interior_concept.png).
#
# Fünf Modelle mit gleichem Nullpunkt (Mitte des Hauses, Tür nach vorne):
#   scout_hut_falkennest       renovierte Aussenseite          scout_hut_falkennest_old   verfallene Aussenseite
#   scout_hut_room             Stube und Dachstube mit Wänden, Kamin, Treppe; enthält die ganze Kollision des Hauses
#   scout_hut_furniture        Tisch, Bänke, Spültrog, Regal, Teppich
#   scout_hut_clutter          stattdessen im verwilderten Heim (scenes/story/falkennest_verwildert.tscn)
#
# Ausführen: python tools/blender/build_models.py scout_hut --import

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
import plant_shapes as ps  # noqa: E402
from house_model import House  # noqa: E402
from house_shapes import BROWN, GRAY, HONEY, OUT, SIDEWAYS, UP, WARM, Opening, WindowStyle, Wood  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "places"
HALF: tuple[float, float] = (5.0, 4.0)      # halbe Breite und Tiefe aussen
WALL: float = 0.25                          # Wandstärke
FLOOR: float = 0.12                         # Fussboden über dem Gelände
CEILING: float = 2.90
STOREY: float = 3.05                        # ab hier Holz statt Stein
EAVE: float = 5.5
RIDGE: float = 8.6
DOOR: Opening = Opening(0.0, FLOOR, 1.25, 2.20)
# Fenster im Erdgeschoss: Seite, x (von aussen gesehen)
WINDOWS: tuple[tuple[str, float], ...] = (("front", -2.9), ("front", 2.9), ("left", -1.5), ("left", 1.4), ("right", 2.2), ("back", -3.2), ("back", 3.2))
WINDOW_Z, WINDOW_SIZE = 1.05, (0.95, 1.10)

# Dachstube über der Stube und Treppe dorthin: Lauf in y-Richtung an der linken Wand, darüber ein Loch in der Decke.
UPPER_FLOOR: float = 3.10
UPPER_CEILING: float = 5.45
UPPER_WINDOWS: tuple[tuple[str, float, float, float, float], ...] = (       # Seite, x, Unterkante, Breite, Höhe (wie in shell)
    ("front", -2.3, 3.95, 1.05, 1.15), ("front", 2.3, 3.95, 1.05, 1.15), ("back", -2.3, 3.95, 1.05, 1.15), ("back", 2.3, 3.95, 1.05, 1.15),
    ("left", 0.0, 3.85, 0.95, 1.10), ("right", 0.0, 3.85, 0.95, 1.10))
STAIRS_X: float = -4.20
STAIRS_WIDTH: float = 0.95
STAIRS_START, STAIRS_END = 2.05, -1.75      # y am Fuss und oben
HATCH: tuple[float, float, float, float] = (-4.75, -3.66, STAIRS_END, 1.05)     # x von/bis, y von/bis: über 1,9 m Kopfhöhe

WEATHERED: Wood = Wood("planks", (0.66, 0.60, 0.52), (1, 3, 5))
FADED: Wood = Wood("planks", (0.80, 0.76, 0.68), (1, 3, 5))


# ---------------------------------------------------------------------------------------------- Aussen

def shell(name: str, old: bool) -> None:
    """Die Aussenseite. old: verwittert, mit Löchern im Dach, Efeu und einem kaputten Laden."""
    boards, trim, shutter = (WEATHERED, FADED, FADED) if old else (HONEY, WARM, HONEY)
    house = House(name, 90, HALF, EAVE, RIDGE, covering=cs.SHINGLES if old else cs.ROOF_TILES._replace(tile=2.80, tile_x=2.275, column=0.284375), overhang=(0.7, 0.7))
    part, rng = house.part, house.rng
    ground = WindowStyle(trim=trim, sash=trim)
    upper = WindowStyle(trim=trim, sash=trim, shutters=shutter)
    house.gaps.append(("front", DOOR))
    for side, x in WINDOWS:
        house.window(side, x, WINDOW_Z, *WINDOW_SIZE, ground._replace(flowers=not old and side == "front"))
    for x in (-2.3, 2.3):
        house.window("front", x, 3.95, 1.05, 1.15, upper)
        house.window("back", x, 3.95, 1.05, 1.15, ground)
    for side in ("left", "right"):
        house.window(side, 0.0, 3.85, 0.95, 1.10, upper)
    house.window("front", 0.0, 6.35, 0.8, 0.85, ground)
    house.wall(0.0, STOREY, ("rubble", ms.WHITE), moss=1.0)
    house.wall(STOREY, EAVE, boards, upright=True)
    house.fill_holes(("rubble", ms.WHITE))
    house.belt(STOREY, trim, 0.26)
    front = house.frame("front")
    for side in (-1, 1):                        # Türrahmen; die Tür selbst steht offen (Raum innen)
        x = DOOR.x + side * (DOOR.width / 2 + 0.07)
        hs.wood_beam(part, front, (x, -0.03, FLOOR), (x, -0.03, DOOR.top + 0.02), (0.16, 0.16), trim, rng)
    hs.wood_beam(part, front, (DOOR.left - 0.28, -0.04, DOOR.top + 0.10), (DOOR.right + 0.28, -0.04, DOOR.top + 0.10), (0.19, 0.18), trim, rng)
    ms.slab(part, (DOOR.width + 0.5, 0.62, FLOOR), front @ Matrix.Translation((0, -0.24, FLOOR / 2)), rng, 0.02, moss=0.9 if old else 0.3, color=hs.STONE, jitter=0.015)
    house.roof(trim, gutters=not old)
    house.chimney(-2.6, -1.6, 0.35, 0.8)
    ax.balcony(part, house, front, (-4.7, 4.7), STOREY + 0.20, 1.15, rng, trim, 0 if old else 3, flat=False)
    if old:
        decay(house, rng)
    else:
        ax.lamp(part, front @ Matrix.Translation((1.15, -0.22, 2.45)), rng)
        hs.wood_beam(part, front, (1.15, 0.05, 2.47), (1.15, -0.30, 2.47), (0.07, 0.07), trim, rng, SIDEWAYS)
    house.hulls.clear()                         # Kollision steckt im Raum-Modell, sie gilt für beide Zustände
    house.export()


def decay(house: House, rng: random.Random) -> None:
    """Spuren der Jahre: Löcher und Moos im Dach, Efeu an der Ecke, Gras am Haus, lose Bretter."""
    part, slope = house.part, (RIDGE - EAVE) / HALF[0]
    normal = Vector((slope, 0, 1)).normalized()

    def on_roof(side: int, down: float, y: float, lift: float) -> Vector:
        return Vector((side * down, y, RIDGE + 0.12 - down * slope)) + Vector((normal.x * side, 0, normal.z)) * lift

    for side, down, y, wide, tall in ((-1, 1.7, 1.6, 1.3, 1.0), (-1, 3.9, 2.6, 1.0, 0.8), (1, 2.4, -0.4, 1.5, 1.1), (-1, 3.1, -1.7, 0.9, 0.7)):
        corners = [on_roof(side, down - tall / 2, y - wide / 2, 0.075), on_roof(side, down + tall / 2, y - wide * 0.42, 0.075),
                   on_roof(side, down + tall * 0.44, y + wide / 2, 0.075), on_roof(side, down - tall * 0.40, y + wide * 0.40, 0.075)]
        part.face(corners if side > 0 else corners[::-1], [mx.swatch_uv("stoff_schwarz")] * 4, mx.PALETTE_MATERIAL_NAME)
        for k in range(4):                      # Latten im Loch und gebrochene Schindeln am Rand
            level = down - tall * 0.42 + tall * 0.28 * k
            a, b = on_roof(side, level, y - wide * 0.55, 0.09), on_roof(side, level + rng.uniform(-0.08, 0.08), y + wide * rng.uniform(0.2, 0.55), 0.10)
            hs.wood_beam(part, Matrix(), a, b, (0.09, 0.05), WEATHERED, rng, normal)
        for k in range(5):
            spot = on_roof(side, down + rng.uniform(-0.6, 0.7) * tall, y + rng.choice((-1, 1)) * wide * rng.uniform(0.4, 0.6), 0.11)
            tilt = Matrix.Rotation(math.atan(slope) * side + rng.uniform(-0.25, 0.25), 4, "Y") @ Matrix.Rotation(rng.uniform(-0.5, 0.5), 4, "Z")
            hs.box(part, (0.42, 0.20, 0.025), Matrix.Translation(spot) @ tilt, WEATHERED, rng)
    for k in range(16):
        side = rng.choice((-1, 1))
        spot = on_roof(side, rng.uniform(2.6, 5.5), rng.uniform(-4.4, 4.4), 0.03)
        ps.cushion(part, spot, rng.uniform(0.18, 0.42), 0.07, rng)
    ivy(house, rng)
    loose = house.frame("front") @ Matrix.Translation((-2.3 - 0.86, -0.06, 4.35)) @ Matrix.Rotation(0.22, 4, "Y")
    hs.box(part, (0.55, 0.03, 0.16), loose, WEATHERED, rng)
    for k in range(34):                         # hohes Gras und Blumen rund ums Haus, die Tür bleibt frei
        side = rng.choice(("front", "front", "left", "right", "back"))
        half = house.length(side)
        x = rng.uniform(-half - 0.3, half + 0.3)
        if side == "front" and abs(x) < 1.3:
            continue
        spot = house.frame(side) @ Vector((x, -rng.uniform(0.15, 0.6), 0))
        ps.crossed(part, [rng.choice(("dry_a", "dry_b", "meadow_a", "balsam_a"))], 2, rng.uniform(0.6, 1.0), 0.05, 0.6, rng.random() * 3, at=spot)


def ivy(house: House, rng: random.Random) -> None:
    """Efeu klettert an der rechten Hausecke hoch."""
    for side, sign in (("front", 1), ("right", -1)):
        frame = house.frame(side)
        out = frame.to_3x3() @ OUT
        across = frame.to_3x3() @ SIDEWAYS
        edge = house.length(side)
        for k in range(44):
            level = 5.2 * (k / 44) ** 1.1
            reach = 0.35 + 1.15 * (1 - level / 5.6) ** 1.4
            x = sign * (edge - 0.1 - rng.random() * reach)
            if level > 2.7 and side == "front" and level < 4.2:
                x = sign * (edge - 0.05 - rng.random() * 0.2)
            at = frame @ Vector((x, -0.09 - rng.uniform(0, 0.10), level))
            size, lean = rng.uniform(0.55, 0.85), rng.uniform(-0.25, 0.25)
            path = [at, at + UP * size * 0.5 + across * lean * 0.5 + out * 0.07, at + UP * size + across * lean]
            ms.leaf_card(house.part, rng.choice(("round_a", "hazel_a", "round_b")), path, across, size, lambda _p, n=out: (n + UP * 0.4).normalized(), (0.0, 0.25), (0.62, 1.0))


# ---------------------------------------------------------------------------------------------- Raum

def inner_frame(side: str) -> Matrix:
    """Wand-Koordinaten der Innenseite einer Aussenwand: vom Raum aus gesehen, −y zeigt in den Raum."""
    other = {"front": "back", "back": "front", "left": "right", "right": "left"}[side]
    distance = (HALF[1] if side in ("front", "back") else HALF[0]) - WALL
    return hs.wall_frame(other, -distance)


def room() -> None:
    rng = random.Random(91)
    stage = bs.Stage("scout_hut_room")
    part = stage.part
    x, y = HALF[0] - WALL, HALF[1] - WALL
    sky = WindowStyle(light="eis", trim=WARM)
    planks = Wood("planks", (0.92, 0.78, 0.62))
    for side in ("front", "right", "back", "left"):
        frame, half = inner_frame(side), x if side in ("front", "back") else y
        holes = [Opening(-at, WINDOW_Z, *WINDOW_SIZE) for where, at in WINDOWS if where == side]
        doors = [DOOR] if side == "front" else []
        hs.board_wall(part, frame, (-half, half), (FLOOR, CEILING), planks, rng, holes + doors, upright=True, board=0.30)
        for o in holes:
            hs.window(part, frame, o, sky, rng, 0.13)
        hs.timbers(part, frame, [(-half, 2.62, half, 2.62)] + [(s * (half - 0.08), FLOOR, s * (half - 0.08), CEILING) for s in (-1, 1)], WARM, rng, 0.18, 0.16)
        hs.timbers(part, frame, [(s * (half - 0.15), 1.95, s * (half - 0.85), 2.60) for s in (-1, 1)], WARM, rng, 0.13, 0.12)
    rows = 26
    for i in range(rows):                       # Boden
        middle = -y + (i + 0.5) * 2 * y / rows
        joints = [-x, -x * rng.uniform(0.25, 0.6), x * rng.uniform(0.1, 0.5), x]
        for a, b in zip(joints, joints[1:]):
            hs.box(part, (b - a - 0.006, 2 * y / rows - 0.008, 0.04), Matrix.Translation(((a + b) / 2, middle, FLOOR - 0.02)), BROWN, rng)
    for low, high in around_hatch(x, y):
        ends = [(low[0], low[1]), (low[0], high[1]), (high[0], high[1]), (high[0], low[1])]
        part.face([Vector((a, b, CEILING)) for a, b in ends], [(a / hs.PLANK_WIDTH, b / ms.PLANK_TILE) for a, b in ends], "planks", (0.72, 0.60, 0.47))
    for level in (-2.4, 0.0, 2.4):              # der mittlere Balken endet am Treppenloch
        hs.wood_beam(part, Matrix(), (HATCH[1] if level == 0.0 else -x, level, CEILING - 0.13), (x, level, CEILING - 0.13), (0.24, 0.26), WARM, rng, UP)
    for level in (-2.4, 2.4):
        hs.wood_beam(part, Matrix(), (level, -y, CEILING - 0.05), (level, y, CEILING - 0.05), (0.16, 0.12), WARM, rng, UP)
    fireplace(stage, rng)
    stairs(stage, rng)
    upper_room(stage, rng)
    open_door(stage, rng)
    room_collision(stage)
    stage.build()
    mx.export_model("scout_hut_room", AREA)


def fireplace(stage: bs.Stage, rng: random.Random) -> None:
    """Gemauerter Kamin in der Mitte der Rückwand."""
    part, back = stage.part, -(HALF[1] - WALL)
    for side in (-1, 1):
        ms.rubble(part, (0.42, 0.75, 1.15), Vector((side * 0.72, back + 0.375, FLOOR)), rng, step=0.24, moss=0.0)
    ms.rubble(part, (1.86, 0.75, 0.34), Vector((0, back + 0.375, FLOOR + 1.02)), rng, step=0.24, moss=0.0)
    for step in range(5):                       # Rauchfang, nach oben schmaler
        wide, deep, tall = 1.55 - step * 0.16, 0.66 - step * 0.05, 0.27
        ms.rubble(part, (wide, deep, tall), Vector((0, back + deep / 2, FLOOR + 1.42 + step * tall)), rng, step=0.24, moss=0.0)
    hs.wood_beam(part, Matrix(), (-1.18, back + 0.42, FLOOR + 1.42), (1.18, back + 0.42, FLOOR + 1.42), (0.92, 0.13), WARM, rng, UP)
    ms.slab(part, (2.1, 0.55, 0.14), Matrix.Translation((0, back + 0.98, FLOOR + 0.07)), rng, 0.02, color=hs.STONE, jitter=0.012)
    ms.solid(part, (1.06, 0.03, 1.02), Matrix.Translation((0, back + 0.09, FLOOR + 0.51)), "stoff_schwarz")
    ms.solid(part, (1.06, 0.72, 0.05), Matrix.Translation((0, back + 0.37, FLOOR)), "stein_dunkel")
    for k in range(4):
        turn = rng.uniform(-0.6, 0.6)
        middle = Vector((rng.uniform(-0.12, 0.12), back + 0.36, FLOOR + 0.11 + 0.07 * k))
        reach = Vector((math.cos(turn), math.sin(turn) * 0.5, 0)) * 0.34
        cs.log(part, middle - reach, middle + reach, 0.055, rng, 7)
    stage.box((-0.95, back, FLOOR), (0.95, back + 0.75, CEILING))


def around_hatch(x: float, y: float) -> tuple[tuple[tuple[float, float], tuple[float, float]], ...]:
    """Decke ohne das Treppenloch: drei Rechtecke (untere und obere Ecke)."""
    _left, right, back, front = HATCH
    return ((right, -y), (x, y)), ((-x, -y), (right, back)), ((-x, front), (right, y))


def stairs(stage: bs.Stage, rng: random.Random) -> None:
    """Treppe in die Dachstube an der linken Wand (von vorne gesehen rechts beim Eintreten), mit Geländer unten und oben."""
    part, x = stage.part, STAIRS_X
    start, end = Vector((x, STAIRS_START, FLOOR)), Vector((x, STAIRS_END, UPPER_FLOOR))
    bs.flight(stage, start, end, STAIRS_WIDTH, rng)
    along, side = end - start, Vector((STAIRS_WIDTH / 2 + 0.03, 0, 0))
    reach = 0.62                                # Das Geländer endet unter der Decke
    for k in range(5):
        foot = start + along * (0.03 + (reach - 0.03) * k / 4) + side
        hs.wood_beam(part, Matrix(), foot, foot + UP * 0.92, (0.09 if k in (0, 4) else 0.05,) * 2, WARM, rng, OUT)
    hs.wood_beam(part, Matrix(), start + side + UP * 0.92, start + along * reach + side + UP * 0.92, (0.09, 0.07), WARM, rng, SIDEWAYS)
    stage.slope(start + side, start + along * reach + side, 0.06, 0.1, 0.95)
    stage.box((x - 0.55, 0.60, FLOOR), (x + STAIRS_WIDTH / 2, STAIRS_END, 1.0))      # unter der Treppe kommt man nicht durch
    _left, right, back, front = HATCH
    for a, b in (((right + 0.05, back), (right + 0.05, front + 0.05)), ((right + 0.05, front + 0.05), (-(HALF[0] - WALL), front + 0.05))):
        bs.railing(stage, Vector((*a, UPPER_FLOOR)), Vector((*b, UPPER_FLOOR)), rng, posts=3 if a[0] == b[0] else 2)
    for a, b in (((right, back), (right, front)), ((-(HALF[0] - WALL), front), (right, front)), ((-(HALF[0] - WALL), back), (right, back))):
        middle = Vector(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (CEILING + UPPER_FLOOR) / 2 - 0.02))      # Rand des Lochs
        hs.box(part, (abs(b[0] - a[0]) + 0.05, abs(b[1] - a[1]) + 0.05, UPPER_FLOOR - CEILING), Matrix.Translation(middle), WARM, rng)


def upper_room(stage: bs.Stage, rng: random.Random) -> None:
    """Dachstube: ein heller Raum über die ganze Hausbreite."""
    part, x, y = stage.part, HALF[0] - WALL, HALF[1] - WALL
    planks = Wood("planks", (0.98, 0.86, 0.70))
    for side in ("front", "right", "back", "left"):
        frame, half = inner_frame(side), x if side in ("front", "back") else y
        holes = [Opening(-at, low, wide, tall) for where, at, low, wide, tall in UPPER_WINDOWS if where == side]
        hs.board_wall(part, frame, (-half, half), (UPPER_FLOOR, UPPER_CEILING), planks, rng, holes, upright=True, board=0.30)
        for hole in holes:
            hs.window(part, frame, hole, WindowStyle(light="eis", trim=WARM), rng, 0.13)
        hs.timbers(part, frame, [(-half, UPPER_CEILING - 0.12, half, UPPER_CEILING - 0.12)], WARM, rng, 0.18, 0.14)
    for low, high in around_hatch(x, y):
        rows = max(1, round((high[1] - low[1]) / 0.30))
        for i in range(rows):
            middle = low[1] + (i + 0.5) * (high[1] - low[1]) / rows
            hs.box(part, (high[0] - low[0], (high[1] - low[1]) / rows - 0.008, 0.04), Matrix.Translation(((low[0] + high[0]) / 2, middle, UPPER_FLOOR - 0.02)), BROWN, rng)
    ends = [(-x, -y), (-x, y), (x, y), (x, -y)]
    part.face([Vector((a, b, UPPER_CEILING)) for a, b in ends], [(a / hs.PLANK_WIDTH, b / ms.PLANK_TILE) for a, b in ends], "planks", (0.80, 0.68, 0.55))
    for level in (-2.4, 0.0, 2.4):
        hs.wood_beam(part, Matrix(), (-x, level, UPPER_CEILING - 0.10), (x, level, UPPER_CEILING - 0.10), (0.20, 0.20), WARM, rng, UP)


def open_door(stage: bs.Stage, rng: random.Random) -> None:
    """Türblatt, nach innen aufgeschwenkt. Vorne aussen, hinten innen je ein Blatt, damit beide Seiten stimmen."""
    leaf = ms.Part()
    o = Opening(DOOR.width / 2, 0.0, DOOR.width - 0.02, DOOR.height - 0.02)
    hs.door(leaf, Matrix(), o, rng, WARM, surround="")
    hinge = Matrix.Translation((DOOR.width / 2, HALF[1] - WALL * 0.5, FLOOR))
    turn = Matrix.Rotation(math.radians(180 + 102), 4, "Z")
    hs.merge(stage.part, leaf, hinge @ turn @ Matrix.Translation((0, -0.10, 0)))
    tip = (hinge @ turn) @ Vector((DOOR.width, 0, 0))
    a = hinge.translation
    stage.box((min(a.x, tip.x) - 0.03, min(a.y, tip.y), FLOOR), (max(a.x, tip.x) + 0.03, max(a.y, tip.y) - 0.1, DOOR.top))


def room_collision(stage: bs.Stage) -> None:
    """Hohles Haus: Wände mit Türloch, Boden, Decke, Balkon, Dach, Schwelle als Rampe."""
    x, y = HALF
    stage.box((-x, -y, -0.3), (x, y, FLOOR))
    for low, high in around_hatch(x, y):
        stage.box((*low, CEILING), (*high, UPPER_FLOOR))
    stage.box((-x, -y, UPPER_CEILING), (x, y, EAVE + 0.2))
    for low, high in (((-x, -y), (-x + WALL, y)), ((x - WALL, -y), (x, y)), ((-x, -y), (x, -y + WALL)), ((-x, y - WALL), (x, y))):
        stage.box((*low, CEILING), (*high, UPPER_CEILING))
    stage.box((-x, -y, 0), (-x + WALL, y, CEILING))
    stage.box((x - WALL, -y, 0), (x, y, CEILING))
    stage.box((-x, -y, 0), (x, -y + WALL, CEILING))
    for low, high in ((-x, DOOR.left), (DOOR.right, x)):
        stage.box((low, y - WALL, 0), (high, y, CEILING))
    stage.box((DOOR.left, y - WALL, DOOR.top), (DOOR.right, y, CEILING))
    stage.slope((0, y + 0.95, 0.0), (0, y + 0.40, FLOOR), DOOR.width + 0.5, 0.3)
    stage.box((-0.87, y - 0.05, 0), (0.87, y + 0.42, FLOOR))
    stage.box((-4.7, y, STOREY), (4.7, y + 1.2, STOREY + 1.15))
    slope = (RIDGE - EAVE) / x
    hs.roof_hull(stage, x + 0.7, (-y - 0.7, y + 0.7), EAVE - 0.7 * slope + 0.12, RIDGE + 0.12)
    stage.box((-3.0, -2.0, RIDGE - 2.2), (-2.2, -1.2, RIDGE + 0.8))


# ---------------------------------------------------------------------------------------------- Einrichtung

def furniture() -> None:
    rng = random.Random(92)
    stage = bs.Stage("scout_hut_furniture")
    part, x, y = stage.part, HALF[0] - WALL, HALF[1] - WALL
    long_table(stage, Vector((0.35, -0.55, FLOOR)), rng)
    left = inner_frame("left")                  # Fensterwand (+x); gegenüber steht die Treppe
    kitchen(stage, left, rng)
    shelf(stage, inner_frame("back") @ Matrix.Translation((2.0, 0, FLOOR)), rng)
    back = inner_frame("back")
    scarf(part, back @ Matrix.Translation((1.28, -0.10, 1.95)))
    ledge = -y + 0.55
    lantern(part, Vector((0.85, ledge, FLOOR + 1.49)), rng)
    pot(part, Vector((0.05, ledge, FLOOR + 1.49)), rng)
    antlers(part, Vector((-0.65, ledge, FLOOR + 1.49)))
    basket(part, Vector((-1.35, -y + 0.42, FLOOR)), 0.24, 0.42, rng)
    rug(part, (0.0, 2.35), (2.6, 1.25))
    photos(part, left, rng)
    stage.build()
    mx.export_model("scout_hut_furniture", AREA)


def long_table(stage: bs.Stage, at: Vector, rng: random.Random) -> None:
    """Langer Tisch (in y-Richtung) mit Läufer, Krug, Laterne und Obstschale, daneben zwei Bänke."""
    part, length, wide = stage.part, 2.9, 0.92
    frame = Matrix.Translation(at)
    for i in range(4):
        spot = (i - 1.5) * wide / 4
        hs.wood_beam(part, frame, (spot, -length / 2, 0.75), (spot, length / 2, 0.75), (wide / 4 - 0.008, 0.07), WARM, rng, UP)
    for end in (-1, 1):
        level = end * (length / 2 - 0.22)
        for side in (-1, 1):
            hs.wood_beam(part, frame, (side * 0.36, level, 0), (side * 0.36, level, 0.71), (0.13, 0.13), WARM, rng, OUT)
            cs.bolt(part, at + Vector((side * 0.36, level + end * 0.07, 0.60)), Vector((0, end, 0)), 0.03)
        hs.wood_beam(part, frame, (-0.36, level, 0.18), (0.36, level, 0.18), (0.10, 0.08), WARM, rng, OUT)
        for side in (-1, 1):
            hs.wood_beam(part, frame, (side * 0.30, level, 0.22), (-side * 0.30, level + 0.02 * side, 0.66), (0.08, 0.05), WARM, rng, OUT)
    stage.box((at.x - wide / 2, at.y - length / 2, FLOOR), (at.x + wide / 2, at.y + length / 2, FLOOR + 0.79))
    for side in (-1, 1):
        spot = side * 0.86
        for i in (-1, 1):
            hs.wood_beam(part, frame, (spot + i * 0.085, -length / 2 + 0.1, 0.43), (spot + i * 0.085, length / 2 - 0.1, 0.43), (0.165, 0.06), WARM, rng, UP)
            hs.wood_beam(part, frame, (spot - 0.13, i * 1.1, 0), (spot - 0.13, i * 1.1, 0.40), (0.10, 0.08), WARM, rng, OUT)
            hs.wood_beam(part, frame, (spot + 0.13, i * 1.1, 0), (spot + 0.13, i * 1.1, 0.40), (0.10, 0.08), WARM, rng, OUT)
        stage.box((at.x + spot - 0.17, at.y - length / 2 + 0.1, FLOOR), (at.x + spot + 0.17, at.y + length / 2 - 0.1, FLOOR + 0.46))
    top = at.z + 0.792
    cloth(part, Vector((at.x, at.y, top)), (0.50, 1.7), ((0.0, 0.12, WINE), (0.12, 0.16, SAND), (0.16, 0.84, WINE), (0.84, 0.88, SAND), (0.88, 1.0, WINE)))
    lantern(part, Vector((at.x + 0.08, at.y - 0.40, top)), rng)
    jug = Vector((at.x - 0.05, at.y + 0.08, top))
    hs.turned(part, jug, [(0.05, 0.0), (0.085, 0.07), (0.075, 0.15), (0.05, 0.21), (0.065, 0.25)], "papier")
    ps.crossed(part, ["meadow_a", "meadow_b"], 3, 0.36, 0.05, 0.1, at=jug + UP * 0.20)
    bowl = Vector((at.x + 0.02, at.y + 0.58, top))
    hs.turned(part, bowl, [(0.07, 0.0), (0.13, 0.05), (0.15, 0.10), (0.13, 0.095)], "holz_mittel")
    for k in range(6):
        turn = k * 1.25
        hs.ball(part, bowl + Vector((math.cos(turn) * 0.07 * (k > 0), math.sin(turn) * 0.07 * (k > 0), 0.115 + 0.03 * (k == 0))), (0.085,) * 3, rng.choice(("beere", "stoff_rot", "blume_gelb")), 7, 4)


WINE: ms.Color = hs.paint(0.50, 0.14, 0.17)
SAND: ms.Color = hs.paint(0.80, 0.68, 0.45)
OLIVE: ms.Color = hs.paint(0.42, 0.45, 0.22)


def cloth(part: ms.Part, middle: Vector, size: tuple[float, float], bands) -> None:
    """Flacher gewebter Stoff mit Querstreifen; bands: (von, bis, Farbe) als Anteil der Länge (y)."""
    x, y = size[0] / 2, size[1]
    for start, end, color in bands:
        rows = [middle.y - y / 2 + y * t for t in (start, end)]
        corners = [(middle.x - x, rows[0]), (middle.x + x, rows[0]), (middle.x + x, rows[1]), (middle.x - x, rows[1])]
        part.face([Vector((a, b, middle.z + 0.006)) for a, b in corners], [(a / 0.6, b / 0.6) for a, b in corners], "cloth", color)


def rug(part: ms.Part, at: tuple[float, float], size: tuple[float, float]) -> None:
    """Teppich vor der Tür, quer, mit Streifen und Fransen an den Enden."""
    source = ms.Part()
    cloth(source, Vector((0, 0, 0.012)), (size[1], size[0]), ((0.0, 0.05, SAND), (0.05, 0.16, WINE), (0.16, 0.20, SAND), (0.20, 0.80, OLIVE), (0.80, 0.84, SAND), (0.84, 0.95, WINE), (0.95, 1.0, SAND)))
    for end in (-1, 1):
        for k in range(18):
            x = -size[1] / 2 + (k + 0.5) * size[1] / 18
            y0, y1 = end * size[0] / 2, end * (size[0] / 2 + 0.09)
            corners = [(x - 0.016, y0), (x + 0.016, y0), (x + 0.010, y1), (x - 0.010, y1)]
            source.face([Vector((a, b, 0.012)) for a, b in (corners if end > 0 else corners[::-1])], corners, "cloth", SAND)
    hs.merge(part, source, Matrix.Translation((at[0], at[1], FLOOR)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))


def lantern(part: ms.Part, at: Vector, rng: random.Random) -> None:
    hs.turned(part, at, [(0.075, 0.0), (0.08, 0.05), (0.05, 0.065)], "eisen", 8)
    hs.turned(part, at + UP * 0.065, [(0.05, 0.0), (0.062, 0.07), (0.045, 0.14)], "stroh", 8)
    hs.turned(part, at + UP * 0.205, [(0.06, 0.0), (0.05, 0.03), (0.02, 0.06)], "eisen", 8)
    hs.pipe(part, [at + Vector((math.cos(t) * 0.085, 0, 0.17 + math.sin(t) * 0.13)) for t in [k / 6 * math.pi for k in range(7)]], 0.005, "eisen", 4)


def pot(part: ms.Part, at: Vector, rng: random.Random) -> None:
    hs.turned(part, at, [(0.06, 0.0), (0.085, 0.13), (0.095, 0.15)], "ziegel")
    ps.crossed(part, ["geraniums"], 2, 0.38, 0.03, 0.1, at=at + UP * 0.12)


def antlers(part: ms.Part, at: Vector) -> None:
    for side in (-1, 1):
        root = at + Vector((side * 0.05, 0, 0.03))
        hs.pipe(part, [root, root + Vector((side * 0.14, 0, 0.05)), root + Vector((side * 0.24, 0.02, 0.17)), root + Vector((side * 0.22, 0.02, 0.27))], 0.016, "sand", 5)
        hs.pipe(part, [root + Vector((side * 0.12, 0, 0.045)), root + Vector((side * 0.10, 0.02, 0.17))], 0.011, "sand", 4)
        hs.pipe(part, [root + Vector((side * 0.22, 0.02, 0.14)), root + Vector((side * 0.32, 0.03, 0.20))], 0.010, "sand", 4)


def basket(part: ms.Part, at: Vector, radius: float, height: float, rng: random.Random) -> None:
    """Weidenkorb mit Brennholz."""
    levels = 5
    ms.tube(part, [at + UP * height * k / levels for k in range(levels + 1)], [radius * (0.78 + 0.22 * k / levels) for k in range(levels + 1)], 14, "rope", tile=0.25, repeat=8,
            colors=[(0.80, 0.60, 0.38)] * (levels + 1))
    for k in range(6):
        turn = k * 1.1
        foot = at + Vector((math.cos(turn) * radius * 0.5, math.sin(turn) * radius * 0.5, height * 0.35))
        cs.log(part, foot, foot + Vector((math.cos(turn) * 0.05, math.sin(turn) * 0.05, height * 0.62 + rng.uniform(0, 0.14))), 0.05, rng, 6)


def kitchen(stage: bs.Stage, frame: Matrix, rng: random.Random) -> None:
    """Spültrog und Arbeitstisch unter den Fenstern."""
    part = stage.part
    frame = frame @ Matrix.Translation((0, 0, FLOOR))
    for x0, x1, name in ((-1.9, -0.95, "sink"), (-0.85, 1.25, "table")):
        for x in (x0 + 0.06, x1 - 0.06):
            for y in (-0.10, -0.62):
                hs.wood_beam(part, frame, (x, y, 0), (x, y, 0.82), (0.11, 0.11), WARM, rng, OUT)
        hs.wood_beam(part, frame, (x0, -0.62, 0.22), (x1, -0.62, 0.22), (0.10, 0.06), WARM, rng)
        if name == "sink":
            hs.wood_beam(part, frame, (x0, -0.64, 0.74), (x1, -0.64, 0.74), (0.14, 0.06), WARM, rng)
            middle = frame @ Matrix.Translation(((x0 + x1) / 2, -0.36, 0))
            for shift, size in (((0, -0.24, 0.80), (0.78, 0.03, 0.24)), ((0, 0.24, 0.80), (0.78, 0.03, 0.24)), ((-0.38, 0, 0.80), (0.03, 0.50, 0.24)),
                                ((0.38, 0, 0.80), (0.03, 0.50, 0.24)), ((0, 0, 0.70), (0.76, 0.48, 0.03))):
                hs.box(part, size, middle @ Matrix.Translation(shift), WARM, rng, "blech")
            tap = [Vector((0, 0.27, 0.80)), Vector((0, 0.27, 1.16)), Vector((0, 0.16, 1.24)), Vector((0, 0.06, 1.18)), Vector((0, 0.06, 1.12))]
            hs.pipe(part, [middle @ p for p in tap], 0.022, "eisen", 6)
            hs.box(part, (0.32, 0.015, 0.50), frame @ Matrix.Translation((x0 + 0.40, -0.69, 0.52)), WARM, rng, "papier")
            for z in (0.33, 0.37):
                hs.box(part, (0.325, 0.018, 0.018), frame @ Matrix.Translation((x0 + 0.40, -0.69, z)), WARM, rng, "stoff_rot")
        else:
            for i in range(3):
                hs.wood_beam(part, frame, (x0 - 0.04, -0.14 - 0.225 * i, 0.85), (x1 + 0.04, -0.14 - 0.225 * i, 0.85), (0.218, 0.06), WARM, rng, UP)
    top = 0.885
    pan = frame @ Vector((0.95, -0.34, top))
    hs.turned(part, pan, [(0.15, 0.0), (0.18, 0.05), (0.17, 0.17), (0.18, 0.18)], "eisen", 12)
    hs.turned(part, pan + UP * 0.18, [(0.18, 0.0), (0.10, 0.045), (0.02, 0.05)], "eisen", 12)
    hs.turned(part, frame @ Vector((0.15, -0.42, top)), [(0.045, 0.0), (0.045, 0.10)], "moos", 8)
    hs.box(part, (0.26, 0.03, 0.42), frame @ Matrix.Translation((0.52, -0.08, top + 0.20)) @ Matrix.Rotation(0.2, 4, "X"), HONEY, rng)
    hs.turned(part, frame @ Vector((0.75, -0.40, 0.0)), [(0.13, 0.0), (0.17, 0.30), (0.175, 0.31)], "blech", 12)
    ps_box = frame @ Matrix.Translation((-0.1, -0.26, top + 0.10))
    hs.flower_box(part, ps_box, 0.62, rng)
    hs.solid_box(stage, frame, (-1.95, 0, 0), (1.30, -0.70, 0.88))


def shelf(stage: bs.Stage, frame: Matrix, rng: random.Random) -> None:
    """Offenes Regal mit Töpfen, Bechern und Decken, darunter eine Truhe."""
    part, half, deep = stage.part, 0.68, 0.36
    for x in (-half, half):
        hs.wood_beam(part, frame, (x, -deep / 2, 0), (x, -deep / 2, 2.15), (0.09, deep), WARM, rng, SIDEWAYS)
    for level in (0.62, 1.02, 1.42, 1.80):
        hs.wood_beam(part, frame, (-half, -deep / 2, level), (half, -deep / 2, level), (deep, 0.045), WARM, rng, UP)
    things = [(-0.38, 1.825, [(0.13, 0.0), (0.16, 0.06), (0.14, 0.20), (0.10, 0.23)], "eisen"), (0.05, 1.825, [(0.09, 0.0), (0.11, 0.05), (0.09, 0.15), (0.05, 0.17)], "eisen"),
              (0.42, 1.825, [(0.09, 0.0), (0.12, 0.10), (0.12, 0.12)], "stroh")]
    things += [(-0.52 + 0.15 * k, 1.445, [(0.05, 0.0), (0.05, 0.11)], "papier") for k in range(4)]
    things += [(0.18, 1.445, [(0.06, 0.0), (0.11, 0.08)], "holz_mittel"), (0.47, 1.445, [(0.06, 0.0), (0.11, 0.08)], "holz_mittel")]
    things += [(-0.50, 1.045, [(0.07, 0.0), (0.07, 0.17)], "moos"), (-0.30, 1.045, [(0.07, 0.0), (0.07, 0.17)], "moos")]
    for x, z, rows, swatch in things:
        hs.turned(part, frame @ Vector((x, -deep / 2, z)), rows, swatch, 9)
    for k in range(3):                          # gefaltete Tücher und Decken
        hs.box(part, (0.52, 0.28, 0.055), frame @ Matrix.Translation((0.26, -deep / 2, 1.075 + 0.058 * k)), WARM, rng, "stroh")
        hs.box(part, (0.60, 0.30, 0.085), frame @ Matrix.Translation((0.20, -deep / 2, 0.69 + 0.09 * k)), WARM, rng, "stoff_rot" if k != 1 else "beere")
    hs.box(part, (0.80, 0.42, 0.40), frame @ Matrix.Translation((-0.10, -0.30, 0.22)), WARM, rng, "moos")
    for x in (-0.38, 0.18):
        hs.box(part, (0.05, 0.43, 0.41), frame @ Matrix.Translation((x, -0.30, 0.22)), WARM, rng, "holz_dunkel")
    hs.solid_box(stage, frame, (-half, 0, 0), (half, -0.5, 2.1))


def scarf(part: ms.Part, frame: Matrix) -> None:
    """Halstuch an einem Haken."""
    for side in (-1, 1):
        points = [(0.0, 0.0, 0.0), (side * 0.13, -0.02, -0.16), (side * 0.05, -0.03, -0.42), (0.0, -0.03, -0.30)]
        for flip in (False, True):
            corners = [frame @ Vector(p) for p in points]
            part.face(corners[::-1] if flip else corners, [(p[0] / 0.5, p[2] / 0.5) for p in points], "cloth", WINE)
    hs.box(part, (0.05, 0.05, 0.06), frame @ Matrix.Translation((0, -0.04, -0.32)), WARM, random.Random(1), "stroh")
    for side in (-1, 1):
        points = [(0.0, -0.04, -0.34), (side * 0.10, -0.04, -0.60), (side * 0.02, -0.04, -0.62)]
        for flip in (False, True):
            corners = [frame @ Vector(p) for p in points]
            part.face(corners[::-1] if flip else corners, [(p[0] / 0.5, p[2] / 0.5) for p in points], "cloth", WINE)


def photos(part: ms.Part, frame: Matrix, rng: random.Random) -> None:
    """Gerahmte Bilder und Wimpel an der Fensterwand (einfarbig, eigene Bilder folgen mit der 2D-Grafik)."""
    for x, z, w, h, swatch in ((2.55, 1.75, 0.42, 0.32, "papier"), (2.95, 1.45, 0.26, 0.32, "sand"), (2.45, 1.32, 0.30, 0.24, "wasser_flach")):
        hs.box(part, (w, 0.03, h), frame @ Matrix.Translation((x, -0.07, z)), BROWN, rng)
        hs.box(part, (w - 0.07, 0.02, h - 0.07), frame @ Matrix.Translation((x, -0.085, z)), BROWN, rng, swatch)


def clutter() -> None:
    """Das verlassene Heim: umgekippte Bank, staubiger Tisch, Laub, Ranken durchs Fenster, Spinnweben."""
    rng = random.Random(93)
    stage = bs.Stage("scout_hut_clutter")
    part, x, y = stage.part, HALF[0] - WALL, HALF[1] - WALL
    frame = Matrix.Translation((0.9, -0.9, FLOOR)) @ Matrix.Rotation(0.35, 4, "Z")
    for i in range(4):                          # Tisch, ein Brett fehlt
        if i != 2:
            hs.wood_beam(part, frame, ((i - 1.5) * 0.23, -1.0, 0.75), ((i - 1.5) * 0.23, 1.0 - 0.3 * (i == 3), 0.75), (0.22, 0.06), WEATHERED, rng, UP)
    for side in (-1, 1):
        for end in (-1, 1):
            hs.wood_beam(part, frame, (side * 0.34, end * 0.75, 0), (side * 0.34, end * 0.75, 0.72), (0.11, 0.11), WEATHERED, rng, OUT)
        hs.wood_beam(part, frame, (-0.4, side * 0.75, 0.66), (0.4, side * 0.75, 0.66), (0.10, 0.06), WEATHERED, rng, OUT)
    stage.hulls.append([frame @ Vector((a, b, c)) for a in (-0.46, 0.46) for b in (-1.0, 1.0) for c in (0, 0.78)])
    fallen = Matrix.Translation((-1.0, 0.5, FLOOR + 0.17)) @ Matrix.Rotation(-0.6, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y")
    hs.wood_beam(part, fallen, (0, -0.9, 0.0), (0, 0.9, 0.0), (0.32, 0.06), WEATHERED, rng, UP)
    for end in (-0.65, 0.65):
        for side in (-0.12, 0.12):
            hs.wood_beam(part, fallen, (side, end, -0.40), (side, end, -0.03), (0.09, 0.07), WEATHERED, rng, OUT)
    stage.hulls.append([fallen @ Vector((a, b, c)) for a in (-0.16, 0.16) for b in (-0.9, 0.9) for c in (-0.4, 0.03)])
    for k in range(5):                          # heruntergefallene Dachlatten
        spot, turn = Vector((rng.uniform(-3.4, 0.0), rng.uniform(-1.6, 2.2), FLOOR + 0.03)), rng.uniform(0, 3)
        reach = Vector((math.cos(turn), math.sin(turn), 0)) * rng.uniform(0.3, 0.7)
        hs.wood_beam(part, Matrix(), spot - reach, spot + reach + UP * rng.uniform(0, 0.04), (0.10, 0.03), WEATHERED, rng, UP)
    for k in range(150):                        # Laub, dicht bei Tür und Kamin
        middle = Vector((0.6, 2.6, 0)) if k % 2 else Vector((2.6, -2.4, 0))
        spot = middle + Vector((rng.gauss(0, 0.9), rng.gauss(0, 0.6), FLOOR + rng.uniform(0.008, 0.03)))
        if abs(spot.x) > x - 0.1 or abs(spot.y) > y - 0.1:
            continue
        turn, size = Matrix.Rotation(rng.random() * 6.3, 4, "Z") @ Matrix.Rotation(rng.uniform(-0.3, 0.3), 4, "X"), rng.uniform(0.05, 0.09)
        points = [Matrix.Translation(spot) @ turn @ Vector(p) for p in ((-size, 0, 0), (0, -size * 0.55, 0.006), (size, 0, 0), (0, size * 0.55, 0.006))]
        part.face(points, [mx.swatch_uv(rng.choice(("laub_herbst", "laub_herbst", "rost", "holz_mittel")))] * 4, mx.PALETTE_MATERIAL_NAME)
    web = mx.swatch_uv("stoff_grau")
    for sx, sy in ((-1, -1), (1, 1), (-1, 1)):  # Spinnweben in den Ecken: Fäden und Bögen
        corner = Vector((sx * (x - 0.05), sy * (y - 0.05), CEILING - 0.35))
        ends = [corner - Vector((sx * 0.8, 0, 0)), corner - Vector((sx * 0.5, sy * 0.25, 0.35)), corner - Vector((sx * 0.25, sy * 0.5, 0.45)), corner - Vector((0, sy * 0.8, 0))]
        lines = [(corner, end) for end in ends]
        lines += [(corner.lerp(a, t), corner.lerp(b, t)) for t in (0.4, 0.65, 0.9) for a, b in zip(ends, ends[1:])]
        for a, b in lines:
            for flip in (False, True):
                points = [a, b, b + UP * 0.006, a + UP * 0.006]
                part.face(points[::-1] if flip else points, [web] * 4, mx.PALETTE_MATERIAL_NAME)
    wall = inner_frame("back")
    for k in range(9):                          # Ranken drücken durch das hintere Fenster
        at = wall @ Vector((-3.2 + rng.uniform(-0.6, 0.6), -0.12 - rng.uniform(0, 0.15), rng.uniform(0.5, 2.0)))
        size, out = rng.uniform(0.5, 0.8), Vector((0, 1, 0))
        path = [at, at + UP * size * 0.4 + out * 0.10, at + UP * size * 0.8 + out * 0.22]
        ms.leaf_card(part, rng.choice(("hazel_a", "round_a")), path, Vector((1, 0, 0)), size, lambda _p, n=out: (n + UP * 0.4).normalized(), (0.0, 0.1), (0.7, 1.0))
    pennant = wall @ Matrix.Translation((1.85, -0.08, 1.95)) @ Matrix.Rotation(0.22, 4, "Y")
    corners = [(-0.45, 0, 0.22), (-0.45, 0, -0.22), (0.10, 0, -0.10), (0.02, 0, -0.02), (0.52, 0, 0.0)]
    part.face([pennant @ Vector(p) for p in corners], [(p[0] / 0.6, p[2] / 0.6) for p in corners], "cloth", tuple(c * 0.8 for c in WINE))
    photo = wall @ Matrix.Translation((-1.75, -0.08, 1.70)) @ Matrix.Rotation(-0.14, 4, "Y")
    hs.box(part, (0.50, 0.03, 0.38), photo, BROWN, rng)
    hs.box(part, (0.42, 0.035, 0.30), photo, BROWN, rng, "papier")
    stage.build()
    mx.export_model("scout_hut_clutter", AREA)


for build in (lambda: shell("scout_hut_falkennest", False), lambda: shell("scout_hut_falkennest_old", True), room, furniture, clutter):
    mx.new_scene()
    build()
