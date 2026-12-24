# Wiederkehrende Formen für Lagerbauten (läuft IN Blender): Rundhölzer, Seilbünde, Schrauben, Blachen, Heringe,
# Kisten, Seilrollen und Schindeldächer. Baut auf model_shapes.py auf (Part, board, tube …).
#
# Beispiel: tools/blender/buildings/make_camp_gate.py. Achsen: Z oben, Vorderseite +Y.

import math
import random
from collections.abc import Callable
from typing import NamedTuple

import model_export as mx
import model_shapes as ms
from mathutils import Matrix, Vector

LOG_COLOR: ms.Color = (0.95, 0.90, 0.84)
WOOD: ms.Color = (1.05, 0.95, 0.84)
## Warme Bretter der Textur «planks» (die ungeraden sind grau verwittert).
WARM: tuple[int, ...] = (0, 2, 4)
ROPE_TILE: float = 0.36         # Meter Seil pro Wiederholung der Textur
ROPE_RADIUS: float = 0.013
CANVAS_TILE: float = 1.2        # Meter pro Wiederholung der Stofftextur
MOSS_TINT: ms.Color = (0.48, 0.86, 0.16)
UP: Vector = Vector((0, 0, 1))


def tone(rng: random.Random, amount: float = 0.18) -> ms.Color:
    """Holzfarbe mit leichter Abweichung, damit nicht jedes Brett gleich aussieht."""
    factor = rng.uniform(1.0 - amount, 1.0 + amount * 0.4)
    return tuple(c * factor for c in WOOD)


def between(a: Vector, b: Vector, face: Vector = Vector((0, 1, 0))) -> Matrix:
    """Lage für ein Brett von a nach b. face: Richtung, in die die breite Seite schaut."""
    z = (b - a).normalized()
    y = (face - z * face.dot(z)).normalized()
    x = y.cross(z)
    return Matrix.Translation(a) @ Matrix((x, y, z)).transposed().to_4x4()


# ---------------------------------------------------------------------------------------------- Holz

def beam(part: ms.Part, a, b, size: tuple[float, float], rng: random.Random, face: Vector = Vector((0, 1, 0)),
         chamfer: float = 0.012, strips: tuple[int, ...] = WARM, segments: int = 1, wobble: float = 0.0,
         material: str = "planks", color: ms.Color | None = None) -> None:
    """Kantholz oder Brett von a nach b. size: Breite, Dicke (in Richtung «face»).
    material und color: anderes Holz, z. B. planks_dark oder planks_painted mit Farbe (sonst warmes Holz)."""
    a, b = Vector(a), Vector(b)
    ends = "wood_end" if min(size) > 0.05 and material != "planks_painted" else ""
    ms.board(part, (size[0], size[1], (b - a).length), between(a, b, face), rng.choice(strips), rng, chamfer=chamfer, color=color or tone(rng),
             segments=segments, wobble=wobble, material=material, end_material=ends, end_scale=0.30)


def log(part: ms.Part, a, b, radius: float, rng: random.Random, sides: int = 10, end_radius: float = 0.0, foot: float = 0.0) -> None:
    """Geschältes Rundholz von a nach b mit gebrochenen Kanten und leicht ungleichem Durchmesser.
    foot: So weit hinauf (ab a) ist das Holz bemoost; a muss dafür am Boden liegen."""
    a, b = Vector(a), Vector(b)
    length = (b - a).length
    direction = (b - a).normalized()
    end_radius = end_radius or radius
    bevel = min(radius * 0.18, 0.02)
    inner = max(1, round(length / 1.0))
    stops = [0.0, bevel] + [length * i / inner for i in range(1, inner)] + [length - bevel, length]
    if foot > 0.0:
        stops = sorted(set(stops + [foot * 0.45, foot]))
    first = len(part.points)
    radii = []
    for i, stop in enumerate(stops):
        base = radius + (end_radius - radius) * stop / length
        radii.append(base - bevel if i in (0, len(stops) - 1) else base * rng.uniform(0.96, 1.02))
    shade = rng.uniform(0.9, 1.04)
    ms.tube(part, [a + direction * s for s in stops], radii, sides, "log_peeled", tile=1.6, repeat=1 if radius < 0.07 else 2,
            colors=[tuple(c * shade for c in LOG_COLOR)] * len(stops), caps=("wood_end", "wood_end"))
    if foot > 0.0:
        moss(part, foot, first)


def moss(part: ms.Part, height: float, first: int = 0) -> None:
    """Frisches Moos am Fuss: färbt alle Ecken ab Nummer «first», die tiefer als «height» liegen."""
    for i in range(first, len(part.points)):
        share = min(max(1.0 - part.points[i].z / height, 0.0) * 1.7, 1.0)
        part.colors[i] = tuple(c * (1.0 - share + share * m) for c, m in zip(part.colors[i], MOSS_TINT))


def iron(part: ms.Part, source: ms.Part, swatch: str = "eisen") -> None:
    """Übernimmt Rohre und Formen eines anderen Teils einfarbig aus der Palette (Beschläge, Kessel, Ketten)."""
    uv = mx.swatch_uv(swatch)
    for corners in source.faces:
        part.face([source.points[i] for i in corners], [uv] * len(corners), mx.PALETTE_MATERIAL_NAME)


def bolt(part: ms.Part, at, normal, radius: float = 0.022) -> None:
    """Schraubenkopf aus Eisen auf einer Fläche."""
    normal = Vector(normal).normalized()
    side = normal.orthogonal().normalized()
    other = normal.cross(side)
    uv = mx.swatch_uv("eisen")
    rings = [[Vector(at) + normal * height + (side * math.cos(k / 6 * math.tau) + other * math.sin(k / 6 * math.tau)) * r
              for k in range(6)] for r, height in ((radius, 0.0), (radius * 0.6, radius * 0.6))]
    for k in range(6):
        n = (k + 1) % 6
        part.face([rings[0][k], rings[0][n], rings[1][n], rings[1][k]], [uv] * 4, mx.PALETTE_MATERIAL_NAME)
    part.face(rings[1], [uv] * 6, mx.PALETTE_MATERIAL_NAME)


# ---------------------------------------------------------------------------------------------- Seil

def rope(part: ms.Part, points: list, radius: float = ROPE_RADIUS, sides: int = 5) -> None:
    points = [Vector(p) for p in points]
    ms.tube(part, points, [radius] * len(points), sides, "rope", tile=ROPE_TILE * radius / ROPE_RADIUS, repeat=1 if radius < 0.02 else 2)


def ring(part: ms.Part, center: Vector, a: Vector, b: Vector, radius: float, corners: int = 10, sides: int = 4) -> None:
    """Geschlossene Seilwindung; a und b sind die Halbachsen des Ovals."""
    points = [center + a * math.cos(k / corners * math.tau) + b * math.sin(k / corners * math.tau) for k in range(corners)]
    rope(part, points + [points[0]], radius, sides)


def wrap(part: ms.Part, center, axis, radius: float, turns: int = 4, thickness: float = ROPE_RADIUS, squash: float = 1.0) -> None:
    """Seil, das «turns» Mal um ein Holz gewickelt ist. squash > 1: Oval um zwei Hölzer (in Richtung X/waagrecht)."""
    center, axis = Vector(center), Vector(axis).normalized()
    side = (UP.cross(axis) if abs(axis.z) < 0.9 else Vector((1, 0, 0)))
    side = (side - axis * side.dot(axis)).normalized()
    other = axis.cross(side)
    for i in range(turns):
        shift = axis * (i - (turns - 1) / 2) * thickness * 1.9
        ring(part, center + shift, side * (radius + thickness * 0.6) * squash, other * (radius + thickness * 0.6), thickness)


def cross(part: ms.Part, center, axis_a, axis_b, reach: float, depth: float, turns: int = 3, thickness: float = ROPE_RADIUS) -> None:
    """Kreuzbund über der Stelle, wo sich zwei Hölzer treffen: zwei schräge Lagen.
    reach: halbe Länge der Schlaufe, depth: halbe Tiefe (Radius der Hölzer an dieser Stelle)."""
    center, a, b = Vector(center), Vector(axis_a).normalized(), Vector(axis_b).normalized()
    normal = a.cross(b).normalized()
    for layer, sign in enumerate((1, -1)):
        along = (a + b * sign).normalized()
        across = normal.cross(along)
        for i in range(turns):
            shift = across * (i - (turns - 1) / 2) * thickness * 2.0
            grow = layer * thickness
            ring(part, center + shift, along * (reach + grow), normal * (depth + thickness * 0.6 + grow), thickness)


def coil(part: ms.Part, center, radius: float, turns: int, thickness: float) -> None:
    """Aufgerolltes Seil, liegend; center = Mitte der Unterseite."""
    for i in range(turns):
        spot = Vector(center) + UP * (thickness + i * thickness * 1.75)
        ring(part, spot, Vector((radius * (1.0 - 0.04 * (i % 2)), 0, 0)), Vector((0, radius, 0)), thickness, 14, 6)


def stake(part: ms.Part, at, lean, rng: random.Random, height: float = 0.2, radius: float = 0.028) -> Vector:
    """Hering, schräg im Boden; lean = waagrechte Richtung vom Zelt weg. Gibt die Stelle für das Seil zurück."""
    foot, lean = Vector(at), Vector(lean).normalized()
    head = foot + (UP + lean * 0.35).normalized() * height
    log(part, foot, head, radius, rng, sides=6)
    grip = foot.lerp(head, 0.72)
    wrap(part, grip, head - foot, radius, 2, 0.008)
    return grip


def guy_line(part: ms.Part, start, ground, rng: random.Random) -> None:
    """Abspannseil vom Zelt zu einem Hering am Boden."""
    start, ground = Vector(start), Vector(ground)
    away = Vector((ground.x - start.x, ground.y - start.y, 0))
    rope(part, [start, stake(part, ground, away, rng)], 0.009, 4)


# ---------------------------------------------------------------------------------------------- Stoff

def sheet(part: ms.Part, shape: Callable[[float, float], Vector], columns: int, rows: int, size: tuple[float, float],
          material: str = "canvas", shade: Callable[[float, float], float] | None = None, thickness: float = 0.012,
          color: ms.Color = ms.WHITE, inside: float = 0.72, tile: float = CANVAS_TILE, flip: bool = False) -> None:
    """Stoffbahn, von beiden Seiten sichtbar. shape(s, t) gibt den Punkt für s, t = 0–1 zurück; size ist die Grösse in
    Metern für die Textur. shade: Helligkeit (Säume, Falten). inside: Helligkeit der Rückseite.
    Die Vorderseite schaut in Richtung ds × dt, mit flip=True in die Gegenrichtung."""
    grid = [[shape(i / columns, j / rows) for j in range(rows + 1)] for i in range(columns + 1)]

    def offset(i: int, j: int) -> Vector:
        if i in (0, columns) or j in (0, rows):
            return Vector((0, 0, 0))            # am Rand treffen sich beide Seiten
        normal = (grid[i + 1][j] - grid[i - 1][j]).cross(grid[i][j + 1] - grid[i][j - 1])
        return normal.normalized() * (-thickness if flip else thickness)

    for i in range(columns):
        for j in range(rows):
            spots = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if flip:
                spots.reverse()
            uvs = [(a / columns * size[0] / tile, b / rows * size[1] / tile) for a, b in spots]
            lights = [shade(a / columns, b / rows) if shade else 1.0 for a, b in spots]
            part.face([grid[a][b] for a, b in spots], uvs, material, [tuple(c * v for c in color) for v in lights])
            back = [grid[a][b] - offset(a, b) for a, b in reversed(spots)]
            part.face(back, list(reversed(uvs)), material, [tuple(c * v * inside for c in color) for v in reversed(lights)])


def hem(value: float, width: float = 0.05) -> float:
    """Helligkeit für Säume: am Rand (0 oder 1) dunkler."""
    return 0.78 if min(value, 1.0 - value) < width else 1.0


# ---------------------------------------------------------------------------------------------- Kisten und Dächer

def crate(part: ms.Part, size: tuple[float, float, float], at, rng: random.Random, turn: float = 0.0, rows: int = 3,
          lid: bool = True, thickness: float = 0.022) -> None:
    """Holzkiste aus Latten mit Griffloch vorne und hinten. size: Breite, Tiefe, Höhe; at = Mitte der Unterseite."""
    place = Matrix.Translation(Vector(at)) @ Matrix.Rotation(turn, 4, "Z")
    width, depth, height = size
    row = height / rows

    def plank(center: tuple, length: float, tall: float, along_x: bool) -> None:
        frame = ms.lying_x(0, 0, 0, length) if along_x else ms.lying_y(0, 0, 0, length)
        board = (tall, thickness, length) if along_x else (thickness, tall, length)
        ms.board(part, board, place @ Matrix.Translation(center) @ frame, rng.choice(WARM), rng, chamfer=0.005, color=tone(rng))

    for r in range(rows):
        z = (r + 0.5) * row
        for side in (-1, 1):
            plank((0, side * (depth - thickness) / 2, z), width, row - 0.006, True)
            plank((side * (width - thickness) / 2, 0, z), depth - 2 * thickness, row - 0.006, False)
    for x in (-1, 1):           # Eckleisten
        for y in (-1, 1):
            spot = place @ Matrix.Translation((x * (width / 2 - 0.03), y * (depth / 2 + thickness * 0.25), 0))
            ms.board(part, (0.05, thickness * 0.8, height), spot, rng.choice(WARM), rng, chamfer=0.004, color=tone(rng))
    count = max(2, round(depth / 0.16))
    base = height - thickness * 0.5 if lid else thickness
    for i in range(count):
        plank_depth = depth / count
        center = place @ Matrix.Translation((0, (i + 0.5) * plank_depth - depth / 2, base))
        flat = center @ ms.lying_x(0, 0, 0, width) @ Matrix.Rotation(math.pi / 2, 4, "Z")
        ms.board(part, (plank_depth - 0.004, thickness, width), flat, rng.choice(WARM), rng, chamfer=0.004, color=tone(rng))
    for side in (-1, 1):        # Griffloch
        ms.solid(part, (0.13, 0.004, 0.032), place @ Matrix.Translation((0, side * (depth / 2 + 0.001), height * 0.76)), "stoff_schwarz")


class Covering(NamedTuple):
    """Dachdeckung: Material und wie ihre Textur eingeteilt ist."""
    material: str
    tile: float             # Meter Dachfläche pro Wiederholung der Textur (hoch)
    tile_x: float           # Meter pro Wiederholung in der Breite
    rows: int               # Reihen in der Textur
    edge: float             # Höhe der untersten Reihenkante in der Textur (0 = unten)
    column: float           # Breite eines Stücks in Metern
    lift: float             # so weit steht die Unterkante einer Reihe ab
    wave: float = 0.0       # gewölbte Ziegel: so viel tiefer liegen die Fugen


SHINGLES: Covering = Covering("shingles", 1.6, 1.6, 7, 0.115, 0.32, 0.032)
ROOF_TILES: Covering = Covering("roof_tiles", 2.56, 2.08, 8, 0.0, 0.26, 0.055, 0.035)
SLATE: Covering = Covering("slate", 1.92, 1.92, 8, 0.0, 0.64, 0.022)


def shingle_slope(part: ms.Part, eave_a, eave_b, ridge_a, rng: random.Random, covering: Covering = SHINGLES, ridge_b=None) -> None:
    """Dachfläche aus Schindel- oder Ziegelreihen, die sich überlappen, mit Brettern darunter.
    eave_a → eave_b ist die Traufe (von aussen gesehen nach rechts), ridge_a der First über eave_a.
    ridge_b: anderes oberes Ende rechts, für Walm- und Turmdächer (sonst ist die Fläche ein Rechteck)."""
    eave_a, eave_b, ridge_a = Vector(eave_a), Vector(eave_b), Vector(ridge_a)
    along, upward = eave_b - eave_a, ridge_a - eave_a
    ridge_b = Vector(ridge_b) if ridge_b is not None else ridge_a + along
    normal = along.cross(upward).normalized()
    ahead = along.normalized()
    climb = (upward - ahead * upward.dot(ahead)).normalized()       # Falllinie des Daches
    steep = upward.dot(climb)
    rows = max(2, round(steep / (covering.tile / covering.rows)))
    lift, start = covering.lift, rng.random() if covering.wave == 0.0 else 0.0
    ragged = 0.012 if covering.wave == 0.0 else 0.004
    for r in range(rows):
        low, high = r / rows, min((r + 1.25) / rows, 1.0)
        left_low, left_high = eave_a.lerp(ridge_a, low), eave_a.lerp(ridge_a, high)
        right_low, right_high = eave_b.lerp(ridge_b, low), eave_b.lerp(ridge_b, high)
        across = (right_low - left_low).length
        columns = max(1, round(across / covering.column)) * (2 if covering.wave > 0.0 else 1)
        v0 = covering.edge + r / covering.rows
        v1 = v0 + (high - low) * rows / covering.rows
        shift = start + r * (0.37 if covering.wave == 0.0 else 0.25) + (left_low - eave_a).dot(ahead) / covering.tile_x
        width = across / covering.tile_x
        if covering.wave > 0.0:                                     # ganze Ziegel, damit Wölbung und Textur zusammenpassen
            width = columns / 2 * covering.column / covering.tile_x
            shift = round(shift * covering.rows) / covering.rows
        drops = [rng.uniform(-ragged, ragged) for _ in range(columns + 1)]
        light = rng.uniform(0.9, 1.08)

        def height(k: int) -> float:
            return lift - (covering.wave if k % 2 == 0 else 0.0)

        for c in range(columns):
            edge = [left_low.lerp(right_low, (c + k) / columns) - climb * drops[c + k] + normal * height(c + k) for k in (0, 1)]
            top = [left_high.lerp(right_high, (c + k) / columns) + normal * 0.006 for k in (0, 1)]
            u = [shift + width * (c + k) / columns for k in (0, 1)]
            part.face([edge[0], edge[1], top[1], top[0]], [(u[0], v0), (u[1], v0), (u[1], v1), (u[0], v1)], covering.material, (light,) * 3)
            under = [p - normal * height(c + k) for k, p in enumerate(edge)]
            part.face([under[0], under[1], edge[1], edge[0]], [(u[0], v0 + 0.012), (u[1], v0 + 0.012), (u[1], v0 + 0.024), (u[0], v0 + 0.024)],
                      covering.material, (0.6, 0.55, 0.5))
        for end, end_top, flip in ((left_low, left_high, False), (right_low, right_high, True)):    # Stirnseiten am Dachrand
            triangle = [end, end + normal * (lift - covering.wave), end_top + normal * 0.006]
            part.face(list(reversed(triangle)) if flip else triangle, [(0.02, v0), (0.03, v0), (0.03, v0 + 0.05)], covering.material, (0.7, 0.65, 0.6))
    back = [eave_a, ridge_a, ridge_b, eave_b] if (ridge_b - ridge_a).length > 0.01 else [eave_a, ridge_a, eave_b]
    part.face(back, [((p - eave_a).dot(ahead) / ms.PLANK_TILE + 0.04, (p - eave_a).dot(climb) / ms.PLANK_TILE) for p in back], "planks", (0.62, 0.56, 0.5))
