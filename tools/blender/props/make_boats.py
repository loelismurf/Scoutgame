# Boote (Auftrag 8, Bilder documentation/grafik/bilder/requisiten/): Kanu, Ruderboot mit Rudern und Stechpaddel.
# Bug nach vorne (+Y). Pivot unten am Kiel; im Wasser höchstens 0.07 m (Ruderboot) und 0.03 m (Kanu) tief
# setzen, sonst sieht man die Wasserfläche im Boot.
#
# Ausführen: python tools/blender/build_models.py make_boats --import

import math
import random
import sys
from collections.abc import Callable
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import HONEY, SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

Shape = Callable[[float], tuple[float, float, float]]       # Stelle t (−1 Heck, 1 Bug) → halbe Breite, Höhe Rand, Höhe Kiel
BLUE_HULL: ms.Color = hs.paint(0.16, 0.34, 0.42)
GREEN_HULL: ms.Color = hs.paint(0.13, 0.33, 0.22)
CREAM: ms.Color = hs.paint(0.90, 0.86, 0.72)


class Hull:
    """Bootsrumpf aus Querschnitten. length: ganze Länge, form: siehe Shape, fullness: grösser = bauchiger."""

    def __init__(self, length: float, form: Shape, fullness: float, stations: int = 15, ribs: int = 5) -> None:
        self.length, self.form, self.fullness, self.stations, self.ribs = length, form, fullness, stations, ribs

    def point(self, t: float, u: float, shrink: float = 0.0) -> Vector:
        """u: −1 linker Rand, 0 Kiel, 1 rechter Rand."""
        half, rim, keel = self.form(t)
        reach = abs(u)
        x = max(half - shrink, 0.0) * (1.0 - (1.0 - reach) ** self.fullness) ** (1.0 / 1.35)
        return Vector((math.copysign(x, u), t * self.length / 2 - math.copysign(min(shrink, 0.03), t) * (abs(t) > 0.9),
                       keel + shrink + (rim - keel - shrink) * reach ** 2.1))

    def rows(self, us: list[float], shrink: float = 0.0) -> list[list[Vector]]:
        return [[self.point(-1 + 2 * i / (self.stations - 1), u, shrink) for u in us] for i in range(self.stations)]

    def build(self, part: ms.Part, outer: ms.Color, band: ms.Color | None) -> None:
        us = [k / self.ribs for k in range(-self.ribs, self.ribs + 1)]
        paint = 0.86 if band else 1.0
        pp.surface(part, self.rows([u * paint for u in us]), "planks_painted", 1.2, outer, flip=True)
        if band:
            for side in (-1, 1):
                pp.surface(part, self.rows([side * 0.86, side * 1.0]), "planks_painted", 1.2, band, flip=side > 0)
        pp.surface(part, self.rows(us, 0.022), "planks", 1.2, (0.92, 0.76, 0.58))

    def rim(self, part: ms.Part, size: tuple[float, float], rng: random.Random) -> None:
        """Dollbord: Leiste auf dem Rand."""
        for side in (-1, 1):
            for i in range(self.stations - 1):
                a, b = (self.point(-1 + 2 * k / (self.stations - 1), side, 0.008) for k in (i, i + 1))
                hs.box(part, (size[0], (b - a).length + 0.012, size[1]), cs.between(a, b, UP) @ at(0, 0, (b - a).length / 2) @ Matrix.Rotation(-math.pi / 2, 4, "X"), HONEY, rng)

    def rib(self, part: ms.Part, t: float, width: float) -> None:
        """Spant: schmales Band innen."""
        step = width / self.length * 2
        us = [k / 5 for k in range(-5, 6)]
        rows = [[self.point(t + d, u, 0.044) for u in us] for d in (-step / 2, step / 2)]
        pp.surface(part, rows, "planks", 1.2, (1.1, 0.92, 0.72))

    def thwart(self, part: ms.Part, t: float, drop: float, width: float, rng: random.Random) -> None:
        """Sitzbank quer; drop: so weit unter dem Rand."""
        half, rim, keel = self.form(t)
        z = rim - drop
        reach = ((z - keel) / (rim - keel)) ** (1 / 2.1)
        x = abs(self.point(t, reach).x) - 0.045
        hs.wood_beam(part, NONE, (-x, t * self.length / 2, z), (x, t * self.length / 2, z), (width, 0.032), HONEY, rng, UP, 0.008, 1)
        for side in (-1, 1):
            for y in (-0.3, 0.3):
                cs.bolt(part, (side * (x - 0.06), t * self.length / 2 + y * width, z + 0.016), UP, 0.009)

    def collision(self, stage: bs.Stage, pieces: int = 4) -> None:
        """Seitenwände, Boden und Enden als einzelne Körper, damit man einsteigen könnte."""
        for i in range(pieces):
            t0, t1 = -1 + 2 * i / pieces, -1 + 2 * (i + 1) / pieces
            stage.hulls.append([self.point(t, u) + UP * z for t in (t0 + 0.02, t1 - 0.02) for u in (-0.55, 0.0, 0.55) for z in (0.0, 0.05)])
            for side in (-1, 1):
                stage.hulls.append([self.point(t, side * u, s) for t in (t0 + 0.02, t1 - 0.02) for u in (0.5, 1.0) for s in (0.0, 0.05)])


def canoe() -> None:
    rng = random.Random(150)
    stage = bs.Stage("canoe")
    part = stage.part

    def form(t: float) -> tuple[float, float, float]:
        return 0.43 * (1 - abs(t) ** 2.3) ** 0.85 + 0.004, 0.36 + 0.24 * abs(t) ** 3.2, 0.0 + 0.10 * max(abs(t) - 0.75, 0) ** 1.5 * 8
    hull = Hull(4.7, form, 2.6, 17)
    hull.build(part, BLUE_HULL, None)
    hull.rim(part, (0.034, 0.026), rng)
    for k in range(-6, 7):
        hull.rib(part, k * 0.13, 0.045)
    for t, width in ((-0.52, 0.24), (0.02, 0.075), (0.50, 0.24)):
        hull.thwart(part, t, 0.07 if width > 0.1 else 0.02, width, rng)
    for end in (-1, 1):                         # kleine Decks an den Spitzen
        a, b = hull.point(end * 0.86, 1), hull.point(end * 0.86, -1)
        tip = hull.point(end * 0.985, 0.98)
        points = [a, tip, b] if end > 0 else [b, tip, a]
        part.face([p + UP * 0.014 for p in points], [(p.x, p.y) for p in points], "planks", HONEY.color)
    hull.collision(stage)
    pp.finish(stage, "vehicles")


def oar(part: ms.Part, a: Vector, b: Vector, flat: Vector) -> None:
    """Ruder von a (Griff) nach b (Blatt)."""
    frame = cs.between(a, b, flat)
    length = (b - a).length
    source = ms.Part()
    ms.tube(source, [Vector((0, 0, z)) for z in (0, 0.02, 0.12, 0.14, length - 0.35)], [0.012, 0.017, 0.017, 0.023, 0.020], 7, "planks_fresh", tile=0.9, colors=[HONEY.color] * 5, caps=("wood_end", ""))
    blade = [(0.018, length - 0.45), (0.05, length - 0.36), (0.066, length - 0.15), (0.06, length - 0.02), (0.0, length), (-0.06, length - 0.02), (-0.066, length - 0.15), (-0.05, length - 0.36), (-0.018, length - 0.45)]
    pp.shape(source, NONE, blade, 0.014, "planks_fresh", HONEY.color, 0.9)
    hs.merge(part, source, frame)


def rowboat() -> None:
    rng = random.Random(151)
    stage = bs.Stage("rowboat")
    part = stage.part

    def form(t: float) -> tuple[float, float, float]:
        if t > -0.1:
            s = (t + 0.1) / 1.1
            return 0.62 * (1 - s ** 2.4) ** 0.8 + 0.012, 0.50 + 0.16 * s ** 2, 0.02 + 0.16 * max(s - 0.7, 0) ** 1.4 * 4
        s = (-0.1 - t) / 0.9
        return 0.62 - 0.17 * s ** 2, 0.50 + 0.05 * s ** 2, 0.02 + 0.05 * s ** 2
    hull = Hull(3.5, form, 2.0, 15)
    hull.build(part, GREEN_HULL, CREAM)
    hull.rim(part, (0.055, 0.032), rng)
    for k in range(-6, 7):
        hull.rib(part, k * 0.135 - 0.02, 0.05)
    us = [k / 5 for k in range(-5, 6)]          # Spiegel am Heck
    back = [hull.point(-1, u) for u in us]
    part.face(back, [(p.z / 1.2, p.x / 1.2) for p in back], "planks_painted", GREEN_HULL)
    inside = [p + Vector((0, 0.03, 0)) for p in reversed(back)]
    part.face(inside, [(p.z / 1.2, p.x / 1.2) for p in inside], "planks", (0.92, 0.76, 0.58))
    hs.box(part, (back[-1].x * 2 + 0.05, 0.06, 0.04), at(0, back[0].y + 0.015, back[0].z + 0.005), HONEY, rng)
    for t in (-0.72, 0.0, 0.55):
        hull.thwart(part, t, 0.15, 0.27, rng)
    for k in range(-3, 4):                      # Lattenrost am Boden
        hs.box(part, (0.05, 1.5, 0.018), at(k * 0.075, -0.15, 0.10), HONEY, rng)
    for y in (-0.8, -0.15, 0.5):
        hs.box(part, (0.56, 0.05, 0.03), at(0, y, 0.078), WARM, rng)
    for side in (-1, 1):                        # Dollen und eingelegte Ruder
        spot = hull.point(-0.16, side) + Vector((-side * 0.0, 0, 0.02))
        hs.box(part, (0.075, 0.13, 0.02), at(spot.x, spot.y, spot.z), WARM, rng, "eisen")
        fork = [spot + Vector((0, y, z)) for y, z in ((-0.034, 0.115), (-0.036, 0.07), (0, 0.035), (0.036, 0.07), (0.034, 0.115))]
        hs.pipe(part, fork, 0.008, "eisen", 5)
        hs.pipe(part, [spot, spot + UP * 0.04], 0.010, "eisen", 5)
        oar(part, Vector((side * 0.27, -1.30, 0.44)), Vector((side * 0.13, 1.15, 0.56)), UP)
    hull.collision(stage)
    pp.finish(stage, "vehicles")


def paddle() -> None:
    """Stechpaddel, steht auf dem Blatt."""
    stage = bs.Stage("paddle")
    part = stage.part
    ms.tube(part, [Vector((0, 0, z)) for z in (0.36, 0.62, 0.9, 1.30)], [0.012, 0.016, 0.0155, 0.014], 8, "planks_fresh", tile=0.9, colors=[HONEY.color] * 4)
    blade = [(0.0, 0.0), (0.05, 0.012), (0.082, 0.07), (0.088, 0.18), (0.074, 0.36), (0.045, 0.48), (0.014, 0.58)]
    outline = blade + [(-x, z) for x, z in reversed(blade[1:])]
    pp.shape(part, NONE, outline, 0.012, "planks_fresh", (1.0, 0.78, 0.56), 0.8)
    pp.shape(part, NONE, [(-0.014, 0.005), (0.014, 0.005), (0.013, 0.56), (-0.013, 0.56)], 0.020, "planks_fresh", (1.3, 1.12, 0.88), 0.8)
    grip = [(-0.055, 1.335), (-0.050, 1.315), (-0.015, 1.295), (0.015, 1.295), (0.050, 1.315), (0.055, 1.335), (0.045, 1.348), (-0.045, 1.348)]
    pp.shape(part, NONE, grip, 0.026, "planks_fresh", HONEY.color, 0.8)
    pp.finish(stage)


for make in (canoe, rowboat, paddle):
    mx.new_scene()
    make()
