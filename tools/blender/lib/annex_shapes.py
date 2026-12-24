# Anbauten und Dinge rund ums Haus (läuft IN Blender): Balkone, Vordächer, Pultdächer, Markisen, Dachrinnen, Bänke,
# Fässer, Beete und Waren. Ergänzt house_shapes.py; dort steht auch, was «Wand-Koordinaten» sind.

import math
import random

import building_shapes as bs
import camp_shapes as cs
import house_shapes as hs
import model_export as mx
import model_shapes as ms
import plant_shapes as ps
from house_shapes import OUT, SIDEWAYS, STONE, UP, WARM, Wood
from mathutils import Matrix, Vector

CREAM: ms.Color = hs.paint(0.97, 0.90, 0.76)
AWNING_RED: ms.Color = hs.paint(0.82, 0.20, 0.15)
AWNING_GREEN: ms.Color = hs.paint(0.50, 0.58, 0.28)

## Waren in Kisten und Auslagen: Farbfelder, Durchmesser, Höhe eines Stücks.
GOODS: dict[str, tuple[tuple[str, ...], float, float]] = {
    "apples": (("stoff_rot", "stoff_rot", "stoff_gelb"), 0.10, 0.10),
    "cabbage": (("nessel", "laub_fruehling", "gras"), 0.21, 0.19),
    "carrots": (("stoff_orange",), 0.07, 0.07),
    "beets": (("stoff_violett", "stoff_rot"), 0.12, 0.12),
    "potatoes": (("weg", "holz_hell"), 0.11, 0.08),
    "tomatoes": (("stoff_rot",), 0.09, 0.08),
    "bread": (("rundholz_schnitt", "stroh", "rundholz_schnitt"), 0.30, 0.18),
    "cheese": (("stoff_gelb", "stroh"), 0.24, 0.10),
}


# ---------------------------------------------------------------------------------------------- Geländer und Balkone

def balustrade(part: ms.Part, a, b, rng: random.Random, wood: Wood = WARM, height: float = 0.95, gap: float = 0.17, posts: int = 2, flat: bool = True) -> None:
    """Brettgeländer von a nach b (Haus-Koordinaten, auf der Lauffläche): Pfosten, Handlauf und Füllbretter.
    flat=False: runde Querstangen statt Brettern."""
    a, b = Vector(a), Vector(b)
    face = (b - a).normalized().cross(UP).normalized()
    none = Matrix()
    for i in range(posts):
        foot = a.lerp(b, i / (posts - 1))
        hs.wood_beam(part, none, foot - UP * 0.05, foot + UP * (height + 0.06), (0.13, 0.13), wood, rng, face, 0.02)
    for level, size in ((height - 0.04, (0.09, 0.15)), (0.14, (0.09, 0.08))):
        hs.wood_beam(part, none, a + UP * level, b + UP * level, size, wood, rng, face)
    if not flat:
        for level in (0.40, 0.66):
            cs.log(part, a + UP * level, b + UP * level, 0.04, rng, 6)
        return
    count = max(1, round((b - a).length / gap))
    for i in range(count):
        spot = a.lerp(b, (i + 0.5) / count) + UP * (height / 2 + 0.03)
        hs.box(part, (gap * 0.62, 0.03, height - 0.22), cs.between(spot, spot + UP, face), wood, rng)


def balcony(part: ms.Part, stage: bs.Stage, frame: Matrix, x: tuple[float, float], z: float, depth: float, rng: random.Random, wood: Wood = WARM,
            flowers: int = 0, flat: bool = True, brackets: int = 4) -> None:
    """Balkon an einer Wand: Konsolen, Bretterboden, Geländer auf drei Seiten; flowers: Anzahl Blumenkisten am Geländer."""
    for i in range(brackets):
        spot = x[0] + 0.15 + (x[1] - x[0] - 0.3) * i / (brackets - 1)
        hs.wood_beam(part, frame, (spot, 0.05, z - 0.16), (spot, -depth - 0.06, z - 0.16), (0.18, 0.18), wood, rng, SIDEWAYS, 0.02)
        hs.wood_beam(part, frame, (spot, 0.0, z - 0.24 - depth * 0.75), (spot, -depth * 0.8, z - 0.24), (0.12, 0.13), wood, rng, SIDEWAYS)
    rows = max(2, round(depth / 0.22))
    for i in range(rows):
        center = Matrix.Translation(((x[0] + x[1]) / 2, -(i + 0.5) * depth / rows, z - 0.045))
        hs.box(part, (x[1] - x[0], depth / rows - 0.008, 0.05), frame @ center, wood, rng)
    left, right = Vector((x[0] + 0.06, -depth + 0.06, z)), Vector((x[1] - 0.06, -depth + 0.06, z))
    balustrade(part, frame @ left, frame @ right, rng, wood, posts=max(2, round((x[1] - x[0]) / 2.6) + 1), flat=flat)
    for end in (left, right):
        balustrade(part, frame @ Vector((end.x, -0.02, z)), frame @ end, rng, wood, flat=flat)
    for i in range(flowers):
        middle = x[0] + (i + 0.5) / flowers * (x[1] - x[0])
        hs.flower_box(part, frame @ Matrix.Translation((middle, -depth - 0.12, z + 0.72)), min(1.1, (x[1] - x[0]) / flowers * 0.7), rng)
    hs.solid_box(stage, frame, (x[0], 0, z - 0.2), (x[1], -depth, z + 0.95))


# ---------------------------------------------------------------------------------------------- Vordächer

def porch(part: ms.Part, stage: bs.Stage, frame: Matrix, x: float, width: float, depth: float, eave: float, rng: random.Random, wood: Wood = WARM,
          covering: cs.Covering = cs.ROOF_TILES, stone_feet: bool = True, lantern: bool = True) -> None:
    """Vordach mit Giebel auf zwei Pfosten."""
    half, rise = width / 2, width * 0.34
    front = -depth + 0.16
    for side in (-1, 1):
        px, foot = x + side * (half - 0.14), 0.30 if stone_feet else 0.0
        if stone_feet:
            ms.slab(part, (0.34, 0.34, foot), frame @ Matrix.Translation((px, front, foot / 2)), rng, 0.02, moss=0.6, color=STONE, jitter=0.012)
        hs.wood_beam(part, frame, (px, front, foot - 0.02), (px, front, eave), (0.19, 0.19), wood, rng, OUT, 0.022)
        hs.wood_beam(part, frame, (px, 0.0, eave + 0.02), (px, -depth - 0.12, eave + 0.02), (0.17, 0.17), wood, rng, SIDEWAYS, 0.02)
        hs.wood_beam(part, frame, (px, front, eave - 0.62), (px - side * 0.55, front, eave - 0.05), (0.12, 0.10), wood, rng)
        hs.solid_box(stage, frame, (px - 0.12, front - 0.12, 0), (px + 0.12, front + 0.12, eave))
    hs.wood_beam(part, frame, (x - half - 0.05, front, eave + 0.02), (x + half + 0.05, front, eave + 0.02), (0.17, 0.17), wood, rng, OUT, 0.02)
    hs.wood_beam(part, frame, (x, front, eave + 0.08), (x, front, eave + rise), (0.14, 0.12), wood, rng)
    roof = ms.Part()
    out, slope = 0.32, rise / half
    low, high, reach = eave - out * slope + 0.20, eave + rise + 0.20, (0.0, depth + 0.35)
    hs.gable_roof(roof, half + out, reach, low, high, rng, covering, wood, gables=(False, True))
    place = frame @ Matrix.Translation((x, 0, 0)) @ Matrix.Rotation(math.pi, 4, "Z")
    hs.merge(part, roof, place)
    hs.roof_hull(stage, half + out, reach, low, high, place)
    if lantern:
        lamp(part, frame @ Matrix.Translation((x, front, eave - 0.12)), rng)


def lean_to(part: ms.Part, stage: bs.Stage, frame: Matrix, x: tuple[float, float], depth: float, z: tuple[float, float], rng: random.Random, wood: Wood = WARM,
            covering: cs.Covering = cs.ROOF_TILES, posts: int = 2, solid: bool = False) -> None:
    """Pultdach an einer Wand auf Pfosten. z: Höhe aussen (Traufe) und an der Wand. solid: bis zum Boden massiv (Holzlager)."""
    front = -depth + 0.1
    for i in range(posts):
        px = x[0] + 0.1 + (x[1] - x[0] - 0.2) * i / (posts - 1)
        hs.wood_beam(part, frame, (px, front, 0), (px, front, z[0] - 0.05), (0.16, 0.16), wood, rng, OUT, 0.02)
        hs.wood_beam(part, frame, (px, 0.0, z[1] - 0.18), (px, -depth - 0.10, z[0] - 0.12), (0.12, 0.12), wood, rng, SIDEWAYS)
        if not solid:
            hs.solid_box(stage, frame, (px - 0.1, front - 0.1, 0), (px + 0.1, front + 0.1, z[0]))
    hs.wood_beam(part, frame, (x[0] - 0.1, front, z[0] - 0.13), (x[1] + 0.1, front, z[0] - 0.13), (0.16, 0.14), wood, rng)
    fall = (z[1] - z[0]) / depth
    low, high = z[0] - 0.3 * fall + 0.03, z[1] + 0.03
    cs.shingle_slope(part, frame @ Vector((x[0] - 0.2, -depth - 0.3, low)), frame @ Vector((x[1] + 0.2, -depth - 0.3, low)), frame @ Vector((x[0] - 0.2, 0.0, high)), rng, covering)
    stage.hulls.append([frame @ Vector((px, py, pz + dz)) for px in (x[0] - 0.2, x[1] + 0.2) for py, pz in ((-depth - 0.3, low), (0.0, high)) for dz in (0.05, -0.08)])
    if solid:
        hs.solid_box(stage, frame, (x[0], 0, 0), (x[1], -depth, z[0]))


def awning(part: ms.Part, frame: Matrix, x: tuple[float, float], z: float, depth: float, drop: float, colors: tuple[ms.Color, ...], rng: random.Random,
           stripe: float = 0.28, arms: bool = True) -> None:
    """Markise mit Streifen und Bogenkante; z: Höhe an der Wand, drop: so viel tiefer ist sie vorne."""
    count = max(3, round((x[1] - x[0]) / stripe))
    if len(colors) == 2 and count % 2 == 0:
        count += 1
    wide = (x[1] - x[0]) / count
    rows = [(-0.02, z), (-depth * 0.5, z - drop * 0.42), (-depth, z - drop), (-depth - 0.02, z - drop - 0.12)]

    def both_sides(corners: list[tuple[float, float, float]], color: ms.Color, light: float) -> None:
        for flip in (False, True):
            points = [Vector(p) + (Vector((0, 0.004, -0.004)) if flip else Vector()) for p in (reversed(corners) if flip else corners)]
            shade = light * (0.7 if flip else 1.0)
            part.face([frame @ p for p in points], [(p.x, p.z) for p in points], "cloth", tuple(c * shade for c in color))

    for i in range(count):
        a, b, color = x[0] + i * wide, x[0] + (i + 1) * wide, colors[i % len(colors)]
        for index, ((y0, z0), (y1, z1)) in enumerate(zip(rows, rows[1:])):
            both_sides([(a, y1, z1), (b, y1, z1), (b, y0, z0), (a, y0, z0)], color, 0.92 if index == 2 else 1.0)
        y, level = rows[3]
        curve = [(a + wide * k / 6, y, level - math.sin(k / 6 * math.pi) * 0.10) for k in range(7)]
        both_sides(curve, color, 0.92)
    if arms:
        for side in (x[0] + 0.05, x[1] - 0.05):
            hs.wood_beam(part, frame, (side, 0.0, z - drop - 0.45), (side, -depth * 0.94, z - drop - 0.03), (0.07, 0.07), WARM, rng, SIDEWAYS)


def gutter(part: ms.Part, start, end, foot: tuple[float, float]) -> None:
    """Dachrinne von start nach end (Haus-Koordinaten) und ein Fallrohr am Ende; foot: Stelle (x, y) an der Wand."""
    start, end = Vector(start), Vector(end)
    hs.pipe(part, [start, end], 0.065, "stein_dunkel")
    knee = end - (end - start).normalized() * 0.15
    hs.pipe(part, [knee, knee - UP * 0.12, Vector((foot[0], foot[1], end.z - 0.55)), Vector((foot[0], foot[1], 0.05))], 0.05, "stein_dunkel")


def lamp(part: ms.Part, frame: Matrix, rng: random.Random) -> None:
    """Hängende Laterne; frame = Aufhängung. Das Glas leuchtet nachts wie die Fenster."""
    hs.pipe(part, [frame @ Vector((0, 0, 0)), frame @ Vector((0, 0, -0.16))], 0.012, "eisen", 4)
    hs.box(part, (0.20, 0.20, 0.05), frame @ Matrix.Translation((0, 0, -0.18)), WARM, rng, "eisen")
    hs.box(part, (0.14, 0.14, 0.03), frame @ Matrix.Translation((0, 0, -0.44)), WARM, rng, "eisen")
    for k in range(4):
        turn = frame @ Matrix.Rotation(k * math.pi / 2, 4, "Z")
        corners = [(-0.05, -0.05, -0.43), (0.05, -0.05, -0.43), (0.075, -0.075, -0.20), (-0.075, -0.075, -0.20)]
        part.face([turn @ Vector(p) for p in corners], [(0, 0), (1, 0), (1, 1), (0, 1)], "window_glass")
        hs.box(part, (0.018, 0.018, 0.26), turn @ Matrix.Translation((0.065, -0.065, -0.31)), WARM, rng, "eisen")


# ---------------------------------------------------------------------------------------------- Dinge ums Haus

def firewood(part: ms.Part, frame: Matrix, x: tuple[float, float], z: tuple[float, float], out: float, rng: random.Random, size: float = 0.19) -> None:
    """Gestapelte Holzscheiter; man sieht die Schnittflächen (sie schauen von der Wand weg)."""
    rows = round((z[1] - z[0]) / (size * 0.88))
    for r in range(rows):
        count = max(1, round((x[1] - x[0]) / size))
        for i in range(count - r % 2):
            spot = Vector((x[0] + (x[1] - x[0]) * (i + (1.0 if r % 2 else 0.5)) / count, 0.0, z[0] + (r + 0.5) * size * 0.88))
            reach = out + rng.uniform(-0.05, 0.03)
            ends = [frame @ (spot - Vector((0, reach - 0.4, 0))), frame @ (spot - Vector((0, reach, 0)))]
            ms.tube(part, ends, [size * rng.uniform(0.43, 0.54)] * 2, 7, "bark_beech", tile=0.8, colors=[(0.9, 0.8, 0.7)] * 2, caps=("", "wood_end"))


def bench(part: ms.Part, stage: bs.Stage, frame: Matrix, width: float, rng: random.Random, back: bool = True, wood: Wood = WARM) -> None:
    """Bank an einer Wand; frame = Mitte am Boden, −y schaut nach vorne."""
    for y in (-0.36, -0.20):
        hs.box(part, (width, 0.15, 0.05), frame @ Matrix.Translation((0, y, 0.45)), wood, rng)
    for side in (-1, 1):
        hs.box(part, (0.09, 0.36, 0.42), frame @ Matrix.Translation((side * (width / 2 - 0.18), -0.28, 0.21)), wood, rng)
        if back:
            hs.box(part, (0.08, 0.06, 0.94), frame @ Matrix.Translation((side * (width / 2 - 0.18), -0.08, 0.47)), wood, rng)
    if back:
        for z in (0.68, 0.85):
            hs.box(part, (width, 0.035, 0.13), frame @ Matrix.Translation((0, -0.12, z)), wood, rng)
    hs.solid_box(stage, frame, (-width / 2, -0.44, 0), (width / 2, -0.06, 0.5))


def barrel(part: ms.Part, at, radius: float, height: float, rng: random.Random, plants: tuple[str, ...] = ("geraniums",)) -> None:
    """Fass mit Eisenreifen und Blumen; at = Mitte am Boden."""
    at = Vector(at)

    def wide(t: float) -> float:
        return radius * (0.84 + 0.16 * math.sin(t * math.pi))

    levels = [0.0, 0.25, 0.5, 0.75, 1.0]
    ms.tube(part, [at + UP * height * t for t in levels], [wide(t) for t in levels], 12, "planks", tile=1.5, repeat=2, colors=[WARM.color] * 5)
    for t in (0.2, 0.8):
        ring = ms.Part()
        ms.tube(ring, [at + UP * (height * t - 0.025), at + UP * (height * t + 0.025)], [wide(t) + 0.008] * 2, 12, "x")
        cs.iron(part, ring)
    soil = [at + Vector((math.cos(k / 12 * math.tau) * wide(1.0), math.sin(k / 12 * math.tau) * wide(1.0), height - 0.01)) for k in range(12)]
    part.face(soil, [mx.swatch_uv("erde")] * 12, mx.PALETTE_MATERIAL_NAME)
    for _ in range(4):
        spot = at + Vector((rng.uniform(-0.4, 0.4) * radius, rng.uniform(-0.4, 0.4) * radius, height - 0.05))
        ps.crossed(part, [rng.choice(plants)], 2, rng.uniform(0.5, 0.65), 0.02, 0.5, turn=rng.uniform(0, 3), at=spot)


def flower_bed(part: ms.Part, outline: list[tuple[float, float]], plants: tuple[str, ...], rng: random.Random, count: int = 14, size: tuple[float, float] = (0.5, 0.8)) -> None:
    """Beet mit Steinkranz; outline: Ecken (x, y) in Haus-Koordinaten gegen den Uhrzeigersinn."""
    points = [Vector((x, y, 0.13)) for x, y in outline]
    part.face(points, [mx.swatch_uv("erde")] * len(points), mx.PALETTE_MATERIAL_NAME)
    middle = sum(points, Vector((0, 0, 0))) / len(points)
    for a, b in zip(points, points[1:] + points[:1]):
        pieces = max(1, round((b - a).length / 0.38))
        turn = math.atan2(b.y - a.y, b.x - a.x)
        for i in range(pieces):
            spot = a.lerp(b, (i + 0.5) / pieces)
            block = ((b - a).length / pieces - 0.015, rng.uniform(0.18, 0.24), rng.uniform(0.20, 0.27))
            ms.slab(part, block, Matrix.Translation((spot.x, spot.y, block[2] / 2 - 0.03)) @ Matrix.Rotation(turn, 4, "Z"), rng, 0.03, moss=0.6, jitter=0.03)
    for _ in range(count):
        a, b = rng.sample(points, 2)
        spot = middle.lerp(a.lerp(b, rng.random()), rng.uniform(0.15, 0.82))
        ps.crossed(part, [rng.choice(plants)], 2, rng.uniform(*size), 0.03, 0.5, turn=rng.uniform(0, 3), at=spot)


def produce(part: ms.Part, frame: Matrix, area: tuple[float, float], kind: str, rng: random.Random) -> None:
    """Ware auf einer Fläche (Kiste, Regal). frame = Mitte der Fläche, kind: Name aus GOODS."""
    swatches, size, tall = GOODS[kind]
    columns, rows = max(1, round(area[0] / size)), max(1, round(area[1] / size))
    for i in range(columns):
        for j in range(rows):
            spot = frame @ Vector(((i + 0.5) / columns * area[0] - area[0] / 2, (j + 0.5) / rows * area[1] - area[1] / 2, tall * rng.uniform(0.25, 0.5)))
            if kind == "carrots":
                hs.ball(part, spot, (size, 0.20, tall), swatches[0], 5, 3)
                if rng.random() < 0.5:
                    hs.ball(part, spot + UP * 0.07, (0.09, 0.14, 0.10), "laub_sommer", 4, 2)
            else:
                hs.ball(part, spot, (size * 1.02, size * rng.uniform(0.95, 1.1), tall), rng.choice(swatches), 6, 3 if size < 0.15 else 4)


def crate_of(part: ms.Part, stage: bs.Stage, frame: Matrix, size: tuple[float, float, float], kind: str, rng: random.Random) -> None:
    """Offene Holzkiste voll Ware; frame = Mitte am Boden."""
    turn = frame.to_euler().z
    cs.crate(part, size, frame.translation, rng, turn, 2, lid=False)
    produce(part, frame @ Matrix.Translation((0, 0, size[2] - 0.06)), (size[0] - 0.08, size[1] - 0.08), kind, rng)
    hs.solid_box(stage, frame, (-size[0] / 2, -size[1] / 2, 0), (size[0] / 2, size[1] / 2, size[2]))


def table(part: ms.Part, stage: bs.Stage, frame: Matrix, size: tuple[float, float], rng: random.Random, chairs: int = 4, parasol: ms.Color | None = None) -> None:
    """Gartentisch mit Stühlen und Sonnenschirm; frame = Mitte am Boden."""
    planks = max(3, round(size[1] / 0.2))
    for i in range(planks):
        hs.box(part, (size[0], size[1] / planks - 0.006, 0.04), frame @ Matrix.Translation((0, (i + 0.5) * size[1] / planks - size[1] / 2, 0.74)), WARM, rng)
    for x in (-1, 1):
        for y in (-1, 1):
            hs.box(part, (0.07, 0.07, 0.72), frame @ Matrix.Translation((x * (size[0] / 2 - 0.1), y * (size[1] / 2 - 0.1), 0.36)), WARM, rng)
    hs.solid_box(stage, frame, (-size[0] / 2, -size[1] / 2, 0), (size[0] / 2, size[1] / 2, 0.76))
    for i in range(chairs):
        turn = Matrix.Rotation(i / chairs * math.tau, 4, "Z")
        reach = (size[0] if i % 2 else size[1]) / 2 + 0.24
        chair(part, frame @ turn @ Matrix.Translation((0, -reach, 0)), rng)
    if parasol is not None:
        _parasol(part, frame, parasol)


def chair(part: ms.Part, frame: Matrix, rng: random.Random, wood: Wood = WARM) -> None:
    """Stuhl; frame = Mitte am Boden, die Lehne steht auf der Seite −y."""
    hs.box(part, (0.42, 0.40, 0.04), frame @ Matrix.Translation((0, 0, 0.45)), wood, rng)
    for x in (-0.18, 0.18):
        hs.box(part, (0.045, 0.045, 0.45), frame @ Matrix.Translation((x, 0.17, 0.225)), wood, rng)
        hs.box(part, (0.045, 0.045, 0.92), frame @ Matrix.Translation((x, -0.18, 0.46)), wood, rng)
    for z in (0.66, 0.84):
        hs.box(part, (0.36, 0.025, 0.09), frame @ Matrix.Translation((0, -0.18, z)), wood, rng)


def _parasol(part: ms.Part, frame: Matrix, color: ms.Color, radius: float = 1.25, sides: int = 8) -> None:
    hs.pipe(part, [frame @ Vector((0, 0, 0.0)), frame @ Vector((0, 0, 2.62))], 0.025, "holz_mittel", 6)
    tip = frame @ Vector((0, 0, 2.60))
    rim = [frame @ Vector((math.cos(k / sides * math.tau) * radius, math.sin(k / sides * math.tau) * radius, 2.15)) for k in range(sides)]
    for k in range(sides):
        a, b = rim[k], rim[(k + 1) % sides]
        light = 1.0 if k % 2 else 0.9
        part.face([a, b, tip], [(0, 0), (0.8, 0), (0.4, 1.0)], "cloth", tuple(c * light for c in color))
        part.face([b, a, tip], [(0.8, 0), (0, 0), (0.4, 1.0)], "cloth", tuple(c * 0.6 for c in color))
        low_a, low_b = a - UP * 0.14, b - UP * 0.14
        part.face([low_a, low_b, b, a], [(0, 0), (0.8, 0), (0.8, 0.12), (0, 0.12)], "cloth", tuple(c * 0.92 for c in color))
        part.face([low_b, low_a, a, b], [(0.8, 0), (0, 0), (0, 0.12), (0.8, 0.12)], "cloth", tuple(c * 0.6 for c in color))
