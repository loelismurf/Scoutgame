# Waldhütte in vier Bauetappen (Auftrag 6, Bild documentation/grafik/bilder/bauten/forest_hut_concept.png).
# Begehbar: 4 × 4 m, steiles Schindeldach, Steinkamin. Die Tür schaut nach +Y (in Godot −Z) und steht offen.
# Die Etappen Stage1_… bis Stage4_… blendet das Spiel einzeln ein (data/buildings/waldhuette.tres).
#
# Ausführen: python tools/blender/build_models.py forest_hut --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

NAME: str = "forest_hut"
AREA: str = "buildings"
SEED: int = 65

HALF: float = 2.0               # Wände von der Mitte
FLOOR: float = 0.09             # so niedrig, dass man ohne Stufe hineingeht
EAVE: float = 2.45
RIDGE: float = 4.55
OVERHANG: float = 0.45          # Dachvorsprung an der Traufe
DOOR_WIDTH: float = 1.10
DOOR_HEIGHT: float = 2.10
WINDOW: tuple[float, float] = (0.86, 0.78)
WINDOW_Z: float = 1.50
WALL: float = 0.07
CHIMNEY: tuple[float, float] = (0.95, -0.95)    # hinten rechts
CHIMNEY_TOP: float = 4.95


def wall_height(x: float) -> float:
    return RIDGE - 0.10 - abs(x) / HALF * (RIDGE - EAVE)


def foundation(stage: bs.Stage, rng: random.Random) -> None:
    """Steinkranz unter den Wänden und Bretterboden."""
    for side in (-1, 1):
        for along_x in (True, False):
            spot = -HALF - 0.10
            while spot < HALF:
                length = min(rng.uniform(0.45, 0.75), HALF + 0.12 - spot)
                if length < 0.2:
                    break
                middle = spot + length / 2
                spot += length
                height = 0.24 if not (along_x and side > 0 and abs(middle) < DOOR_WIDTH / 2 + 0.3) else 0.14
                size = (length - 0.02, 0.30, height) if along_x else (0.30, length - 0.02, height)
                place = (middle, side * (HALF + 0.02), height / 2 - 0.08) if along_x else (side * (HALF + 0.02), middle, height / 2 - 0.08)
                ms.slab(stage.part, size, Matrix.Translation(place), rng, moss=0.5, jitter=0.025, chamfer=0.025)
    bs.deck(stage, (-HALF + 0.05, HALF - 0.05), (-HALF + 0.05, HALF + 0.05), FLOOR, rng, board=0.24)


def timber_frame(stage: bs.Stage, rng: random.Random) -> None:
    part = stage.part
    for x in (-HALF, HALF):
        for y in (-HALF, HALF):
            first = len(part.points)
            cs.beam(part, (x, y, 0.06), (x, y, EAVE - 0.04), (0.24, 0.24), rng, chamfer=0.025, segments=4, wobble=0.005)
            cs.moss(part, 0.55, first)
            stage.box((x - 0.12, y - 0.12, 0), (x + 0.12, y + 0.12, EAVE))
        cs.beam(part, (x, -HALF - 0.35, EAVE - 0.13), (x, HALF + 0.35, EAVE - 0.13), (0.18, 0.18), rng, Vector((1, 0, 0)), segments=4, wobble=0.004)
    for y in (-HALF, HALF):
        cs.beam(part, (-HALF, y * 0.98, EAVE - 0.03), (HALF, y * 0.98, EAVE - 0.03), (0.16, 0.12), rng, segments=3)
        cs.beam(part, (0, y * 0.98, EAVE), (0, y * 0.98, RIDGE - 0.28), (0.14, 0.12), rng)
    cs.log(part, (0, -HALF - 0.35, RIDGE - 0.20), (0, HALF + 0.35, RIDGE - 0.20), 0.10, rng, 10)
    slope = Vector((HALF, 0, EAVE - RIDGE)).normalized()
    for i in range(5):                          # Sparren
        y = -HALF + i * HALF / 2
        for side in (-1, 1):
            down = Vector((side * slope.x, 0, slope.z))
            top = Vector((side * 0.02, y, RIDGE - 0.10))
            cs.beam(part, top, top + down * 3.35, (0.09, 0.12), rng, Vector((0, 1, 0)).cross(down))
    for side in (-1, 1):                        # Türpfosten
        cs.beam(part, (side * (DOOR_WIDTH / 2 + 0.07), HALF + 0.01, 0.05), (side * (DOOR_WIDTH / 2 + 0.07), HALF + 0.01, DOOR_HEIGHT + FLOOR), (0.14, 0.15), rng, segments=3)
    cs.beam(part, (-DOOR_WIDTH / 2 - 0.26, HALF + 0.03, DOOR_HEIGHT + FLOOR + 0.08), (DOOR_WIDTH / 2 + 0.26, HALF + 0.03, DOOR_HEIGHT + FLOOR + 0.08), (0.17, 0.17), rng, segments=2)


def walls(stage: bs.Stage, rng: random.Random) -> None:
    part = stage.part
    half_door = DOOR_WIDTH / 2
    first = len(part.points)
    everything = (0, 2, 4, 0, 2, 4, 1)
    bs.wall_boards(part, (-HALF, -half_door), HALF, 0.05, wall_height, rng, strips=everything)
    bs.wall_boards(part, (half_door, HALF), HALF, 0.05, wall_height, rng, strips=everything)
    bs.wall_boards(part, (-half_door, half_door), HALF, DOOR_HEIGHT + FLOOR, wall_height, rng, strips=everything)
    bs.wall_boards(part, (-HALF, HALF), -HALF, 0.05, wall_height, rng, strips=everything)
    half_w, low, high = WINDOW[0] / 2, WINDOW_Z - WINDOW[1] / 2, WINDOW_Z + WINDOW[1] / 2
    for side in (-1, 1):
        turned = Matrix.Rotation(-side * math.pi / 2, 4, "Z")
        for x, z in (((-HALF, HALF), (0.05, low)), ((-HALF, HALF), (high, EAVE)), ((-HALF, -half_w), (low, high)), ((half_w, HALF), (low, high))):
            bs.wall_planks(part, x, HALF, z, rng, turned, strips=everything)
        bs.window(part, (0, HALF, WINDOW_Z), WINDOW, rng, turned)
        stage.box((side * HALF - WALL, -HALF, 0), (side * HALF + WALL, HALF, EAVE + 0.2))
        stage.box((min(side * half_door, side * HALF), HALF - WALL, 0), (max(side * half_door, side * HALF), HALF + WALL, RIDGE - 0.8))
    stage.box((-HALF, -HALF - WALL, 0), (HALF, -HALF + WALL, RIDGE - 0.8))
    stage.box((-half_door, HALF - WALL, DOOR_HEIGHT + FLOOR), (half_door, HALF + WALL, RIDGE - 0.8))
    for x in (-HALF, HALF):                     # Eckbretter
        for y in (-HALF, HALF):
            cs.beam(part, (x + math.copysign(0.02, x), y + math.copysign(0.05, y), 0.05), (x + math.copysign(0.02, x), y + math.copysign(0.05, y), EAVE - 0.10), (0.26, 0.05), rng, segments=3)
            cs.beam(part, (x + math.copysign(0.05, x), y + math.copysign(0.02, y), 0.05), (x + math.copysign(0.05, x), y + math.copysign(0.02, y), EAVE - 0.10), (0.26, 0.05), rng, Vector((1, 0, 0)), segments=3)
    cs.moss(part, 0.32, first)
    hinge = Matrix.Translation((half_door - 0.01, HALF + 0.10, FLOOR + 0.03)) @ Matrix.Rotation(math.radians(20), 4, "Z")
    bs.door(part, DOOR_WIDTH - 0.04, DOOR_HEIGHT - 0.05, rng, hinge @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Translation((-(DOOR_WIDTH - 0.04), 0, 0)))


def roof(stage: bs.Stage, rng: random.Random) -> None:
    part = stage.part
    slope = (RIDGE - EAVE) / HALF
    eave = EAVE - OVERHANG * slope + 0.10
    reach = (-HALF - 0.42, HALF + 0.42)
    bs.gable_roof(part, HALF + OVERHANG, reach, eave, RIDGE + 0.10, rng)
    for side in (-1, 1):
        stage.hulls.append([Vector((side * x, y, z)) for y in reach
                            for x, z in ((0, RIDGE + 0.15), (0, RIDGE - 0.05), (HALF + OVERHANG, eave + 0.08), (HALF + OVERHANG, eave - 0.08))])
        for y in (-HALF - 0.30, HALF + 0.30):   # Konsolen unter der Traufe
            cs.beam(part, (side * (HALF - 0.05), y, EAVE - 0.30), (side * (HALF + 0.24), y, EAVE - 0.30), (0.12, 0.14), rng)
    x, y = CHIMNEY
    base = RIDGE - x * slope - 0.35
    ms.rubble(part, (0.62, 0.62, CHIMNEY_TOP - base), Vector((x, y, base)), rng, step=0.2, moss=0.0)
    ms.slab(part, (0.76, 0.76, 0.10), Matrix.Translation((x, y, CHIMNEY_TOP + 0.05)), rng, moss=0.3, jitter=0.015)
    for dx in (-0.24, 0.24):
        for dy in (-0.24, 0.24):
            ms.slab(part, (0.17, 0.17, 0.20), Matrix.Translation((x + dx, y + dy, CHIMNEY_TOP + 0.20)), rng, jitter=0.012)
    ms.slab(part, (0.84, 0.84, 0.11), Matrix.Translation((x, y, CHIMNEY_TOP + 0.355)), rng, moss=0.9, jitter=0.02)
    ms.solid(part, (0.40, 0.40, 0.02), Matrix.Translation((x, y, CHIMNEY_TOP + 0.11)), "stoff_schwarz")


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    for name, builder in (("Stage1_Foundation", foundation), ("Stage2_Frame", timber_frame), ("Stage3_Walls", walls), ("Stage4_Roof", roof)):
        stage = bs.Stage(name)
        builder(stage, rng)
        stage.build()
    mx.export_model(NAME, AREA)


build()
