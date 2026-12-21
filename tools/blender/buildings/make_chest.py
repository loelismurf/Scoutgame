# Truhe mit Eisenbeschlägen, einfache Lattenkiste und Seilrolle
# (Auftrag 6, Bilder documentation/grafik/bilder/bauten/chest_personal_concept.png; Kiste und Seil aus storage_rack_concept.png).
# Kollision in scenes/interactables/task_chest.tscn und task_crate.tscn. Der Deckel der Truhe ist ein eigenes Objekt
# «Lid» mit Drehpunkt an den Scharnieren – scripts/interaction/chest_lid.gd klappt ihn auf.
#
# Ausführen: python tools/blender/build_models.py chest --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "props"

WIDTH: float = 1.0
DEPTH: float = 0.5
BODY_HEIGHT: float = 0.40
LID_HEIGHT: float = 0.12
BOARD: float = 0.028
STRAPS: tuple[float, float] = (-0.31, 0.31)


def planks(part: ms.Part, rng: random.Random, low: float, height: float, rows: int) -> None:
    """Rechteck aus liegenden Brettern rundum."""
    row = height / rows
    for r in range(rows):
        z = low + (r + 0.5) * row
        for side in (-1, 1):
            cs.beam(part, (-WIDTH / 2, side * (DEPTH - BOARD) / 2, z), (WIDTH / 2, side * (DEPTH - BOARD) / 2, z), (row - 0.004, BOARD), rng, chamfer=0.006)
            cs.beam(part, (side * (WIDTH - BOARD) / 2, -DEPTH / 2 + BOARD, z), (side * (WIDTH - BOARD) / 2, DEPTH / 2 - BOARD, z), (row - 0.004, BOARD), rng,
                    Vector((1, 0, 0)), chamfer=0.006)


def flat_boards(part: ms.Part, rng: random.Random, z: float, inset: float) -> None:
    count = 4
    for i in range(count):
        y = ((i + 0.5) / count - 0.5) * (DEPTH - 2 * inset)
        cs.beam(part, (-WIDTH / 2 + inset, y, z), (WIDTH / 2 - inset, y, z), ((DEPTH - 2 * inset) / count - 0.003, BOARD), rng, Vector((0, 0, 1)), chamfer=0.006)


def strap(part: ms.Part, x: float, y: float, low: float, high: float, bolts: tuple) -> None:
    ms.solid(part, (0.065, 0.010, high - low), Matrix.Translation((x, y, (low + high) / 2)), "eisen")
    for z in bolts:
        cs.bolt(part, (x, y + math.copysign(0.005, y), z), (0, y, 0), 0.014)


def body(rng: random.Random) -> None:
    part = ms.Part()
    planks(part, rng, 0.0, BODY_HEIGHT, 3)
    flat_boards(part, rng, 0.03, BOARD)
    front = DEPTH / 2 + 0.004
    for x in STRAPS:
        strap(part, x, front, 0.0, BODY_HEIGHT, (0.06, 0.19, 0.33))
        strap(part, x, -front, 0.0, BODY_HEIGHT, (0.06, 0.33))
    ms.solid(part, (0.075, 0.012, 0.10), Matrix.Translation((0, front, BODY_HEIGHT - 0.07)), "eisen")
    ms.solid(part, (0.030, 0.026, 0.030), Matrix.Translation((0, front + 0.014, BODY_HEIGHT - 0.075)), "stahl")
    handles = ms.Part()
    for side in (-1, 1):        # Tragringe
        x = side * (WIDTH / 2 + 0.018)
        points = [Vector((x + side * 0.012 * math.sin(a), math.cos(a) * 0.065, 0.25 - math.sin(a) * 0.075)) for a in [math.pi * k / 8 for k in range(9)]]
        ms.tube(handles, points, [0.010] * 9, 6, mx.PALETTE_MATERIAL_NAME)
        ms.solid(part, (0.012, 0.19, 0.055), Matrix.Translation((side * (WIDTH / 2 + 0.005), 0, 0.26)), "eisen")
    cs.iron(part, handles)
    part.build("Model", smooth_angle=35.0)


def lid(rng: random.Random) -> None:
    part = ms.Part()
    planks(part, rng, BODY_HEIGHT + 0.004, LID_HEIGHT - BOARD, 1)
    top = BODY_HEIGHT + LID_HEIGHT
    flat_boards(part, rng, top - BOARD / 2, -0.006)
    front = DEPTH / 2 + 0.010
    for x in STRAPS:
        for y in (front, -front):
            strap(part, x, y, BODY_HEIGHT + 0.01, top + 0.004, (BODY_HEIGHT + 0.06,))
        ms.solid(part, (0.065, DEPTH + 0.03, 0.010), Matrix.Translation((x, 0, top + 0.004)), "eisen")
        for y in (-0.17, 0.0, 0.17):
            cs.bolt(part, (x, y, top + 0.009), (0, 0, 1), 0.014)
    ms.solid(part, (0.055, 0.014, 0.13), Matrix.Translation((0, front + 0.012, BODY_HEIGHT + 0.03)), "eisen")
    hinge = Vector((0, -DEPTH / 2, BODY_HEIGHT))
    for point in part.points:
        point -= hinge
    part.build("Lid", smooth_angle=35.0).location = hinge


mx.new_scene()
numbers = random.Random(68)
body(numbers)
lid(numbers)
mx.export_model("chest_personal", AREA)

mx.new_scene()
box = ms.Part()
cs.crate(box, (0.72, 0.60, 0.60), (0, 0, 0), random.Random(69), rows=4)
box.build("Model", smooth_angle=35.0)
mx.export_model("crate", AREA)

mx.new_scene()
rope = ms.Part()
cs.coil(rope, (0, 0, 0), 0.26, 3, 0.036)
cs.coil(rope, (0, 0, 0), 0.18, 2, 0.036)
rope.build("Model", smooth_angle=60.0)
mx.export_model("rope_coil", AREA)
