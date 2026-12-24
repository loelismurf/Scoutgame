# Ausrüstung, Spiel und Andenken (Auftrag 9). Flächen mit viel Zeichnung (Karte, Postkarte, Gitarre, Fische …) tragen
# das gerade gerückte Konzeptbild (Material item_pictures, siehe tools/textures/build_item_pictures.py).
#
# Ausführen: python tools/blender/build_models.py make_gear --import     (einzeln: Umgebungsvariable ITEMS=gitarre,karte)

import math
import os
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import item_shapes as it  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from item_shapes import DARK, FRONT, GREEN, RED, STEEL, Item  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

PAPER: ms.Color = hs.paint(0.88, 0.80, 0.64)
OCHRE: ms.Color = hs.paint(0.80, 0.56, 0.16)
LEAN_BACK: Matrix = Matrix.Rotation(-0.25, 4, "X")


def karte() -> None:
    """Halb offene Wanderkarte: drei Bahnen, im Zickzack gefaltet, in der Hand zu halten (Pivot unten Mitte)."""
    item = Item("karte")
    wide, tall, deep = 0.115, 0.24, 0.035
    spots = [Vector((x * wide, y, 0)) for x, y in ((1.5, 0), (0.5, deep), (-0.5, 0), (-1.5, deep))]      # von vorne: links = +x
    for cell, a, b in zip(("karte_a", "karte_b", "karte_c"), spots, spots[1:]):
        up = Vector((0, 0, tall))
        it.picture(item.part, cell, [a + up, b + up, b, a])
        back = [b + up, a + up, a, b]
        item.part.face(back[::-1], [(0, 0), (0.2, 0), (0.2, 0.4), (0, 0.4)], "plaster", PAPER)
    item.save()


def postkarte() -> None:
    item = Item("postkarte")
    it.cutout(item.part, "postkarte", FRONT, (0.148, 0.100), [(0, 0), (1, 0), (1, 1), (0, 1)], 0.0015, PAPER, hs.paint(0.95, 0.92, 0.84))
    item.save()


def dankeskarte() -> None:
    item = Item("dankeskarte")
    lean = FRONT @ Matrix.Translation((0, -0.03, 0)) @ Matrix.Rotation(-0.22, 4, "X")
    it.cutout(item.part, "dankeskarte", lean, (0.115, 0.135), [(0, 0), (1, 0), (1, 1), (0, 1)], 0.0015, PAPER)
    pp.painted_box(item.part, (0.115, 0.0015, 0.135), FRONT @ Matrix.Translation((0, 0.03, 0)) @ Matrix.Rotation(0.22, 4, "X") @ at(0, 0, 0.0675), PAPER)
    item.save()


def abzeichen() -> None:
    item = Item("abzeichen")
    outline = [(0.12, 0.09), (0.30, 0.055), (0.50, 0.045), (0.70, 0.055), (0.87, 0.10), (0.875, 0.30), (0.86, 0.55), (0.80, 0.72), (0.68, 0.87), (0.52, 0.975), (0.35, 0.87), (0.21, 0.70), (0.13, 0.52), (0.10, 0.30)]
    it.cutout(item.part, "abzeichen", FRONT, (0.075, 0.080), outline, 0.0035, OCHRE, hs.paint(0.85, 0.85, 0.80))
    item.save()


def kompass() -> None:
    """Plattenkompass, liegt flach in der Hand (Pivot unten Mitte, Pfeil nach vorne)."""
    item = Item("kompass")
    lying = Matrix(((1, 0, 0, 0), (0, 0, 1, -0.055), (0, -1, 0, 0.0035), (0, 0, 0, 1)))
    outline = [(0.06, 0.0), (0.94, 0.0), (1.0, 0.03), (1.0, 0.97), (0.94, 1.0), (0.06, 1.0), (0.0, 0.97), (0.0, 0.03)]
    it.cutout(item.part, "kompass", lying, (0.056, 0.110), outline, 0.005, hs.paint(0.86, 0.87, 0.86), hs.paint(0.80, 0.81, 0.80))
    centre = at(0.0, -0.055 + 0.110 * (1 - 0.632), 0.0061)
    it.turned(item.part, [(0.0245, 0.0), (0.0272, 0.0), (0.0275, 0.004), (0.0262, 0.0062), (0.0235, 0.0062), (0.0225, 0.0002)], DARK, 24, centre)
    pp.disc(item.part, centre @ at(0, 0, 0.0052), 0.0238, "clear_glass", 16, 1.0, (0.95, 0.97, 1.0))
    item.save()


def lagerbuch() -> None:
    """Altes Lagerbuch, steht leicht geneigt; vorne der Einband mit der Tanne."""
    item = Item("lagerbuch")
    wide, tall, thick = 0.165, 0.225, 0.042
    it.cutout(item.part, "lagerbuch", FRONT @ at(0, -thick / 2, 0), (wide, tall), [(0.03, 0.02), (0.98, 0.02), (0.98, 0.86), (0.03, 0.86)], 0.004, GREEN, material="cloth")
    low, high = tall * 0.14, tall * 0.98
    middle = (low + high) / 2
    pp.painted_box(item.part, (wide * 0.94, 0.004, high - low), at(0, -thick / 2 + 0.002, middle), tuple(c * 0.85 for c in GREEN), "cloth")
    pp.painted_box(item.part, (0.006, thick, high - low), at(wide * 0.455, 0, middle), tuple(c * 0.7 for c in GREEN), "cloth")
    pp.painted_box(item.part, (wide * 0.89, thick - 0.007, (high - low) * 0.95), at(0.002, 0, middle), PAPER)
    pp.painted_box(item.part, (0.012, 0.001, 0.05), at(-0.02, 0.006, low - 0.015), RED, "cloth")
    for points in item.part.points:
        points.z -= low - 0.036
    item.save()


def kamera() -> None:
    item = Item("kamera")
    wide, tall, deep = 0.130, 0.080, 0.045
    it.cutout(item.part, "kamera", FRONT @ at(0, -deep / 2, 0), (wide, tall), [(0.02, 0.02), (0.98, 0.02), (0.98, 0.98), (0.02, 0.98)], 0.002, DARK)
    pp.painted_box(item.part, (wide * 0.96, deep, tall * 0.66), at(0, 0, tall * 0.35), DARK)
    pp.painted_box(item.part, (wide * 0.96, deep, tall * 0.28), at(0, 0, tall * 0.84), STEEL)
    centre = at(-0.0005, deep / 2, tall * 0.39) @ Matrix.Rotation(-math.pi / 2, 4, "X")
    centre = centre @ at(-0.0135, 0, 0)
    it.turned(item.part, [(0.031, 0.0), (0.031, 0.010), (0.029, 0.012), (0.029, 0.022), (0.026, 0.026), (0.022, 0.026)], STEEL, 20, centre)
    it.turned(item.part, [(0.014, 0.016), (0.022, 0.026)], DARK, 20, centre, flip=True)
    pp.disc(item.part, centre @ at(0, 0, 0.0165), 0.0145, "plaster", 16, 0.4, hs.paint(0.10, 0.28, 0.32))
    pp.disc(item.part, centre @ at(0, 0, 0.0185), 0.0155, "clear_glass", 16, 1.0, (0.75, 0.95, 1.0))
    for x, r in ((0.045, 0.010), (-0.042, 0.009)):
        it.turned(item.part, [(r, 0.0), (r, 0.007), (r - 0.001, 0.008), (0.0, 0.008)], STEEL, 14, at(x, 0, tall * 0.98))
    item.save()


def trinkflasche() -> None:
    item = Item("trinkflasche")
    it.turned(item.part, [(0.0, 0.0), (0.034, 0.0), (0.036, 0.003), (0.036, 0.016)], STEEL, 16)
    it.turned(item.part, [(0.0362, 0.016), (0.0362, 0.165), (0.034, 0.180), (0.027, 0.194), (0.022, 0.200)], GREEN, 16)
    it.turned(item.part, [(0.024, 0.199), (0.0245, 0.203), (0.0245, 0.225), (0.022, 0.229), (0.0, 0.231)], DARK, 16)
    hs.pipe(item.part, [Vector((math.cos(a) * 0.017, 0, 0.229 + math.sin(a) * 0.022)) for a in [math.pi * k / 8 for k in range(9)]], 0.0035, "stoff_schwarz", 6)
    item.save()


def schlafsack() -> None:
    """Zusammengerollter Schlafsack, liegt quer (entlang X)."""
    item = Item("schlafsack")
    blue, inner = hs.paint(0.25, 0.37, 0.50), hs.paint(0.76, 0.54, 0.22)
    radius, half = 0.105, 0.20
    rows = []
    marks = [-1.0, -0.96, -0.72, -0.52, -0.48, -0.44, -0.2, 0, 0.2, 0.44, 0.48, 0.52, 0.72, 0.96, 1.0]
    for x in marks:
        tight = 0.84 if abs(abs(x) - 0.48) < 0.01 else (0.90 if abs(x) == 1.0 else (0.94 if abs(abs(x) - 0.48) < 0.05 else 1.0 - 0.035 * (abs(x) in (0.2, 0.72))))
        rows.append([Vector((x * half, math.cos(k / 16 * math.tau) * radius * tight, radius * 0.95 + math.sin(k / 16 * math.tau) * radius * tight * 0.95)) for k in range(16)])
    source = ms.Part()
    pp.surface(source, rows, "cloth", 0.5, blue, closed=True)
    source.face(rows[0][::-1], [(p.y, p.z) for p in rows[0]], "cloth", blue)
    source.face(rows[-1], [(p.y, p.z) for p in rows[-1]], "cloth", blue)
    it.outward(item.part, source, blue)
    for side in (-1, 1):                    # Spirale der Stirnseite
        x = side * (half + 0.001)
        spiral = [(math.cos(k / 34 * math.tau * 2.6) * (0.010 + 0.080 * k / 34), math.sin(k / 34 * math.tau * 2.6) * (0.010 + 0.080 * k / 34)) for k in range(35)]
        for shift, color in ((0.0, inner), (0.011, tuple(c * 0.6 for c in blue))):
            pp.painted_tube(item.part, [Vector((x, y * (1 + shift * 4), radius * 0.95 + z * (1 + shift * 4))) for y, z in spiral], 0.0052 if shift == 0 else 0.003, color, 4, "cloth")
    for x in (-0.48, 0.48):
        ring = [[Vector((x * half + dx, math.cos(k / 16 * math.tau) * radius * 0.87, radius * 0.95 + math.sin(k / 16 * math.tau) * radius * 0.87 * 0.95)) for k in range(16)] for dx in (-0.012, 0.012)]
        pp.surface(item.part, ring, "cloth", 0.4, DARK, closed=True)
        pp.surface(item.part, ring, "cloth", 0.4, DARK, closed=True, flip=True)
        pp.painted_box(item.part, (0.032, 0.012, 0.040), at(x * half, radius * 0.80, radius * 1.35) @ Matrix.Rotation(-0.45, 4, "X"), DARK)
    item.save()


def kochtopf() -> None:
    item = Item("kochtopf")
    it.turned(item.part, [(0.0, 0.0), (0.105, 0.0), (0.118, 0.008), (0.120, 0.020), (0.120, 0.135), (0.125, 0.140), (0.125, 0.146), (0.117, 0.148)], STEEL, 20)
    it.turned(item.part, [(0.119, 0.146), (0.121, 0.151), (0.085, 0.164), (0.030, 0.171), (0.0, 0.172)], tuple(c * 1.1 for c in STEEL), 20)
    it.turned(item.part, [(0.012, 0.170), (0.012, 0.178), (0.021, 0.184), (0.021, 0.192), (0.014, 0.197), (0.0, 0.198)], DARK, 12)
    for side in (-1, 1):
        pp.painted_box(item.part, (0.008, 0.030, 0.034), at(side * 0.124, 0, 0.125), tuple(c * 0.85 for c in STEEL))
        cs.bolt(item.part, (side * 0.128, 0, 0.118), (side, 0, 0), 0.007)
    hs.pipe(item.part, [Vector((math.cos(a) * 0.130, 0, 0.132 + math.sin(a) * 0.150)) for a in [math.pi * k / 16 for k in range(17)]], 0.0038, "stahl", 6)
    item.save()


def angelrute() -> None:
    """Griff am Pivot, Rute nach oben (1,55 m), Rolle vorne unten."""
    item = Item("angelrute")
    cork = hs.paint(0.80, 0.62, 0.40)
    it.turned(item.part, [(0.0, -0.21), (0.012, -0.21), (0.013, -0.20), (0.013, -0.185)], DARK, 10)
    it.turned(item.part, [(0.0125, -0.185), (0.014, -0.17), (0.0125, -0.06), (0.011, -0.03)], cork, 10)
    it.turned(item.part, [(0.0105, -0.035), (0.0125, -0.028), (0.0125, 0.045), (0.0105, 0.052)], STEEL, 10)
    it.turned(item.part, [(0.0115, 0.048), (0.013, 0.07), (0.010, 0.13), (0.006, 0.142)], cork, 10)
    it.turned(item.part, [(0.0062, 0.14), (0.0050, 0.55), (0.0035, 0.95), (0.0018, 1.55)], hs.paint(0.17, 0.28, 0.16), 7)
    for z, r in ((0.45, 0.014), (0.80, 0.011), (1.10, 0.008), (1.35, 0.006), (1.548, 0.005)):
        hs.pipe(item.part, [Vector((math.cos(k / 8 * math.tau) * r, 0.006 + r + math.sin(k / 8 * math.tau) * r, z)) for k in range(9)], 0.0011, "stahl", 4)
    cs.rope(item.part, [Vector((0, 0.045, 0.015))] + [Vector((0, 0.006 + r, z)) for z, r in ((0.45, 0.014), (0.80, 0.011), (1.10, 0.008), (1.35, 0.006), (1.548, 0.005))], 0.0006, 3)
    hs.pipe(item.part, [Vector((0, 0.010, -0.010)), Vector((0, 0.030, 0.0)), Vector((0, 0.050, -0.012))], 0.0045, "stahl", 6)
    reel = at(0, 0.066, -0.012)
    it.turned(item.part, [(0.0, -0.030), (0.016, -0.028), (0.020, -0.012), (0.014, -0.004), (0.014, 0.0), (0.021, 0.002), (0.021, 0.006), (0.015, 0.008)], STEEL, 14, reel)
    it.turned(item.part, [(0.0165, 0.008), (0.0165, 0.024)], hs.paint(0.86, 0.76, 0.42), 14, reel)
    it.turned(item.part, [(0.016, 0.024), (0.022, 0.026), (0.021, 0.032), (0.0, 0.034)], STEEL, 14, reel)
    hs.pipe(item.part, [reel @ Vector(p) for p in ((0, 0, -0.018), (0.032, 0, -0.018), (0.036, 0.012, -0.022), (0.037, 0.034, -0.026))], 0.0028, "stahl", 6)
    it.turned(item.part, [(0.0, -0.004), (0.007, -0.002), (0.007, 0.010), (0.0, 0.012)], DARK, 8, reel @ at(0.038, 0.036, -0.028) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    item.save()


def bogen() -> None:
    """Recurve-Bogen, Griff am Pivot, Sehne hinten (−Y)."""
    item = Item("bogen")
    wood = hs.paint(0.80, 0.56, 0.32)
    curve = [(-0.62, -0.045), (-0.60, -0.085), (-0.54, -0.105), (-0.42, -0.085), (-0.28, -0.035), (-0.12, 0.0), (0.0, 0.004)]
    line = curve + [(-z, y) for z, y in curve[-2::-1]]
    for (z0, y0), (z1, y1) in zip(line, line[1:]):
        middle = 1 - abs((z0 + z1) / 2) / 0.62
        size = (0.018 + 0.016 * middle, 0.011 + 0.017 * middle ** 1.5)
        a, b = Vector((0, y0, z0)), Vector((0, y1, z1))
        axis = (b - a).normalized()
        hs.box(item.part, (size[0], size[1], (b - a).length + 0.006), Matrix.Translation((a + b) / 2) @ Matrix.Rotation(math.atan2(-axis.y, axis.z), 4, "X"), hs.Wood("planks_fresh", wood, (1, 3)), random.Random(1))
    grip = hs.paint(0.28, 0.33, 0.18)
    it.turned(item.part, [(0.018, -0.062), (0.0215, -0.055), (0.0215, 0.055), (0.018, 0.062)], grip, 10, at(0, 0.003, 0), "cloth")
    for z in (-0.605, 0.605):
        cs.wrap(item.part, (0, -0.075, z * 0.985), (0, 0, 1), 0.012, 3, 0.0028)
    cs.rope(item.part, [Vector((0, -0.092, -0.60)), Vector((0, -0.094, 0)), Vector((0, -0.092, 0.60))], 0.0018, 4)
    item.save()


def pfeil() -> None:
    """Spielpfeil mit Saugnapf (ungefährlich); Pivot in der Mitte, Spitze nach vorne (+Y)."""
    item = Item("pfeil")
    along = Matrix.Rotation(-math.pi / 2, 4, "X")
    it.stick(item.part, [along @ Vector((0, 0, z)) for z in (-0.30, 0.0, 0.27)], [0.0045, 0.0045, 0.0045], hs.paint(0.92, 0.74, 0.44), 7)
    it.turned(item.part, [(0.0075, 0.255), (0.0085, 0.275), (0.0085, 0.290), (0.013, 0.300), (0.024, 0.322), (0.025, 0.326)], RED, 14, along)
    it.turned(item.part, [(0.004, 0.306), (0.025, 0.326)], tuple(c * 0.75 for c in RED), 14, along, flip=True)
    cs.wrap(item.part, (0, -0.195, 0), (0, 1, 0), 0.005, 3, 0.002)
    for k in range(3):
        turn = Matrix.Rotation(k * math.tau / 3 + math.pi / 2, 4, "Y")
        outline = [(0.004, -0.195), (0.022, -0.215), (0.026, -0.235), (0.024, -0.285), (0.014, -0.295), (0.004, -0.290)]
        points = [turn @ Vector((x, y, 0)) for x, y in outline]
        for order in (points, points[::-1]):
            item.part.face(order, [(p.y, p.x + p.z) for p in order], "cloth", hs.paint(0.36, 0.45, 0.20))
    item.save()


def gitarre() -> None:
    """Gitarre, Vorderseite nach vorne; Pivot unten in der Mitte (steht angelehnt oder liegt auf den Knien)."""
    item = Item("gitarre")
    wide, tall, deep = 0.475, 0.95, 0.095
    # Umriss des Korpus im Bildfeld (u, v), nur die Vorderseite ohne den gemalten Rand
    body = [(0.40, 0.445), (0.32, 0.47), (0.255, 0.515), (0.245, 0.565), (0.255, 0.61), (0.235, 0.66), (0.175, 0.73), (0.145, 0.80), (0.16, 0.88), (0.22, 0.935), (0.33, 0.962), (0.45, 0.965),
            (0.60, 0.955), (0.73, 0.93), (0.815, 0.885), (0.838, 0.82), (0.80, 0.75), (0.735, 0.685), (0.71, 0.64), (0.715, 0.59), (0.72, 0.54), (0.68, 0.485), (0.60, 0.455), (0.53, 0.447)]
    sides = hs.paint(0.42, 0.22, 0.11)
    base = FRONT @ at(0, 0, 0)
    it.cutout(item.part, "gitarre", base, (wide, tall), body[::-1], deep, sides, hs.paint(0.55, 0.31, 0.15))
    neck = [(0.437, 0.165), (0.525, 0.165), (0.548, 0.50), (0.427, 0.50)]
    front = -deep / 2 - 0.008
    it.cutout(item.part, "gitarre", base @ at(0, front + 0.012, 0), (wide, tall), neck, 0.026, hs.paint(0.35, 0.19, 0.10))
    head = [(0.405, 0.06), (0.45, 0.022), (0.545, 0.022), (0.585, 0.06), (0.56, 0.12), (0.527, 0.17), (0.435, 0.17), (0.425, 0.12)]
    it.cutout(item.part, "gitarre", base @ at(0, front + 0.012, 0), (wide, tall), head, 0.016, hs.paint(0.35, 0.19, 0.10))
    for side in (-1, 1):
        for k in range(3):
            spot = base @ Vector((side * 0.050 - 0.002, front + 0.012, tall * (0.955 - k * 0.042)))
            hs.pipe(item.part, [spot - Vector((side * -0.012, 0, 0)), spot + Vector((side * -0.006, 0, 0))], 0.003, "stahl", 5)
            it.blob(item.part, spot - Vector((side * 0.012, 0, 0)), (0.010, 0.008, 0.014), hs.paint(0.82, 0.80, 0.74), 6, 4)
    for k in range(6):                      # Saiten vom Steg bis zum Sattel
        x = (k - 2.5) * 0.0062
        hs.pipe(item.part, [base @ Vector((x * 1.25 - 0.0075, -deep / 2 - 0.007, tall * 0.215)), base @ Vector((x - 0.0075, front - 0.004, tall * 0.832))], 0.0006, "stahl", 3)
    pp.painted_box(item.part, (0.125, 0.008, 0.016), base @ at(-0.0055, -deep / 2 - 0.003, tall * 0.213), hs.paint(0.20, 0.12, 0.08))
    item.save()


def mundharmonika() -> None:
    item = Item("mundharmonika")
    long, deep = 0.105, 0.028
    pp.painted_box(item.part, (long, deep, 0.008), at(0, 0, 0.012), hs.paint(0.55, 0.34, 0.16))
    for k in range(10):
        pp.painted_box(item.part, (0.0055, 0.002, 0.005), at((k - 4.5) * 0.0093, deep / 2, 0.012), DARK)
    for side, z in ((1, 0.016), (-1, 0.008)):
        rows = []
        for y, h in ((-0.5, 0.0), (-0.46, 0.004), (-0.2, 0.0075), (0.2, 0.0065), (0.46, 0.002), (0.5, 0.0)):
            rows.append([Vector((x * long, y * deep, z + side * h * k)) for x, k in ((-0.5, 0.0), (-0.44, 0.55), (-0.38, 1.0), (0.38, 1.0), (0.44, 0.55), (0.5, 0.0))])
        pp.surface(item.part, rows, "plaster", 0.4, STEEL, flip=side < 0)
    for side in (-1, 1):
        cs.bolt(item.part, (side * long * 0.455, 0, 0.0195), (0, 0, 1), 0.0035)
    item.save()


def scarf_item(name: str, color: ms.Color, border: ms.Color) -> None:
    """Gebundenes Halstuch: gerollter Ring, Knoten, zwei Zipfel und das Dreieck im Nacken (steht aufrecht)."""
    item = Item(name)
    ring = []
    for k in range(17):
        a = math.pi * 1.5 + math.tau * (k / 16)
        ring.append(Vector((math.cos(a) * 0.085, -0.02 + 0.03 * math.sin(a), 0.165 + math.sin(a) * 0.075)))
    wide = [0.012 + 0.014 * math.sin(math.pi * k / 16) for k in range(17)]
    ms.tube(item.part, ring, wide, 8, "cloth", tile=0.4, colors=[tuple(c * (0.94 + 0.06 * (k % 2)) for c in color) for k in range(17)])
    edge = [p + Vector((0, 0.8 * w, 0.35 * w)) for p, w in zip(ring, wide)]
    pp.painted_tube(item.part, edge, 0.0032, border, 5, "cloth")
    it.blob(item.part, (0, 0.008, 0.088), (0.040, 0.034, 0.036), tuple(c * 1.05 for c in color), 9, 6, 0.8, "cloth")
    pp.painted_tube(item.part, [(-0.018, 0.021, 0.096), (0.0, 0.028, 0.090), (0.016, 0.022, 0.078)], 0.0035, border, 5, "cloth")
    for side in (-1, 1):                    # Zipfel
        points = [Vector((side * 0.006, 0.010, 0.082)), Vector((side * 0.052, 0.014, 0.040)), Vector((side * 0.034, 0.016, 0.0)), Vector((side * 0.004, 0.018, 0.046))]
        for order, light in ((points, 1.0), (points[::-1], 0.8)):
            item.part.face(order, [(p.x / 0.4, p.z / 0.4) for p in order], "cloth", tuple(c * light for c in color))
        pp.painted_tube(item.part, points[1:4], 0.0026, border, 4, "cloth")
        pp.painted_tube(item.part, points[:2], 0.0026, border, 4, "cloth")
    back = [Vector((-0.066, -0.004, 0.213)), Vector((0.066, -0.004, 0.213)), Vector((0.0, -0.012, 0.135))]
    for order, light in ((back, 0.85), (back[::-1], 1.0)):
        item.part.face(order, [(p.x / 0.4, p.z / 0.4) for p in order], "cloth", tuple(c * light for c in color))
    pp.painted_tube(item.part, [back[0], back[2], back[1]], 0.0028, border, 4, "cloth")
    item.save()


def halstuch() -> None:
    scarf_item("halstuch", GREEN, OCHRE)


def halstuch_eule() -> None:
    scarf_item("halstuch_eule", hs.paint(0.62, 0.24, 0.20), hs.paint(0.80, 0.66, 0.50))


def pfadikrawatte() -> None:
    scarf_item("pfadikrawatte", hs.paint(0.72, 0.13, 0.13), hs.paint(0.94, 0.92, 0.86))


def wimpel() -> None:
    item = Item("wimpel")
    it.stick(item.part, [(0, 0, -0.10), (0, 0, 0.10), (0, 0, 0.36), (0, 0, 0.385)], [0.0095, 0.0098, 0.0095, 0.0125], hs.paint(0.66, 0.44, 0.27))
    triangle = [(0.0, 0.0), (0.045, 0.02), (0.985, 0.525), (0.045, 0.99), (0.0, 1.0)]
    tall, long = 0.255, 0.30
    frame = Matrix.Translation((0, long / 2 + 0.010, 0.08)) @ Matrix.Rotation(math.pi / 2, 4, "Z")      # Bild schaut nach +X, Spitze vorne
    it.cutout(item.part, "wimpel", frame, (long, tall), triangle, 0.003, OCHRE, GREEN, "cloth")
    for z in (0.10, 0.31):
        cs.wrap(item.part, (0, 0, z), (0, 0, 1), 0.0105, 3, 0.0035)
        for side in (-1, 1):
            cs.rope(item.part, [Vector((0.010, 0, z)), Vector((0.018, side * 0.014 - 0.01, z - 0.018)), Vector((0.016, side * 0.020 - 0.012, z - 0.045))], 0.0028, 4)
    item.save()


# Länge in Metern, Länge zu Höhe des ganzen Bildes, Körper im Bild: (u, v oben, v unten) von der Schnauze bis zur Schwanzwurzel
FISH: dict[str, tuple[float, float, list[tuple[float, float, float]]]] = {
    "fish_trout": (0.38, 2.44, [(0.01, 0.55, 0.66), (0.10, 0.33, 0.70), (0.25, 0.20, 0.76), (0.42, 0.19, 0.79), (0.58, 0.25, 0.76), (0.72, 0.34, 0.66), (0.82, 0.40, 0.62), (0.88, 0.42, 0.62)]),
    "fish_perch": (0.30, 1.73, [(0.02, 0.58, 0.66), (0.12, 0.44, 0.76), (0.28, 0.29, 0.82), (0.42, 0.26, 0.82), (0.56, 0.33, 0.78), (0.70, 0.44, 0.67), (0.80, 0.49, 0.62), (0.86, 0.50, 0.62)]),
    "fish_pike": (0.62, 3.48, [(0.02, 0.33, 0.42), (0.12, 0.17, 0.56), (0.26, 0.08, 0.62), (0.42, 0.09, 0.71), (0.58, 0.16, 0.72), (0.72, 0.26, 0.64), (0.82, 0.32, 0.50), (0.87, 0.32, 0.48)]),
    "fish_whitefish": (0.36, 2.49, [(0.01, 0.50, 0.60), (0.10, 0.33, 0.66), (0.24, 0.23, 0.74), (0.42, 0.22, 0.79), (0.58, 0.28, 0.76), (0.72, 0.38, 0.62), (0.80, 0.42, 0.55), (0.85, 0.42, 0.54)]),
    "fish_char": (0.38, 2.50, [(0.02, 0.52, 0.62), (0.10, 0.34, 0.68), (0.24, 0.24, 0.77), (0.42, 0.24, 0.80), (0.58, 0.31, 0.78), (0.72, 0.41, 0.68), (0.82, 0.46, 0.58), (0.86, 0.46, 0.58)]),
}


def fish(name: str) -> None:
    """Fisch: gewölbter Körper mit dem Bild auf beiden Seiten, Flossen und Schwanz als flache Karte. Kopf nach vorne (+Y)."""
    item = Item(name)
    long, ratio, body = FISH[name]
    tall = long / ratio

    def spot(u: float, v: float, x: float) -> Vector:
        return Vector((x, long * (0.5 - u), tall * (1 - v)))
    card = [(0, 0), (1, 0), (1, 1), (0, 1)]
    for side in (-1, 1):
        points = [spot(u, v, side * 0.0006) for u, v in card]
        order = [0, 1, 2, 3] if side < 0 else [3, 2, 1, 0]
        item.part.face([points[i] for i in order], [it.picture_uv(name, *card[i]) for i in order], "item_pictures")
        rows, uvs = [], []
        for u, top, low in body:
            half = (low - top) * tall * 0.5 * 0.62
            line = [math.pi * k / 8 for k in range(9)]
            rows.append([spot(u, (top + low) / 2 - math.cos(a) * (low - top) / 2, side * math.sin(a) * half) for a in line])
            uvs.append([it.picture_uv(name, u, (top + low) / 2 - math.cos(a) * (low - top) / 2) for a in line])
        for i in range(len(rows) - 1):
            for j in range(8):
                corners = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                if side < 0:
                    corners.reverse()
                corners = corners[::-1]
                item.part.face([rows[a][b] for a, b in corners], [uvs[a][b] for a, b in corners], "item_pictures")
    item.save()


ALL = {make.__name__: make for make in (karte, postkarte, dankeskarte, abzeichen, kompass, lagerbuch, kamera, trinkflasche, schlafsack, kochtopf, angelrute, bogen, pfeil, gitarre,
                                       mundharmonika, halstuch, halstuch_eule, pfadikrawatte, wimpel)}
ALL.update({name: (lambda name=name: fish(name)) for name in FISH})
wanted = [name for name in os.environ.get("ITEMS", "").split(",") if name]
for name, make in ALL.items():
    if not wanted or name in wanted:
        mx.new_scene()
        make()
