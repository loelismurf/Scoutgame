# Bausteine für Pflanzen (läuft IN Blender): Nadelbaum, Laubkrone, Wurzeln, gekreuzte Karten, Moos, Pilze.
# Baut auf model_shapes.py auf (Part, tube, leaf_card). Verwendet von tools/blender/vegetation/make_*.py.

import math
import random
from dataclasses import dataclass

import model_shapes as ms
import plant_growth as pg
from mathutils import Vector

UP: Vector = Vector((0, 0, 1))


def around(angle: float) -> Vector:
    """Waagrechte Richtung zu einem Winkel (Bogenmass)."""
    return Vector((math.cos(angle), math.sin(angle), 0.0))


# ---------------------------------------------------------------------------------------------- Nadelbäume

@dataclass
class Conifer:
    """Masse eines Nadelbaums: Äste in Stockwerken, jeder Ast ist eine gebogene Blattkarte."""
    height: float
    trunk_radius: float         # auf Brusthöhe
    crown_start: float          # unterste Äste
    crown_radius: float         # Länge der untersten Äste
    tiers: int                  # Stockwerke
    boughs_bottom: int          # Äste im untersten Stockwerk
    boughs_top: int
    droop: float                # wie stark die Äste hängen
    cell: str = "fir"           # Feld im Laub-Atlas
    bark_color: ms.Color = ms.WHITE
    root_flare: float = 1.7     # so viel dicker ist der Stamm am Boden
    shade: tuple[float, float] = (0.50, 1.12)
    irregular: float = 0.18     # Unterschiede in der Astlänge
    lean: float = 0.0           # Schwung des Stamms in Metern
    crowding: float = 0.92      # Stockwerke: < 1 unten dichter, > 1 oben dichter
    upright_from: float = 2.0   # ab diesem Anteil der Krone (0–1) bekommt jeder Ast eine zweite, aufrechte Karte


def conifer(part: ms.Part, tree: Conifer, rng: random.Random) -> None:
    height = tree.height

    def trunk(z: float) -> Vector:
        return Vector((tree.lean * math.sin(z / height * math.pi * 1.3), 0.0, z))

    steps = [0.0, 0.35 / 14, 1.2 / 14, 4.0 / 14, 8.0 / 14, 1.0 - 0.6 / height]
    shades = [(0.7, 0.7, 0.65), (1, 1, 1), (1, 1, 1), (0.8, 0.8, 0.8), (0.6, 0.6, 0.6), (0.6, 0.6, 0.6)]
    ms.tube(part, [trunk(s * height) for s in steps],
            [tree.trunk_radius * f for f in (tree.root_flare, 1.15, 1.0, 0.78, 0.36, 0.06)], 9, "bark_fir", tile=1.6, repeat=2,
            colors=[tuple(a * b for a, b in zip(shade, tree.bark_color)) for shade in shades], bumps=0.08, rng=rng)

    def outward(point: Vector) -> Vector:
        return (Vector((point.x, point.y, 0.0)) * 0.55 + UP * 0.75).normalized()

    turn = 0.0
    for tier in range(tree.tiers):
        t = tier / (tree.tiers - 1)
        z = tree.crown_start + (height - 1.0 - tree.crown_start) * (t ** 0.92 if tree.crowding < 1.0 else 1 - (1 - t) ** tree.crowding)
        length = tree.crown_radius * (1.0 - t) ** 0.85 + 0.62
        count = round(tree.boughs_bottom + (tree.boughs_top - tree.boughs_bottom) * t)
        turn += 0.7
        for k in range(count):
            direction = around(turn + (k + rng.uniform(-0.22, 0.22)) / count * math.tau)
            reach = length * rng.uniform(1.0 - tree.irregular, 1.0 + tree.irregular * 0.7)
            path = []
            for s in (0.0, 0.4, 0.75, 1.0):
                rise = reach * (0.16 * s + 0.45 * t * s - tree.droop * s * s)  # oben zeigen die Äste aufwärts
                path.append(trunk(z) + direction * reach * s + UP * rise)
            ms.leaf_card(part, tree.cell, path, direction.cross(UP), reach * (0.95 + 0.35 * t), outward,
                         sway=(0.0, 0.25 + 0.5 * t), shade=tree.shade, fold=reach * 0.09)
            if t >= tree.upright_from:
                tilted = (direction.cross(UP) * 0.45 + UP * (1 if k % 2 else -1)).normalized()
                ms.leaf_card(part, tree.cell, [path[0], path[2], path[3]], tilted, reach * 0.8, outward,
                             sway=(0.0, 0.25 + 0.5 * t), shade=(tree.shade[0] * 0.85, tree.shade[1] * 0.9))
    for angle in (0.0, math.pi / 2):  # Spitze: zwei gekreuzte Zweige
        top = trunk(height)
        ms.leaf_card(part, tree.cell, [Vector((top.x, top.y, height - 2.0)), top], around(angle), 1.0, outward,
                     sway=(0.6, 0.9), shade=(tree.shade[1] * 0.72, tree.shade[1]))


# ---------------------------------------------------------------------------------------------- Laubbäume

@dataclass
class Blob:
    """Ein Laubballen der Krone: Mitte und halbe Grösse in Metern."""
    center: tuple[float, float, float]
    size: tuple[float, float, float]


def crown(part: ms.Part, cell: str, blobs: list[Blob], card: float, middle: Vector, rng: random.Random,
          density: float = 1.9, shade: tuple[float, float] = (0.50, 1.12)) -> None:
    """Belegt Laubballen mit Blattkarten, die nach aussen schauen. card: Kantenlänge, middle: Mitte der ganzen Krone
    (die Beleuchtung soll über die ganze Krone laufen, nicht über jeden Ballen einzeln)."""
    for blob in blobs:
        center, size = Vector(blob.center), Vector(blob.size)
        surface = 4 * math.pi * ((size.x * size.y + size.x * size.z + size.y * size.z) / 3)
        count = max(round(surface / (card * card) * density), 5)
        for i in range(count):  # gleichmässig verteilt (Fibonacci-Kugel) mit etwas Zufall
            z = 1 - 2 * (i + 0.5) / count
            ring = math.sqrt(1 - z * z)
            out = (around(i * 2.39996 + rng.uniform(-0.3, 0.3)) * ring + UP * z).normalized()
            place = center + Vector((out.x * size.x, out.y * size.y, out.z * size.z))
            place -= out * size.length * rng.uniform(0.0, 0.16)  # verschieden tief, damit keine glatte Kugel entsteht
            facing = (out + Vector((rng.gauss(0, 0.5), rng.gauss(0, 0.5), rng.gauss(0, 0.5) + 0.2))).normalized()
            across = facing.cross(around(rng.uniform(0, math.tau)) + UP * rng.uniform(-1, 1)).normalized()
            along = across.cross(facing)
            size_here = card * rng.uniform(0.75, 1.25)
            light = shade[0] + (shade[1] - shade[0]) * (0.5 + 0.5 * out.z) * rng.uniform(0.9, 1.08)
            normal = ((place - middle).normalized() * 0.5 + out * 0.25 + UP * 0.6).normalized()
            sway = min(0.25 + 0.05 * (place - middle).length, 0.6)
            ms.leaf_card(part, cell, [place - along * size_here / 2, place + along * size_here / 2], across, size_here,
                         lambda _point, n=normal: n, sway=(sway, sway), shade=(light * 0.88, light * 1.06), fold=size_here * 0.16)


def limb(part: ms.Part, start: Vector, end: Vector, radius: float, material: str, sag: float = 0.12,
         color: ms.Color = ms.WHITE, tip: float = 0.3, tile: float = 1.4) -> None:
    """Ast vom Stamm bis in einen Laubballen, leicht gebogen."""
    middle = start.lerp(end, 0.5) - UP * (end - start).length * sag
    dark = tuple(c * 0.75 for c in color)
    ms.tube(part, [start, start.lerp(middle, 0.55) * 0.5 + start.lerp(end, 0.28) * 0.5, middle, end],
            [radius, radius * 0.85, radius * (0.5 + tip / 2), radius * tip], 6, material, tile=tile, colors=[color, color, dark, dark])


def roots(part: ms.Part, radius: float, count: int, length: float, material: str, rng: random.Random,
          color: ms.Color = ms.WHITE, height: float = 0.5) -> None:
    """Wurzelanläufe rund um den Stamm, laufen in den Boden aus."""
    for k in range(count):
        direction = around((k + rng.uniform(-0.25, 0.25)) / count * math.tau)
        bend = around(math.atan2(direction.y, direction.x) + rng.uniform(-0.5, 0.5))
        reach = length * rng.uniform(0.7, 1.15)
        thick = radius * rng.uniform(0.38, 0.55)
        ms.tube(part, [direction * radius * 0.55 + UP * height, direction * radius * 1.05 + UP * height * 0.42,
                       direction * (radius + reach * 0.45) + UP * height * 0.10, direction * radius + bend * reach - UP * 0.12],
                [thick * 0.9, thick, thick * 0.72, thick * 0.25], 6, material, tile=1.2, colors=[color] * 2 + [tuple(c * 0.8 for c in color)] * 2)


# ---------------------------------------------------------------------------------------------- Kleine Pflanzen

def crossed(part: ms.Part, cells: list[str], count: int, side: float, sink: float = 0.03, sway: float = 0.7, turn: float = 0.0,
            shade: tuple[float, float] = (0.72, 1.08), at: Vector = Vector((0, 0, 0)), bend: float = 0.05, painted: bool = False) -> None:
    """Kleine Pflanze; side = Kantenlänge eines Atlas-Feldes in Metern (die Pflanze steht unten bündig).
    Wo plant_growth.TUFTS den Namen kennt, wächst eine Pflanze aus Blättern und Blüten (E-119), sonst entstehen «count» gekreuzte Karten.
    painted: immer Karten (einfache Modelle für Mittel und tiefer)."""
    if not painted and all(cell in pg.TUFTS for cell in cells):
        kinds = list(dict.fromkeys(cells))[:count]
        for i, cell in enumerate(kinds):
            share = count // len(kinds) + (1 if i < count % len(kinds) else 0)
            pg.tuft(part, cell, share, side, sink, sway, turn + i, at + around(turn + i * math.pi) * side * (0.10 if len(kinds) > 1 else 0.0))
        return
    for k in range(count):
        across = around(turn + k / count * math.pi)
        lean = across.cross(UP) * bend * side
        path = [at - UP * sink, at + lean * 0.4 + UP * (side * 0.45 - sink), at + lean + UP * (side - sink)]
        ms.leaf_card(part, cells[k % len(cells)], path, across, side, lambda _point: UP, sway=(0.0, sway), shade=shade, crossed=True)


def moss_strip(part: ms.Part, path: list[Vector], radii: list[float], side: Vector, spread: float, rng: random.Random,
               thick: float = 0.02) -> None:
    """Moospolster auf einem Stamm oder Strunk: gewölbter Streifen, der zur Richtung «side» zeigt (spread in Grad)."""
    steps = 6
    rows = []
    for i, center in enumerate(path):
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        face = (side - along * side.dot(along)).normalized()
        other = along.cross(face)
        width = math.radians(spread) * rng.uniform(0.65, 1.1) * (0.45 if i in (0, len(path) - 1) else 1.0)
        row = []
        for k in range(steps + 1):
            angle = (k / steps - 0.5) * width
            lift = thick * math.cos((k / steps - 0.5) * math.pi) * rng.uniform(0.8, 1.5) - thick * 0.5
            row.append(center + (face * math.cos(angle) + other * math.sin(angle)) * (radii[i] + lift))
        rows.append(row)
    length = 0.0
    for i in range(len(rows) - 1):
        step = (path[i + 1] - path[i]).length
        for k in range(steps):
            u0, u1 = k / steps, (k + 1) / steps
            part.face([rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]],
                      [(u0, length), (u1, length), (u1, length + step), (u0, length + step)], "moss", (0.95, 0.95, 0.95))
        length += step


def cushion(part: ms.Part, at: Vector, radius: float, height: float, rng: random.Random, color: ms.Color = ms.WHITE) -> None:
    """Flaches rundes Moospolster (gewölbte Scheibe)."""
    sides, wobble = 11, [rng.uniform(0.85, 1.12) for _ in range(11)]
    rows = []
    for r, z in ((1.0, 0.0), (0.88, 0.55), (0.55, 0.90)):
        rows.append([at + around(k / sides * math.tau) * radius * r * wobble[k] + UP * height * z for k in range(sides)])
    top = at + UP * height

    def uv(p: Vector) -> tuple[float, float]:
        return p.x / 0.8, p.y / 0.4

    dark = tuple(c * 0.6 for c in color)
    for k in range(sides):
        n = (k + 1) % sides
        for low, high, shade in ((rows[0], rows[1], dark), (rows[1], rows[2], color)):
            corners = [low[k], low[n], high[n], high[k]]
            part.face(corners, [uv(p) for p in corners], "moss", [shade, shade, color, color])
        corners = [rows[2][k], rows[2][n], top]
        part.face(corners, [uv(p) for p in corners], "moss", color)


def shelf_fungus(part: ms.Part, place: Vector, out: Vector, size: float) -> None:
    """Baumpilz: halbe flache Scheibe, oben orange-braun, unten hell."""
    across = out.cross(UP).normalized()
    rim = [place + (across * math.cos(a) + out * math.sin(a)) * size for a in (i / 6 * math.pi for i in range(7))]
    top, low = place + UP * size * 0.35, place - UP * size * 0.12
    for a, b in zip(rim, rim[1:]):
        part.face([top, a, b], [(0.5, 0.5), (0.35, 0.3), (0.65, 0.3)], "wood_end", [(0.72, 0.42, 0.28), (0.95, 0.72, 0.52), (0.95, 0.72, 0.52)])
        part.face([low, b, a], [(0.5, 0.5), (0.65, 0.3), (0.35, 0.3)], "wood_end", (1.2, 1.15, 1.05))


## Helle Farbe für Stiele und Lamellen.
PALE: ms.Color = (1.0, 0.95, 0.85)


def mushroom(part: ms.Part, at: Vector, height: float, cap: float, color: ms.Color, sides: int, stem: float = 0.30) -> None:
    """Pilz mit rundem Hut. height: Höhe bis zum Hutrand, cap: Radius des Huts, stem: Dicke des Stiels als Anteil davon."""
    thick = cap * stem
    under = tuple(c * 0.7 for c in PALE)
    ms.tube(part, [at + UP * height * h for h in (-0.1, 0.12, 0.6, 1.02)], [thick * f for f in (1.25, 1.2, 0.8, 0.75)], sides,
            "smooth", tile=1.0, colors=[tuple(c * 0.75 for c in PALE)] + [PALE] * 3)
    rings = [(0.0, 0.30), (-0.10, 0.97), (0.06, 1.0), (0.32, 0.82), (0.52, 0.50), (0.60, 0.04)]     # (Höhe, Radius) mal cap
    points = [at + UP * (height + cap * z) for z, _r in rings]
    radii = [cap * r for _z, r in rings]
    ms.tube(part, points[:2], radii[:2], sides, "smooth", tile=0.5, colors=[under, PALE])       # Lamellen
    ms.tube(part, points[1:], radii[1:], sides, "wood_end", tile=0.5, colors=[color] * 5)           # Hut


def chanterelle(part: ms.Part, at: Vector, height: float, radius: float, color: ms.Color, rng: random.Random) -> None:
    """Eierschwamm: Trichter mit gewelltem Rand."""
    sides = 18
    rough = [rng.uniform(0.80, 1.24) for _ in range(6)]        # sechs Wellen, dazwischen weich
    wave = [rough[k // 3] + (rough[(k // 3 + 1) % 6] - rough[k // 3]) * (0.0, 0.25, 0.75)[k % 3] for k in range(sides)]
    rows = []
    for h, r, w in ((-0.1, 0.20, 0.0), (0.30, 0.23, 0.1), (0.62, 0.42, 0.4), (0.86, 0.80, 0.9), (0.97, 1.0, 1.0), (1.0, 0.94, 1.0), (0.82, 0.55, 0.5), (0.66, 0.16, 0.2)):
        rows.append([at + around(k / sides * math.tau) * radius * r * (1 + (wave[k] - 1) * w) + UP * height * (h + (wave[k] - 1) * 0.35 * w)
                     for k in range(sides)])
    dark = tuple(c * 0.72 for c in color)
    pale = tuple(min(c * 1.12, 1.0) for c in color)
    shades = [pale, pale, color, color, color, pale, color, dark]
    for i in range(len(rows) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            low, high = shades[i], shades[i + 1]
            if 1 <= i <= 3 and k % 2:                              # Leisten, die am Stiel herablaufen
                low, high = tuple(c * 0.80 for c in low), tuple(c * 0.80 for c in high)
            part.face([rows[i][k], rows[i][n], rows[i + 1][n], rows[i + 1][k]], [(0.45, 0.5), (0.55, 0.5), (0.55, 0.6), (0.45, 0.6)], "smooth", [low, low, high, high])
    part.face(rows[-1], [(0.5, 0.5)] * sides, "smooth", dark)
