# Kleine Geräte mit runden Kanten (läuft IN Blender, E-121): Taschenlampe, Taschenmesser, Gartenschere, Schlafsack, Farbkübel mit Pinsel.
# Verwendet von items/make_tools.py, make_gear.py und make_goods.py. Masse in Metern.

import math
from collections.abc import Callable

import camp_shapes as cs
import house_shapes as hs
import item_shapes as it
import model_shapes as ms
import prop_shapes as pp
from food_shapes import Waves, mix, scaled
from house_shapes import paint
from item_shapes import DARK, RED, STEEL
from mathutils import Matrix, Vector
from prop_shapes import at

Outline = list[tuple[float, float]]
BRIGHT, RUBBER = paint(0.86, 0.87, 0.88), paint(0.10, 0.10, 0.11)


def rounded(outline: Outline, times: int = 2) -> Outline:
    """Schneidet die Ecken eines geschlossenen Umrisses immer wieder ab, bis er rund ist."""
    for _ in range(times):
        cut: Outline = []
        for (x0, z0), (x1, z1) in zip(outline, outline[1:] + outline[:1]):
            cut += [(x0 * 0.75 + x1 * 0.25, z0 * 0.75 + z1 * 0.25), (x0 * 0.25 + x1 * 0.75, z0 * 0.25 + z1 * 0.75)]
        outline = cut
    return outline


def smooth_line(points: list, times: int = 2) -> list[Vector]:
    """Wie rounded, für eine offene Linie; Anfang und Ende bleiben."""
    line = [Vector(p) for p in points]
    for _ in range(times):
        line = [line[0]] + [p for a, b in zip(line, line[1:]) for p in (a.lerp(b, 0.25), a.lerp(b, 0.75))] + [line[-1]]
    return line


def _inset(outline: Outline, amount: float) -> Outline:
    result, count = [], len(outline)
    for k, (x, z) in enumerate(outline):
        (x0, z0), (x1, z1) = outline[k - 1], outline[(k + 1) % count]
        long = math.hypot(x1 - x0, z1 - z0) or 1.0
        result.append((x - (z1 - z0) / long * amount, z + (x1 - x0) / long * amount))
    return result


def plate(part: ms.Part, frame: Matrix, outline: Outline, thickness: float, edge: float, color: ms.Color, material: str = "tinted", lift: float = 0.0) -> None:
    """Platte mit runder Kante, schaut nach −Y und +Y. outline: (x, z) gegen den Uhrzeigersinn. edge: Breite der Kante,
    lift: ihre Tiefe (ohne Angabe gleich breit wie tief); eine breite Kante mit halber Dicke gibt eine Schneide."""
    material = ms.tinted(color) if material == "tinted" else material
    lift = min(lift or edge, thickness / 2 * 0.98)
    layers = [(edge, 0.0), (edge * 0.35, lift * 0.35), (0.0, lift)]
    layers += [(inset, thickness - depth) for inset, depth in layers[::-1]]
    rings = [[frame @ Vector((x, depth - thickness / 2, z)) for x, z in _inset(outline, inset)] for inset, depth in layers]
    flat = [[(x / 0.4, z / 0.4) for x, z in _inset(outline, inset)] for inset, _depth in layers]
    count = len(outline)
    for i in range(len(rings) - 1):
        for k in range(count):
            n = (k + 1) % count
            part.face([rings[i + 1][k], rings[i + 1][n], rings[i][n], rings[i][k]], [flat[i + 1][k], flat[i + 1][n], flat[i][n], flat[i][k]], material, color)
    for corners in pp._triangles(_inset(outline, edge)):
        part.face([rings[0][k] for k in corners], [flat[0][k] for k in corners], material, color)
        part.face([rings[-1][k] for k in corners[::-1]], [flat[-1][k] for k in corners[::-1]], material, color)


def limb(part: ms.Part, path: list[Vector], sizes: list[tuple[float, float]], side: Vector, color, material: str = "smooth", sides: int = 14, tile: float = 0.4) -> None:
    """Runder Strang entlang einer Linie. sizes: halbe Breite entlang «side» und halbe Dicke quer dazu, pro Punkt.
    color: Farbe oder Funktion (Punkt, Anteil der Länge, Winkel) → Farbe. Beide Enden sind rund geschlossen."""
    tones: Callable = color if callable(color) else lambda _p, _t, _a: color
    way0, way1 = (path[0] - path[1]).normalized(), (path[-1] - path[-2]).normalized()
    ends = [(0.02, 0.85), (0.60, 0.62), (0.90, 0.28)]
    spots = [(path[0] + way0 * min(sizes[0]) * lift, (sizes[0][0] * r, sizes[0][1] * r)) for r, lift in ends] + list(zip(path, sizes))
    spots += [(path[-1] + way1 * min(sizes[-1]) * lift, (sizes[-1][0] * r, sizes[-1][1] * r)) for r, lift in ends[::-1]]
    grid, colors = [], []
    for i, (middle, (wide, deep)) in enumerate(spots):
        j = min(max(i - 3, 0), len(path) - 1)
        way = (path[min(j + 1, len(path) - 1)] - path[max(j - 1, 0)]).normalized()
        over = way.cross(side).normalized()
        across = over.cross(way)
        ring = [middle + across * math.cos(a) * wide + over * math.sin(a) * deep for a in (k / sides * math.tau for k in range(sides))]
        grid.append(ring)
        colors.append([tones(p, j / (len(path) - 1), k / sides * math.tau) for k, p in enumerate(ring)])
    ms.painted_grid(part, grid, colors, material, True, tile=tile)


def wall(part: ms.Part, frame: Matrix, rows: list[tuple[float, float]], sides: int, color, material: str, relief: Callable | None = None, tile: float = 0.4) -> None:
    """Drehkörper um Z mit Farbe pro Punkt. relief(Winkel, Reihe): so viel steht der Punkt nach aussen."""
    grid, colors = [], []
    for i, (r, z) in enumerate(rows):
        row = [Vector((math.cos(a) * (r + (relief(a, i) if relief else 0.0)), math.sin(a) * (r + (relief(a, i) if relief else 0.0)), z)) for a in (k / sides * math.tau for k in range(sides))]
        grid.append([frame @ p for p in row])
        colors.append([color(p) if callable(color) else color for p in row])
    ms.painted_grid(part, grid, colors, material, True, tile=tile)


# ------------------------------------------------------------------------------------------------

def torch(part: ms.Part) -> None:
    """Taschenlampe aus eloxiertem Metall: geriffelter Griff, Kopf mit Kühlrippen, Spiegel und Birne."""
    wall(part, Matrix(), [(0.0005, -0.0750), (0.0120, -0.0750), (0.0148, -0.0738), (0.0160, -0.0712), (0.0160, -0.0610), (0.0150, -0.0600), (0.0150, -0.0585), (0.0162, -0.0575)], 32, RED, "lacquer")
    rows = [(0.0164, -0.0575 + 0.0052 * i) for i in range(17)]            # Griff mit gekreuzter Riffelung
    wall(part, Matrix(), rows, 40, lambda p: scaled(RED, 0.80 if (math.hypot(p.x, p.y) < 0.0164) else 1.05), "lacquer", lambda a, i: 0.00055 if (round(a / math.tau * 40) + i) % 2 else -0.00045)
    wall(part, Matrix(), [(0.0162, 0.0257), (0.0150, 0.0268), (0.0150, 0.0285), (0.0164, 0.0298), (0.0164, 0.0740), (0.0156, 0.0752)], 32, RED, "lacquer")
    head = [(0.0156, 0.0752), (0.0180, 0.0760)]
    for k in range(4):                                                     # Kühlrippen
        z = 0.0775 + k * 0.0050
        head += [(0.0190, z), (0.0190, z + 0.0026), (0.0172, z + 0.0030), (0.0172, z + 0.0046)]
    head += [(0.0196, 0.0985), (0.0240, 0.1060), (0.0286, 0.1120), (0.0300, 0.1160), (0.0300, 0.1330), (0.0312, 0.1340), (0.0312, 0.1405), (0.0302, 0.1420), (0.0284, 0.1420), (0.0276, 0.1405)]
    wall(part, Matrix(), head, 32, DARK, "smooth")
    mirror = [(0.0276, 0.1405), (0.0266, 0.1330), (0.0236, 0.1255), (0.0180, 0.1190), (0.0110, 0.1150), (0.0045, 0.1138), (0.0005, 0.1138)]
    wall(part, Matrix(), mirror, 32, BRIGHT, "metal")
    it.blob(part, (0, 0, 0.1190), (0.0078, 0.0078, 0.0120), paint(1.0, 0.94, 0.74), 7, 5, 1.0, "smooth")
    pad = rounded([(-0.0062, -0.0125), (0.0062, -0.0125), (0.0062, 0.0125), (-0.0062, 0.0125)])
    front = at(0, 0.0160, 0.0480) @ Matrix.Rotation(math.pi, 4, "Z")       # Schalter
    plate(part, front, [(x * 1.25, z * 1.18) for x, z in pad], 0.0040, 0.0010, STEEL)
    plate(part, front @ at(0, -0.0020, 0.0015), pad, 0.0050, 0.0018, RUBBER, "smooth")
    hs.pipe(part, [Vector((math.cos(a) * 0.0050, 0, -0.0785 + math.sin(a) * 0.0050)) for a in (k / 14 * math.tau for k in range(15))], 0.0008, "stahl", 5)
    cord = smooth_line([(0, 0.0004, -0.083), (0.006, 0.004, -0.092), (0.016, 0.010, -0.110), (0.008, 0.016, -0.128), (-0.008, 0.012, -0.122), (-0.006, 0.005, -0.100), (0, 0.0004, -0.083)])
    pp.painted_tube(part, cord, 0.0010, RUBBER, 5, "cloth")


def pocket_knife(part: ms.Part, side_on: Matrix) -> None:
    """Geschlossenes Taschenmesser: gewölbte Schalen, dazwischen Klingen und Werkzeuge, Ring am Ende."""
    long, half = 0.045, 0.0112
    capsule = [(math.cos(a) * half, math.sin(a) * half + math.copysign(long - half, math.sin(a))) for a in ((k + 0.5) / 28 * math.tau for k in range(28))]
    for side in (-1, 1):
        plate(part, at(side * 0.0070, 0, 0) @ side_on, capsule, 0.0056, 0.0024, RED, "smooth", 0.0026)
        for z in (-0.0335, 0.0335):
            it.turned(part, [(0.0026, 0.0), (0.0024, 0.0005), (0.0, 0.0008)], STEEL, 8, at(side * 0.0098, 0, z) @ Matrix.Rotation(side * math.pi / 2, 4, "Y"))
    liner = [(x * 0.965, z * 0.992) for x, z in capsule]
    for x in (-0.0037, 0.0, 0.0037):                                       # Platinen
        plate(part, at(x, 0, 0) @ side_on, liner, 0.0007, 0.0002, scaled(BRIGHT, 0.92), "metal")
    back = [(0.0085, -0.040), (0.0128, -0.034), (0.0134, 0.010), (0.0118, 0.036), (0.0080, 0.041), (0.0, 0.040), (0.0, -0.040)]
    for x, turn, scale in ((-0.0019, 1, 1.0), (0.0019, 1, 0.94)):          # grosse und kleine Klinge schauen als Rücken heraus
        outline = rounded([(px * scale * turn, z * scale) for px, z in back], 2)
        plate(part, at(x, 0, 0) @ side_on, outline, 0.0021, 0.0004, BRIGHT, "metal")
        plate(part, at(x - 0.0011 * math.copysign(1, -x) * -1, 0, 0) @ side_on, rounded([(0.0098, 0.016), (0.0110, 0.016), (0.0110, 0.026), (0.0098, 0.026)], 1), 0.0002, 0.0, scaled(STEEL, 0.35), "smooth")
    for x, z0, z1 in ((-0.0019, -0.036, 0.004), (0.0019, -0.030, 0.030)):  # Dosenöffner und Ahle auf der anderen Seite
        tool = rounded([(-0.0126, z0 + 0.004), (-0.0100, z0), (0.0, z0), (0.0, z1), (-0.0110, z1), (-0.0130, z1 - 0.008)], 2)
        plate(part, at(x, 0, 0) @ side_on, tool, 0.0021, 0.0004, scaled(BRIGHT, 0.88), "metal")
    it.blob(part, (0.0072, 0.0050, -0.0440), (0.0030, 0.0030, 0.0034), paint(0.90, 0.88, 0.80), 6, 4, 1.0, "smooth")      # Zahnstocher
    plate(part, at(0, 0, 0.0455) @ side_on, rounded([(-0.0024, -0.004), (0.0024, -0.004), (0.0020, 0.003), (-0.0020, 0.003)]), 0.0016, 0.0004, STEEL, "metal")
    hs.pipe(part, [Vector((0, math.cos(a) * 0.0062, 0.0520 + math.sin(a) * 0.0062)) for a in (k / 20 * math.tau for k in range(21))], 0.0007, "stahl", 5)


def shears(part: ms.Part, side_on: Matrix) -> None:
    """Gartenschere: gekröpfte Griffe mit Gummi, geschliffene Klinge, Haken, Feder und Schraube."""
    for side in (-1, 1):
        line = smooth_line([(0, side * 0.0085, 0.046), (0, side * 0.0190, 0.026), (0, side * 0.0290, 0.000), (0, side * 0.0320, -0.032), (0, side * 0.0275, -0.062), (0, side * 0.0225, -0.082)], 2)
        count = len(line) - 1
        sizes = [(0.0080 + 0.0028 * math.sin(math.pi * k / count) + 0.0010 * (k > count * 0.9), 0.0062 + 0.0012 * math.sin(math.pi * k / count)) for k in range(count + 1)]

        def rubber(p: Vector, t: float, _a: float) -> ms.Color:            # dunkler Streifen, wo die Finger greifen
            return mix(RED, scaled(RED, 0.62), 1.0 if 0.40 < t < 0.86 and p.y * side > 0.030 and abs(p.x) < 0.0032 else 0.0)
        limb(part, line, sizes, Vector((1, 0, 0)), rubber, "smooth", 14)
        limb(part, [Vector((0, side * 0.0045, 0.058)), Vector((0, side * 0.0085, 0.047)), Vector((0, side * 0.0135, 0.036))], [(0.0036, 0.0058)] * 3, Vector((1, 0, 0)), scaled(STEEL, 0.80), "metal", 10)
    blade = rounded([(-0.0100, 0.0480), (0.0060, 0.0440), (0.0150, 0.0560), (0.0235, 0.0800), (0.0225, 0.1080), (0.0130, 0.1300), (0.0030, 0.1430), (0.0010, 0.1270), (-0.0010, 0.1000), (-0.0050, 0.0740)], 2)
    hook = rounded([(-0.0130, 0.0460), (0.0090, 0.0440), (0.0060, 0.0600), (-0.0040, 0.0800), (-0.0050, 0.1020), (0.0040, 0.1240), (0.0010, 0.1290), (-0.0100, 0.1200), (-0.0190, 0.1010), (-0.0200, 0.0780), (-0.0160, 0.0600)], 2)
    plate(part, at(0.0024, 0, 0) @ side_on, blade, 0.0034, 0.0034, BRIGHT, "metal", 0.0014)
    plate(part, at(-0.0026, 0, 0) @ side_on, hook, 0.0060, 0.0014, scaled(STEEL, 0.55), "metal")
    for side in (-1, 1):                                                   # Schraube mit sechseckiger Mutter
        turn = at(side * 0.0045, 0, 0.0560) @ Matrix.Rotation(side * math.pi / 2, 4, "Y")
        it.turned(part, [(0.0086, 0.0), (0.0086, 0.0010), (0.0078, 0.0016), (0.0, 0.0016)], STEEL, 12, turn)
        rings = [[turn @ Vector((math.cos(k / 6 * math.tau) * r, math.sin(k / 6 * math.tau) * r, z)) for k in range(6)] for r, z in ((0.0052, 0.0014), (0.0052, 0.0040), (0.0044, 0.0046), (0.0001, 0.0046))]
        pp.surface(part, rings, "metal", 0.3, scaled(STEEL, 0.85), closed=True, fine=False)
    coil = [Vector((math.cos(k * 0.75) * 0.0052, -0.0150 + 0.030 * k / 58, 0.0190 + math.sin(k * 0.75) * 0.0052)) for k in range(59)]
    hs.pipe(part, coil, 0.0008, "stahl", 4)
    latch = rounded([(-0.004, -0.010), (0.004, -0.010), (0.005, 0.006), (0.0, 0.012), (-0.005, 0.006)], 1)
    plate(part, at(0.0082, 0.0205, 0.0220) @ side_on @ Matrix.Rotation(0.5, 4, "Y"), latch, 0.0024, 0.0006, DARK, "smooth")


def sleeping_bag(part: ms.Part) -> None:
    """Zusammengerollter Schlafsack, liegt quer (entlang X): gesteppte Kammern, Riemen, an den Enden die Rolle."""
    blue, lining, radius, half = paint(0.25, 0.37, 0.50), paint(0.76, 0.54, 0.22), 0.100, 0.200
    creases, straps, middle = Waves("schlafsack", 0.07), (-0.096, 0.096), radius * 0.95
    around, along = 34, 38

    def skin(x: float, a: float) -> tuple[float, float]:
        """Abstand von der Mitte und Helligkeit."""
        tight = max(math.exp(-((x - strap) / 0.016) ** 2) for strap in straps)
        seam = abs(math.sin(a * 5 + 0.6)) ** 0.55                           # Steppnähte laufen quer über die Rolle
        chamber = abs(math.sin((x / half + 1) * math.pi * 3.5)) ** 0.5
        wave = creases.at(Vector((x, math.cos(a) * radius, math.sin(a) * radius)))
        end = max((abs(x) / half - 0.86) / 0.14, 0.0)
        return radius * (0.90 + 0.085 * min(seam, chamber) + 0.018 * wave - 0.13 * tight - 0.10 * end ** 2), 0.62 + 0.38 * min(seam, chamber) - 0.22 * tight + 0.08 * wave
    grid, colors = [], []
    for i in range(along + 1):
        x = -half + 2 * half * i / along
        spots = [(k / around * math.tau, *skin(x, k / around * math.tau)) for k in range(around)]
        grid.append([Vector((x, math.cos(a) * r, max(middle + math.sin(a) * r, 0.001))) for a, r, _light in spots][::-1])
        colors.append([scaled(blue, light) for _a, _r, light in spots][::-1])
    # Reihen laufen entlang +X; im Uhrzeigersinn um X gesehen zeigt die Aussenseite nach aussen
    ms.painted_grid(part, [row[::-1] for row in grid], [row[::-1] for row in colors], "cloth", True, tile=0.5)
    for side in (-1, 1):                                                   # Stirnseite: Lagen der Rolle als Spirale
        face, tones, rings = [], [], 15
        for i in range(rings + 1):
            t = i / rings
            row, line = [], []
            for k in range(around):
                a = k / around * math.tau
                r = skin(side * half, a)[0] * (1 - t) + 0.001
                layer = r / 0.0215 - a / math.tau * side
                bulge = abs(math.sin(layer * math.pi)) ** 0.7
                row.append(Vector((side * (half + 0.012 * bulge * min(t * 6, 1.0) - 0.004), math.cos(a) * r, max(middle + math.sin(a) * r, 0.001))))
                line.append(scaled(lining if math.floor(layer) % 2 else blue, 0.45 + 0.55 * bulge))
            face.append(row if side > 0 else row[::-1])
            tones.append(line if side > 0 else line[::-1])
        ms.painted_grid(part, face, tones, "cloth", True, tile=0.5)
    for x in straps:
        rows = [(-0.0125, 0.858), (-0.0115, 0.885), (0.0115, 0.885), (0.0125, 0.858)]
        ring = [[Vector((x + dx, math.cos(a) * radius * r, max(middle + math.sin(a) * radius * r, 0.0005))) for a in (k / around * math.tau for k in range(around))] for dx, r in rows]
        ms.painted_grid(part, ring, [[scaled(DARK, 1.0 if 0 < i < 3 else 0.7)] * around for i in range(4)], "cloth", True, tile=0.1)
        turn = at(x, 0, middle) @ Matrix.Rotation(-0.75, 4, "X") @ at(0, 0, radius * 0.895)         # Schnalle
        buckle = turn @ Matrix.Rotation(-math.pi / 2, 4, "X")
        plate(part, buckle, rounded([(-0.017, -0.020), (0.017, -0.020), (0.017, 0.020), (-0.017, 0.020)], 2), 0.0090, 0.0026, RUBBER, "smooth")
        plate(part, buckle @ at(0, -0.0042, 0.006), rounded([(-0.009, -0.007), (0.009, -0.007), (0.009, 0.007), (-0.009, 0.007)], 2), 0.0040, 0.0014, scaled(DARK, 1.5), "smooth")
        tail = [turn @ Vector((dx, 0.0, 0.002)) for dx in (0.0,)][0]
        cs_points = [tail, turn @ Vector((0.002, 0.034, -0.002)), turn @ Vector((0.006, 0.062, -0.018))]
        pp.leather(part, cs_points, 0.022, Vector((1, 0, 0)), DARK)


def paint_pot(part: ms.Part, color: ms.Color) -> None:
    """Farbkübel aus Blech mit Rostflecken, Bügel, nasser Farbe und Läufen am Rand."""
    rust, stains, fine = paint(0.42, 0.24, 0.13), Waves("rost", 0.035), Waves("rostfein", 0.012)

    def tin(p: Vector) -> ms.Color:
        amount = stains.at(p) * 0.8 + fine.at(p) * 0.35 + (0.35 if p.z < 0.012 or p.z > 0.100 else 0.0) - 0.35
        return mix(scaled(STEEL, 0.86 + 0.06 * stains.at(p)), rust, amount * 2.2)
    body = [(0.0005, 0.0025), (0.0490, 0.0025), (0.0505, 0.0), (0.0535, 0.0), (0.0545, 0.0020), (0.0530, 0.0050)] + [(0.0530, 0.0050 + 0.0118 * k) for k in range(1, 9)]
    body += [(0.0545, 0.1010), (0.0530, 0.1030), (0.0530, 0.1090), (0.0552, 0.1100), (0.0575, 0.1120), (0.0575, 0.1150), (0.0555, 0.1168), (0.0530, 0.1165), (0.0515, 0.1140)]
    wall(part, Matrix(), body, 40, tin, "metal")
    wall(part, Matrix(), [(0.0515, 0.1140), (0.0512, 0.1060), (0.0510, 0.0985)], 40, lambda p: mix(scaled(STEEL, 0.6), color, 1.4 * max(0.1115 - p.z, 0) / 0.013 + 0.5 * stains.at(p)), "smooth")
    ripple = Waves("farbe", 0.045)
    grid = [[Vector((math.cos(a) * r, math.sin(a) * r, 0.0985 + 0.0010 * (r / 0.051) ** 8 + 0.0008 * ripple.at(Vector((math.cos(a) * r, math.sin(a) * r, 0))))) for a in (k / 40 * math.tau for k in range(40))]
            for r in (0.0512, 0.0440, 0.0300, 0.0150, 0.0003)]
    ms.painted_grid(part, grid, [[scaled(color, 1.0 + 0.10 * ripple.at(p)) for p in row] for row in grid], "smooth", True, tile=0.3)
    for turn, long, wide in ((0.45, 0.052, 0.0046), (0.62, 0.030, 0.0036), (0.83, 0.014, 0.0040), (2.35, 0.038, 0.0042), (2.52, 0.018, 0.0030)):       # Läufe
        out, side = Vector((math.cos(turn), math.sin(turn), 0)), Vector((-math.sin(turn), math.cos(turn), 0))
        path = smooth_line([out * 0.0510 + Vector((0, 0, 0.1135)), out * 0.0545 + Vector((0, 0, 0.1178)), out * 0.0585 + Vector((0, 0, 0.1140)), out * 0.0560 + Vector((0, 0, 0.1060)), out * 0.0540 + Vector((0, 0, 0.1140 - long))], 1)
        count = len(path) - 1
        limb(part, path, [(wide * (1.25 - 0.62 * math.sin(math.pi * min(k / count * 1.15, 1.0))), 0.0011 + 0.0012 * (k / count) ** 3) for k in range(count + 1)], side, color, "smooth", 8)
    for side in (-1, 1):                                                   # Ösen und Bügel
        it.turned(part, [(0.0070, 0.0), (0.0066, 0.0018), (0.0034, 0.0026), (0.0, 0.0028)], STEEL, 9, at(0, side * 0.0528, 0.0900) @ Matrix.Rotation(-side * math.pi / 2, 4, "X"))
    bail = [(0, -0.0560, 0.0900), (-0.008, -0.0610, 0.0900)] + [(-0.012 - 0.050 * math.sin(a), -0.0610 * math.cos(a), 0.0900 - 0.020 * math.sin(a)) for a in (k / 12 * math.pi for k in range(1, 12))] + [(-0.008, 0.0610, 0.0900), (0, 0.0560, 0.0900)]
    hs.pipe(part, [Vector(p) for p in bail], 0.0014, "stahl", 6)


def paint_brush(part: ms.Part, frame: Matrix, color: ms.Color) -> None:
    """Flachpinsel, Borsten unten (z = 0) und in Farbe getaucht, Stiel nach oben."""
    bristle, wood, strands = paint(0.80, 0.68, 0.46), paint(0.74, 0.50, 0.26), Waves("borsten", 0.010)
    grid, colors, sides = [], [], 44
    for i in range(8):
        t = i / 7
        row, tones = [], []
        for k in range(sides):
            a = k / sides * math.tau
            square = 1 / max(abs(math.cos(a)) ** 4 + abs(math.sin(a)) ** 4, 1e-6) ** 0.25
            jag = 0.0045 * abs(math.sin(k * 2.4)) * (1 - t) ** 2
            groove = 1 - 0.05 * (k % 2) * (1 - t)
            p = Vector((math.cos(a) * square * (0.0170 + 0.0016 * (1 - t)) * groove, math.sin(a) * square * (0.0056 - 0.0020 * (1 - t)) * groove, jag + 0.040 * t))
            row.append(frame @ p)
            wet = 1.6 - t * 3.4 + 0.5 * math.sin(k * 1.7)
            tones.append(mix(scaled(bristle, 0.78 + 0.22 * (k % 2)), color, wet))
        grid.append(row)
        colors.append(tones)
    tip = [[frame @ Vector((0, 0, 0.0040))] * sides]
    ms.painted_grid(part, tip + grid, [[scaled(color, 0.8)] * sides] + colors, "straw", True, tile=0.08)
    ferrule = rounded([(-0.0182, 0.0385), (0.0182, 0.0385), (0.0184, 0.0640), (0.0110, 0.0680), (-0.0110, 0.0680), (-0.0184, 0.0640)], 1)
    plate(part, frame, ferrule, 0.0136, 0.0022, STEEL, "metal")
    for z in (0.0440, 0.0590):
        plate(part, frame, rounded([(-0.0189, z - 0.0012), (0.0189, z - 0.0012), (0.0189, z + 0.0012), (-0.0189, z + 0.0012)], 1), 0.0146, 0.0008, scaled(STEEL, 0.8), "metal")
    marks = [(0.064, 0.0125, 0.0052), (0.074, 0.0085, 0.0052), (0.088, 0.0062, 0.0054), (0.106, 0.0066, 0.0060), (0.126, 0.0084, 0.0062), (0.142, 0.0092, 0.0058), (0.153, 0.0074, 0.0048)]
    grain = Waves("stiel", 0.012)
    limb(part, [frame @ Vector((0, 0, z)) for z, _w, _d in marks], [(w, d) for _z, w, d in marks], frame.to_3x3() @ Vector((1, 0, 0)), lambda p, _t, _a: scaled(wood, 0.95 + 0.10 * grain.at(p)), "planks_fresh", 12, 0.5)
    for side in (-1, 1):                                                   # Loch zum Aufhängen
        pp.disc(part, frame @ at(0, side * 0.0061, 0.145) @ Matrix.Rotation(-side * math.pi / 2, 4, "X"), 0.0026, "smooth", 6, 0.1, paint(0.16, 0.10, 0.06))
