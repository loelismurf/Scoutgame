# Lichter (Auftrag 8, Bilder documentation/grafik/bilder/requisiten/): Sturmlaterne, Laternenpfahl und Wandfackel.
# Das Licht und die Flamme setzt das Spiel in den Szenen (z. B. scenes/interactables/lantern.tscn).
#
# Ausführen: python tools/blender/build_models.py make_lights --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

PAINT: ms.Color = hs.paint(0.36, 0.42, 0.22)


def storm_lantern(part: ms.Part, frame: Matrix) -> None:
    """Sturmlaterne, 0.36 m hoch mit Bügel; frame = Mitte am Boden. Die Flamme sitzt auf 0.15 m."""
    pp.lathe(part, frame, [(0.0, 0.002), (0.082, 0.0), (0.084, 0.012), (0.078, 0.018), (0.076, 0.050), (0.060, 0.064), (0.036, 0.070)], "plaster", 14, 0.5, PAINT)
    pp.lathe(part, frame, [(0.034, 0.066), (0.034, 0.088), (0.046, 0.092), (0.046, 0.100), (0.0, 0.102)], "@messing", 10)
    pp.lathe(part, frame, [(0.040, 0.100), (0.056, 0.130), (0.057, 0.165), (0.044, 0.200), (0.037, 0.214)], "clear_glass", 12, 1.0, (0.86, 0.95, 0.93))
    pp.lathe(part, frame, [(0.009, 0.100), (0.008, 0.120), (0.0, 0.122)], "@papier", 5)
    pp.lathe(part, frame, [(0.050, 0.210), (0.052, 0.218), (0.040, 0.224), (0.038, 0.248), (0.054, 0.256), (0.050, 0.268), (0.026, 0.284), (0.0, 0.288)], "plaster", 12, 0.5, PAINT)
    for side in (-1, 1):
        points = [(0.066, 0.055), (0.090, 0.085), (0.092, 0.16), (0.082, 0.215), (0.040, 0.238)]
        pp.painted_tube(part, [frame @ Vector((side * x, 0, z)) for x, z in points], 0.009, PAINT, 5)
        cs.iron(part, _wire([(side * 0.050, 0.034, 0.115), (side * -0.020, 0.054, 0.155), (side * -0.050, 0.030, 0.185)], frame), "messing")
    hs.pipe(part, [frame @ Vector((0.03, 0, 0.082)), frame @ Vector((0.075, 0.02, 0.082))], 0.004, "messing", 4)
    hs.pipe(part, [frame @ Vector((0.075, 0.02, 0.082)), frame @ Vector((0.086, 0.025, 0.082))], 0.012, "messing", 8)
    arc = [frame @ Vector((math.cos(a) * 0.092, 0, 0.20 + math.sin(a) * 0.17)) for a in [math.pi * k / 10 for k in range(11)]]
    hs.pipe(part, arc, 0.0035, "messing", 4)


def _wire(points: list[tuple[float, float, float]], frame: Matrix) -> ms.Part:
    source = ms.Part()
    ms.tube(source, [frame @ Vector(p) for p in points], [0.0022] * len(points), 3, "x")
    return source


def lantern() -> None:
    stage = bs.Stage("lantern")
    storm_lantern(stage.part, NONE)
    stage.box((-0.08, -0.08, 0), (0.08, 0.08, 0.28))
    pp.finish(stage)


def lantern_post() -> None:
    """Pfahl mit Arm nach vorne, daran hängt die Sturmlaterne (Boden der Laterne auf 1.72 m, y = 0.40)."""
    rng = random.Random(132)
    stage = bs.Stage("lantern_post")
    part = stage.part
    hs.wood_beam(part, NONE, (0, 0, 0), (0, 0, 2.38), (0.12, 0.12), WARM, rng, Vector((0, 1, 0)), 0.016, 3)
    half, tip = 0.056, Vector((0, 0, 2.45))
    ring = [Vector((a * half, b * half, 2.38)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for k in range(4):
        part.face([ring[k], ring[(k + 1) % 4], tip], [(0.3, 0.3), (0.7, 0.3), (0.5, 0.6)], "wood_end", (0.95, 0.88, 0.78))
    hs.wood_beam(part, NONE, (0, -0.10, 2.20), (0, 0.56, 2.20), (0.08, 0.09), WARM, rng, SIDEWAYS, 0.012, 1)
    hs.wood_beam(part, NONE, (0, 0.04, 1.82), (0, 0.34, 2.18), (0.06, 0.05), WARM, rng, SIDEWAYS, 0.010, 1)
    for side in (-1, 1):
        cs.bolt(part, (side * 0.045, 0, 2.20), (side, 0, 0), 0.018)
        cs.bolt(part, (side * 0.061, 0, 0.40), (side, 0, 0), 0.018)
    hs.pipe(part, [Vector((0, 0.40, 2.17)), Vector((0, 0.40, 2.10)), Vector((0.012, 0.40, 2.088)), Vector((0, 0.40, 2.076))], 0.006, "eisen", 5)
    storm_lantern(part, at(0, 0.40, 1.72))
    cs.moss(part, 0.30)
    for k, (x, y) in enumerate(((0.13, 0.04), (-0.12, 0.07), (0.02, -0.14), (0.05, 0.15))):
        ms.stone(part, (0.16, 0.14, 0.12), at(x, y, 0.03) @ Matrix.Rotation(k * 1.1, 4, "Z"), rng, 1, 2, moss=0.5, color=hs.STONE)
    stage.box((-0.07, -0.07, 0), (0.07, 0.07, 2.4))
    pp.finish(stage)


def torch_wall() -> None:
    """Wandfackel; die Wand ist bei y = 0, die Fackel steht davor. Flamme auf z = 0.62, y = 0.17. Pivot: unteres Ende."""
    rng = random.Random(133)
    stage = bs.Stage("torch_wall")
    part = stage.part
    hs.box(part, (0.09, 0.014, 0.22), at(0, 0.007, 0.30), WARM, rng, "eisen")
    for z in (0.215, 0.385):
        cs.bolt(part, (0, 0.014, z), (0, 1, 0), 0.013)
    for z, start in ((0.31, 0.36), (0.31, 0.22)):
        hs.wood_beam(part, NONE, (0, 0.01, start), (0, 0.13, z), (0.034, 0.014), hs.Wood("planks_dark", (0.5, 0.5, 0.55)), rng, SIDEWAYS, 0.003, 1)
    spot = at(0, 0.17, 0)
    shaft = ms.Part()
    ms.tube(shaft, [Vector((0, 0.17, z)) for z in (0, 0.012, 0.20, 0.42)], [0.018, 0.026, 0.029, 0.027], 8, "planks", tile=0.8, colors=[(0.95, 0.72, 0.52)] * 4, caps=("wood_end", ""))
    hs.merge(part, shaft, NONE)
    for z in (0.07, 0.30, 0.40):
        pp.hoop(part, spot, 0.031, z, 0.035, 8)
    pp.lathe(part, spot, [(0.034, 0.42), (0.050, 0.45), (0.047, 0.46), (0.066, 0.58), (0.076, 0.585), (0.076, 0.605)], "@eisen", 10)
    pp.lathe(part, spot, [(0.030, 0.47), (0.068, 0.60), (0.076, 0.605)], "@holz_dunkel", 10, flip=True)
    pp.disc(part, at(0, 0.17, 0.555), 0.058, "@stoff_schwarz", 8)
    for k in range(5):
        turn = k * math.tau / 5 + 0.3
        out = Vector((math.cos(turn), math.sin(turn), 0))
        cs.bolt(part, spot @ (out * 0.073 + UP * 0.594), out, 0.010)
    red, cream = hs.paint(0.72, 0.20, 0.17), hs.paint(0.92, 0.87, 0.78)     # Stoffband
    for z in (0.425, 0.440):
        cs.ring(part, spot @ Vector((0, 0, z)), Vector((0.036, 0, 0)), Vector((0, 0.036, 0)), 0.007, 8, 4)
    for side, drop in ((-1, 0.16), (1, 0.12)):
        points = [Vector((0, 0.205, 0.432)), Vector((side * 0.02, 0.218, 0.40)), Vector((side * 0.032, 0.212, 0.432 - drop))]
        pp.leather(part, points, 0.026, SIDEWAYS, red if side < 0 else cream)
    pp.finish(stage)


for make in (lantern, lantern_post, torch_wall):
    mx.new_scene()
    make()
