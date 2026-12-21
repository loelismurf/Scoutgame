# Baumhaus in vier Bauetappen (Auftrag 6, Bild documentation/grafik/bilder/bauten/treehouse_concept.png).
# Passt genau auf den Baum tools/blender/vegetation/make_tree_treehouse.py (gleicher Ursprung). Die Tür schaut nach +Y (in Godot −Z).
# Die Etappen Stage1_… bis Stage4_… blendet das Spiel einzeln ein (data/buildings/baumhaus.tres).
#
# Ausführen: python tools/blender/build_models.py make_treehouse --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

NAME: str = "treehouse"
AREA: str = "buildings"
SEED: int = 66

FLOOR: float = 3.5              # Boden der Plattform
HALF: float = 2.1               # Plattform von der Mitte
BAND: float = 2.25              # Höhe des Balkenrings am Stamm
BAND_RADIUS: float = 1.02

HOUSE: float = 1.0              # Wände von der Mitte
HOUSE_Y: float = -0.35          # Mitte des Häuschens
EAVE: float = FLOOR + 1.75
RIDGE: float = FLOOR + 2.65
DOOR_WIDTH: float = 0.84
DOOR_HEIGHT: float = 1.86
WALL: float = 0.05

LADDER_Y: float = 1.25          # Leiter rechts vorne; dort ist das Geländer offen
LADDER_FOOT: float = 3.05
LADDER_WIDTH: float = 0.54


def frame_stage(stage: bs.Stage, rng: random.Random) -> None:
    part = stage.part
    sides = 8
    for i in range(sides):                      # Balkenring um den Stamm
        a, b = ((i + k - 0.5) / sides * math.tau for k in (0, 1))
        out = ps.around((i / sides) * math.tau)
        reach = BAND_RADIUS / math.cos(math.pi / sides)
        start, end = ps.around(a) * reach + bs.UP * BAND, ps.around(b) * reach + bs.UP * BAND
        cs.beam(part, start, end, (0.24, 0.10), rng, out)
        cs.bolt(part, start.lerp(end, 0.12) + out * 0.05, out, 0.035)
        cs.bolt(part, start.lerp(end, 0.88) + out * 0.05, out, 0.035)
    for i in range(sides):                      # Streben vom Ring zum Rand der Plattform
        out = ps.around((i / sides) * math.tau)
        reach = (HALF - 0.28) / max(abs(out.x), abs(out.y))
        bs.brace(part, out * (BAND_RADIUS + 0.02) + bs.UP * (BAND - 0.10), out * min(reach, 2.3) + bs.UP * (FLOOR - 0.20), rng, out.cross(bs.UP), (0.16, 0.12), False)
    for y in (-1.75, -1.12, 1.12, 1.75):
        cs.beam(part, (-HALF + 0.05, y, FLOOR - 0.14), (HALF - 0.05, y, FLOOR - 0.14), (0.17, 0.12), rng, segments=3)
    for x in (-1.75, 1.75):
        cs.beam(part, (x, -HALF + 0.05, FLOOR - 0.30), (x, HALF - 0.05, FLOOR - 0.30), (0.17, 0.12), rng, Vector((1, 0, 0)), segments=3)


def platform_stage(stage: bs.Stage, rng: random.Random) -> None:
    part = stage.part
    bs.deck(stage, (-HALF, HALF), (-HALF, HALF), FLOOR, rng)
    for side in (-1, 1):
        for a, b, face in (((-HALF - 0.04, side * HALF, FLOOR - 0.10), (HALF + 0.04, side * HALF, FLOOR - 0.10), Vector((0, side, 0))),
                           ((side * HALF, -HALF - 0.04, FLOOR - 0.10), (side * HALF, HALF + 0.04, FLOOR - 0.10), Vector((side, 0, 0)))):
            cs.beam(part, a, b, (0.22, 0.08), rng, face, segments=4, wobble=0.004)
            for t in (0.05, 0.5, 0.95):
                cs.bolt(part, Vector(a).lerp(Vector(b), t) + face * 0.04, face, 0.03)
    foot, head = Vector((LADDER_FOOT, LADDER_Y, 0)), Vector((HALF + 0.10, LADDER_Y, FLOOR + 0.22))
    half = Vector((0, LADDER_WIDTH / 2, 0))
    first = len(part.points)
    for side in (-1, 1):
        cs.beam(part, foot + half * side, head + half * side, (0.11, 0.08), rng, Vector((0, 1, 0)).cross(head - foot), segments=6, wobble=0.004)
    count = 11
    for i in range(count):
        spot = foot.lerp(head, (i + 0.8) / (count + 0.6))
        cs.log(part, spot - half, spot + half, 0.030, rng, 7)
        for side in (-1, 1):
            cs.bolt(part, spot + half * side + Vector((0, side * 0.055, 0)), (0, side, 0), 0.018)
    cs.moss(part, 0.35, first)
    stage.slope(foot, head, LADDER_WIDTH, 0.10)


def roof_height(x: float) -> float:
    return RIDGE - 0.04 - abs(x) / HOUSE * (RIDGE - EAVE)


def walls_stage(stage: bs.Stage, rng: random.Random) -> None:
    part = stage.part
    front, back = HOUSE_Y + HOUSE, HOUSE_Y - HOUSE
    for x in (-HOUSE, HOUSE):
        for y in (back, front):
            cs.beam(part, (x, y, FLOOR), (x, y, EAVE - 0.02), (0.12, 0.12), rng, segments=2)
    door_half = DOOR_WIDTH / 2
    dark = 0.86
    bs.wall_boards(part, (-HOUSE, -door_half), front, FLOOR, roof_height, rng, board=0.18, dark=dark)
    bs.wall_boards(part, (door_half, HOUSE), front, FLOOR, roof_height, rng, board=0.18, dark=dark)
    bs.wall_boards(part, (-door_half, door_half), front, FLOOR + DOOR_HEIGHT, roof_height, rng, board=0.18, dark=dark)
    bs.wall_boards(part, (-HOUSE, HOUSE), back, FLOOR, roof_height, rng, board=0.18, dark=dark)
    middle = Matrix.Translation((0, HOUSE_Y, 0))
    sill, lintel, half = FLOOR + 0.78, FLOOR + 1.42, 0.34
    for side in (-1, 1):                        # Seitenwände, links mit Fenster
        turned = middle @ Matrix.Rotation(-side * math.pi / 2, 4, "Z")
        if side < 0:
            bs.wall_boards(part, (-HOUSE, -half), HOUSE, FLOOR, lambda _x: EAVE, rng, turned, 0.18, dark=dark)
            bs.wall_boards(part, (half, HOUSE), HOUSE, FLOOR, lambda _x: EAVE, rng, turned, 0.18, dark=dark)
            bs.wall_boards(part, (-half, half), HOUSE, FLOOR, lambda _x: sill, rng, turned, 0.18, dark=dark)
            bs.wall_boards(part, (-half, half), HOUSE, lintel, lambda _x: EAVE, rng, turned, 0.18, dark=dark)
            bs.window(part, (0, HOUSE, (sill + lintel) / 2), (half * 2, lintel - sill), rng, turned)
        else:
            bs.wall_boards(part, (-HOUSE, HOUSE), HOUSE, FLOOR, lambda _x: EAVE, rng, turned, 0.18, dark=dark)
        stage.box((side * HOUSE - WALL, back, FLOOR), (side * HOUSE + WALL, front, EAVE + 0.3))
    for side in (-1, 1):                        # Türrahmen
        cs.beam(part, (side * (door_half + 0.05), front + 0.02, FLOOR), (side * (door_half + 0.05), front + 0.02, FLOOR + DOOR_HEIGHT), (0.10, 0.12), rng, segments=2)
        stage.box((min(side * door_half, side * HOUSE), front - WALL, FLOOR), (max(side * door_half, side * HOUSE), front + WALL, RIDGE - 0.3))
    cs.beam(part, (-door_half - 0.18, front + 0.03, FLOOR + DOOR_HEIGHT + 0.05), (door_half + 0.18, front + 0.03, FLOOR + DOOR_HEIGHT + 0.05), (0.12, 0.13), rng)
    stage.box((-HOUSE, back - WALL, FLOOR), (HOUSE, back + WALL, RIDGE - 0.3))
    # Offene Tür: Angel links, das Blatt steht nach aussen und zeigt seine Aussenseite zum Haus hin.
    width = DOOR_WIDTH - 0.04
    hinge = Matrix.Translation((-door_half, front + 0.09, FLOOR + 0.02)) @ Matrix.Rotation(math.radians(-22), 4, "Z")
    bs.door(part, width, DOOR_HEIGHT - 0.04, rng, hinge @ Matrix.Translation((-width, 0, 0)))


def roof_stage(stage: bs.Stage, rng: random.Random) -> None:
    part = stage.part
    front, back = HOUSE_Y + HOUSE, HOUSE_Y - HOUSE
    slope = (RIDGE - EAVE) / HOUSE
    over = 0.22
    bs.gable_roof(part, HOUSE + over, (back - 0.20, front + 0.24), EAVE + 0.05 - over * slope, RIDGE + 0.05, rng)
    for side in (-1, 1):
        stage.hulls.append([Vector((side * x, y, z)) for y in (back - 0.2, front + 0.24)
                            for x, z in ((0, RIDGE + 0.12), (0, RIDGE), (HOUSE + over, EAVE - over * slope + 0.12), (HOUSE + over, EAVE - over * slope))])
    r = HALF - 0.09
    height = 0.92
    bs.railing(stage, (-r, r, FLOOR), (r, r, FLOOR), rng, 5, height)
    bs.railing(stage, (-r, -r, FLOOR), (r, -r, FLOOR), rng, 5, height)
    bs.railing(stage, (-r, -r, FLOOR), (-r, r, FLOOR), rng, 5, height)
    bs.railing(stage, (r, -r, FLOOR), (r, LADDER_Y - 0.42, FLOOR), rng, 4, height)
    bs.railing(stage, (r, LADDER_Y + 0.42, FLOOR), (r, r, FLOOR), rng, 2, height)
    box = Matrix.Translation((-HOUSE - 0.17, HOUSE_Y, FLOOR + 0.42)) @ Matrix.Rotation(math.pi / 2, 4, "Z")
    for side in (-1, 1):                        # Blumenkiste unter dem Fenster
        ms.board(part, (0.20, 0.025, 0.82), box @ ms.lying_x(0, side * 0.09, 0.10, 0.82), rng.choice(cs.WARM), rng, chamfer=0.006, color=cs.tone(rng))
        ms.board(part, (0.18, 0.025, 0.20), box @ Matrix.Translation((side * 0.40, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z"), 2, rng, chamfer=0.005, color=cs.tone(rng))
    ms.solid(part, (0.78, 0.17, 0.02), box @ Matrix.Translation((0, 0, 0.17)), "erde")
    for i in range(4):
        spot = box @ Vector(((i - 1.5) * 0.19, 0.0, 0.17))
        ps.crossed(part, ["geraniums"], 1, rng.uniform(0.40, 0.48), 0.02, 0.4, turn=math.pi / 2 + rng.uniform(-0.3, 0.3), at=spot, bend=0.05)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    for name, builder in (("Stage1_Frame", frame_stage), ("Stage2_Platform", platform_stage), ("Stage3_Walls", walls_stage), ("Stage4_Roof", roof_stage)):
        stage = bs.Stage(name)
        builder(stage, rng)
        stage.build()
    mx.export_model(NAME, AREA)


build()
