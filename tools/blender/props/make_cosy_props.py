# Fundstücke und Gemütliches (Auftrag 8, Bilder documentation/grafik/bilder/requisiten/): alte Schatztruhe mit Briefen und
# Kompass, Abfall zum Einsammeln und ein Sessel mit Wolldecke.
#
# Ausführen: python tools/blender/build_models.py make_cosy_props --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

AHEAD: Vector = Vector((0, 1, 0))
PAPER: ms.Color = hs.paint(0.88, 0.78, 0.58)


def treasure_chest() -> None:
    """Alte Truhe, einen Spalt offen: Briefe und ein Kompass, kein Gold."""
    rng = random.Random(170)
    stage = bs.Stage("treasure_chest")
    part, w, d, tall = stage.part, 0.64, 0.42, 0.30
    for r in range(3):
        z = 0.05 + r * 0.1
        for side in (-1, 1):
            hs.wood_beam(part, NONE, (-w / 2, side * (d / 2 - 0.012), z), (w / 2, side * (d / 2 - 0.012), z), (0.096, 0.024), WARM, rng, AHEAD, 0.005, 1)
            hs.wood_beam(part, NONE, (side * (w / 2 - 0.012), -d / 2 + 0.024, z), (side * (w / 2 - 0.012), d / 2 - 0.024, z), (0.096, 0.024), WARM, rng, SIDEWAYS, 0.005, 1)
    hs.box(part, (w - 0.05, d - 0.05, 0.02), at(0, 0, 0.17), WARM, rng, "holz_dunkel")
    for x in (-1, 1):
        for y in (-1, 1):
            hs.box(part, (0.055, 0.008, tall), at(x * (w / 2 - 0.026), y * (d / 2 + 0.002), tall / 2), WARM, rng, "eisen")
            hs.box(part, (0.008, 0.055, tall), at(x * (w / 2 + 0.002), y * (d / 2 - 0.026), tall / 2), WARM, rng, "eisen")
            for z in (0.04, 0.26):
                cs.bolt(part, (x * (w / 2 - 0.026), y * (d / 2 + 0.006), z), (0, y, 0), 0.010)
    hinge = at(0, -d / 2, tall) @ Matrix.Rotation(math.radians(30), 4, "X") @ at(0, d / 2, 0)
    count, radius = 8, d / 2 + 0.006
    ring = [(radius * math.cos(math.pi * k / count), 0.045 + radius * 0.72 * math.sin(math.pi * k / count)) for k in range(count + 1)]
    ring = [(radius, 0.0)] + ring + [(-radius, 0.0)]
    outer = [[hinge @ Vector((x, y, z)) for x in (-w / 2 - 0.004, w / 2 + 0.004)] for y, z in ring]
    rows = [[row[0] for row in outer], [row[1] for row in outer]]
    for k in range(len(ring) - 1):              # Deckelbretter
        a, b = outer[k], outer[k + 1]
        strip = rng.choice((0, 2, 4)) / 6 + 0.02
        part.face([a[1], a[0], b[0], b[1]][::-1], [(strip, 0.6), (strip, 0.0), (strip + 0.13, 0.0), (strip + 0.13, 0.6)][::-1], "planks", WARM.tone(rng, 0.2))
        inside = [hinge @ Vector((x, y * 0.94, z * 0.94 if z else 0.0)) for y, z in (ring[k], ring[k + 1]) for x in (-w / 2, w / 2)]
        part.face([inside[1], inside[0], inside[2], inside[3]], [(strip, 0.6), (strip, 0.0), (strip + 0.13, 0.0), (strip + 0.13, 0.6)], "planks", (0.55, 0.44, 0.36))
    for x, order in ((-w / 2 - 0.004, 1), (w / 2 + 0.004, -1)):
        for scale, flip in ((1.0, 1), (0.93, -1)):
            points = [hinge @ Vector((x * (1.0 if scale == 1.0 else 0.985), y * scale, z * scale)) for y, z in ring][::-order * flip]
            for corners in (points, points[::-1]):
                part.face(corners, [(p.z / 1.2, p.y / 1.2) for p in corners], "planks", WARM.color if scale == 1.0 else (0.5, 0.4, 0.33))
    for x in (-0.20, 0.20):                     # Eisenbänder über den Deckel
        band = [[hinge @ Vector((x + s * 0.026, y * 1.02, z * 1.02 + (0.004 if z else 0))) for s in (-1, 1)] for y, z in ring]
        pp.surface(part, band, "@eisen", flip=True)
        pp.surface(part, band, "@eisen")
        for y, z in (ring[1], ring[5], ring[9]):
            cs.bolt(part, hinge @ Vector((x, y * 1.03, z * 1.03)), hinge.to_3x3() @ Vector((0, y, z)), 0.012)
        hs.box(part, (0.06, 0.012, 0.09), at(x, -d / 2 - 0.004, tall - 0.045), WARM, rng, "eisen")
    hs.box(part, (0.09, 0.012, 0.10), at(0, d / 2 + 0.003, tall - 0.055), WARM, rng, "eisen")
    hasp = [Vector((s * 0.022, d / 2 + y, z)) for s, y, z in ((-1, 0.012, tall - 0.03), (-1, 0.035, tall - 0.06), (0, 0.04, tall - 0.09), (1, 0.035, tall - 0.06), (1, 0.012, tall - 0.03))]
    hs.pipe(part, hasp, 0.006, "stahl", 5)
    for k, (x, y, turn) in enumerate(((-0.16, 0.03, 0.2), (-0.13, -0.05, -0.35), (-0.05, 0.06, 0.6), (-0.19, 0.09, -0.1))):      # Briefe
        frame = at(x, y, 0.205 + k * 0.016) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(rng.uniform(-0.12, 0.12), 4, "X")
        pp.painted_box(part, (0.24, 0.15, 0.010), frame, tuple(v * rng.uniform(0.85, 1.05) for v in PAPER), "cloth")
        if k == 3:
            pp.painted_box(part, (0.028, 0.028, 0.012), frame @ at(0, 0, 0.004), hs.paint(0.62, 0.15, 0.13))
    for shift in (-0.05, 0.02):
        cs.ring(part, Vector((0.02, 0.0, 0.215 + shift * 0.1)), Vector((0.10, 0, 0)), Vector((0, 0.05, 0)), 0.004, 10, 4)
    compass = at(0.17, 0.07, 0.235) @ Matrix.Rotation(math.radians(-16), 4, "X")
    pp.lathe(part, compass, [(0.052, -0.03), (0.062, -0.02), (0.062, 0.012), (0.053, 0.014)], "@messing", 14)
    pp.disc(part, compass @ at(0, 0, 0.008), 0.054, "@papier", 14)
    for angle, swatch in ((0.5, "stoff_rot"), (0.5 + math.pi, "eisen")):
        c, s = math.cos(angle), math.sin(angle)
        points = [Vector((c * 0.044, s * 0.044, 0.0095)), Vector((-s * 0.008, c * 0.008, 0.0095)), Vector((s * 0.008, -c * 0.008, 0.0095))]
        part.face([compass @ p for p in points], [mx.swatch_uv(swatch)] * 3, mx.PALETTE_MATERIAL_NAME)
    cs.ring(part, compass @ Vector((0, 0.078, 0.0)), Vector((0.016, 0, 0)), Vector((0, 0.016, 0)), 0.003, 8, 4)
    stage.box((-w / 2, -d / 2, 0), (w / 2, d / 2, tall))
    stage.hulls.append([p for row in rows for p in row])
    pp.finish(stage)


def crumple(part: ms.Part, center: Vector, size: Vector, seed: int, color: ms.Color, material: str = "cloth", amount: float = 0.35) -> None:
    """Zerknülltes Knäuel mit harten Kanten."""
    def point(i: int, j: int) -> Vector:
        lift, turn = math.pi * i / 5, j / 8 * math.tau
        base = Vector((math.sin(lift) * math.cos(turn), math.sin(lift) * math.sin(turn), -math.cos(lift)))
        shift = 1.0 + amount * noise.noise(base * 1.9 + Vector((seed, seed * 2.3, 0)))
        return center + Vector((base.x * size.x, base.y * size.y, base.z * size.z)) * shift
    for i in range(5):
        for j in range(8):
            corners = [point(i, j), point(i, j + 1), point(i + 1, j + 1), point(i + 1, j)]
            for triangle in ((0, 1, 2), (0, 2, 3)):
                points = [corners[k] for k in triangle]
                if (points[1] - points[0]).cross(points[2] - points[0]).length < 1e-6:
                    continue
                light = 0.75 + 0.35 * (0.5 + 0.5 * noise.noise(points[0] * 40))
                part.face(points, [(p.x * 2, p.z * 2) for p in points], material, tuple(v * light for v in color))


def trash_items() -> None:
    """Büchse, PET-Flasche, Papierknäuel und Glasflasche, liegen verstreut."""
    rng = random.Random(171)
    stage = bs.Stage("trash_items")
    part = stage.part
    can = at(0.02, 0.10, 0.0) @ Matrix.Rotation(0.12, 4, "X")
    red = hs.paint(0.68, 0.28, 0.22)
    rows = [(0.028, 0.0), (0.033, 0.008), (0.031, 0.040), (0.024, 0.062), (0.031, 0.085), (0.033, 0.112), (0.027, 0.122)]
    pp.lathe(part, can, [(r * 1.25, z * 1.2) for r, z in rows[:3]], "@stahl", 9)
    pp.lathe(part, can, [(r * 1.25, z * 1.2) for r, z in rows[2:5]], "plaster", 9, 0.3, red)
    pp.lathe(part, can, [(r * 1.25, z * 1.2) for r, z in rows[4:]], "@stahl", 9)
    pp.disc(part, can @ at(0, 0, 0.143), 0.033, "@stein_hell", 9)
    pet = at(-0.24, 0.04, 0.038) @ Matrix.Rotation(0.5, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y")
    body = [(0.0, 0.0), (0.030, 0.0), (0.036, 0.015), (0.034, 0.05), (0.026, 0.075), (0.035, 0.10), (0.033, 0.14), (0.014, 0.175), (0.013, 0.195)]
    pp.lathe(part, pet, body, "clear_glass", 9, 1.0, (0.80, 0.92, 1.0))
    pp.lathe(part, pet, [(0.017, 0.188), (0.017, 0.212), (0.0, 0.213)], "@stoff_blau", 9)
    glass = at(0.20, -0.10, 0.042) @ Matrix.Rotation(2.4, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y")
    green = hs.paint(0.24, 0.42, 0.16)
    pp.lathe(part, glass, [(0.0, 0.0), (0.038, 0.0), (0.041, 0.012), (0.041, 0.125), (0.030, 0.155), (0.016, 0.170), (0.015, 0.205), (0.019, 0.208), (0.019, 0.222), (0.012, 0.223)], "plaster", 10, 0.6, green)
    crumple(part, Vector((-0.02, -0.14, 0.055)), Vector((0.075, 0.065, 0.055)), 3, PAPER)
    crumple(part, Vector((0.26, 0.14, 0.035)), Vector((0.05, 0.045, 0.035)), 8, hs.paint(0.90, 0.88, 0.82))
    bag = hs.paint(0.72, 0.78, 0.80)
    crumple(part, Vector((-0.16, -0.24, 0.05)), Vector((0.13, 0.10, 0.05)), 14, bag, "plaster", 0.7)
    low = min(p.z for p in part.points)
    for p in part.points:
        p.z -= low
    pp.finish(stage)


def cushion(part: ms.Part, size: tuple[float, float, float], frame: Matrix, color: ms.Color, puff: float = 0.12, power: float = 5.0) -> None:
    """Gerundetes Polster; frame = Mitte."""
    rows = []
    for i in range(7):
        a = -math.pi / 2 + math.pi * i / 6
        z = math.copysign(abs(math.sin(a)) ** (2 / power), math.sin(a))
        r = abs(math.cos(a)) ** (2 / power)
        ring = []
        for k in range(16):
            t = math.tau * k / 16
            x = math.copysign(abs(math.cos(t)) ** (2 / power), math.cos(t)) * r
            y = math.copysign(abs(math.sin(t)) ** (2 / power), math.sin(t)) * r
            bulge = 1.0 + puff * (1 - x * x) * (1 - y * y)
            ring.append(frame @ Vector((x * size[0] / 2, y * size[1] / 2, z * size[2] / 2 * bulge)))
        rows.append(ring)
    pp.surface(part, rows, "cloth", 0.9, color, closed=True, shade=lambda i, j: 0.72 if i in (0, 6) else (0.9 if i in (1, 5) else 1.0))


def armchair() -> None:
    rng = random.Random(172)
    stage = bs.Stage("armchair")
    part = stage.part
    green, light = hs.paint(0.42, 0.46, 0.24), hs.paint(0.47, 0.51, 0.28)
    for x in (-0.34, 0.34):
        for y in (-0.30, 0.30):
            hs.wood_beam(part, NONE, (x * 1.03, y * 1.03, 0), (x, y, 0.17), (0.07, 0.07), WARM, rng, AHEAD, 0.010, 1)
    cushion(part, (0.88, 0.80, 0.24), at(0, 0, 0.27), green, 0.02, 7)
    cushion(part, (0.62, 0.66, 0.18), at(0, 0.09, 0.44), light, 0.25, 5)
    # Rückenlehne: runde Oberkante
    outline = [(math.cos(a) * 0.40, 0.72 + math.sin(a) * 0.40) for a in [math.pi * k / 12 for k in range(13)]]
    outline = [(0.42, 0.28)] + outline + [(-0.42, 0.28)]
    lean = at(0, -0.30, 0) @ Matrix.Rotation(math.radians(8), 4, "X")
    center = Vector((0, 0, 0.66))

    def section(depth: float, shrink: float) -> list[Vector]:
        return [lean @ Vector((x + (center.x - x) * shrink, depth, z + (center.z - z) * shrink * (0.0 if z < 0.3 else 1.0))) for x, z in outline]
    rows = [section(0.115, 0.28), section(0.105, 0.12), section(0.06, 0.02), section(-0.02, 0.0), section(-0.08, 0.03), section(-0.10, 0.14)]
    pp.surface(part, rows, "cloth", 0.9, green, flip=False, shade=lambda i, j: 0.78 if i == 3 else 1.0)
    for row, order in ((rows[0], -1), (rows[-1], 1)):
        points = row[::order]
        part.face(points, [(p.x / 0.9, p.z / 0.9) for p in points], "cloth", light if order < 0 else green)
    for side in (-1, 1):                        # Armlehnen mit Rolle vorne
        cushion(part, (0.17, 0.74, 0.36), at(side * 0.40, 0.03, 0.42), green, 0.0, 7)
        roll = at(side * 0.41, 0, 0.62) @ Matrix.Rotation(-math.pi / 2, 4, "X")
        pp.lathe(part, roll, [(0.0, -0.40), (0.075, -0.40), (0.105, -0.37), (0.105, 0.38), (0.090, 0.415), (0.0, 0.42)], "cloth", 12, 0.9, light)
        cs.bolt(part, (side * 0.41, 0.42, 0.62), AHEAD, 0.018)
    # Wolldecke mit Rauten über der rechten Lehne
    wool = [hs.paint(0.70, 0.30, 0.22), hs.paint(0.90, 0.80, 0.60), hs.paint(0.86, 0.60, 0.22), hs.paint(0.36, 0.45, 0.42)]
    path = [(-0.30, 0.38), (-0.29, 0.60), (-0.31, 0.715), (-0.41, 0.738), (-0.51, 0.70), (-0.525, 0.55), (-0.53, 0.40), (-0.535, 0.26)]
    rows = [[Vector((x, -0.12 + 0.055 * k + 0.012 * math.sin(i * 1.7 + k), z + 0.008 * math.sin(k * 1.9))) for k in range(8)] for i, (x, z) in enumerate(path)]
    for i in range(len(rows) - 1):
        for k in range(7):
            color = wool[(i * 2 + k) % 4]
            a, b, c, e = rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]
            uvs = [(k / 7, i / 7), ((k + 1) / 7, i / 7), ((k + 1) / 7, (i + 1) / 7), (k / 7, (i + 1) / 7)]
            part.face([a, b, c, e], uvs, "cloth", color)
            part.face([e, c, b, a], uvs[::-1], "cloth", tuple(v * 0.7 for v in color))
    for k in range(7):                          # Fransen
        spot = rows[-1][k].lerp(rows[-1][k + 1], 0.5)
        pp.leather(part, [spot, spot - UP * 0.06], 0.022, AHEAD, wool[1])
    stage.box((-0.50, -0.42, 0), (0.50, 0.42, 0.52))
    stage.box((-0.42, -0.46, 0.5), (0.42, -0.20, 1.1))
    pp.finish(stage)


for make in (treasure_chest, trash_items, armchair):
    mx.new_scene()
    make()
