# Baukasten für ganze Häuser (läuft IN Blender): Wände mit Öffnungen, Fenster mit Läden und Blumen, Türen, Dächer,
# Gauben und Kamine. Anbauten wie Balkon, Vordach und Markise stehen in annex_shapes.py.
# Baut auf building_shapes.py, camp_shapes.py und model_shapes.py auf.
#
# Beispiel: tools/blender/places/make_village_houses.py
#
# Zwei Koordinaten:
#   Haus   wie alle Modelle: Z oben, Vorderseite +Y.
#   Wand   Jede Wand hat eine eigene Lage (wall_frame). Dort zeigt x von aussen gesehen nach RECHTS, z nach oben und
#          y INS Haus hinein; y = 0 ist die Wandfläche, also liegt alles, was vorsteht, bei negativem y.
#          So lassen sich Fenster und Türen direkt aus dem Konzeptbild ablesen.

import math
import random
from collections.abc import Callable
from typing import NamedTuple

import building_shapes as bs
import camp_shapes as cs
import model_export as mx
import model_shapes as ms
import plant_shapes as ps
from mathutils import Matrix, Vector

UP: Vector = Vector((0, 0, 1))
OUT: Vector = Vector((0, -1, 0))        # in Wand-Koordinaten: vom Haus weg
SIDEWAYS: Vector = Vector((1, 0, 0))    # in Wand-Koordinaten: nach rechts
SIDE_TURN: dict[str, float] = {"front": 0.0, "right": 90.0, "back": 180.0, "left": -90.0}

PLANK_WIDTH: float = 1.2                # Meter Breite pro Wiederholung der Brettertextur (6 Bretter)
TILES: dict[str, float] = {"plaster": 3.2, "rubble": 2.0, "rock": 0.9, "cobble": 2.6, "cloth": 1.2, "canvas": 1.2}


class Wood(NamedTuple):
    """Eine Holzsorte: Material und Farbe. Bei planks_painted ist color die Farbe des Anstrichs."""
    material: str
    color: ms.Color
    strips: tuple[int, ...] = (0, 2, 4)

    def tone(self, rng: random.Random, amount: float = 0.14) -> ms.Color:
        factor = rng.uniform(1.0 - amount, 1.0 + amount * 0.4)
        return tuple(c * factor for c in self.color)


def paint(red: float, green: float, blue: float) -> ms.Color:
    """Farbe eines Anstrichs oder Stoffs, so wie man sie im Bild misst (0 bis 1). Eckpunktfarben rechnen linear."""
    return red ** 2.2, green ** 2.2, blue ** 2.2


WARM: Wood = Wood("planks", (1.05, 0.95, 0.84))
HONEY: Wood = Wood("planks", (1.18, 1.0, 0.80))
BROWN: Wood = Wood("planks", (0.78, 0.64, 0.52))
DARK: Wood = Wood("planks_dark", (1.0, 0.94, 0.88), (0, 1, 2, 3, 4, 5))
GRAY: Wood = Wood("planks", (0.95, 0.92, 0.88), (1, 3, 5))
GREEN: Wood = Wood("planks_painted", paint(0.45, 0.53, 0.27))
BLUE: Wood = Wood("planks_painted", paint(0.33, 0.52, 0.70))
RED: Wood = Wood("planks_painted", paint(0.62, 0.24, 0.17))
YELLOW: Wood = Wood("planks_painted", paint(0.92, 0.71, 0.38))

STONE: ms.Color = (1.12, 1.08, 1.0)     # helle Hausteine (Fenster, Ecken, Stufen)


class Opening(NamedTuple):
    """Loch in einer Wand: x = Mitte, z = Unterkante (Wand-Koordinaten)."""
    x: float
    z: float
    width: float
    height: float

    @property
    def left(self) -> float:
        return self.x - self.width / 2

    @property
    def right(self) -> float:
        return self.x + self.width / 2

    @property
    def top(self) -> float:
        return self.z + self.height


# ---------------------------------------------------------------------------------------------- Grundlagen

def wall_frame(side: str, distance: float, shift: float = 0.0) -> Matrix:
    """Lage einer Wand: side = front, right, back, left (von vorne gesehen), distance = Abstand von der Hausmitte."""
    turn = Matrix.Rotation(math.radians(SIDE_TURN[side]), 4, "Z")
    return turn @ Matrix.Translation((-shift, distance, 0)) @ Matrix.Rotation(math.pi, 4, "Z")


def merge(part: ms.Part, source: ms.Part, frame: Matrix) -> None:
    """Setzt ein fertiges Teil gedreht oder verschoben in ein anderes ein."""
    turn = frame.to_3x3()
    for corners, material in zip(source.faces, source.face_materials):
        normals = [source.normals[i] for i in corners]
        part.face([frame @ source.points[i] for i in corners], [source.uvs[i] for i in corners], source.materials[material],
                  [source.colors[i] for i in corners], [turn @ n for n in normals] if all(n is not None for n in normals) else None)


def wood_beam(part: ms.Part, frame: Matrix, a, b, size: tuple[float, float], wood: Wood, rng: random.Random, face: Vector = OUT,
              chamfer: float = 0.014, segments: int = 0) -> None:
    """Balken von a nach b in Wand-Koordinaten; face: Richtung (Wand-Koordinaten), in die seine breite Seite schaut."""
    a, b = frame @ Vector(a), frame @ Vector(b)
    pieces = segments or max(1, round((b - a).length / 1.8))
    cs.beam(part, a, b, size, rng, frame.to_3x3() @ face, chamfer, wood.strips, pieces, 0.003, wood.material, wood.tone(rng))


def box(part: ms.Part, size: tuple[float, float, float], frame: Matrix, wood: Wood, rng: random.Random, swatch: str = "") -> None:
    """Einfacher Quader ohne Fasen (12 Dreiecke) für Kleinteile. Die Maserung läuft entlang der längsten Seite.
    frame: Lage der Mitte. swatch: stattdessen einfarbig aus der Palette."""
    half = [value / 2 for value in size]
    longest = max(range(3), key=lambda i: size[i])
    color, strip, v0 = wood.tone(rng), rng.choice(wood.strips), rng.random()
    material = mx.PALETTE_MATERIAL_NAME if swatch else wood.material
    for axis in range(3):
        a, b = (axis + 1) % 3, (axis + 2) % 3
        across, along = (a, b) if longest != a else (b, a)
        for sign in (-1, 1):
            points, uvs = [], []
            for da, db in ((-1, -1), (1, -1), (1, 1), (-1, 1)) if sign > 0 else ((-1, -1), (-1, 1), (1, 1), (1, -1)):
                p = Vector((0, 0, 0))
                p[axis], p[a], p[b] = sign * half[axis], da * half[a], db * half[b]
                points.append(frame @ p)
                uvs.append((strip / ms.PLANK_STRIPS + 0.02 + (p[across] + half[across]) / PLANK_WIDTH, v0 + p[along] / ms.PLANK_TILE))
            part.face(points, [mx.swatch_uv(swatch)] * 4 if swatch else uvs, material, ms.WHITE if swatch else color)


def solid_box(stage: bs.Stage, frame: Matrix, a: tuple[float, float, float], b: tuple[float, float, float]) -> None:
    """Kollisionsquader zwischen zwei Ecken in Wand-Koordinaten."""
    p, q = frame @ Vector(a), frame @ Vector(b)
    stage.box([min(p[i], q[i]) for i in range(3)], [max(p[i], q[i]) for i in range(3)])


def ball(part: ms.Part, at: Vector, size: tuple[float, float, float], swatch: str, sides: int = 8, rings: int = 4) -> None:
    """Runde Form aus der Palette (Gemüse, Brot, Kugeln); at = Mitte."""
    uv = mx.swatch_uv(swatch)

    def point(ring: int, k: int) -> Vector:
        lift, turn = math.pi * ring / rings, k / sides * math.tau
        return at + Vector((math.sin(lift) * math.cos(turn) * size[0], math.sin(lift) * math.sin(turn) * size[1], -math.cos(lift) * size[2])) / 2

    for r in range(rings):
        for k in range(sides):
            corners = [point(r, k), point(r, k + 1), point(r + 1, k + 1), point(r + 1, k)]
            corners = corners[1:] if r == 0 else (corners[:3] if r == rings - 1 else corners)
            part.face(corners, [uv] * len(corners), mx.PALETTE_MATERIAL_NAME)


def pipe(part: ms.Part, points: list, radius: float, swatch: str, sides: int = 6) -> None:
    """Rohr aus der Palette (Dachrinne, Brunnenrohr, Türring)."""
    source = ms.Part()
    points = [Vector(p) for p in points]
    ms.tube(source, points, [radius] * len(points), sides, "x", caps=("x", "x"))
    cs.iron(part, source, swatch)


def turned(part: ms.Part, at: Vector, rows: list[tuple[float, float]], swatch: str, sides: int = 10) -> None:
    """Gedrehtes Gefäss aus der Palette; rows: (Radius, Höhe)."""
    source = ms.Part()
    ms.tube(source, [at + UP * (z + 0.0001 * i) for i, (_r, z) in enumerate(rows)], [r for r, _z in rows], sides, "x", caps=("x", "x"))
    cs.iron(part, source, swatch)


# ---------------------------------------------------------------------------------------------- Wände

def flat_wall(part: ms.Part, frame: Matrix, x: tuple[float, float], z: tuple[float, float], material: str, openings: list[Opening] = (),
              tint: ms.Color = ms.WHITE, top: Callable[[float], float] | None = None, moss: float = 0.8, depth: float = 0.14) -> None:
    """Ebene Wandfläche mit Öffnungen und Leibungen (depth tief). top(x): Oberkante an der Stelle x (Giebel, statt z[1]).
    Nahe am Boden (z < 0.5) wird die Wand dunkler und moosig."""
    tile = TILES.get(material, ms.PLANK_TILE)
    wide = PLANK_WIDTH if material.startswith("planks") else tile
    height = top or (lambda _x: z[1])

    def color(level: float) -> ms.Color:
        share = max(0.0, 1.0 - level / 0.45) * moss
        light = 0.86 + 0.14 * min(level / 1.1, 1.0)
        return tuple(c * light * (1.0 - share + share * m) for c, m in zip(tint, ms.MOSS_TINT))

    def put(points: list[tuple[float, float, float]], uvs: list[tuple[float, float]]) -> None:
        part.face([frame @ Vector(p) for p in points], uvs, material, [color(p[2]) for p in points])

    marks = sorted({x[0], x[1], *([0.0] if top and x[0] < 0.0 < x[1] else []), *(o.left for o in openings), *(o.right for o in openings)})
    stops = [marks[0]]
    for mark in marks[1:]:
        first = stops[-1]
        pieces = max(1, math.ceil((mark - first) / 1.8))
        stops += [first + (mark - first) * (i + 1) / pieces for i in range(pieces)]
    for xa, xb in zip(stops, stops[1:]):
        middle, low = (xa + xb) / 2, z[0]
        spans = []
        for o in sorted((o for o in openings if o.left < middle < o.right), key=lambda o: o.z):
            spans.append((low, (o.z, o.z)))
            low = o.top
        spans.append((low, (height(xa), height(xb))))
        for start, ends in spans:
            levels = [start] + [level for level in (0.2, 0.5, 1.1, 2.6, 4.2, 5.8, 7.4) if start + 0.05 < level < min(ends) - 0.05]
            for i, level in enumerate(levels):
                upper = (levels[i + 1],) * 2 if i + 1 < len(levels) else ends
                if max(upper) - level < 0.005:
                    continue
                corners = [(xa, 0.0, level), (xb, 0.0, level), (xb, 0.0, upper[1]), (xa, 0.0, upper[0])]
                put(corners, [(p[0] / wide, p[2] / tile) for p in corners])
    for o in openings:
        edges = [((o.left, o.z), (o.left, o.top)), ((o.right, o.top), (o.right, o.z))]
        if top is not None or o.top < z[1] - 0.001:     # sonst geht die Öffnung im nächsten Stockwerk weiter
            edges.append(((o.left, o.top), (o.right, o.top)))
        if o.z > z[0] + 0.001:
            edges.append(((o.right, o.z), (o.left, o.z)))
        for a, b in edges:
            corners = [(a[0], 0.0, a[1]), (a[0], depth, a[1]), (b[0], depth, b[1]), (b[0], 0.0, b[1])]
            length = math.hypot(b[0] - a[0], b[1] - a[1])
            put(corners, [(0.0, 0.0), (depth / wide, 0.0), (depth / wide, length / tile), (0.0, length / tile)])


def board_wall(part: ms.Part, frame: Matrix, x: tuple[float, float], z: tuple[float, float], wood: Wood, rng: random.Random,
               openings: list[Opening] = (), top: Callable[[float], float] | None = None, upright: bool = False, board: float = 0.24) -> None:
    """Bretterwand, liegend oder stehend (upright); dahinter eine dunkle Fläche, damit die Fugen dicht sind."""
    flat_wall(part, frame, x, z, wood.material, openings, tuple(c * 0.4 for c in wood.color), top, moss=0.0)
    height = top or (lambda _x: z[1])

    def slat(center: tuple[float, float], width: float, length: float, end: Callable[[float], float] | None = None) -> None:
        place = Matrix.Translation((center[0], -0.024 + rng.uniform(-0.004, 0.004), center[1]))
        if not upright:
            place = place @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Translation((0, 0, -length / 2))
        ms.board(part, (width - 0.006, 0.045, length), frame @ place, rng.choice(wood.strips), rng, chamfer=0.008, color=wood.tone(rng, 0.2),
                 material=wood.material, top=end)

    if upright:
        _upright_boards(x, z[0], height, openings, board, slat)
        return
    edges = {z[0], *(o.z for o in openings), *(o.top for o in openings)}
    peak = max(height(x[0]), height(x[1]), height(0.0) if x[0] < 0 < x[1] else 0.0)
    if top is not None:
        edges.add(height(x[0]))
    levels = sorted(edges) + [peak]
    for za, zb in zip(levels, levels[1:]):
        if zb - za < 0.02:
            continue
        rows = max(1, round((zb - za) / board))
        tall = (zb - za) / rows
        for r in range(rows):
            level = za + (r + 0.5) * tall
            left, right = x
            if top is not None:                 # Giebel: Zeile so weit kürzen, wie das Dach reicht
                while left < 0 and height(left) < level + tall * 0.35:
                    left += 0.02
                while right > 0 and height(right) < level + tall * 0.35:
                    right -= 0.02
            blocked = sorted((o.left, o.right) for o in openings if o.z < level < o.top)
            starts, stops = [left] + [b for _a, b in blocked], [a for a, _b in blocked] + [right]
            for a, b in zip(starts, stops):
                if b - a > 0.05:
                    slat(((a + b) / 2, level), tall, b - a)


def _upright_boards(x: tuple[float, float], low: float, height: Callable[[float], float], openings: list[Opening], board: float, slat: Callable) -> None:
    marks = sorted({x[0], x[1], *(o.left for o in openings), *(o.right for o in openings)})
    for xa, xb in zip(marks, marks[1:]):
        count = max(1, round((xb - xa) / board))
        wide = (xb - xa) / count
        for i in range(count):
            middle, start = xa + (i + 0.5) * wide, low
            for o in sorted((o for o in openings if o.left < middle < o.right), key=lambda o: o.z):
                if o.z - start > 0.04:
                    slat((middle, start), wide, o.z - start)
                start = o.top
            slat((middle, start), wide, height(middle) - start, lambda local, m=middle, b=start: height(m + local) - b)


def timbers(part: ms.Part, frame: Matrix, lines: list[tuple[float, float, float, float]], wood: Wood, rng: random.Random, width: float = 0.2,
            thickness: float = 0.10, bolts: bool = False) -> None:
    """Fachwerkbalken auf der Wand: Linien (x0, z0, x1, z1) in Wand-Koordinaten."""
    for x0, z0, x1, z1 in lines:
        a, b = Vector((x0, -thickness * 0.3, z0)), Vector((x1, -thickness * 0.3, z1))
        wood_beam(part, frame, a, b, (width, thickness), wood, rng)
        if bolts:
            for t in (0.06, 0.94):
                cs.bolt(part, frame @ (a.lerp(b, t) + OUT * thickness / 2), frame.to_3x3() @ OUT, 0.03)


def quoins(part: ms.Part, half: tuple[float, float], z: tuple[float, float], rng: random.Random, step: float = 0.34) -> None:
    """Eckquader an allen vier Hausecken, abwechselnd lang und kurz."""
    count = max(1, round((z[1] - z[0]) / step))
    tall = (z[1] - z[0]) / count
    for sx in (-1, 1):
        for sy in (-1, 1):
            for i in range(count):
                long_x = 0.50 if i % 2 else 0.30
                size = (long_x, 0.80 - long_x, tall - 0.012)
                place = Matrix.Translation((sx * (half[0] - size[0] / 2 + 0.035), sy * (half[1] - size[1] / 2 + 0.035), z[0] + (i + 0.5) * tall))
                shade = rng.uniform(0.92, 1.06)
                ms.slab(part, size, place, rng, 0.018, color=tuple(c * shade for c in STONE), jitter=0.008)


def plinth(part: ms.Part, half: tuple[float, float], height: float, doors: dict[str, list[Opening]], out: float = 0.07, moss: float = 0.9) -> None:
    """Steinsockel rund ums Haus: steht «out» Meter vor, hat oben eine schräge Kante und lässt die Türen (doors je Seite) frei."""
    for side in SIDE_TURN:
        length, distance = (half[0], half[1]) if side in ("front", "back") else (half[1], half[0])
        frame = wall_frame(side, distance + out)
        gaps = [Opening(o.x, 0.0, o.width, height) for o in doors.get(side, []) if o.z < height]
        flat_wall(part, frame, (-length - out, length + out), (0.0, height), "rubble", gaps, moss=moss, depth=out + 0.02)
        edges = [-length - out] + [e for o in sorted(gaps, key=lambda o: o.x) for e in (o.left, o.right)] + [length + out]
        for x0, x1 in zip(edges[::2], edges[1::2]):
            corners = [(x0, 0.0, height), (x1, 0.0, height), (min(x1, length), out + 0.02, height + 0.05), (max(x0, -length), out + 0.02, height + 0.05)]
            part.face([frame @ Vector(p) for p in corners], [(p[0] / 0.9, p[1] / 0.9) for p in corners], "rock", (0.95, 0.93, 0.88))


def field_stones(part: ms.Part, half: tuple[float, float], rng: random.Random, reach: float = 1.4, count: int = 5) -> None:
    """Feldsteine, die an den Hausecken aus dem Putz schauen: unten gross und dicht, nach oben kleiner."""
    for side, (length, distance) in {"front": half, "back": half, "left": (half[1], half[0]), "right": (half[1], half[0])}.items():
        frame = wall_frame(side, distance)
        for corner in (-1, 1):
            for i in range(count):
                share = i / count
                size = (rng.uniform(0.34, 0.50) * (1 - 0.45 * share), 0.16, rng.uniform(0.26, 0.34) * (1 - 0.4 * share))
                inward = size[0] / 2 - 0.03 + (rng.uniform(0.0, 0.45) if i % 2 else 0.0)
                spot = Matrix.Translation((corner * (length - inward), 0.035, size[2] / 2 + share * reach))
                ms.slab(part, size, frame @ spot, rng, 0.035, moss=0.8 if i == 0 else 0.0, color=(1.02, 1.0, 0.96), jitter=0.04)


# ---------------------------------------------------------------------------------------------- Fenster

class WindowStyle(NamedTuple):
    trim: Wood | None = WARM            # Rahmen aussen (None = keiner)
    stone: bool = False                 # Sturz und Bank aus Stein statt Holz
    shutters: Wood | None = None        # Farbe der Läden
    flowers: bool = False
    curtains: bool = False
    panes: tuple[int, int] = (2, 2)
    sash: Wood = WARM                   # Fensterrahmen und Sprossen
    light: str = ""                     # Farbfeld der Palette statt Glas (Fenster von innen: heller Himmel)


def window(part: ms.Part, frame: Matrix, o: Opening, style: WindowStyle, rng: random.Random, depth: float = 0.10) -> None:
    """Fenster in einer Öffnung: Glas, Sprossen, Rahmen, auf Wunsch Vorhänge, Läden und Blumenkiste."""
    corners = [(o.left, o.z), (o.right, o.z), (o.right, o.top), (o.left, o.top)]
    part.face([frame @ Vector((a, depth, b)) for a, b in corners], [mx.swatch_uv(style.light)] * 4 if style.light else [(0, 0), (1, 0), (1, 1), (0, 1)],
              mx.PALETTE_MATERIAL_NAME if style.light else "window_glass")
    if style.curtains:
        for side in (-1, 1):
            edge, gap = o.x + side * o.width / 2, o.width * 0.16
            points = [(edge, o.z), (edge - side * gap * 0.9, o.z), (edge - side * gap, o.z + o.height * 0.35), (o.x + side * gap * 0.3, o.top), (edge, o.top)]
            points = points if side < 0 else list(reversed(points))
            part.face([frame @ Vector((a, depth - 0.006, b)) for a, b in points], points, "cloth", paint(0.86, 0.82, 0.73))

    def bar(center: tuple[float, float], size: tuple[float, float], out: float, thick: float, wood: Wood) -> None:
        box(part, (size[0], thick, size[1]), frame @ Matrix.Translation((center[0], out, center[1])), wood, rng)

    middle = o.z + o.height / 2
    for side in (-1, 1):                        # Flügelrahmen
        bar((o.x + side * (o.width / 2 - 0.025), middle), (0.05, o.height), depth - 0.02, 0.05, style.sash)
        bar((o.x, middle + side * (o.height / 2 - 0.025)), (o.width, 0.05), depth - 0.02, 0.05, style.sash)
    for i in range(1, style.panes[0]):
        bar((o.left + o.width * i / style.panes[0], middle), (0.04, o.height), depth - 0.02, 0.04, style.sash)
    for i in range(1, style.panes[1]):
        bar((o.x, o.z + o.height * i / style.panes[1]), (o.width, 0.035), depth - 0.018, 0.035, style.sash)
    if style.trim is not None:
        for side in (-1, 1):
            if not style.stone:
                bar((o.x + side * (o.width / 2 + 0.05), middle), (0.10, o.height + 0.02), -0.02, 0.09, style.trim)
        for level, extra, out in ((o.top + 0.055, 0.26, 0.10), (o.z - 0.05, 0.30, 0.15)):
            reach = (o.width + extra) / 2
            if style.stone:
                ms.slab(part, (2 * reach + 0.04, out + 0.08, 0.13), frame @ Matrix.Translation((o.x, 0.03 - out / 2, level)), rng, 0.014, color=STONE, jitter=0.006)
            else:
                wood_beam(part, frame, (o.x - reach, 0.03 - out / 2, level), (o.x + reach, 0.03 - out / 2, level), (0.12, out + 0.06), style.trim, rng, segments=1)
    if style.shutters is not None:
        wide = o.width / 2 + 0.02
        for side in (-1, 1):
            spot = Matrix.Translation((o.x + side * (o.width / 2 + 0.07 + wide / 2), -0.035, middle))
            shutter(part, frame @ spot, (wide, o.height + 0.04), -side, style.shutters, rng)
    if style.flowers:
        flower_box(part, frame @ Matrix.Translation((o.x, -0.20, o.z - 0.16)), o.width + 0.12, rng)


def shutter(part: ms.Part, frame: Matrix, size: tuple[float, float], hinge: int, wood: Wood, rng: random.Random) -> None:
    """Fensterladen aus Brettern mit zwei Leisten und Eisenbändern. hinge: Seite der Angeln (−1 links, 1 rechts)."""
    box(part, (size[0], 0.035, size[1]), frame, wood, rng)
    for level in (-0.33, 0.33):
        box(part, (size[0] - 0.04, 0.022, 0.09), frame @ Matrix.Translation((0, -0.026, level * size[1])), wood, rng)
        box(part, (size[0] * 0.55, 0.012, 0.03), frame @ Matrix.Translation((hinge * size[0] * 0.24, -0.042, level * size[1])), wood, rng, "eisen")


def flower_box(part: ms.Part, frame: Matrix, width: float, rng: random.Random, cells: tuple[str, ...] = ("geraniums",)) -> None:
    """Blumenkiste vor einem Fenster; frame = Mitte der Kiste."""
    box(part, (width, 0.22, 0.17), frame, WARM, rng)
    count = max(2, round(width / 0.30))
    turned = frame.to_quaternion().to_euler().z
    for i in range(count):
        at = frame @ Vector(((i + 0.5) / count * width - width / 2, rng.uniform(-0.05, 0.02), 0.08))
        ps.crossed(part, [rng.choice(cells)], 2, rng.uniform(0.58, 0.70), 0.02, 0.4, turn=turned + rng.uniform(-0.3, 0.3), at=at, bend=0.10)


# ---------------------------------------------------------------------------------------------- Türen

def door(part: ms.Part, frame: Matrix, o: Opening, rng: random.Random, wood: Wood = WARM, rise: float = 0.0, surround: str = "wood",
         wall: tuple[str, ms.Color] = ("plaster", ms.WHITE), leaves: int = 1, trim: Wood = WARM) -> None:
    """Geschlossene Tür in einer Öffnung. rise: Höhe des Bogens (0 = gerade). surround: "wood", "stone" oder "".
    wall: Material und Farbe der Wand, für die Zwickel über dem Bogen."""
    depth = 0.10
    arc = [(o.x + math.cos(k / 8 * math.pi) * o.width / 2, o.top - rise + math.sin(k / 8 * math.pi) * rise) for k in range(9)] if rise > 0.0 else []
    tile = TILES.get(wall[0], ms.PLANK_TILE)
    for (xa, za), (xb, zb) in zip(arc, arc[1:]):    # Zwickel und Leibung des Bogens, von rechts nach links
        corners = [(xb, zb), (xa, za), (xa, o.top), (xb, o.top)]
        part.face([frame @ Vector((a, 0, b)) for a, b in corners], [(a / tile, b / tile) for a, b in corners], *wall)
        part.face([frame @ Vector(p) for p in ((xa, 0, za), (xb, 0, zb), (xb, 0.14, zb), (xa, 0.14, za))], [(0, 0), (0.1, 0), (0.1, 0.1), (0, 0.1)], *wall)

    def top(x: float) -> float:
        if not arc:
            return o.height
        share = min(abs(x - o.x) / (o.width / 2), 1.0)
        return o.height - rise + math.sqrt(1.0 - share * share) * rise

    count = max(3, round(o.width / leaves / 0.18)) * leaves
    wide = o.width / count
    for i in range(count):
        middle = o.left + (i + 0.5) * wide
        ms.board(part, (wide - 0.005, 0.045, o.height), frame @ ms.upright(middle, depth, o.z), rng.choice(wood.strips), rng, 0.007,
                 color=wood.tone(rng), material=wood.material, top=lambda local, m=middle: top(m + local))
    for hinge in (-1, 1)[:leaves]:                  # Angeln aussen
        edge, reach = o.x + hinge * o.width / 2, o.width / leaves
        for level in (0.16, 0.76):
            box(part, (reach * 0.66, 0.014, 0.055), frame @ Matrix.Translation((edge - hinge * reach * 0.34, depth - 0.03, o.z + level * o.height)), wood, rng, "eisen")
        ring = Vector((edge - hinge * (reach - 0.13), depth - 0.05, o.z + 1.02))
        pipe(part, [frame @ (ring + Vector((math.cos(k / 8 * math.tau) * 0.055, 0, math.sin(k / 8 * math.tau) * 0.055))) for k in range(9)], 0.011, "eisen", 4)
        box(part, (0.05, 0.02, 0.09), frame @ Matrix.Translation(ring + Vector((0, 0.022, 0.05))), wood, rng, "eisen")
    if surround == "wood":
        _wooden_surround(part, frame, o, rise, arc, trim, rng)
    elif surround == "stone":
        _stone_surround(part, frame, o, rise, rng)


def _wooden_surround(part: ms.Part, frame: Matrix, o: Opening, rise: float, arc: list[tuple[float, float]], trim: Wood, rng: random.Random) -> None:
    for side in (-1, 1):
        x = o.x + side * (o.width / 2 + 0.06)
        wood_beam(part, frame, (x, -0.02, o.z), (x, -0.02, o.top - rise + 0.02), (0.14, 0.13), trim, rng)
    if not arc:
        wood_beam(part, frame, (o.left - 0.22, -0.03, o.top + 0.08), (o.right + 0.22, -0.03, o.top + 0.08), (0.17, 0.16), trim, rng)
        return
    grown = [(o.x + (a - o.x) * (1 + 0.13 / o.width), o.top - rise + (b - o.top + rise) * (1 + 0.07 / rise)) for a, b in arc]
    for a, b in zip(grown[::2], grown[2::2]):
        wood_beam(part, frame, (a[0], -0.02, a[1]), (b[0], -0.02, b[1]), (0.14, 0.14), trim, rng)


def _stone_surround(part: ms.Part, frame: Matrix, o: Opening, rise: float, rng: random.Random) -> None:
    jamb, blocks, stones = o.height - rise, 4, 9
    for side in (-1, 1):
        for i in range(blocks):
            size = (0.30 if i % 2 else 0.22, 0.17, jamb / blocks - 0.01)
            spot = Matrix.Translation((o.x + side * (o.width / 2 + size[0] / 2 - 0.01), 0.0, o.z + (i + 0.5) * jamb / blocks))
            ms.slab(part, size, frame @ spot, rng, 0.016, color=STONE, jitter=0.006)
    if rise <= 0.0:
        ms.slab(part, (o.width + 0.62, 0.18, 0.26), frame @ Matrix.Translation((o.x, 0.0, o.top + 0.13)), rng, 0.018, color=STONE, jitter=0.008)
        return
    for k in range(stones):
        turn = (k + 0.5) / stones * math.pi
        spot = Matrix.Translation((o.x + math.cos(turn) * (o.width / 2 + 0.12), 0.0, o.top - rise + math.sin(turn) * (rise + 0.12)))
        size = (math.pi * (o.width / 2 + 0.16) / stones - 0.012, 0.18, 0.32 if k == stones // 2 else 0.26)
        ms.slab(part, size, frame @ spot @ Matrix.Rotation(math.pi / 2 - turn, 4, "Y"), rng, 0.016, color=STONE, jitter=0.006)


def steps(part: ms.Part, stage: bs.Stage, frame: Matrix, x: float, width: float, height: float, rng: random.Random, tread: float = 0.32, side: float = 0.22) -> None:
    """Steinstufen vor einer Tür bis zur Höhe «height»; nach unten werden sie breiter. Kollision als Rampe."""
    count = max(1, round(height / 0.18))
    rise = height / count
    for i in range(count):
        out, wide = (count - i) * tread, width + 2 * side * (count - 1 - i)
        ms.slab(part, (wide, out + 0.1, rise), frame @ Matrix.Translation((x, 0.05 - (out + 0.1) / 2, (i + 0.5) * rise)), rng, 0.022, moss=0.5 if i == 0 else 0.0,
                color=STONE, jitter=0.012)
    reach = count * tread + 0.15
    stage.slope(frame @ Vector((x, -reach, 0.02)), frame @ Vector((x, 0.0, height)), width + side * (count - 1), 0.5)


# ---------------------------------------------------------------------------------------------- Dächer

def gable_roof(part: ms.Part, half_x: float, y: tuple[float, float], eave: float, ridge: float, rng: random.Random, covering: cs.Covering = cs.ROOF_TILES,
               wood: Wood = WARM, wall_half: float = 0.0, gables: tuple[bool, bool] = (True, True), rafters: float = 0.9) -> None:
    """Satteldach, First entlang Y. half_x: halbe Breite bis zur Traufe, eave/ridge: Höhe der Dachfläche dort.
    wall_half: halbe Breite des Hauses; damit bekommt das Dach sichtbare Sparrenköpfe. gables: Ortbretter hinten, vorne."""
    cs.shingle_slope(part, (half_x, y[0], eave), (half_x, y[1], eave), (0, y[0], ridge), rng, covering)
    cs.shingle_slope(part, (-half_x, y[1], eave), (-half_x, y[0], eave), (0, y[1], ridge), rng, covering)
    slope = Vector((half_x, 0, eave - ridge)).normalized()
    ridge_caps(part, Vector((0, y[0] - 0.03, ridge)), Vector((0, y[1] + 0.03, ridge)), rng, covering)
    for end, wanted in zip(y, gables):
        if not wanted:
            continue
        out = 1.0 if end == y[1] else -1.0
        for side in (-1, 1):
            normal = Vector((-side * slope.z, 0, slope.x))
            top, low = Vector((side * 0.02, end + out * 0.02, ridge)) - normal * 0.07, Vector((side * half_x, end + out * 0.02, eave)) - normal * 0.07
            wood_beam(part, Matrix(), top, low, (0.20, 0.06), wood, rng, Vector((0, 1, 0)))
    if wall_half <= 0.0:
        return
    count = max(2, round((y[1] - y[0]) / rafters))
    length = (half_x - wall_half) / slope.x + 0.05
    for i in range(count):
        level = y[0] + 0.25 + (y[1] - y[0] - 0.5) * i / (count - 1)
        for side in (-1, 1):
            down = Vector((side * slope.x, 0, slope.z))
            foot = Vector((side * half_x, level, eave)) - Vector((-side * slope.z, 0, slope.x)) * 0.10 - down * 0.10
            middle = foot - down * length / 2
            box(part, (0.12, 0.10, length), cs.between(middle, middle + down, Vector((0, 1, 0))), wood, rng)


def ridge_caps(part: ms.Part, start: Vector, end: Vector, rng: random.Random, covering: cs.Covering, radius: float = 0.13) -> None:
    """Abdeckung eines Firstes oder Grates: runde Firstziegel, bei Schindeln und Schiefer zwei Reihen Platten."""
    along = (end - start).normalized()
    side = along.cross(UP).normalized()
    normal = side.cross(along)
    count = max(1, round((end - start).length / 0.42))
    flat = covering.wave == 0.0
    turns = [-70, 0, 70] if flat else [-95, -45, 0, 45, 95]
    for i in range(count):
        a, b = start.lerp(end, i / count), start.lerp(end, (i + 1.12) / count if i < count - 1 else 1.0)
        light, u = rng.uniform(0.85, 1.05), rng.randrange(8) / 8
        rows = []
        for center, grow in ((a, 1.12), (b, 0.94)):
            size = radius * grow
            rows.append([center - normal * radius * 0.45 + side * math.sin(math.radians(t)) * size * (1.25 if flat else 1.0)
                         + normal * math.cos(math.radians(t)) * size for t in turns])
        for k in range(len(turns) - 1):
            u0, u1 = (u + 0.125 * j / (len(turns) - 1) for j in (k, k + 1))
            part.face([rows[0][k], rows[1][k], rows[1][k + 1], rows[0][k + 1]], [(u0, 0.03), (u0, 0.12), (u1, 0.12), (u1, 0.03)], covering.material, (light,) * 3)
        front = [a - normal * radius * 0.45] + rows[0]
        part.face(front, [(u + 0.06, 0.05)] * len(front), covering.material, (0.55, 0.5, 0.46))


def purlins(part: ms.Part, frame: Matrix, spots: list[tuple[float, float]], reach: float, wood: Wood, rng: random.Random, size: float = 0.2, brace: bool = True) -> None:
    """Pfettenköpfe, die unter dem Dachvorsprung aus dem Giebel schauen; spots: (x, z) in Wand-Koordinaten."""
    for x, z in spots:
        wood_beam(part, frame, (x, 0.05, z), (x, -reach, z), (size, size), wood, rng, SIDEWAYS, 0.02)
        if brace:
            wood_beam(part, frame, (x, 0.02, z - size / 2 - reach * 0.72), (x, -reach * 0.72, z - size / 2), (size * 0.55, size * 0.6), wood, rng, SIDEWAYS)


def roof_hull(stage: bs.Stage, half_x: float, y: tuple[float, float], eave: float, ridge: float, frame: Matrix = Matrix()) -> None:
    """Kollision eines Satteldachs mit First entlang Y."""
    for side in (-1, 1):
        stage.hulls.append([frame @ Vector((side * x, level, z)) for level in y
                            for x, z in ((0, ridge + 0.1), (0, ridge - 0.15), (half_x, eave + 0.05), (half_x, eave - 0.12))])


def chimney(part: ms.Part, stage: bs.Stage, at: tuple[float, float], base: float, top: float, rng: random.Random, size: float = 0.66) -> None:
    """Gemauerter Kamin mit Abdeckplatte auf vier Steinen."""
    x, y = at
    ms.rubble(part, (size, size, top - base), Vector((x, y, base)), rng, step=0.25, moss=0.0)
    ms.slab(part, (size + 0.14, size + 0.14, 0.10), Matrix.Translation((x, y, top + 0.05)), rng, moss=0.3, color=STONE, jitter=0.015)
    ms.solid(part, (size * 0.66, size * 0.66, 0.02), Matrix.Translation((x, y, top + 0.105)), "stoff_schwarz")
    for dx in (-1, 1):
        for dy in (-1, 1):
            ms.slab(part, (0.17, 0.17, 0.20), Matrix.Translation((x + dx * size * 0.38, y + dy * size * 0.38, top + 0.20)), rng, color=STONE, jitter=0.012)
    ms.slab(part, (size + 0.20, size + 0.20, 0.11), Matrix.Translation((x, y, top + 0.355)), rng, moss=0.8, color=STONE, jitter=0.02)
    stage.box((x - size / 2, y - size / 2, base), (x + size / 2, y + size / 2, top + 0.4))


def dormer(part: ms.Part, frame: Matrix, width: float, z: tuple[float, float], back: float, wood: Wood, style: WindowStyle, rng: random.Random,
           covering: cs.Covering = cs.ROOF_TILES, trim: Wood = WARM) -> None:
    """Dachgaube. frame: Lage ihrer Vorderwand (wie wall_frame), z: Unterkante und Traufe, back: Tiefe bis ins Hausdach."""
    half, rise = width / 2, width * 0.36
    o = Opening(0.0, z[0] + (z[1] - z[0]) * 0.26, width * 0.44, (z[1] - z[0]) * 0.72)

    def top(x: float) -> float:
        return z[1] + rise * (1.0 - abs(x) / half)

    board_wall(part, frame, (-half, half), z, wood, rng, [o], top, upright=True)
    window(part, frame, o, style, rng)
    for side in (-1, 1):                        # Seitenwände
        corners = [(side * half, 0.0, z[0]), (side * half, back, z[0]), (side * half, back, z[1]), (side * half, 0.0, z[1])]
        if side < 0:
            corners.reverse()
        part.face([frame @ Vector(p) for p in corners], [(p[1] / PLANK_WIDTH, p[2] / ms.PLANK_TILE) for p in corners], wood.material, wood.tone(rng))
        timbers(part, frame, [(side * (half - 0.04), z[0], side * (half - 0.04), z[1])], trim, rng, 0.13, 0.12)
    timbers(part, frame, [(-half - 0.05, z[0] + 0.05, half + 0.05, z[0] + 0.05)], trim, rng, 0.14, 0.14)
    roof = ms.Part()
    out, slope = 0.30, rise / half
    gable_roof(roof, half + out, (-back, 0.42), z[1] - out * slope + 0.10, z[1] + rise + 0.10, rng, covering, trim, gables=(False, True))
    merge(part, roof, frame @ Matrix.Rotation(math.pi, 4, "Z"))
