# Masken aus Pappmaché für das Verkleidungszimmer (läuft IN Blender, E-120). Ein Gesicht ist eine gewölbte Schale, auf die Erhebungen
# (Schnauze, Brauen, Wangen) gesetzt und Farben gemalt werden. Verwendet von heim_shapes.mask.
#
# Masse in Metern, Mitte des Gesichts im Ursprung, Vorderseite nach +Y, Wand bei y = 0.

import math
import random
from dataclasses import dataclass, field

import model_shapes as ms
from house_shapes import paint
from mathutils import Vector

MATERIAL: str = "plaster"       # matt und leicht rau wie bemaltes Pappmaché
TILE: float = 0.5
RINGS, TURNS = 26, 56
ORANGE, CREAM, BROWN, TAN = paint(0.74, 0.36, 0.13), paint(0.86, 0.80, 0.68), paint(0.33, 0.21, 0.14), paint(0.66, 0.50, 0.33)
GRAY, DARK, YELLOW, OCHRE = paint(0.46, 0.46, 0.47), paint(0.08, 0.07, 0.07), paint(0.87, 0.72, 0.34), paint(0.70, 0.52, 0.20)
SKIN, WHITE, GOLD, PINK = paint(0.80, 0.58, 0.45), paint(0.88, 0.86, 0.81), paint(0.78, 0.58, 0.20), paint(0.76, 0.46, 0.44)


@dataclass
class Bump:
    """Erhebung bei (x, z), rx × rz gross, high hoch (negativ = Mulde). both: auch auf der anderen Seite."""
    x: float
    z: float
    rx: float
    rz: float
    high: float
    both: bool = True


@dataclass
class Spot:
    """Bemalter Fleck: Ellipse, turn: gedreht (Grad, nach aussen), soft: weicher Rand (Anteil)."""
    x: float
    z: float
    rx: float
    rz: float
    color: ms.Color
    turn: float = 0.0
    soft: float = 0.25
    both: bool = True


@dataclass
class Face:
    color: ms.Color
    half: tuple[float, float] = (0.142, 0.165)          # halbe Breite und Höhe
    deep: float = 0.085
    chin: float = 0.18                                  # so viel schmaler ist die Maske unten
    eyes: tuple[float, float, float, float] = (0.056, 0.030, 0.021, 0.014)       # x, z und halbe Grösse der Augenlöcher
    slant: float = 0.0
    bumps: list[Bump] = field(default_factory=list)
    spots: list[Spot] = field(default_factory=list)
    ears: tuple[str, ms.Color, ms.Color] | None = None


FACES: dict[str, Face] = {
    "fuchs": Face(ORANGE, chin=0.52, slant=16, bumps=[Bump(0, -0.055, 0.042, 0.050, 0.070, False), Bump(0, -0.082, 0.026, 0.028, 0.045, False), Bump(0.062, 0.055, 0.045, 0.020, 0.012)],
                  spots=[Spot(0.078, -0.060, 0.060, 0.062, CREAM, 24), Spot(0, -0.135, 0.050, 0.040, CREAM, both=False), Spot(0.056, 0.030, 0.034, 0.022, CREAM, 16)], ears=("spitz", ORANGE, CREAM)),
    "baer": Face(BROWN, half=(0.150, 0.155), bumps=[Bump(0, -0.055, 0.056, 0.046, 0.052, False), Bump(0.060, 0.062, 0.046, 0.022, 0.014), Bump(0.085, -0.03, 0.04, 0.04, 0.012)],
                 spots=[Spot(0, -0.062, 0.062, 0.050, TAN, both=False, soft=0.35)], ears=("rund", BROWN, TAN)),
    "eule": Face(TAN, half=(0.150, 0.165), deep=0.075, eyes=(0.058, 0.028, 0.026, 0.026), bumps=[Bump(0.058, 0.028, 0.062, 0.066, 0.012), Bump(0.058, 0.028, 0.036, 0.036, -0.014), Bump(0.040, 0.092, 0.060, 0.016, 0.018)],
                 spots=[Spot(0.058, 0.028, 0.064, 0.068, CREAM, soft=0.12), Spot(0.058, 0.028, 0.036, 0.036, OCHRE, soft=0.12), Spot(0.050, 0.108, 0.070, 0.020, BROWN, -14)], ears=("feder", BROWN, TAN)),
    "katze": Face(GRAY, half=(0.148, 0.145), chin=0.30, slant=14, bumps=[Bump(0.020, -0.050, 0.026, 0.024, 0.030), Bump(0, -0.030, 0.016, 0.030, 0.026, False), Bump(0.060, 0.056, 0.046, 0.018, 0.010)],
                  spots=[Spot(0.022, -0.056, 0.030, 0.026, CREAM), Spot(0, -0.110, 0.040, 0.030, CREAM, both=False), Spot(0, 0.105, 0.008, 0.036, DARK, both=False), Spot(0.030, 0.100, 0.007, 0.030, DARK, 12),
                         Spot(0.118, -0.005, 0.030, 0.007, DARK, -14), Spot(0.116, -0.035, 0.028, 0.006, DARK, 4)], ears=("spitz", GRAY, PINK)),
    "mond": Face(YELLOW, half=(0.158, 0.158), chin=0.0, deep=0.080, bumps=[Bump(0, -0.006, 0.020, 0.036, 0.030, False), Bump(0.076, -0.044, 0.036, 0.030, 0.018), Bump(0.092, 0.092, 0.024, 0.020, -0.010, False),
                                                                          Bump(-0.055, 0.112, 0.016, 0.014, -0.008, False), Bump(-0.112, -0.062, 0.016, 0.018, -0.009, False), Bump(0.058, 0.060, 0.036, 0.012, 0.010)],
                 spots=[Spot(0.092, 0.092, 0.026, 0.022, OCHRE, both=False), Spot(-0.055, 0.112, 0.017, 0.015, OCHRE, both=False), Spot(-0.112, -0.062, 0.018, 0.019, OCHRE, both=False), Spot(0.078, -0.044, 0.030, 0.024, ORANGE, soft=0.9)]),
    "koenig": Face(SKIN, chin=0.16, bumps=[Bump(0, -0.012, 0.018, 0.040, 0.036, False), Bump(0.012, -0.036, 0.016, 0.014, 0.014), Bump(0.070, -0.030, 0.032, 0.026, 0.014), Bump(0.052, 0.058, 0.038, 0.012, 0.014)],
                   spots=[Spot(0.072, -0.030, 0.026, 0.020, PINK, soft=0.9), Spot(0.052, 0.060, 0.036, 0.010, WHITE, 8), Spot(0, -0.074, 0.028, 0.008, PINK, both=False)]),
}


def _soft(x: float, z: float, spot, turn: float = 0.0) -> float:
    """Abstand von der Mitte einer Ellipse (1 = Rand), für beide Seiten der kleinere."""
    best = 9.0
    for side in ((1, -1) if spot.both else (1,)):
        dx, dz = (x - spot.x * side) * side, z - spot.z
        a = math.radians(turn)
        dx, dz = dx * math.cos(a) + dz * math.sin(a), dz * math.cos(a) - dx * math.sin(a)
        best = min(best, math.hypot(dx / spot.rx, dz / spot.rz))
    return best


def _mix(a: ms.Color, b: ms.Color, t: float) -> ms.Color:
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def _sheet(part: ms.Part, grid: list[list[Vector]], colors: list[list[ms.Color]], closed: bool, back: bool = False) -> None:
    ms.painted_grid(part, grid, colors, MATERIAL, closed, back, TILE)


def _ear(part: ms.Part, side: int, kind: str, color: ms.Color, inner: ms.Color) -> None:
    """Ohr als hohle Tüte oder Schale; oben auf dem Rand der Maske."""
    foot, tip, wide, bow = {"spitz": (Vector((0.088, 0.034, 0.110)), Vector((0.122, 0.030, 0.232)), 0.050, 0.030), "rund": (Vector((0.108, 0.030, 0.104)), Vector((0.138, 0.030, 0.186)), 0.050, 0.022),
                            "feder": (Vector((0.104, 0.030, 0.116)), Vector((0.148, 0.030, 0.206)), 0.026, 0.012)}[kind]
    along = tip - foot
    across = Vector((along.z, 0, -along.x)).normalized()
    for lift, tone, flip in ((0.0, color, True), (0.0035, inner, False)):
        grid, colors = [], []
        for i in range(9):
            t = i / 8
            half = wide * (math.sqrt(max(1 - (max(t - 0.35, 0) / 0.65) ** 2, 0)) if kind == "rund" else (1 - t) ** 0.8 * (1 + 0.5 * t))
            half *= 1.0 if lift == 0 else 0.86
            row, tones = [], []
            for k in range(9):
                s = k / 8 * 2 - 1
                p = foot + along * (t * (1.0 if lift == 0 else 0.93)) + across * s * half + Vector((0, lift - bow * (1 - s * s) * (1 - 0.6 * t), 0))
                row.append(Vector((p.x * side, p.y, p.z)))
                tones.append(_mix(tone, DARK, 0.75 if kind == "spitz" and lift == 0 and t > 0.72 else 0.0))
            grid.append(row if (side > 0) == flip else row[::-1])
            colors.append(tones)
        _sheet(part, grid, colors, False)


def mask(part: ms.Part, kind: str) -> None:
    face = FACES[kind]
    rng = random.Random(kind)
    ground = face.color
    wobble = [(rng.uniform(20, 60), rng.uniform(20, 60), rng.uniform(0, 6)) for _ in range(4)]

    def height(x: float, z: float, r: float) -> float:
        y = face.deep * math.sqrt(max(1 - r ** 2.4, 0.0)) + 0.012
        for bump in face.bumps:
            away = _soft(x, z, bump)
            y += bump.high * math.exp(-(away * 1.1) ** 2 * 1.4) * min(1.0, (1 - r) * 6)
        return y + 0.0011 * sum(math.sin(x * a + z * b + c) for a, b, c in wobble)      # von Hand geklebt, darum nie ganz glatt

    eye = Spot(face.eyes[0], face.eyes[1], face.eyes[2], face.eyes[3], DARK, face.slant)

    def tone(x: float, z: float, r: float) -> ms.Color:
        shade = ground
        for spot in face.spots:
            shade = _mix(shade, spot.color, 1 - min(max((_soft(x, z, spot, spot.turn) - 1 + spot.soft) / spot.soft, 0), 1))
        if kind == "eule" and 0.36 < _soft(x, z, Spot(0.058, 0.028, 0.1, 0.1, DARK)) < 0.66:       # strahlenförmige Striche um die Augen
            side = 1 if x > 0 else -1
            shade = _mix(shade, BROWN, 0.45 * max(0.0, math.sin(math.atan2(z - 0.028, x - 0.058 * side) * 22)))
        if kind == "eule" and z < -0.055:                                                           # Federn am Kinn
            shade = _mix(shade, BROWN, 0.6 * max(0.0, math.sin(z * 260 + 1.4 * math.cos(x * 190))))
        away = _soft(x, z, eye, face.slant)
        shade = _mix(DARK, shade, min(max((away - 0.98) / 0.10, 0), 1))
        light = 0.93 + 0.07 * math.sin(x * wobble[0][0] * 3 + z * 90) * math.sin(z * wobble[1][0] * 3)
        return tuple(value * light * (0.72 + 0.28 * min((1 - r) * 5, 1)) for value in shade)

    grid, colors = [], []
    for i in range(RINGS + 1):
        r = (1 - i / RINGS) ** 0.92
        row, tones = [], []
        for k in range(TURNS):
            a = k / TURNS * math.tau
            z = math.sin(a) * r * face.half[1]
            x = math.cos(a) * r * face.half[0] * (1 - face.chin * max(-z / face.half[1], 0) ** 1.3)
            hole = _soft(x, z, eye, face.slant)
            y = height(x, z, r) - 0.016 * (1 - min(max((hole - 0.80) / 0.25, 0), 1))
            row.append(Vector((-x, y, z)))
            tones.append(tone(x, z, r))
        grid.append(row)
        colors.append(tones)
    rim = [[Vector((p.x * 0.97, 0.004, p.z * 0.97)) for p in grid[0]]]
    _sheet(part, rim + grid, [colors[0]] + colors, True)

    def ball(x: float, z: float, size: tuple[float, float, float], shade: ms.Color, out: float = 0.0) -> None:
        y = height(x, z, math.hypot(x / face.half[0], z / face.half[1])) + out
        rows = [[Vector((-x + math.cos(k / 14 * math.tau) * math.sin(a) * size[0], y - math.sin(k / 14 * math.tau) * math.sin(a) * size[1], z + math.cos(a) * size[2])) for k in range(14)]
                for a in (max(j / 8, 0.001) * math.pi for j in range(9))]
        _sheet(part, rows[::-1], [[shade] * 14] * 9, True)

    if face.ears:
        for side in (-1, 1):
            _ear(part, side, *face.ears)
    if kind == "fuchs":
        ball(0, -0.088, (0.014, 0.012, 0.011), DARK, 0.004)
    elif kind == "baer":
        ball(0, -0.036, (0.020, 0.013, 0.014), DARK, 0.002)
        for k in range(7):
            ball(0.0, -0.056 - k * 0.0048, (0.0028, 0.0028, 0.0036), DARK)
    elif kind == "katze":
        ball(0, -0.036, (0.010, 0.008, 0.007), PINK, 0.002)
        for side in (-1, 1):
            for k in range(3):                      # Schnurrhaare aus Draht
                start = Vector((-side * 0.034, height(0.034, -0.052, 0.4), -0.046 - k * 0.008))
                line = [start, start + Vector((-side * 0.060, 0.010, 0.010 - k * 0.010)), start + Vector((-side * 0.112, -0.012, 0.004 - k * 0.018))]
                ms.tube(part, line, [0.0011, 0.0009, 0.0005], 4, MATERIAL, colors=[WHITE] * 3)
    elif kind == "eule":
        rows, tones = [], []
        for j in range(8):                          # Schnabel
            t = j / 7
            rows.append([Vector((math.cos(k / 12 * math.tau) * 0.017 * (1 - t) ** 0.7, height(0, 0.0, 0.1) - 0.008 + 0.040 * math.sin(t * 2.1) - math.sin(k / 12 * math.tau) * 0.014 * (1 - t) ** 0.7, 0.014 - 0.062 * t))
                         for k in range(12)])
            tones.append([OCHRE] * 12)
        _sheet(part, rows[::-1], tones, True)
    elif kind == "mond":
        for k in range(15):                         # lächelnder Mund
            t = k / 14 * 2 - 1
            ball(t * 0.052, -0.088 + 0.022 * t * t, (0.0052, 0.0034, 0.0042 * (1.25 - abs(t))), paint(0.52, 0.22, 0.14))
    elif kind == "koenig":
        for k in range(46):                         # Bart und Schnurrbart aus gedrehten Papierrollen
            if k < 34:
                row, a = k // 9, (k % 9 - 4) / 4
                x, z, size = a * (0.098 - 0.018 * row), -0.092 - row * 0.028 + 0.030 * a * a, 0.0165
            else:
                a = (k - 34) / 11 * 2 - 1
                x, z, size = a * 0.050, -0.058 - 0.014 * a * a, 0.0085
            inside = min(math.hypot(x / face.half[0], z / face.half[1]), 0.98)
            y = height(x, z, inside) + 0.006
            curl = [Vector((-x + math.cos(t * 9 + k) * size * (1 - t) * 0.9, y + 0.010 * t, z + math.sin(t * 9 + k) * size * (1 - t))) for t in (j / 9 for j in range(10))]
            ms.tube(part, curl, [size * 0.36] * 10, 6, MATERIAL, colors=[tuple(c * rng.uniform(0.86, 1.0) for c in WHITE)] * 10)
        band, tones = [], []
        for up, out in ((0.0, 0.0), (0.030, 0.004)):  # Krone: Reif mit Zacken
            band.append([Vector((-math.sin(a) * (0.135 + out), 0.012 + math.cos(a) * (0.082 + out), 0.092 + up)) for a in ((k / 24 - 0.5) * math.pi for k in range(25))])
            tones.append([GOLD] * 25)
        _sheet(part, band, tones, False, True)
        for k in range(12):
            left, right = band[1][k * 2], band[1][k * 2 + 2]
            tip = (left + right) / 2 * 1.02 + Vector((0, 0.004, 0.040 if k % 2 else 0.028))
            for order in ((left, right, tip), (right, left, tip)):
                part.face(list(order), [(p.x / TILE, p.z / TILE) for p in order], MATERIAL, GOLD)
        for k in range(5):
            a = (k - 2) * 0.55
            spot = Vector((-math.sin(a) * 0.139, 0.013 + math.cos(a) * 0.087, 0.107))
            shade = (paint(0.62, 0.12, 0.12), paint(0.16, 0.28, 0.55), paint(0.15, 0.42, 0.24))[k % 3]
            rows = [[spot + Vector((math.cos(j / 10 * math.tau) * math.sin(b) * 0.009, -math.sin(j / 10 * math.tau) * math.sin(b) * 0.007, math.cos(b) * 0.009)) for j in range(10)] for b in (max(i / 6, 0.001) * math.pi for i in range(7))]
            _sheet(part, rows[::-1], [[shade] * 10] * 7, True)
