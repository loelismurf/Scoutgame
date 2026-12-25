# Fundstücke am Grund des Birkensees: die alte Kirchenglocke, die beim Transport über den See versank.
# Halb im Schlamm, schräg, grün angelaufen und mit Algen. Steht im Aufgabenort scenes/interactables/task_bell.tscn.
#
# Ausführen: python tools/blender/build_models.py make_lake_finds --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

BRONZE: ms.Color = hs.paint(0.42, 0.40, 0.26)
PATINA: ms.Color = hs.paint(0.27, 0.47, 0.40)
MUD: ms.Color = hs.paint(0.46, 0.43, 0.34)
SIDES: int = 17


def sunken_bell() -> None:
    """Glocke 1,1 m hoch, liegt um 28 Grad gekippt im Schlamm."""
    rng = random.Random(1787)
    stage = bs.Stage("sunken_bell")
    part = stage.part
    tilt = Matrix.Translation((0, 0.02, 0.10)) @ Matrix.Rotation(math.radians(28), 4, "X") @ Matrix.Rotation(0.4, 4, "Z")
    profile = [(0.56, 0.0), (0.58, 0.03), (0.545, 0.10), (0.475, 0.22), (0.415, 0.40), (0.385, 0.58), (0.375, 0.72), (0.345, 0.82), (0.26, 0.90), (0.12, 0.94), (0.0, 0.95)]
    for low, high, color in ((0, 3, BRONZE), (3, 7, PATINA), (7, 10, BRONZE)):
        pp.lathe(part, tilt, profile[low:high + 1], "plaster", SIDES, 0.7, color)
    pp.lathe(part, tilt, [(0.56, 0.0), (0.47, 0.02), (0.42, 0.20), (0.36, 0.42), (0.33, 0.70), (0.0, 0.84)], "@holz_dunkel", SIDES, flip=True)
    for radius, height in ((0.552, 0.085), (0.482, 0.21), (0.386, 0.60), (0.379, 0.71)):  # Zierringe
        ring = [tilt @ Vector((math.cos(a) * radius, math.sin(a) * radius, height)) for a in (math.tau * k / SIDES for k in range(SIDES + 1))]
        pp.painted_tube(part, ring, 0.012, BRONZE, 3)
    for k in range(3):  # Krone: drei Bügel zum Aufhängen
        turn = tilt @ Matrix.Rotation(k * math.pi / 3, 4, "Z")
        arch = [turn @ Vector((math.cos(a) * 0.13, 0, 0.93 + math.sin(a) * 0.17)) for a in (math.pi * s / 8 for s in range(9))]
        pp.painted_tube(part, arch, 0.028, PATINA, 6)
    hs.ball(part, tilt @ Vector((0.05, -0.10, 0.02)), (0.085, 0.085, 0.10), "eisen", 8, 6)  # Klöppel
    hs.wood_beam(part, NONE, tilt @ Vector((-0.62, 0, 1.13)), tilt @ Vector((0.45, 0, 1.13)), (0.16, 0.18), WARM, rng, Vector((0, 1, 0)), 0.03, 3)
    stage.box((-0.55, -0.75, 0), (0.55, 0.60, 0.95))
    pp.finish(stage)


def bell_bed() -> None:
    """Schlammhügel und Steine: eigenes Modell, damit die Glocke darin schwingen kann."""
    rng = random.Random(1788)
    stage = bs.Stage("sunken_bell_bed")
    part = stage.part
    heap = [(0.92, -0.05), (0.74, 0.02), (0.58, 0.06), (0.36, 0.09), (0.0, 0.10)]  # Schlammhügel
    pp.lathe(part, Matrix.Translation((0, 0.05, 0)) @ Matrix.Diagonal((1.05, 0.9, 1, 1)), heap, "plaster", 16, 1.2, MUD)
    for _ in range(9):
        angle, distance = rng.uniform(0, math.tau), rng.uniform(0.55, 1.0)
        size = rng.uniform(0.05, 0.14)
        hs.ball(part, Vector((math.cos(angle) * distance, math.sin(angle) * distance, size * 0.3)), (size, size * 0.8, size * 0.6), "stein", 7, 5)
    pp.finish(stage)


NONE: Matrix = Matrix()

mx.new_scene()
sunken_bell()
mx.new_scene()
bell_bed()
