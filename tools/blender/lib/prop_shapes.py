# Formen für kleine Gegenstände (läuft IN Blender): gewölbte Flächen, Dauben, Farbe auf Blech, Strohhalme.
# Baut auf house_shapes.py, camp_shapes.py und model_shapes.py auf. Beispiel: tools/blender/props/make_storage_props.py.

import math
import random

import building_shapes as bs
import camp_shapes as cs
import house_shapes as hs
import model_export as mx
import model_shapes as ms
from house_shapes import UP, WARM, Wood
from mathutils import Matrix, Vector

AREA: str = "props"
NONE: Matrix = Matrix()
STRAW: ms.Color = (1.0, 1.0, 1.0)
METAL_GREEN: ms.Color = hs.paint(0.42, 0.47, 0.25)      # gestrichenes Blech: ms.LACQUERED
# So viel feiner als angegeben werden runde Formen: glatte Umrisse statt Ecken (E-118).
ROUND: int = 2
SHARP: float = math.radians(50)       # stärkere Knicke sind echte Kanten
ROUND_FROM: float = 0.0004             # Wölbungen unter 0,4 mm lohnen keine zusätzlichen Dreiecke
METAL_BLUE: ms.Color = hs.paint(0.29, 0.43, 0.51)

ms.LACQUERED += [METAL_GREEN, METAL_BLUE]


def at(x: float, y: float, z: float) -> Matrix:
    return Matrix.Translation((x, y, z))


def finish(stage: bs.Stage, area: str = AREA) -> None:
    stage.build()
    mx.export_model(stage.name, area)


def _between(before: Vector, a: Vector, b: Vector, after: Vector) -> Vector:
    """Punkt mitten zwischen a und b auf einer weichen Kurve. An einer echten Kante (Knick über 50 Grad) bleibt es gerade."""
    way = b - a
    if way.length < 1e-5:
        return a.copy()

    def lift(outer: Vector, inner: Vector, direction: Vector) -> Vector:
        step = inner - outer
        if step.length < 1e-5 or step.angle(direction) > SHARP:
            return Vector((0, 0, 0))
        slope = (step.normalized() + direction.normalized()).normalized() * way.length
        # Neben einer kurzen Fase bleibt eine lange Strecke fast gerade, sonst bekäme jede Dose einen Bauch.
        return (slope - direction) / 8 * min(1.0, step.length / way.length) ** 2
    return (a + b) / 2 + lift(before, a, way) + lift(after, b, -way)


def _halved(line: list[Vector], closed: bool) -> list[Vector]:
    """Die Punkte und dazwischen je ein neuer auf der weichen Kurve."""
    count, result = len(line), []
    for j in range(count if closed else count - 1):
        before = line[j - 1] if closed or j > 0 else line[0]
        after = line[(j + 2) % count] if closed else line[min(j + 2, count - 1)]
        result += [line[j], _between(before, line[j], line[(j + 1) % count], after)]
    return result if closed else result + [line[-1]]


def finer(rows: list[list[Vector]], closed: bool) -> tuple[list[list[Vector]], int, int]:
    """Verdoppelt Reihen und Spalten, aber nur in der Richtung, in der die Fläche wirklich rund ist.
    Ergibt die neuen Reihen und wie viel feiner sie sind (Reihen, Spalten: 1 oder 2)."""
    def is_round(lines: list[list[Vector]], ring: bool) -> bool:
        size = len(lines[0])
        return any((new[2 * j + 1] - (line[j] + line[(j + 1) % size]) / 2).length > ROUND_FROM
                   for line in lines for new in [_halved(line, ring)] for j in range(size if ring else size - 1))
    along = across = 1
    if len(rows[0]) < 24 and is_round(rows, closed):        # ab 24 Spalten schon fein genug
        rows, across = [_halved(row, closed) for row in rows], 2
    columns = [list(column) for column in zip(*rows)]
    if len(rows) > 2 and is_round(columns, False):
        rows, along = [list(row) for row in zip(*[_halved(column, False) for column in columns])], 2
    return rows, along, across


def surface(part: ms.Part, rows: list[list[Vector]], material: str, tile: float = 1.0, color: ms.Color = ms.WHITE, closed: bool = False,
            flip: bool = False, shade=None, fine: bool = True) -> None:
    """Fläche durch Punktreihen (alle gleich lang). closed: letzte Spalte schliesst an die erste an. flip: andere Seite sichtbar.
    material: Name oder «@farbe» für eine Palettenfarbe. shade(i, j): Helligkeit in Reihe i, Spalte j.
    fine: runde Verläufe feiner unterteilen (Knicke bleiben)."""
    count = len(rows[0])
    if fine and len(rows) * count <= 400:
        rows, along_step, step = finer([[Vector(p) for p in row] for row in rows], closed)
        if shade:
            coarse = shade

            def shade(i: int, j: int) -> float:
                return (coarse(i // along_step, j // step) + coarse(-(-i // along_step), -(-j // step) % count)) / 2
    material = ms.tinted(color) if material == "tinted" else material
    swatch = material[1:] if material.startswith("@") else ""
    columns = len(rows[0])
    along = [0.0]
    for i in range(1, len(rows)):
        along.append(along[-1] + max((rows[i][j] - rows[i - 1][j]).length for j in range(columns)) / tile)
    across = [0.0]
    for j in range(1, columns + 1):
        across.append(across[-1] + max((row[j % columns] - row[j - 1]).length for row in rows) / tile)
    for i in range(len(rows) - 1):
        for j in range(columns if closed else columns - 1):
            n = (j + 1) % columns
            spots = [(i, j, j), (i, n, j + 1), (i + 1, n, j + 1), (i + 1, j, j)]
            points = [rows[a][b] for a, b, _c in spots]
            keep = [k for k in range(4) if (points[k] - points[k - 1]).length > 0.0005]
            if len(keep) < 3:
                continue
            spots = [spots[k] for k in keep]
            if flip:
                spots.reverse()
            light = [shade(a, b) if shade else 1.0 for a, b, _c in spots]
            uvs = [mx.swatch_uv(swatch)] * len(spots) if swatch else [(across[c], along[a]) for a, _b, c in spots]
            part.face([rows[a][b] for a, b, _c in spots], uvs, mx.PALETTE_MATERIAL_NAME if swatch else material,
                      ms.WHITE if swatch else [tuple(c * v for c in color) for v in light])


def lathe(part: ms.Part, frame: Matrix, rows: list[tuple[float, float]], material: str, sides: int = 12, tile: float = 1.0,
          color: ms.Color = ms.WHITE, flip: bool = False) -> None:
    """Drehkörper um Z; rows: (Radius, Höhe) von unten nach oben. flip: Innenseite."""
    sides *= ROUND
    rings = [[frame @ Vector((math.cos(k / sides * math.tau) * r, math.sin(k / sides * math.tau) * r, z)) for k in range(sides)] for r, z in rows]
    surface(part, rings, material, tile, color, closed=True, flip=flip)


def disc(part: ms.Part, frame: Matrix, radius: float, material: str, sides: int = 12, tile: float = 1.0, color: ms.Color = ms.WHITE) -> None:
    """Runde Scheibe, schaut nach +Z der Lage."""
    sides *= ROUND
    points = [Vector((math.cos(k / sides * math.tau) * radius, math.sin(k / sides * math.tau) * radius, 0)) for k in range(sides)]
    material = ms.tinted(color) if material == "tinted" else material
    if material.startswith("@"):
        part.face([frame @ p for p in points], [mx.swatch_uv(material[1:])] * sides, mx.PALETTE_MATERIAL_NAME)
    else:
        part.face([frame @ p for p in points], [(p.x / tile, p.y / tile) for p in points], material, color)


def recolor(part: ms.Part, source: ms.Part, color: ms.Color, material: str = "", tile: float = 0.8) -> None:
    """Übernimmt Formen eines anderen Teils mit einer freien Farbe (gestrichenes Blech, Leder, Stoff)."""
    material = ms.tinted(color) if material in ("", "tinted") else material
    for corners in source.faces:
        points = [source.points[i] for i in corners]
        normal = (points[1] - points[0]).cross(points[-1] - points[0])
        axis = max(range(3), key=lambda i: abs(normal[i]))
        a, b = [i for i in range(3) if i != axis]
        part.face(points, [(p[a] / tile, p[b] / tile) for p in points], material, color)


def painted_box(part: ms.Part, size: tuple[float, float, float], frame: Matrix, color: ms.Color, material: str = "") -> None:
    source = ms.Part()
    hs.box(source, size, frame, WARM, random.Random(1), "eisen")
    recolor(part, source, color, material)


def painted_tube(part: ms.Part, points: list, radius: float, color: ms.Color, sides: int = 6, material: str = "") -> None:
    source = ms.Part()
    points = [Vector(p) for p in points]
    ms.tube(source, points, [radius] * len(points), sides * ROUND if radius > 0.004 else sides, "x", caps=("x", "x"))
    recolor(part, source, color, material)


def hoop(part: ms.Part, frame: Matrix, radius: float, z: float, width: float = 0.045, sides: int = 14, slope: float = 0.0, swatch: str = "eisen") -> None:
    """Eisenreifen um ein Fass."""
    lathe(part, frame, [(radius, z - width / 2), (radius + 0.007, z - width / 2 + 0.002), (radius + slope + 0.007, z + width / 2 - 0.002), (radius + slope, z + width / 2)],
          "@" + swatch, sides)


def shape(part: ms.Part, frame: Matrix, outline: list[tuple[float, float]], thickness: float, material: str, color: ms.Color = ms.WHITE, tile: float = 1.2,
          back: bool = True, lying: bool = False) -> None:
    """Flache Form aus einem Umriss (x, z gegen den Uhrzeigersinn, von vorne gesehen), schaut nach −Y der Lage. Muss nicht konvex sein.
    material: Name oder «@farbe». lying: Maserung waagrecht statt senkrecht."""
    material = ms.tinted(color) if material == "tinted" else material
    swatch = material[1:] if material.startswith("@") else ""

    def add(points: list[Vector], flat: list[tuple[float, float]], light: float) -> None:
        part.face([frame @ p for p in points], [mx.swatch_uv(swatch)] * len(points) if swatch else [((z + 0.41) / tile, x / tile) if lying else (x / tile, z / tile) for x, z in flat],
                  mx.PALETTE_MATERIAL_NAME if swatch else material, ms.WHITE if swatch else tuple(c * light for c in color))
    for a, b, c in _triangles(outline):
        corners = [outline[a], outline[b], outline[c]]
        add([Vector((x, -thickness / 2, z)) for x, z in corners], corners, 1.0)
        if back:
            add([Vector((x, thickness / 2, z)) for x, z in reversed(corners)], corners[::-1], 0.8)
    if back:
        for (x0, z0), (x1, z1) in zip(outline, outline[1:] + outline[:1]):
            add([Vector((x0, thickness / 2, z0)), Vector((x1, thickness / 2, z1)), Vector((x1, -thickness / 2, z1)), Vector((x0, -thickness / 2, z0))],
                [(0, z0), (0, z1), (thickness, z1), (thickness, z0)], 0.72)


def _triangles(outline: list[tuple[float, float]]) -> list[tuple[int, int, int]]:
    """Zerlegt einen Umriss in Dreiecke (Ohren abschneiden)."""
    def turn(a: int, b: int, c: int) -> float:
        (ax, ay), (bx, by), (cx, cy) = outline[a], outline[b], outline[c]
        return (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
    left, result = list(range(len(outline))), []
    while len(left) > 3:
        for k in range(len(left)):
            a, b, c = left[k - 1], left[k], left[(k + 1) % len(left)]
            if turn(a, b, c) > 0 and not any(turn(a, b, p) >= 0 and turn(b, c, p) >= 0 and turn(c, a, p) >= 0 for p in left if p not in (a, b, c)):
                result.append((a, b, c))
                left.pop(k)
                break
        else:
            break
    return result + [tuple(left[:3])]


def straw_bale(part: ms.Part, size: tuple[float, float, float], frame: Matrix, rng: random.Random, cords: tuple[float, ...] = (-0.22, 0.22), wisps: int = 26) -> None:
    """Strohballen mit Schnüren und abstehenden Halmen; frame = Mitte der Unterseite."""
    half = Vector((size[0] / 2, size[1] / 2, size[2] / 2))
    corners = 4
    rows = []
    for i in range(6):                          # Querschnitte entlang X, an den Schnüren eingezogen
        x = -1 + 2 * i / 5
        tight = 0.965 if i in (1, 4) else 1.0
        ring = []
        for k in range(corners):
            for t in (0.12, 0.5, 0.88):
                a, b = [((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))][k]
                y, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                ring.append(frame @ Vector((x * half.x * (1 if 0 < i < 5 else 0.98), y * half.y * tight * rng.uniform(0.985, 1.0), half.z + z * half.z * tight * rng.uniform(0.985, 1.0))))
        rows.append(ring)
    source = ms.Part()
    surface(source, rows, "straw", 0.9, closed=True)
    for corners_ in source.faces:               # Halme liegen quer über die langen Seiten
        part.face([source.points[i] for i in corners_], [(source.uvs[i][1], source.uvs[i][0]) for i in corners_], "straw", STRAW)
    for row, flip in ((rows[0], True), (rows[-1], False)):
        points = row if not flip else row[::-1]
        inverse = frame.inverted()
        part.face(points, [((inverse @ p).y / 0.9, (inverse @ p).z / 0.9) for p in points], "straw", STRAW)
    for x in cords:
        s = 1.0
        points = [(-s, 0.1), (-s, 1.9), (-s * 0.9, 2.02), (s * 0.9, 2.02), (s, 1.9), (s, 0.1)]
        cs.rope(part, [frame @ Vector((x * size[0], y * (half.y + 0.004), z * half.z)) for y, z in points], 0.009, 4)
    for _ in range(wisps):
        side = rng.randrange(4)
        x, z = rng.uniform(-0.95, 0.95) * half.x, rng.uniform(0.1, 1.95) * half.z
        spot = [Vector((x, half.y, z)), Vector((x, -half.y, z)), Vector((x, rng.uniform(-0.9, 0.9) * half.y, 2 * half.z)),
                Vector((rng.choice((-1, 1)) * half.x, rng.uniform(-0.9, 0.9) * half.y, z))][side]
        outward = [Vector((0, 1, 0)), Vector((0, -1, 0)), UP, Vector((math.copysign(1, spot.x), 0, 0))][side]
        tip = spot + (outward * 0.8 + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized() * rng.uniform(0.05, 0.10)
        wide = (tip - spot).cross(outward).normalized() * 0.006
        for order in (1, -1):
            part.face([frame @ p for p in (spot - wide, spot + wide, tip)[::order]], [(0.2, 0.2), (0.22, 0.2), (0.21, 0.35)], "straw", (1.1, 1.05, 0.9))


def leather(part: ms.Part, points: list, width: float, across: Vector, color: ms.Color = hs.paint(0.36, 0.23, 0.15)) -> None:
    """Lederriemen entlang einer Linie, beidseitig sichtbar."""
    points = [Vector(p) for p in points]
    side = across.normalized() * width / 2
    rows = [[p - side, p + side] for p in points]
    surface(part, rows, "leather", 0.3, color)
    surface(part, rows, "leather", 0.3, tuple(c * 0.8 for c in color), flip=True)


def bell(part: ms.Part, top: Vector, size: float) -> None:
    """Kuhglocke an einem Lederriemen; size = Höhe der Glocke."""
    for side in (-1, 1):
        leather(part, [top + Vector((0, side * 0.045, 0.02)), top + Vector((0, side * 0.045, -0.12)), top + Vector((0, side * 0.012, -0.20))], 0.045 + size * 0.08, hs.SIDEWAYS)
    hs.box(part, (0.05 + size * 0.08, 0.008, 0.035), at(top.x, top.y + 0.050, top.z - 0.06), WARM, random.Random(1), "messing")
    spot = Matrix.Translation(top - UP * 0.21) @ Matrix.Diagonal((1.0, 0.86, 1.0, 1.0))
    r = size * 0.5
    bronze = hs.paint(0.62, 0.47, 0.26)
    lathe(part, spot, [(r * 1.10, -size), (r * 1.14, -size * 0.97), (r * 0.98, -size * 0.84), (r * 0.88, -size * 0.45), (r * 0.72, -size * 0.16), (r * 0.35, -0.01), (0.0, 0.0)], "tinted", 12, 0.6, bronze)
    lathe(part, spot, [(r * 1.10, -size), (r * 0.8, -size * 0.6)], "@holz_dunkel", 12, flip=True)
    hs.ball(part, top - UP * (0.21 + size * 1.0), (r * 0.42, r * 0.42, r * 0.42), "eisen", 6, 4)


def small_roof(part: ms.Part, half: tuple[float, float], z: float, rise: float, rng: random.Random, trim: Wood) -> None:
    """Kleines Satteldach, First entlang X, mit Schindeln, Giebelbrettern und Firstbalken. half: halbe Länge, halbe Tiefe."""
    slope = math.hypot(half[1], rise)
    for side in (-1, 1):
        low, high = Vector((0, side * half[1], z)), Vector((0, 0, z + rise))
        up = (high - low).normalized()
        normal = Vector((0, side * rise, half[1])).normalized()
        rows = max(3, round(slope / 0.13))
        for r in range(rows):
            a, b = low + up * (slope * r / rows - 0.02), low + up * (slope * (r + 1) / rows)
            lift, base = normal * 0.045, normal * 0.018
            corners = [a + lift - Vector((side * half[0], 0, 0)), a + lift + Vector((side * half[0], 0, 0)), b + base + Vector((side * half[0], 0, 0)), b + base - Vector((side * half[0], 0, 0))]
            corners = [corners[1], corners[0], corners[3], corners[2]]
            v = (r % 7) / 7 + 0.115
            shift = rng.random()
            part.face(corners, [(shift, v), (shift + 2 * half[0] / 1.3, v), (shift + 2 * half[0] / 1.3, v + 0.14), (shift, v + 0.14)], "shingles")
            edge = [corners[1], corners[0], corners[0] - lift * 0.9, corners[1] - lift * 0.9]
            part.face(edge, [(0, v), (0.4, v), (0.4, v + 0.02), (0, v + 0.02)], "shingles", (0.55, 0.55, 0.55))
        hs.box(part, (2 * half[0] - 0.02, slope, 0.022), Matrix.Translation((low + high) / 2) @ Matrix((Vector((1, 0, 0)), up, Vector((1, 0, 0)).cross(up))).transposed().to_4x4(), WARM, rng)
        for x in (-1, 1):
            a = low + Vector((x * (half[0] + 0.012), 0, -0.01)) - up * 0.03
            hs.wood_beam(part, NONE, a, high + Vector((x * (half[0] + 0.012), 0, -0.01)), (0.10, 0.026), trim, rng, Vector((1, 0, 0)), 0.006, 1)
    hs.wood_beam(part, NONE, (-half[0] - 0.05, 0, z + rise + 0.045), (half[0] + 0.05, 0, z + rise + 0.045), (0.09, 0.075), WARM, rng, UP, 0.018, 1)
    for x in (-0.62, 0.62):
        hs.box(part, (0.045, 0.105, 0.012), at(x * half[0], 0, z + rise + 0.088), WARM, rng, "eisen")
