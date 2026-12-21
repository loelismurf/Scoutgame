# Formen für begehbare Bauten in Etappen (läuft IN Blender): Treppen, Geländer, Bretterböden, Wände, Fenster, Türen.
# Baut auf camp_shapes.py und model_shapes.py auf.
#
# Jede Bauetappe ist ein Objekt «Stage1_…», «Stage2_…» mit eigener Kollision darunter. Das Spiel blendet die
# Etappen einzeln ein (BuildProject, data/buildings/*.tres → part_node).
#
# Beispiel: tools/blender/buildings/make_lookout_tower.py. Achsen: Z oben, Vorderseite +Y.

import math
import random

import bmesh
import bpy
import camp_shapes as cs
import model_export as mx
import model_shapes as ms
from mathutils import Matrix, Vector

UP: Vector = Vector((0, 0, 1))
RAIL_HEIGHT: float = 1.0


class Stage:
    """Eine Bauetappe: sichtbare Formen (part) und unsichtbare Kollisionskörper."""

    def __init__(self, name: str) -> None:
        self.name = name
        self.part = ms.Part()
        self.hulls: list[list[Vector]] = []

    def box(self, low, high) -> None:
        """Kollisionsquader zwischen zwei Ecken."""
        self.hulls.append([Vector((x, y, z)) for x in (low[0], high[0]) for y in (low[1], high[1]) for z in (low[2], high[2])])

    def slope(self, start, end, width: float, below: float, above: float = 0.0) -> None:
        """Schräger Kollisionskörper von start nach end (Rampe, Treppengeländer), waagrecht «width» breit."""
        start, end = Vector(start), Vector(end)
        side = Vector((end.x - start.x, end.y - start.y, 0)).normalized().cross(UP) * width / 2
        self.hulls.append([p + side * s + UP * z for p in (start, end) for s in (-1, 1) for z in (-below, above)])

    def build(self, smooth_angle: float = 35.0) -> bpy.types.Object:
        obj = self.part.build(self.name, smooth_angle=smooth_angle)
        for index, points in enumerate(self.hulls):
            mesh = bpy.data.meshes.new(f"{self.name}_hull")
            work = bmesh.new()
            for point in points:
                work.verts.new(point)
            bmesh.ops.convex_hull(work, input=work.verts)
            work.to_mesh(mesh)
            work.free()
            hull = bpy.data.objects.new(f"{self.name}_Body{index + 1}{mx.CONVEX_COLLISION_SUFFIX}", mesh)
            hull.display_type = "WIRE"
            hull.parent = obj
            bpy.context.scene.collection.objects.link(hull)
        return obj


# ---------------------------------------------------------------------------------------------- Treppen, Geländer, Böden

def flight(stage: Stage, start, end, width: float, rng: random.Random) -> None:
    """Treppenlauf. start und end liegen auf der Lauffläche, in der Mitte der Treppe."""
    start, end = Vector(start), Vector(end)
    run = Vector((end.x - start.x, end.y - start.y, 0))
    ahead, rise = run.normalized(), end.z - start.z
    side = ahead.cross(UP)
    count = max(2, round(rise / 0.2))
    for s in (-1, 1):
        shift = side * s * (width / 2 - 0.03) - UP * 0.10
        cs.beam(stage.part, start + shift - ahead * 0.02, end + shift, (0.22, 0.06), rng, side, segments=2)
    for i in range(count):
        spot = start + run * ((i + 0.5) / count) + UP * (rise * (i + 0.5) / count - 0.022)
        half = side * (width / 2 + 0.01)
        cs.beam(stage.part, spot - half, spot + half, (run.length / count + 0.035, 0.044), rng, UP, chamfer=0.008)
    stage.slope(start, end, width, 0.14)


def railing(stage: Stage, start, end, rng: random.Random, posts: int = 2, height: float = RAIL_HEIGHT, rungs: int = 2,
            solid: bool = True) -> None:
    """Geländer von start nach end (auf der Lauffläche, auch schräg): kantige Pfosten mit runden Stangen."""
    start, end = Vector(start), Vector(end)
    along = (end - start).normalized()
    for i in range(posts):
        foot = start.lerp(end, i / (posts - 1)) if posts > 1 else start.lerp(end, 0.5)
        cs.beam(stage.part, foot - UP * 0.10, foot + UP * height, (0.09, 0.09), rng)
    for r in range(rungs):
        lift = UP * (height - 0.10 - r * (height - 0.12) / rungs)
        cs.log(stage.part, start + lift - along * 0.05, end + lift + along * 0.05, 0.042 if r == 0 else 0.034, rng, 7)
    if solid:
        stage.slope(start, end, 0.08, 0.0, height)


def deck(stage: Stage, x: tuple[float, float], y: tuple[float, float], top: float, rng: random.Random, board: float = 0.2,
         thickness: float = 0.05, solid: bool = True) -> None:
    """Bretterboden; die Bretter laufen in Richtung X, die Oberseite liegt auf «top»."""
    count = max(1, round((y[1] - y[0]) / board))
    wide = (y[1] - y[0]) / count
    for i in range(count):
        middle = y[0] + (i + 0.5) * wide
        height = top - thickness / 2 - rng.uniform(0.0, 0.004)
        cs.beam(stage.part, (x[0] + rng.uniform(0, 0.015), middle, height), (x[1] - rng.uniform(0, 0.015), middle, height),
                (wide - 0.006, thickness), rng, UP, chamfer=0.007, segments=max(1, round((x[1] - x[0]) / 1.5)), wobble=0.002)
    if solid:
        stage.box((x[0], y[0], top - 0.14), (x[1], y[1], top))


def brace(part: ms.Part, a, b, rng: random.Random, face: Vector, size: tuple[float, float] = (0.15, 0.07), bolts: bool = True) -> None:
    """Strebe mit Schraube an beiden Enden; face = Richtung, in die sie schaut."""
    a, b, face = Vector(a), Vector(b), Vector(face).normalized()
    cs.beam(part, a, b, size, rng, face, segments=2)
    if bolts:
        for t in (0.07, 0.93):
            cs.bolt(part, a.lerp(b, t) + face * size[1] / 2, face, 0.026)


# ---------------------------------------------------------------------------------------------- Wände, Türen, Fenster

def wall_boards(part: ms.Part, x: tuple[float, float], y: float, bottom: float, top, rng: random.Random, frame: Matrix = Matrix(),
                board: float = 0.22, thickness: float = 0.045, strips: tuple[int, ...] = cs.WARM, dark: float = 1.0) -> None:
    """Stehende Bretter von x[0] bis x[1]. top(x): Höhe der Wand an der Stelle x (Giebel).
    frame dreht die ganze Wand, y ist ihr Abstand von der Mitte."""
    count = max(1, round((x[1] - x[0]) / board))
    wide = (x[1] - x[0]) / count
    for i in range(count):
        middle = x[0] + (i + 0.5) * wide
        color = tuple(c * dark for c in cs.tone(rng, 0.22))
        ms.board(part, (wide - 0.005, thickness, 1.0), frame @ ms.upright(middle, y + rng.uniform(-0.004, 0.004), bottom), rng.choice(strips), rng,
                 chamfer=0.008, color=color, segments=4, top=lambda local, m=middle: top(m + local) - bottom)


def wall_planks(part: ms.Part, x: tuple[float, float], y: float, z: tuple[float, float], rng: random.Random, frame: Matrix = Matrix(),
                board: float = 0.24, thickness: float = 0.045, strips: tuple[int, ...] = cs.WARM, dark: float = 1.0) -> None:
    """Liegende Bretter in einer Wand (Felder neben, über und unter einem Fenster einzeln aufrufen)."""
    count = max(1, round((z[1] - z[0]) / board))
    tall = (z[1] - z[0]) / count
    for i in range(count):
        color = tuple(c * dark for c in cs.tone(rng, 0.22))
        place = ms.lying_x((x[0] + x[1]) / 2, y + rng.uniform(-0.004, 0.004), z[0] + (i + 0.5) * tall, x[1] - x[0])
        ms.board(part, (tall - 0.005, thickness, x[1] - x[0]), frame @ place, rng.choice(strips), rng, chamfer=0.008, color=color,
                 segments=max(1, round((x[1] - x[0]) / 0.8)), wobble=0.002)


def window(part: ms.Part, center: tuple[float, float, float], size: tuple[float, float], rng: random.Random, frame: Matrix = Matrix()) -> None:
    """Fenster mit Sprossenkreuz, Rahmen aussen und innen. size: Öffnung in der Wand."""
    x, y, z = center
    half_w, half_h = size[0] / 2, size[1] / 2
    corners = [(x + half_w, z - half_h), (x - half_w, z - half_h), (x - half_w, z + half_h), (x + half_w, z + half_h)]
    for flip in (False, True):
        points = [frame @ Vector((a, y + (-0.006 if flip else 0.006), b)) for a, b in corners]
        uvs = [(0, 0), (1, 0), (1, 1), (0, 1)]
        part.face(list(reversed(points)) if flip else points, list(reversed(uvs)) if flip else uvs, "window_glass")
    for place, board in ((ms.upright(x, y, z - half_h), (0.045, 0.05, size[1])), (ms.lying_x(x, y, z, size[0]), (0.045, 0.05, size[0]))):
        ms.board(part, board, frame @ place, 0, rng, chamfer=0.006, color=cs.tone(rng))
    for side in (-1, 1):
        ms.board(part, (0.10, 0.13, size[1] + 0.02), frame @ ms.upright(x + side * (half_w + 0.04), y, z - half_h - 0.01), 0, rng, chamfer=0.01, color=cs.tone(rng))
    for height, extra in ((z + half_h + 0.05, 0.30), (z - half_h - 0.05, 0.34)):
        ms.board(part, (0.12, 0.17, size[0] + extra), frame @ ms.lying_x(x, y, height, size[0] + extra), 2, rng, chamfer=0.012, color=cs.tone(rng))


def door(part: ms.Part, width: float, height: float, rng: random.Random, frame: Matrix) -> None:
    """Türblatt aus Brettern mit Eisenbändern und Riegel; Ursprung = Angel unten, das Blatt läuft nach +X, aussen +Y."""
    count = max(3, round(width / 0.17))
    wide = width / count
    for i in range(count):
        ms.board(part, (wide - 0.004, 0.04, height), frame @ ms.upright((i + 0.5) * wide, 0, 0), rng.choice(cs.WARM), rng, chamfer=0.006,
                 color=cs.tone(rng), segments=3)
    for z in (height * 0.17, height * 0.82):
        ms.board(part, (0.13, 0.03, width - 0.1), frame @ ms.lying_x(width / 2, -0.034, z, width - 0.1), 2, rng, color=cs.tone(rng))
        ms.solid(part, (width * 0.62, 0.012, 0.05), frame @ Matrix.Translation((width * 0.34, 0.026, z)), "eisen", tip=0.05)
        ms.solid(part, (0.035, 0.035, 0.16), frame @ Matrix.Translation((0.018, 0.03, z)), "eisen")
    ms.solid(part, (0.05, 0.012, 0.20), frame @ Matrix.Translation((width - 0.10, 0.026, height * 0.5)), "eisen")
    ms.solid(part, (0.20, 0.022, 0.028), frame @ Matrix.Translation((width - 0.14, 0.045, height * 0.51)), "eisen")


def gable_roof(part: ms.Part, half_x: float, y: tuple[float, float], eave: float, ridge: float, rng: random.Random) -> None:
    """Satteldach mit First entlang Y: Schindelflächen, Firstbretter, Ortbretter und der runde Firstbalken im Giebel."""
    cs.shingle_slope(part, (half_x, y[0], eave), (half_x, y[1], eave), (0, y[0], ridge), rng)
    cs.shingle_slope(part, (-half_x, y[1], eave), (-half_x, y[0], eave), (0, y[1], ridge), rng)
    slope = Vector((half_x, 0, eave - ridge)).normalized()
    pieces = max(3, round((y[1] - y[0]) / 0.42))
    for i in range(pieces):                     # Firstbretter, abwechselnd etwas höher
        a, b = (y[0] - 0.02 + (y[1] - y[0] + 0.04) * k / pieces for k in (i, i + 1))
        lift = 0.055 + (0.012 if i % 2 else 0.0)
        for side in (-1, 1):
            down = Vector((side * slope.x, 0, slope.z))
            normal = Vector((-side * slope.z, 0, slope.x))
            middle = Vector((0, 0, ridge + lift)) + down * 0.10
            cs.beam(part, middle + Vector((0, a, 0)), middle + Vector((0, b + 0.02, 0)), (0.22, 0.03), rng, normal, chamfer=0.008)
    for end in y:
        out = math.copysign(1.0, end)
        for side in (-1, 1):
            normal = Vector((-side * slope.z, 0, slope.x))
            top, low = Vector((side * 0.02, end + out * 0.025, ridge)) - normal * 0.06, Vector((side * half_x, end + out * 0.025, eave)) - normal * 0.06
            cs.beam(part, top, low + (low - top).normalized() * 0.03, (0.17, 0.05), rng, Vector((0, 1, 0)), segments=3, wobble=0.003)
        cs.log(part, (0, end - out * 0.10, ridge - 0.16), (0, end + out * 0.085, ridge - 0.16), 0.11, rng, 12)
