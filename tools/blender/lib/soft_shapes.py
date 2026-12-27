# Weiche Formen (läuft IN Blender): Polster, Kissen, Stoffbahnen, Decken, Kleider und Sitzsäcke (E-119).
# Statt harter Quader haben sie runde Kanten, Wölbung, Nähte und Falten. Verwendet von heim_shapes.py.
# «cloth» ist überall ein house_shapes.Wood (Material und Farbe des Stoffs), «frame» die Lage; Masse in Metern.

import math
import random
from typing import Callable

import model_shapes as ms
from mathutils import Matrix, Vector

UP: Vector = Vector((0, 0, 1))
TILE: float = 1.2           # So viele Meter Stoff zeigt die Textur


def _shade(cloth, light: float) -> ms.Color:
    return tuple(c * light for c in cloth.color)


def surface(part: ms.Part, grid: list[list[Vector]], cloth, light: Callable[[int, int], float] | None = None, back: bool = False, scale: float = TILE) -> None:
    """Fläche aus Reihen von Punkten; die Stoffstruktur läuft der Fläche nach. back: auch von hinten sichtbar."""
    rows, columns = len(grid), len(grid[0])
    u = [[0.0] * columns for _ in range(rows)]
    v = [[0.0] * columns for _ in range(rows)]
    for i in range(rows):
        for k in range(columns):
            u[i][k] = u[i][k - 1] + (grid[i][k] - grid[i][k - 1]).length / scale if k else 0.0
            v[i][k] = v[i - 1][k] + (grid[i][k] - grid[i - 1][k]).length / scale if i else 0.0
    for i in range(rows - 1):
        for k in range(columns - 1):
            corners = [(i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)]
            points = [grid[a][b] for a, b in corners]
            keep = [n for n in range(4) if (points[n] - points[n - 1]).length > 1e-5]
            if len(keep) < 3:
                continue
            uvs = [(u[a][b], v[a][b]) for a, b in corners]
            colors = [_shade(cloth, light(a, b) if light else 1.0) for a, b in corners]
            for order in (keep, keep[::-1]) if back else (keep,):
                part.face([points[n] for n in order], [uvs[n] for n in order], cloth.material, [colors[n] for n in order])


def cushion(part: ms.Part, size, frame: Matrix, cloth, rng: random.Random, puff: float = 0.10, round_edge: float = 0.45, seam: bool = True) -> None:
    """Polster: Quader mit runden Kanten, der sich in der Mitte wölbt. frame: Lage der Mitte.
    puff: Wölbung als Anteil der Dicke. round_edge: Rundung als Anteil der halben Dicke. seam: Naht mit Keder rundum."""
    half = [value / 2 for value in size]
    thin = min(range(3), key=lambda i: size[i])
    radius = max(half[thin] * round_edge, 0.004)
    bulge = size[thin] * puff
    phase = [rng.uniform(0, math.tau) for _ in range(4)]

    def shaped(p: Vector) -> Vector:
        inner = Vector([min(max(p[i], -half[i] + radius), half[i] - radius) for i in range(3)])
        out = p - inner
        q = inner + (out.normalized() * radius if out.length > 1e-9 else out)
        rel = [p[i] / half[i] for i in range(3)]
        for i in range(3):
            j, k = (i + 1) % 3, (i + 2) % 3
            q[i] += rel[i] * bulge * (1 - rel[j] ** 2) * (1 - rel[k] ** 2) * (1.0 if i == thin else 0.45)
        a, b = (n for n in range(3) if n != thin)
        q[thin] += bulge * 0.12 * (math.sin(p[a] * 19 + phase[0]) * math.sin(p[b] * 13 + phase[1]) + 0.6 * math.sin(p[a] * 31 + p[b] * 23 + phase[2]))
        return q

    def stops(i: int) -> list[float]:
        core = half[i] - radius
        middle = [core * s for s in ((-0.5, 0.0, 0.5) if half[i] > 0.22 else (0.0,))] if core > radius * 0.5 else []
        return [-half[i], -half[i] + radius * 0.42, -core] + middle + [core, half[i] - radius * 0.42, half[i]]

    for axis in range(3):
        a, b = (axis + 1) % 3, (axis + 2) % 3
        for sign in (-1, 1):
            grid = []
            for t in stops(b):
                row = []
                for s in stops(a):
                    p = Vector((0, 0, 0))
                    p[axis], p[a], p[b] = sign * half[axis], s, t
                    row.append(frame @ shaped(p))
                grid.append(row if sign > 0 else row[::-1])
            surface(part, grid, cloth)
    if seam and size[thin] > 0.06:                 # Keder an beiden Kanten der grossen Flächen
        a, b = (n for n in range(3) if n != thin)
        for sign in (-1, 1):
            loop = []
            corner = radius * 1.4
            for cx, cy, start in ((1, 1, 0), (-1, 1, 1), (-1, -1, 2), (1, -1, 3)):
                for step in range(3):
                    turn = (start + step / 2) * math.pi / 2
                    p = Vector((0, 0, 0))
                    p[a] = cx * (half[a] - corner) + math.cos(turn) * corner
                    p[b] = cy * (half[b] - corner) + math.sin(turn) * corner
                    p[thin] = sign * (half[thin] - radius * 0.30)
                    p[a] -= cx * radius * 0.26 * abs(math.cos(turn))
                    p[b] -= cy * radius * 0.26 * abs(math.sin(turn))
                    loop.append(frame @ p)
            ms.tube(part, loop + loop[:1], [0.0045] * (len(loop) + 1), 4, cloth.material, tile=TILE, colors=[_shade(cloth, 0.82)] * (len(loop) + 1))


def pillow(part: ms.Part, size, frame: Matrix, cloth, rng: random.Random, crease: float = 0.35) -> None:
    """Kissen: dünne Naht rundum, bauchige Mitte, leicht ausgezogene Ecken. size: Breite, Tiefe, Dicke; frame: Mitte, Dicke entlang Z.
    crease: Tiefe der Knitterfalten an den Ecken."""
    steps = 9
    phase = rng.uniform(0, math.tau)
    for sign in (1, -1):
        grid = []
        for i in range(steps + 1):
            row = []
            for k in range(steps + 1):
                u, v = (math.sin((n / steps - 0.5) * math.pi) for n in (k, i))
                pull = 1.0 - 0.10 * (1 - (u * v) ** 2) * max(abs(u), abs(v)) ** 6
                thick = ((1 - u ** 4) * (1 - v ** 4)) ** 0.55
                fold = 1 - crease * 0.22 * (0.5 + 0.5 * math.sin(math.atan2(v, u) * 12 + phase)) * (u * u + v * v) * 0.7
                row.append(frame @ Vector((u * pull * size[0] / 2, v * pull * size[1] / 2, sign * thick * fold * size[2] / 2)))
            grid.append(row if sign > 0 else row[::-1])
        surface(part, grid, cloth)


def _wave(x: float, depth: float, phase: float, folds: float) -> float:
    """Faltenwurf einer hängenden Bahn; oben glatt, nach unten tiefer. x in Metern, depth 0 (oben) bis 1."""
    grown = 0.25 + 0.75 * min(depth * 1.6, 1.0)
    return grown * (math.sin(x * folds + phase) * 0.7 + math.sin(x * folds * 0.53 + phase * 0.53 + depth * 1.3) * 0.3)


def sheet(part: ms.Part, width: float, height: float, frame: Matrix, cloth, amount: float = 0.012, folds: float = 22.0, phase: float = 0.0, thick: float = 0.004,
          fall: float = 0.0) -> None:
    """Hängende Stoffbahn; frame: Mitte der Oberkante, Vorderseite +Y. amount: Tiefe der Falten, folds: Falten pro Meter mal 2π.
    phase = Verschiebung in X mal folds, wenn Bahnen aufeinanderliegen: dann passen die Falten. fall: so viel hängt die äussere Seite (+X) tiefer (Fahne)."""
    columns, rows = max(6, min(round(width * folds / math.tau * 6), 96)), max(4, round(height / 0.16))
    front = []
    for i in range(rows + 1):
        depth = i / rows
        row = []
        for k in range(columns + 1):
            x = -width / 2 + width * k / columns
            hem = fall * (k / columns) ** 2
            row.append(Vector((x, _wave(x, depth, phase, folds) * amount, -height * depth - hem * (0.3 + 0.7 * depth))))
        front.append(row)

    def light(i: int, k: int) -> float:
        return 0.86 + 0.14 * front[i][k].y / max(amount, 1e-4)

    # von oben nach unten und von +X nach −X läuft die Vorderseite (+Y) gegen den Uhrzeigersinn
    surface(part, [[frame @ (p + Vector((0, thick / 2, 0))) for p in row[::-1]] for row in front[::-1]], cloth, lambda i, k: light(rows - i, columns - k))
    surface(part, [[frame @ (p - Vector((0, thick / 2, 0))) for p in row] for row in front[::-1]], cloth, lambda i, k: 1.72 - light(rows - i, k))


def blanket(part: ms.Part, width: float, length: float, frame: Matrix, cloth, rng: random.Random, hang: float = 0.16, thick: float = 0.045) -> None:
    """Bettdecke: liegt gewölbt auf und fällt links und rechts über den Rand. frame: Mitte der Matratzen-Oberseite, Länge entlang Y."""
    phase = [rng.uniform(0, math.tau) for _ in range(5)]
    half = width / 2
    across = [-1.0, -0.72, -0.40, -0.12, 0.0] + [i / 10 for i in range(1, 10)] + [1.0, 1.12, 1.40, 1.72, 2.0]
    rows = max(10, round(length / 0.07))
    grid = []
    for i in range(rows + 1):
        y = -length / 2 + length * i / rows
        edge = min(i, rows - i) / rows * length
        lift = thick * min(1.0, 0.35 + edge / 0.06)
        row = []
        for t in across:
            wrinkle = 0.007 * math.sin(y * 11 + t * 4 + phase[0]) + 0.006 * math.sin(y * 7 - t * 9 + phase[1]) + 0.004 * math.sin(y * 23 + t * 13 + phase[2])
            if 0.0 <= t <= 1.0:
                x, z = (t * 2 - 1) * (half + 0.012), lift + wrinkle + thick * 0.35 * math.sin(math.pi * t)
            else:
                down = -t if t < 0 else t - 1
                side = -1 if t < 0 else 1
                low = hang * (1 + 0.10 * math.sin(y * 5 + phase[3]))
                x = side * (half + 0.012 + 0.012 * math.sin(down * math.pi * 0.5) + 0.012 * down * math.sin(y * 24 + phase[4]))
                z = lift + wrinkle * (1 - down) - low * down
            row.append(frame @ Vector((x, y, z)))
        grid.append(row)
    surface(part, grid, cloth)
    for end, flip in ((0, 1), (rows, -1)):          # Ränder an Kopf- und Fussende schliessen
        rim = grid[end]
        low = [p - (frame.to_3x3() @ UP) * thick * 0.6 for p in rim]
        surface(part, [low, rim] if flip > 0 else [rim, low], cloth, lambda _i, _k: 0.85)


def garment(part: ms.Part, frame: Matrix, cloth, rng: random.Random, width: float = 0.42, height: float = 0.72, deep: float = 0.11, sleeve: float = 0.50) -> None:
    """Hemd oder Jacke am Bügel: Schultern fallen ab, der Saum wirft Falten, die Ärmel hängen. frame: Haken-Ende (Mitte Kragen), Breite entlang X."""
    sides, phase = 28, rng.uniform(0, math.tau)
    rows = [(0.0, 0.15, 0.45), (0.025, 0.24, 0.50), (0.05, 0.55, 0.62), (0.09, 0.92, 0.80), (0.13, 1.0, 0.95), (0.35, 0.93, 1.0), (0.65, 0.95, 1.0), (1.0, 1.02, 1.05)]
    grid = []
    for depth, wide, thick in rows:
        ring = []
        for k in range(sides + 1):
            a = k / sides * math.tau
            fold = 1 + 0.26 * max(depth - 0.12, 0) * math.sin(a * 7 + phase) * abs(math.sin(a))
            ring.append(frame @ Vector((math.cos(a) * width / 2 * wide, math.sin(a) * deep / 2 * thick * fold, -height * depth)))
        grid.append(ring)
    surface(part, [ring for ring in grid[::-1]], cloth, lambda i, _k: 0.80 + 0.20 * min(i / 3, 1.0), back=False)
    surface(part, [ring[::-1] for ring in grid[::-1]], cloth, lambda i, _k: 0.45)
    for side in (-1, 1):
        path = [Vector((side * width * f, 0.006 * math.sin(n * 2 + phase), -height * 0.115 - d * sleeve)) for n, (f, d) in enumerate(((0.40, -0.03), (0.50, 0.05), (0.545, 0.30), (0.55, 0.65), (0.54, 1.0)))]
        radii = [0.050, 0.056, 0.047, 0.041, 0.040]
        ms.tube(part, [frame @ p for p in path], [r * deep / 0.11 for r in radii], 10, cloth.material, tile=TILE, colors=[_shade(cloth, s) for s in (0.95, 1.0, 0.94, 0.96, 0.9)])
    collar = [frame @ Vector((math.cos(k / 12 * math.tau) * width * 0.085, math.sin(k / 12 * math.tau) * deep * 0.26, 0.004)) for k in range(13)]
    ms.tube(part, collar, [0.012] * 13, 5, cloth.material, tile=TILE, colors=[_shade(cloth, 0.88)] * 13)
    for k in range(5):                              # Knopfleiste vorne
        at = frame @ Vector((0, deep / 2 * 1.02, -height * (0.16 + 0.17 * k)))
        out = (frame.to_3x3() @ Vector((0, 1, 0))).normalized()
        ms.tube(part, [at - out * 0.004, at + out * 0.004], [0.007, 0.006], 6, cloth.material, colors=[_shade(cloth, 0.55)] * 2, caps=("", cloth.material))


def beanbag(part: ms.Part, frame: Matrix, cloth, rng: random.Random, width: float = 0.88, height: float = 0.78) -> None:
    """Sitzsack: schwerer Tropfen mit Sitzmulde vorne (+Y), Nähten und Falten zum Zipfel hin."""
    sides, phase = 36, rng.uniform(0, math.tau)
    profile = [(0.0, 0.0), (0.62, 0.0), (0.88, 0.035), (0.99, 0.13), (1.0, 0.24), (0.95, 0.37), (0.84, 0.50), (0.68, 0.64), (0.49, 0.77), (0.29, 0.88), (0.13, 0.95), (0.07, 1.0), (0.0, 1.01)]
    grid = []
    for radius, level in profile:
        ring = []
        for k in range(sides + 1):
            a = k / sides * math.tau
            facing = math.sin(a)                                       # 1 = vorne
            wrinkle = 1 + 0.05 * math.sin(a * 9 + phase + level * 3) * max(level - 0.35, 0) * 2 + 0.018 * math.sin(a * 5 + phase * 2 + level * 11)
            seam = 1 - 0.022 * math.exp(-((math.sin(a * 3 + 0.5)) / 0.12) ** 2) * (level > 0.05)
            r = radius * width / 2 * wrinkle * seam
            dent = max(facing, 0.0) ** 1.5 * math.exp(-((level - 0.60) / 0.26) ** 2)
            z = level * height * (1 - 0.30 * dent)
            back = -0.17 * width * max(level - 0.30, 0) ** 1.1 * 1.4
            ring.append(frame @ Vector((math.cos(a) * r, math.sin(a) * r * (1 - 0.32 * dent) + back, z)))
        grid.append(ring)
    surface(part, grid, cloth, lambda i, _k: 0.72 + 0.28 * min(i / 4, 1.0))


def hammock(part: ms.Part, width: float, ends: tuple[Vector, Vector], sag: float, cloths: list) -> None:
    """Hängematte: durchhängendes Tuch mit Streifen zwischen zwei Punkten."""
    a, b = ends
    side = (b - a).cross(UP).normalized()
    along, across = 28, 14
    grid = []
    for i in range(along + 1):
        t = i / along
        wide = width / 2 * (0.30 + 0.70 * math.sin(math.pi * t) ** 0.6)
        middle = a.lerp(b, t) - UP * sag * 4 * t * (1 - t)
        grid.append([middle + side * wide * s + UP * (0.16 * width * abs(s) ** 2.2 + 0.006 * math.sin(s * 14 + t * 5)) for s in (k / across * 2 - 1 for k in range(across + 1))])
    band = 4
    for i in range(0, along, band):
        surface(part, grid[i:i + band + 1], cloths[(i // band) % len(cloths)], back=True)


def fleece(part: ms.Part, half_wide: float, half_long: float, cloth, rng: random.Random) -> None:
    """Fell am Boden: geschwungener Umriss mit vier Läufen, darauf dichte Zotteln."""
    def edge(a: float) -> float:
        legs = max(0.0, math.cos(4 * (a - math.radians(52)) / 1.0) * 0.5 + 0.5) ** 3 if abs(math.sin(a)) > 0.35 else 0.0
        return 0.80 + 0.26 * legs + 0.05 * math.sin(5 * a + 1) + 0.03 * math.sin(11 * a)

    def spot(a: float, r: float) -> Vector:
        return Vector((math.cos(a) * half_wide * edge(a) * r, math.sin(a) * half_long * edge(a) * r, 0.010 + 0.022 * (1 - r ** 4)))
    turns, rings = 64, 6
    grid = [[spot(k / turns * math.tau, 1 - i / rings) for k in range(turns + 1)] for i in range(rings + 1)]
    surface(part, grid, cloth, lambda _i, _k: 0.80)
    for ring in range(13):                         # Zotteln: aussen zuerst, jede liegt über der nächsten
        r = 1.0 - ring / 13.0
        count = max(6, int(120 * r))
        for k in range(count):
            a = (k + rng.uniform(0, 1)) / count * math.tau
            foot = spot(a, max(r - 0.05, 0.0))
            way = Vector((math.cos(a + rng.uniform(-0.7, 0.7)), math.sin(a + rng.uniform(-0.7, 0.7)), 0))
            side = Vector((-way.y, way.x, 0)) * rng.uniform(0.012, 0.020)
            long, lift = rng.uniform(0.07, 0.11), rng.uniform(0.010, 0.024)
            middle, tip = foot + way * long * 0.5 + UP * lift, foot + way * long + UP * (lift * 0.2 - min(foot.z - 0.008, 0.012) * (r > 0.9))
            tone = rng.uniform(0.88, 1.08)
            root, bright = _shade(cloth, tone * 0.72), _shade(cloth, tone)
            for points, tones in (((foot - side, foot + side, middle + side * 0.8, middle - side * 0.8), (root, root, bright, bright)), ((middle - side * 0.8, middle + side * 0.8, tip), (bright, bright, bright))):
                part.face(list(points), [(p.x / TILE, p.y / TILE) for p in points], cloth.material, list(tones))
