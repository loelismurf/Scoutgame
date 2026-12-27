# Gebackenes, Obst und gebundener Stoff mit Farbe pro Punkt (läuft IN Blender, E-120): Apfel, Brot, Zopf, Guetzli, Stoffrolle, Halstuch.
# Verwendet von items/make_goods.py und items/make_gear.py. Masse in Metern, Pivot unten in der Mitte.

import math
import random

import item_plans as plans
import model_shapes as ms
from house_shapes import paint
from mathutils import Matrix, Vector

DARK_CRUST, CRUST, CRUMB, FLOUR = paint(0.40, 0.20, 0.08), paint(0.66, 0.38, 0.15), paint(0.90, 0.76, 0.52), paint(0.93, 0.88, 0.78)
UP = Vector((0, 0, 1))


def mix(a: ms.Color, b: ms.Color, t: float) -> ms.Color:
    t = min(max(t, 0.0), 1.0)
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def scaled(color: ms.Color, light: float) -> ms.Color:
    return tuple(c * light for c in color)


class Waves:
    """Weiches Rauschen aus wenigen Wellen, Werte etwa −1 bis 1; size: Grösse der Flecken in Metern."""

    def __init__(self, seed: str, size: float) -> None:
        rng = random.Random(seed)
        self.waves = [(Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))) * (2.6 / size), rng.uniform(0, math.tau)) for _ in range(7)]

    def at(self, p: Vector) -> float:
        return sum(math.sin(p.dot(way) + shift) for way, shift in self.waves) / 3.2


def apple(part: ms.Part) -> None:
    red, dark, yellow, green = paint(0.68, 0.10, 0.09), paint(0.46, 0.05, 0.07), paint(0.86, 0.62, 0.22), paint(0.52, 0.50, 0.20)
    profile = [(0.0, (0.0005, 0.006)), (0.08, (0.010, 0.0015)), (0.18, (0.022, 0.003)), (0.32, (0.0345, 0.018)), (0.50, (0.0400, 0.041)), (0.66, (0.0365, 0.060)), (0.79, (0.0245, 0.0715)), (0.88, (0.0130, 0.0705)), (0.95, (0.0050, 0.0640)),
               (1.0, (0.0005, 0.0600))]
    flecks, turns, steps = Waves("apfel", 0.030), 40, 26
    grid, colors = [], []
    for i in range(steps + 1):
        t = i / steps
        r, z = plans.curve([(at, *spot) for at, spot in profile], t)
        row, tones = [], []
        for k in range(turns):
            a = k / turns * math.tau
            lobe = 1 + 0.030 * math.cos(5 * a) * (1 - t) + 0.018 * math.cos(2 * a + 1) * t
            p = Vector((math.cos(a) * r * lobe, math.sin(a) * r * lobe, z + 0.0016 * math.cos(5 * a) * max(0.25 - t, 0) * 4 * (t > 0.05)))
            row.append(p)
            sunny = 0.5 + 0.5 * math.cos(a - 0.8)               # die Sonnenseite ist rot, die andere gelb
            streak = 0.5 + 0.5 * math.sin(a * 23 + 2.5 * flecks.at(p))
            tone = mix(mix(yellow, red, 0.30 + 1.25 * sunny + 0.35 * flecks.at(p)), dark, 0.40 * streak * sunny)
            tones.append(scaled(mix(tone, green, (t - 0.86) / 0.10 if t > 0.5 else (0.10 - t) / 0.10), 1.0 if t < 0.9 else 1.0 - 4.0 * (t - 0.9)))
        grid.append(row)
        colors.append(tones)
    ms.painted_grid(part, grid, colors, "smooth", True)


def loaf(part: ms.Part) -> None:
    """Rundlicher Laib mit drei aufgerissenen Einschnitten und Mehlstaub."""
    bumps, dust, turns, steps = Waves("brot", 0.05), Waves("mehl", 0.016), 44, 40
    grid, colors = [], []
    for i in range(steps + 1):
        t = -math.cos(i / steps * math.pi)
        r = max(math.sqrt(max(1 - abs(t) ** 2.5, 0)), 0.004)
        row, tones = [], []
        for k in range(turns):
            a = k / turns * math.tau
            lift = max(math.sin(a), -0.20 - 0.05 * abs(math.cos(a)))
            p = Vector((math.cos(a) * 0.076 * r, t * 0.125, 0.017 + lift * 0.082 * r))
            out = Vector((math.cos(a), t * 0.6, max(math.sin(a), 0.0))).normalized()
            cut = 9.0
            for y in (-0.062, 0.0, 0.062):
                cut = min(cut, abs(p.y - y - p.x * 0.45) / (0.0115 * max(1 - (p.x / 0.066) ** 2, 0.02)))
            opened = max(1 - cut, 0.0) if lift > 0.35 else 0.0
            ear = math.exp(-((cut - 1.25) / 0.35) ** 2) if lift > 0.35 else 0.0
            row.append(p + out * (0.0028 * bumps.at(p) - 0.0075 * opened ** 0.7 + 0.0035 * ear))
            tone = mix(mix(CRUMB, CRUST, 0.45 + 0.8 * lift), DARK_CRUST, 0.55 * max(lift, 0) ** 2 + 0.22 * bumps.at(p) + 0.45 * ear)
            tone = mix(tone, FLOUR, 0.55 * max(dust.at(p), 0) * max(lift, 0))
            tones.append(mix(tone, CRUMB, 1.6 * opened))
        grid.append(row[::-1])
        colors.append(tones[::-1])
    ms.painted_grid(part, grid, colors, "plaster", True, tile=0.3)


def braid(part: ms.Part) -> None:
    """Zopf aus drei wirklich verflochtenen Strängen, glänzend mit Ei bestrichen."""
    pale, golden, brown = paint(0.90, 0.68, 0.34), paint(0.74, 0.42, 0.12), paint(0.46, 0.20, 0.06)
    long, turns, steps, sides = 0.150, 2.6, 60, 14
    patches = Waves("zopf", 0.04)

    def middle(strand: int, t: float) -> Vector:
        wide = 0.30 + 0.70 * max(1 - abs(t) ** 3.0, 0.0) ** 0.7
        phase = t * turns * math.pi + strand * math.tau / 3
        return Vector((math.sin(phase) * 0.030 * wide, t * long * (1 - 0.03 * abs(t)), 0.030 * (0.55 + 0.45 * wide) + math.sin(2 * phase) * 0.0125 * wide))
    for strand in range(3):
        grid, colors = [], []
        for i in range(steps + 1):
            t = -1 + 2 * i / steps
            here, way = middle(strand, t), (middle(strand, min(t + 0.01, 1.0)) - middle(strand, max(t - 0.01, -1.0))).normalized()
            across = way.cross(UP).normalized()
            over = across.cross(way)
            thick = 0.0235 * (0.42 + 0.58 * max(1 - abs(t) ** 3.0, 0.0) ** 0.6) * (0.05 if i in (0, steps) else 1.0)
            row, tones = [], []
            for k in range(sides):
                a = k / sides * math.tau
                p = here + across * math.cos(a) * thick * 1.12 + over * math.sin(a) * thick * 0.92
                p.z = max(p.z, 0.0015 + 0.002 * abs(math.cos(a)))
                row.append(p)
                high = (p.z - 0.018) / 0.034
                tones.append(mix(mix(pale, golden, 0.2 + 1.4 * high), brown, 1.15 * (high - 0.62) + 0.25 * patches.at(p)))
            grid.append(row[::-1])
            colors.append(tones[::-1])
        ms.painted_grid(part, grid, colors, "smooth", True, tile=0.3)


def cookie(part: ms.Part, frame: Matrix, seed: int) -> None:
    """Guetzli mit Rissen, dunklerem Rand und Schokoladestücken."""
    rng = random.Random(seed)
    edge, bumps = Waves(f"rand{seed}", 0.030), Waves(f"risse{seed}", 0.012)
    chips = [(math.cos(a) * r, math.sin(a) * r, rng.uniform(0.0032, 0.0050)) for a, r in ((k * 2.4 + rng.uniform(-0.4, 0.4), 0.029 * math.sqrt((k + 0.5) / 9)) for k in range(9))]
    dough, brown, chocolate = paint(0.82, 0.60, 0.33), paint(0.52, 0.29, 0.11), paint(0.20, 0.10, 0.06)
    grid, colors, turns = [], [], 36
    for i in range(18):
        t = i / 17                                              # 0 unten in der Mitte, 0.35 Rand, 1 oben in der Mitte
        r = t / 0.35 if t < 0.35 else (1 - t) / 0.65
        row, tones = [], []
        for k in range(turns):
            a = k / turns * math.tau
            x, y = math.cos(a) * 0.036 * max(r, 0.004), math.sin(a) * 0.036 * max(r, 0.004)
            flat = Vector((x, y, 0))
            grow = 1 + 0.05 * edge.at(Vector((math.cos(a), math.sin(a), 0)) * 0.036)
            top = t >= 0.35
            z = 0.0085 * math.sqrt(max(1 - r ** 3.2, 0)) if top else -0.0045 * math.sqrt(max(1 - r ** 6, 0))
            crack = max(0.0, 1 - abs(bumps.at(flat)) * 5) if top else 0.0
            chip = max((1 - math.hypot(x - cx, y - cy) / size for cx, cy, size in chips), default=0.0) if top else 0.0
            z += (0.0010 * bumps.at(flat) - 0.0016 * crack) * (1 - r ** 4) + (0.0026 * min(chip * 2.2, 1.0) if chip > 0 else 0.0)
            row.append(frame @ Vector((x * grow, y * grow, z)))
            tone = mix(dough, brown, 0.85 * r ** 5 + 0.45 * crack + (0.0 if top else 0.8))
            tones.append(mix(tone, chocolate, chip * 6))
        grid.append(row)
        colors.append(tones)
    ms.painted_grid(part, grid, colors, "plaster", True, tile=0.25)


def cloth_roll(part: ms.Part, color: ms.Color) -> None:
    """Stoffrolle: aufgewickelte Bahn, das Ende liegt in Falten am Boden."""
    folds, half, thick = Waves("stoff", 0.09), 0.15, 0.0022
    line: list[tuple[float, float]] = []
    for k in range(91):
        a = k / 90 * math.tau * 4.75
        r = 0.006 + 0.050 * k / 90
        line.append((math.sin(a) * r * -1, 0.0585 + math.cos(a) * r * -1 if k < 90 else 0.0025))
    line = [(x, z) for x, z in line[:-1]]
    line += [(line[-1][0] + 0.012 * k, 0.0025) for k in range(1, 11)]
    total = len(line) - 1
    for inner in (False, True):
        grid, colors = [], []
        for k, (x, z) in enumerate(line):
            before, after = line[max(k - 1, 0)], line[min(k + 1, total)]
            normal = Vector((-(after[1] - before[1]), 0, after[0] - before[0])).normalized() * (thick / 2 if inner else -thick / 2)
            free = max(k - (total - 13), 0) / 13                # loses Ende
            row, tones = [], []
            for j in range(13):
                y = -half + 2 * half * j / 12
                p = Vector((x, y * (1 + 0.012 * math.sin(k * 0.55)), z))
                wave = folds.at(Vector((x * 0.6, y, z * 0.6)))
                p += normal + Vector((0.008 * wave * free, 0, 0.007 * free * (1 + wave) + 0.0006 * wave))
                p.z = max(p.z, 0.0008 if inner else 0.0002)
                row.append(p)
                selvage = 1.18 if j in (0, 12) else 1.0         # Webkante
                tones.append(scaled(color, selvage * (0.92 + 0.10 * wave) * (0.45 + 0.55 * min(k / 52, 1.0) if j in (0, 12) else 1.0)))
            grid.append(row if inner else row[::-1])
            colors.append(tones if inner else tones[::-1])
        ms.painted_grid(part, grid, colors, "cloth", False, tile=0.5)


def scarf(part: ms.Part, color: ms.Color, border: ms.Color) -> None:
    """Gebundenes Halstuch: gerollte Stränge mit Falten, Knoten, zwei Zipfel und das Dreieck im Nacken (steht aufrecht)."""
    crumple = Waves("halstuch", 0.05)

    def roll(line: list[Vector], thick: list[float], turns: float, lobes: int = 5) -> None:
        """Gerolltes Tuch: Der Querschnitt hat Falten, die sich um die Länge drehen; eine Falte zeigt den Rand."""
        grid, colors, sides = [], [], 18
        for i, (p, radius) in enumerate(zip(line, thick)):
            way = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
            across = way.cross(Vector((0, 1, 0))).normalized()
            over = across.cross(way)
            twist = i / (len(line) - 1) * turns * math.tau
            row, tones = [], []
            for k in range(sides):
                a = k / sides * math.tau
                fold = math.cos(lobes * a + twist)
                r = radius * (0.90 + 0.13 * fold)
                q = p + across * math.cos(a) * r + over * math.sin(a) * r * 0.82
                row.append(q)
                strip = 0.0 < (a + twist / lobes) % math.tau < 0.42
                tones.append(scaled(border if strip else color, 0.84 + 0.16 * fold + 0.05 * crumple.at(q)))
            grid.append(row[::-1])
            colors.append(tones[::-1])
        ms.painted_grid(part, grid, colors, "cloth", True, tile=0.4)

    loop, thick = [], []
    for k in range(33):                                         # um den Hals, vorne spitz zum Knoten
        a = math.tau * k / 32
        down = 0.5 + 0.5 * math.cos(a)                          # 1 am Knoten, 0 im Nacken
        loop.append(Vector((math.sin(a) * 0.082 * (1 - 0.30 * down ** 2), 0.016 - 0.058 * (1 - down), 0.094 + 0.128 * (1 - down) ** 0.8)))
        thick.append(0.0125 + 0.0085 * math.sin(math.pi * k / 32))
    roll(loop, thick, 2.0)
    for turn, tone, size in ((0.55, 1.0, 1.0), (-0.55, 1.06, 0.94), (0.0, 0.94, 0.86)):      # Knoten aus drei umeinander gelegten Bahnen
        ring = [Vector((0, 0.017, 0.085)) + Matrix.Rotation(turn, 3, "Y") @ Vector((math.cos(a) * 0.0165 * size, math.sin(a) * 0.0150 * size, 0.0)) for a in (k / 14 * math.tau for k in range(15))]
        grid, colors = [], []
        for i, p in enumerate(ring):
            out = (p - Vector((0, 0.017, 0.085))).normalized()
            up = Matrix.Rotation(turn, 3, "Y") @ UP
            grid.append([p + up * 0.0125 * math.cos(b) + out * 0.0060 * math.sin(b) for b in (k / 12 * math.tau for k in range(12))])
            colors.append([scaled(border if k in (1, 11) else color, tone * (0.86 + 0.14 * math.sin(k / 12 * math.tau))) for k in range(12)])
        ms.painted_grid(part, grid, colors, "cloth", True, back=True, tile=0.4)
    for side in (-1, 1):                                        # Zipfel, unten spitz, mit weichen Falten
        grid, colors = [], []
        for i in range(17):
            t = i / 16
            wide = 0.007 + 0.050 * min(t / 0.62, 1.0) ** 1.2 * (1.0 if t < 0.62 else ((1 - t) / 0.38))
            foot = Vector((side * (0.008 + 0.034 * t ** 0.9), 0.018 + 0.010 * math.sin(t * 2.6), 0.080 - 0.080 * t))
            row, tones = [], []
            for k in range(13):
                s = k / 12 * 2 - 1
                fold = math.sin(s * 7.5 + side) * (1 - 0.55 * t)
                row.append(foot + Vector((s * wide / 2 * 1.05, 0.0048 * fold * min(wide / 0.03, 1), -0.010 * abs(s) * t * (1 - t))))
                tones.append(scaled(border if abs(s) > 0.80 or t > 0.93 else color, 0.86 + 0.14 * fold))
            grid.append(row)
            colors.append(tones)
        ms.painted_grid(part, grid, colors, "cloth", False, back=True, tile=0.4)
    grid, colors = [], []
    for i in range(13):                                         # Dreieck im Nacken
        t = i / 12
        row, tones = [], []
        for k in range(17):
            s = k / 16 * 2 - 1
            fold = math.sin(s * 5.0) * 0.5 + 0.5 * crumple.at(Vector((s * 0.07, 0, t * 0.08)))
            row.append(Vector((s * 0.074 * (1 - t), -0.050 - 0.012 * math.sin(t * math.pi) + 0.004 * fold * (1 - t) + 0.024 * s * s * (1 - t), 0.222 - 0.086 * t - 0.022 * s * s * (1 - t))))
            tones.append(scaled(border if (1 - abs(s)) * (1 - t) < 0.09 else color, 0.90 + 0.10 * fold))
        grid.append(row)
        colors.append(tones)
    ms.painted_grid(part, grid, colors, "cloth", False, back=True, tile=0.4)


def ball(part: ms.Part, middle: Vector, size: tuple[float, float, float], look, sides: int = 14, rings: int = 9, frame: Matrix = Matrix(), material: str = "smooth") -> None:
    """Runde Form. look(Richtung) → (Faktor für den Radius, Farbe)."""
    grid, colors = [], []
    for i in range(rings + 1):
        lift = math.pi * i / rings
        row, tones = [], []
        for k in range(sides):
            a = k / sides * math.tau
            out = Vector((math.cos(a) * max(math.sin(lift), 0.001), math.sin(a) * max(math.sin(lift), 0.001), -math.cos(lift)))
            grow, color = look(out)
            row.append(middle + frame.to_3x3() @ Vector((out.x * size[0], out.y * size[1], out.z * size[2])) * grow / 2)
            tones.append(color)
        grid.append(row)
        colors.append(tones)
    ms.painted_grid(part, grid, colors, material, True, tile=0.3)


def blueberry(part: ms.Part, middle: Vector, size: float, tilt: Matrix, number: int) -> None:
    """Heidelbeere mit Reif und sternförmiger Krone."""
    skin, bloom, deep, frost = paint(0.12, 0.13, 0.25), paint(0.32, 0.37, 0.54), paint(0.06, 0.05, 0.10), Waves(f"reif{number}", 0.9)

    def look(out: Vector) -> tuple[float, ms.Color]:
        away = math.acos(max(min(out.z, 1.0), -1.0))                       # 0 = an der Krone
        star = 0.34 + 0.09 * math.cos(5 * math.atan2(out.y, out.x))
        crown = math.exp(-((away - star) / 0.13) ** 2)
        inside = max(1 - away / 0.30, 0.0)
        return 1 + 0.09 * crown - 0.20 * inside, mix(mix(skin, bloom, 0.42 + 0.60 * frost.at(out)), deep, 1.8 * inside + 0.4 * crown)
    ball(part, middle, (size, size, size * 0.92), look, 20, 12, tilt)


def raspberry(part: ms.Part, middle: Vector, size: float, tilt: Matrix, number: int) -> None:
    """Himbeere aus vielen kleinen Kugeln."""
    dark, light, count = paint(0.42, 0.04, 0.10), paint(0.80, 0.17, 0.25), 46
    beads = []
    for k in range(count):                                                 # gleichmässig verteilt (Goldener Winkel)
        z = 1 - 2 * (k + 0.5) / count
        beads.append(Vector((math.cos(k * 2.39996 + number) * math.sqrt(1 - z * z), math.sin(k * 2.39996 + number) * math.sqrt(1 - z * z), z)))

    def look(out: Vector) -> tuple[float, ms.Color]:
        near = min((out - bead).length for bead in beads) / 0.33
        dome = math.sqrt(max(1 - near * near, 0.0))
        return 0.84 + 0.18 * dome, mix(dark, light, dome * 1.1 - 0.1)
    ball(part, middle, (size, size, size * 1.18), look, 34, 21, tilt)


def potato(part: ms.Part, middle: Vector, size: tuple[float, float, float], turn: float, number: int) -> None:
    lumps, spots = Waves(f"knolle{number}", 1.5), Waves(f"schale{number}", 0.45)
    skin, brown = paint(0.74, 0.57, 0.34), paint(0.46, 0.31, 0.17)

    def look(out: Vector) -> tuple[float, ms.Color]:
        eye = max(spots.at(out) - 0.62, 0.0)
        return 1 + 0.07 * lumps.at(out) - 0.12 * eye, mix(skin, brown, 0.22 + 0.35 * spots.at(out) + 1.6 * eye)
    ball(part, middle, size, look, 16, 10, Matrix.Rotation(turn, 4, "Z"), "plaster")


def basket(part: ms.Part) -> None:
    """Weidenkorb, wirklich gewoben: Jede Rute läuft abwechselnd vor und hinter den Stäben durch. Rand und Henkel sind gedreht."""
    willow, dark, tones = paint(0.66, 0.46, 0.26), paint(0.26, 0.16, 0.08), Waves("weide", 0.08)
    profile = [(0.0, 0.086), (0.03, 0.106), (0.065, 0.119), (0.10, 0.127), (0.122, 0.129)]
    rows, columns, stakes, high = 9, 54, 18, 0.118
    grid, colors = [], []
    for i in range(rows * 3 + 1):
        z, row_number = 0.002 + high * i / (rows * 3), min(i // 3, rows - 1)
        round_up = (0.0, 0.92, 0.92)[i % 3]                                # Rute ist rund, dazwischen eine Fuge
        radius = plans.curve(profile, z)[0]
        line, shades = [], []
        for k in range(columns):
            a = k / columns * math.tau
            before = math.cos(stakes / 2 * a + math.pi * row_number)
            p = Vector((math.cos(a), math.sin(a), 0)) * (radius + 0.0052 * round_up * (0.35 + 0.95 * before) + 0.0016 * round_up) + Vector((0, 0, z))
            line.append(p)
            shades.append(mix(dark, scaled(willow, 0.95 + 0.18 * tones.at(p) + (0.10 if row_number % 3 else -0.10)), round_up * (0.58 + 0.42 * before) + 0.05))
        grid.append(line)
        colors.append(shades)
    ms.painted_grid(part, grid, colors, "smooth", True, tile=0.3)
    inner = [[Vector((math.cos(k / 24 * math.tau) * r, math.sin(k / 24 * math.tau) * r, z)) for k in range(24)] for r, z in ((0.127, 0.120), (0.116, 0.086), (0.001, 0.084))]
    ms.painted_grid(part, inner, [[scaled(willow, 0.45)] * 24, [dark] * 24, [dark] * 24], "smooth", True, tile=0.3)

    def twisted(line: list[Vector], thick: float, turns: float) -> None:
        for strand in range(2):
            path = []
            for i, p in enumerate(line):
                way = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
                side = way.cross(UP if abs(way.z) < 0.9 else Vector((0, 1, 0))).normalized()
                a = i / (len(line) - 1) * turns * math.tau + strand * math.pi
                path.append(p + (side * math.cos(a) + side.cross(way) * math.sin(a)) * thick * 0.62)
            ms.tube(part, path, [thick * 0.72] * len(path), 5, "smooth", tile=0.3, colors=[scaled(willow, 1.0 if strand else 0.78)] * len(path))
    twisted([Vector((math.cos(k / 54 * math.tau) * 0.131, math.sin(k / 54 * math.tau) * 0.131, 0.122)) for k in range(55)], 0.0062, 13)
    twisted([Vector((math.cos(a) * 0.129, 0, 0.112 + math.sin(a) * 0.155)) for a in (math.pi * k / 30 for k in range(31))], 0.0068, 7)


def carrot(part: ms.Part, low: Vector, high: Vector, thick: float, number: int) -> None:
    """Rüebli von der Spitze (low) bis zum Kraut (high), mit feinen Rillen."""
    orange, dark, way = paint(0.88, 0.40, 0.09), paint(0.62, 0.24, 0.05), (high - low).normalized()
    side = way.cross(UP).normalized()
    over, rng = side.cross(way), random.Random(number)
    grid, colors = [], []
    for t in (0.0, 0.12, 0.28, 0.42, 0.56, 0.70, 0.82, 0.91, 0.97, 1.0, 0.995):
        r = thick * (0.10 + 0.90 * min(t / 0.85, 1.0) ** 0.7) * (1.0 if t < 0.92 else 0.90 if t < 0.98 else 0.68 if t < 1.0 and t > 0.996 else 0.55) * rng.uniform(0.95, 1.04)
        middle = low.lerp(high, t)
        grid.append([middle + (side * math.cos(k / 12 * math.tau) + over * math.sin(k / 12 * math.tau)) * r for k in range(12)])
        ring = mix(orange, dark, rng.choice((0.0, 0.0, 0.35, 0.1)))
        colors.append([scaled(ring, 0.94 + 0.08 * (k % 2)) if t < 0.97 else mix(orange, paint(0.36, 0.42, 0.14), 0.7) for k in range(12)])
    grid.append([low.lerp(high, 0.99)] * 12)
    colors.append([paint(0.30, 0.36, 0.12)] * 12)
    ms.painted_grid(part, grid, colors, "smooth", True, tile=0.3)


def resin(part: ms.Part, middle: Vector, size: tuple[float, float, float], turn: float, number: int) -> None:
    """Harztropfen: unten dunkler Bernstein, oben hell, mit auslaufender Nase nach +X der Lage."""
    honey, amber, glow = paint(0.78, 0.40, 0.06), paint(0.34, 0.12, 0.02), paint(0.94, 0.68, 0.24)
    swirl, dents = Waves(f"harz{number}", 0.8), Waves(f"beulen{number}", 1.7)

    def look(out: Vector) -> tuple[float, ms.Color]:
        nose = max(out.x, 0.0) ** 6 * (1 - max(out.z, 0) * 0.9)
        tone = mix(amber, honey, 0.30 + 0.70 * out.z + 0.55 * swirl.at(out))
        return 1 + 0.85 * nose + 0.16 * dents.at(out) + 0.03 * swirl.at(out), mix(tone, glow, 1.1 * (out.z - 0.62) + 0.45 * swirl.at(out))
    ball(part, middle, size, look, 18, 11, Matrix.Rotation(turn, 4, "Z"))
