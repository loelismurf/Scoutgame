# Ausrüstung, Spiel und Andenken (Auftrag 9). Flächen mit viel Zeichnung (Karte, Postkarte, Gitarre, Fische …) tragen
# ein Bildfeld (Material item_pictures, siehe tools/textures/build_item_pictures.py). Fische, Gitarre, Kompass und Kamera sind
# seit E-120 richtige Formen; ihre Masse stehen in lib/item_plans.py.
#
# Ausführen: python tools/blender/build_models.py make_gear --import     (einzeln: Umgebungsvariable ITEMS=gitarre,karte)

import math
import os
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import food_shapes as food  # noqa: E402
import house_shapes as hs  # noqa: E402
import item_plans as plans  # noqa: E402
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
        item.part.face(back[::-1], [(0, 0), (0.2, 0), (0.2, 0.4), (0, 0.4)], "smooth", PAPER)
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
    wide, long, center, radius = plans.COMPASS
    lying = Matrix(((1, 0, 0, 0), (0, 0, 1, -long / 2), (0, -1, 0, 0.0025), (0, 0, 0, 1)))
    corner = [(0.5 - math.cos(a) * 0.5, 0.5 - math.sin(a) * 0.5) for a in (0.0, 0.5, 1.0, math.pi / 2)]
    near, far = 0.075 * wide / long, 0.075                  # runde Ecken im Bildfeld
    outline = [(u * far * 2, v * near * 2) for u, v in corner] + [(1 - u * far * 2, v * near * 2) for u, v in corner[::-1]] \
        + [(1 - u * far * 2, 1 - v * near * 2) for u, v in corner] + [(u * far * 2, 1 - v * near * 2) for u, v in corner[::-1]]
    it.cutout(item.part, "kompass", lying, (wide, long), outline, 0.0036, hs.paint(0.80, 0.86, 0.85), hs.paint(0.76, 0.80, 0.79))
    middle = at(0.0, -long / 2 + center, 0.0044)
    it.turned(item.part, [(radius, 0.0), (radius + 0.0024, 0.0), (radius + 0.0026, 0.0034), (radius + 0.0014, 0.0050), (radius - 0.0002, 0.0050), (radius - 0.0006, 0.0004)], DARK, 24, middle)
    for k in range(36):                                     # Riffelung am Drehring
        pp.painted_box(item.part, (0.0014, 0.0012, 0.0030), middle @ Matrix.Rotation(k / 36 * math.tau, 4, "Z") @ at(0, radius + 0.0026, 0.0017), DARK)
    turn = middle @ Matrix.Rotation(0.42, 4, "Z") @ at(0, 0, 0.0022)
    for tip, color in ((0.0185, hs.paint(0.72, 0.10, 0.08)), (-0.0185, hs.paint(0.92, 0.92, 0.90))):
        points = [turn @ Vector(p) for p in ((0, tip, 0), (-math.copysign(0.0028, tip), 0, 0), (math.copysign(0.0028, tip), 0, 0))]
        item.part.face(points, [(0, 0), (0.01, 0), (0, 0.01)], "smooth", color)
    it.turned(item.part, [(0.0022, -0.0018), (0.0022, 0.0006), (0.0010, 0.0014), (0.0, 0.0015)], hs.paint(0.72, 0.58, 0.28), 10, turn)
    cord = [Vector((0.018, -long / 2 + 0.006, 0.0045)), Vector((0.020, -long / 2 - 0.006, 0.004)), Vector((0.010, -long / 2 - 0.028, 0.002)), Vector((-0.012, -long / 2 - 0.030, 0.002)),
            Vector((-0.004, -long / 2 - 0.012, 0.003)), Vector((0.016, -long / 2 + 0.005, 0.0045))]
    cs.rope(item.part, cord, 0.0011, 5)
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


def _camera_block(part: ms.Part, size: tuple[float, float, float], z: float, material: str, color: ms.Color, tile: float = 0.05) -> None:
    """Gehäuseteil mit runden Schmalseiten; size: Breite, Tiefe, Höhe, z: Unterkante."""
    wide, deep, high = size
    ends = 8
    ring = [Vector((wide / 2 - deep / 2 + math.cos(a) * deep / 2, math.sin(a) * deep / 2, 0)) for a in ((k / ends - 0.5) * math.pi for k in range(ends + 1))]
    ring += [Vector((-p.x, -p.y, 0)) for p in ring]
    bevel = min(0.0016, high / 4)
    rows = []
    for up, inset in ((0.0, bevel), (bevel, 0.0), (high - bevel, 0.0), (high, bevel)):
        rows.append([Vector((p.x * (1 - inset * 2 / wide), p.y * (1 - inset * 2 / deep), z + up)) for p in ring])
    source = ms.Part()
    pp.surface(source, rows, material, tile, color, closed=True, fine=False)
    source.face(rows[0][::-1], [(p.x / tile, p.y / tile) for p in rows[0][::-1]], material, color)
    source.face(rows[-1], [(p.x / tile, p.y / tile) for p in rows[-1]], material, color)
    it.outward(part, source, color)


def kamera() -> None:
    """Sucherkamera: Gehäuse mit Leder, Kappe aus Metall, Objektiv, Sucher, Auslöser und Räder."""
    item = Item("kamera")
    wide, deep, chrome = 0.130, 0.036, hs.paint(0.76, 0.76, 0.75)
    _camera_block(item.part, (wide, deep, 0.007), 0.0, "metal", chrome, 0.3)
    _camera_block(item.part, (wide - 0.002, deep - 0.001, 0.045), 0.007, "leather", hs.paint(0.13, 0.12, 0.12), 0.16)
    _camera_block(item.part, (wide, deep, 0.020), 0.052, "metal", chrome, 0.3)
    front = at(0, deep / 2, 0) @ Matrix.Rotation(-math.pi / 2, 4, "X")        # Z zeigt nach vorne (+Y)
    lens = front @ at(-0.004, -0.032, 0)
    it.turned(item.part, [(0.0275, -0.001), (0.0275, 0.004), (0.0262, 0.005), (0.0235, 0.005)], chrome, 24, lens)
    it.turned(item.part, [(0.0235, 0.004), (0.0235, 0.013), (0.0225, 0.014), (0.0225, 0.016)], DARK, 24, lens)
    for k in range(40):                                     # gerändelter Ring für die Schärfe
        pp.painted_box(item.part, (0.0016, 0.0010, 0.0070), lens @ Matrix.Rotation(k / 40 * math.tau, 4, "Z") @ at(0, 0.0236, 0.0085), DARK)
    it.turned(item.part, [(0.0222, 0.015), (0.0222, 0.023), (0.0212, 0.0245), (0.0195, 0.0245)], chrome, 24, lens)
    it.turned(item.part, [(0.0135, 0.0165), (0.0165, 0.0190), (0.0195, 0.0245)], hs.paint(0.09, 0.09, 0.10), 24, lens, flip=True)
    rows = [[lens @ Vector((math.cos(k / 24 * math.tau) * r, math.sin(k / 24 * math.tau) * r, z)) for k in range(24)] for r, z in ((0.0138, 0.0166), (0.0100, 0.0186), (0.0052, 0.0198), (0.0004, 0.0202))]
    pp.surface(item.part, rows, "smooth", 0.4, hs.paint(0.055, 0.075, 0.12), closed=True, fine=False)
    for x, w, h, color in ((-0.043, 0.017, 0.011, hs.paint(0.07, 0.09, 0.12)), (0.030, 0.010, 0.008, hs.paint(0.07, 0.09, 0.12)), (0.050, 0.011, 0.008, hs.paint(0.72, 0.70, 0.62))):
        frame = front @ at(x, -0.0625, 0)                   # Sucher, Messfenster, Lichtfenster
        pp.painted_box(item.part, (w + 0.003, h + 0.003, 0.0024), frame, DARK)
        pp.painted_box(item.part, (w, h, 0.0030), frame, color, "smooth")
    for x, r, h in ((0.046, 0.0105, 0.0065), (-0.046, 0.0095, 0.0080), (0.018, 0.0080, 0.0050)):
        it.turned(item.part, [(r, 0.0), (r, h - 0.001), (r - 0.001, h), (0.0, h)], chrome, 20, at(x, 0, 0.072))
        for k in range(24):
            pp.painted_box(item.part, (0.0010, 0.0010, h * 0.7), at(x, 0, 0.072 + h * 0.45) @ Matrix.Rotation(k / 24 * math.tau, 4, "Z") @ at(0, r, 0), chrome)
    it.turned(item.part, [(0.0050, 0.0), (0.0050, 0.002), (0.0036, 0.0022), (0.0036, 0.0055), (0.0, 0.0060)], chrome, 14, at(0.031, 0.004, 0.072))
    pp.painted_box(item.part, (0.020, 0.018, 0.0030), at(-0.014, 0, 0.0735), chrome)                   # Zubehörschuh
    pp.painted_box(item.part, (0.014, 0.0185, 0.0020), at(-0.014, 0, 0.0745), DARK)
    pp.painted_box(item.part, (0.012, 0.0010, 0.0050), at(-0.043, -deep / 2 - 0.0003, 0.0630), DARK)     # Einblick hinten
    strap = [Vector((side * (wide / 2 + 0.002), 0, 0.060)) for side in (-1, 1)]
    for side, spot in zip((-1, 1), strap):
        hs.pipe(item.part, [spot + Vector((side * math.cos(a) * 0.004, 0, math.sin(a) * 0.004)) for a in (k / 10 * math.tau for k in range(11))], 0.0008, "stahl", 6)
    hang = [strap[0] + Vector((-0.004, 0, -0.002)), Vector((-0.085, -0.010, 0.030)), Vector((-0.080, -0.030, 0.003)), Vector((-0.030, -0.045, 0.002)), Vector((0.035, -0.043, 0.002)),
            Vector((0.082, -0.028, 0.003)), Vector((0.086, -0.010, 0.030)), strap[1] + Vector((0.004, 0, -0.002))]
    pp.leather(item.part, hang, 0.009, Vector((0, 0.4, 1)).normalized())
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
    deep, top_y = 0.095, 0.0475
    outline = plans.guitar_outline()
    left, low, right, high = plans.GUITAR_AREA

    def wood_uv(x: float, z: float) -> tuple[float, float]:
        return it.picture_uv("holz_dunkel", min(max(x / 0.40 + 0.5, 0), 1), min(max(1 - z / 0.56, 0), 1))

    def bulge(x: float, z: float) -> float:                 # der Boden ist leicht gewölbt
        return 0.010 * max(0.0, 1 - (x / 0.17) ** 2) * max(0.0, 1 - ((z - 0.27) / 0.27) ** 2)
    rings = [[(x * k, 0.27 + (z - 0.27) * k) for x, z in outline] for k in (1.0, 0.72, 0.42, 0.14)]
    count = len(outline)
    # vorne ist +Y; von vorne gesehen liegt +X links, das Bild läuft darum gespiegelt
    for ring, inner in zip(rings, rings[1:] + [None]):
        for face_y, is_front in ((top_y, True), (-top_y, False)):
            def spot(p: tuple[float, float]) -> Vector:
                return Vector((-p[0], face_y if is_front else face_y - bulge(*p), p[1]))

            def uv(p: tuple[float, float]) -> tuple[float, float]:
                return it.picture_uv("gitarre", (p[0] - left) / (right - left), (high - p[1]) / (high - low)) if is_front else wood_uv(*p)
            quads = [ring] if inner is None else [[ring[k], ring[(k + 1) % count], inner[(k + 1) % count], inner[k]] for k in range(count)]
            for corners in quads:
                corners = corners if is_front else corners[::-1]
                item.part.face([spot(p) for p in corners], [uv(p) for p in corners], "item_pictures")
    way = 0.0
    for k in range(count):                                  # Zargen
        a, b = outline[k], outline[(k + 1) % count]
        step = math.dist(a, b)
        u0, u1 = (abs((way / 0.36) % 2 - 1), abs(((way + step) / 0.36) % 2 - 1))
        way += step
        corners = [Vector((-a[0], -top_y, a[1])), Vector((-b[0], -top_y, b[1])), Vector((-b[0], top_y, b[1])), Vector((-a[0], top_y, a[1]))]
        item.part.face(corners, [it.picture_uv("holz_dunkel", x, y) for x, y in ((0.1, u0), (0.1, u1), (0.4, u1), (0.4, u0))], "item_pictures")
    loop = [Vector((-x, 0, z)) for x, z in outline] + [Vector((-outline[0][0], 0, outline[0][1]))]
    for y in (top_y - 0.0008, -top_y + 0.0008):
        pp.painted_tube(item.part, [p + Vector((0, y, 0)) for p in loop], 0.0018, hs.paint(0.86, 0.80, 0.64), 4, "smooth")

    nut, bridge = plans.GUITAR_NUT, plans.GUITAR_BRIDGE
    ebony, bone = hs.paint(0.11, 0.075, 0.06), hs.paint(0.90, 0.86, 0.74)
    board_top = top_y + 0.0068

    def neck_wide(z: float) -> float:
        return 0.0215 + (nut - z) * 0.0165
    rows = []                                               # Hals: hinten rund, oben dünner
    for z in (0.500, 0.530, 0.545, 0.60, 0.68, 0.76, nut):
        half, thick = neck_wide(z), 0.020 + (nut - z) * 0.012 + (0.040 if z < 0.51 else 0.022 if z < 0.535 else 0.0)
        rows.append([Vector((math.cos(a) * half, top_y + 0.001 - math.sin(a) * thick, z)) for a in (k / 10 * math.pi for k in range(11))])
    for a, b in zip(rows, rows[1:]):
        for k in range(10):
            corners = [a[k], b[k], b[k + 1], a[k + 1]]
            item.part.face(corners, [wood_uv(p.x * 2, p.z - 0.35) for p in corners], "item_pictures")
    low_board = plans.GUITAR_HOLE[0] + plans.GUITAR_HOLE[1] + 0.012
    ends = [(-neck_wide(low_board), low_board), (neck_wide(low_board), low_board), (neck_wide(nut), nut), (-neck_wide(nut), nut)]
    front, back = [Vector((x, board_top, z)) for x, z in ends], [Vector((x, top_y - 0.001, z)) for x, z in ends]
    item.part.face(front[::-1], [(p.x * 3, p.z * 3) for p in front[::-1]], "smooth", ebony)
    for k in range(4):
        n = (k + 1) % 4
        item.part.face([front[k], front[n], back[n], back[k]], [(0, 0), (0.1, 0), (0.1, 0.02), (0, 0.02)], "smooth", ebony)
    scale = nut - bridge
    for k in range(1, 20):                                  # Bünde und Punkte
        z = bridge + scale * 2 ** (-k / 12)
        if z > low_board + 0.004:
            pp.painted_box(item.part, (neck_wide(z) * 1.96, 0.0012, 0.0014), at(0, board_top + 0.0004, z), STEEL)
        if k in (3, 5, 7, 9, 12, 15):
            z = bridge + scale * (2 ** (-k / 12) + 2 ** (-(k - 1) / 12)) / 2
            for x in ((-0.010, 0.010) if k == 12 else (0.0,)):
                pp.disc(item.part, at(x, board_top + 0.0003, z) @ Matrix.Rotation(-math.pi / 2, 4, "X"), 0.0030, "smooth", 12, 0.1, bone)
    pp.painted_box(item.part, (neck_wide(nut) * 2, 0.0095, 0.005), at(0, top_y + 0.0045, nut + 0.0022), bone, "smooth")

    half = [(0.0215, 0.0), (0.024, 0.012), (0.034, 0.030), (0.0365, 0.120), (0.031, 0.140), (0.016, 0.146), (0.0, 0.142)]        # Kopfplatte, leicht nach hinten geneigt
    plate = half + [(-x, z) for x, z in half[-2::-1]]
    lean = at(0, top_y - 0.004, nut + 0.004) @ Matrix.Rotation(0.20, 4, "X")
    for y, is_front in ((0.007, True), (-0.007, False)):
        for tri in pp._triangles(plate):
            corners = [plate[i] for i in (tri if not is_front else tri[::-1])]
            item.part.face([lean @ Vector((x, y, z)) for x, z in corners], [wood_uv(x * 2, z * 2) for x, z in corners], "item_pictures")
    for (x0, z0), (x1, z1) in zip(plate, plate[1:] + plate[:1]):
        corners = [(x0, 0.007, z0), (x1, 0.007, z1), (x1, -0.007, z1), (x0, -0.007, z0)]
        item.part.face([lean @ Vector(p) for p in corners], [wood_uv(p[0] * 2, p[2] * 2 + p[1]) for p in corners], "item_pictures")
    posts = []
    for side in (-1, 1):
        for k in range(3):
            z = 0.040 + k * 0.034
            post = lean @ at(side * 0.021, 0.007, z) @ Matrix.Rotation(-math.pi / 2, 4, "X")
            it.turned(item.part, [(0.0052, 0.0), (0.0052, 0.0014), (0.0030, 0.0018), (0.0030, 0.0085), (0.0, 0.0090)], STEEL, 12, post)
            posts.append((side, k, lean @ Vector((side * 0.021, 0.012, z))))
            hs.pipe(item.part, [lean @ Vector((side * 0.030, -0.002, z)), lean @ Vector((side * 0.047, -0.002, z))], 0.0017, "stahl", 6)
            it.blob(item.part, (0, 0, 0), (0.0125, 0.0065, 0.0165), bone, 7, 5, 0.85, frame=lean @ at(side * 0.052, -0.002, z))
            pp.painted_box(item.part, (0.011, 0.006, 0.013), lean @ at(side * 0.022, -0.0095, z), STEEL)

    rows = []                                               # Steg mit Steckern und Stegeinlage
    for z, y in ((-0.017, 0.0), (-0.015, 0.0045), (-0.004, 0.0085), (0.007, 0.0085), (0.015, 0.0035), (0.017, 0.0)):
        rows.append([Vector((x, top_y - 0.0004 + y * k, bridge + z * (0.62 + 0.38 * k))) for x, k in ((-0.084, 0.05), (-0.076, 0.50), (-0.046, 1.0), (0.046, 1.0), (0.076, 0.50), (0.084, 0.05))])
    source = ms.Part()
    pp.surface(source, rows, "smooth", 0.2, ebony)
    for corners in source.faces:
        points = [source.points[i] for i in corners]
        facing = (points[1] - points[0]).cross(points[2] - points[0])
        points = points if facing.y > 0 else points[::-1]
        item.part.face(points, [(p.x * 4, p.z * 4) for p in points], "smooth", ebony)
    pp.painted_box(item.part, (0.074, 0.0070, 0.0026), at(0, top_y + 0.0095, bridge + 0.004), bone, "smooth")
    order = [(1, 0), (1, 1), (1, 2), (-1, 2), (-1, 1), (-1, 0)]        # welche Saite an welcher Mechanik endet
    for k in range(6):
        near, away = (2.5 - k) * 0.0108, (2.5 - k) * 0.0068
        it.turned(item.part, [(0.0026, 0.0), (0.0028, 0.0030), (0.0, 0.0044)], bone, 8, at(near, top_y + 0.0078, bridge - 0.007) @ Matrix.Rotation(-math.pi / 2, 4, "X"))
        end = next(p for side, row, p in posts if (side, row) == order[k])
        line = [Vector((near, top_y + 0.0085, bridge - 0.005)), Vector((near, top_y + 0.0134, bridge + 0.004)), Vector((away, board_top + 0.0030, nut + 0.002)), end]
        pp.painted_tube(item.part, line, 0.00060 - 0.00006 * k, hs.paint(0.72, 0.56, 0.34) if k < 4 else hs.paint(0.80, 0.80, 0.80), 4, "metal")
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
        pp.surface(item.part, rows, "tinted", 0.4, STEEL, flip=side < 0)
    for side in (-1, 1):
        cs.bolt(item.part, (side * long * 0.455, 0, 0.0195), (0, 0, 1), 0.0035)
    item.save()


def scarf_item(name: str, color: ms.Color, border: ms.Color) -> None:
    item = Item(name)
    food.scarf(item.part, color, border)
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


def fish(name: str) -> None:
    """Fisch: runder Körper, einzelne Flossen, Augen. Kopf nach vorne (+Y), Pivot unten in der Mitte."""
    item = Item(name)
    plan = plans.FISH[name]
    long = plan.body_long
    drop = max(low for _, _, low, _ in plan.body) * long + 0.004
    head_y = plan.long / 2

    def skin(s: float, angle: float, side: int, lift: float = 0.0) -> Vector:
        """Punkt auf der Haut; s: Maul bis Schwanzwurzel, angle: 0 = Rücken, 1 = Bauch."""
        up, low, half = (value * long for value in plan.at(s))
        a = angle * math.pi
        z = math.cos(a) * (up if a < math.pi / 2 else low)
        return Vector((side * (half + lift) * math.sin(a) ** 0.86, head_y - s * long, drop + z))

    def face(corners: list[Vector], uvs: list[tuple[float, float]], out: Vector) -> None:
        normal = (corners[1] - corners[0]).cross(corners[2] - corners[0])
        order = range(len(corners)) if normal.dot(out) > 0 else range(len(corners) - 1, -1, -1)
        item.part.face([corners[i] for i in order], [it.picture_uv(name, *uvs[i]) for i in order], "item_pictures")
    places = [0.0, 0.012, 0.03, 0.055, 0.085, 0.12, 0.16, 0.205] + [0.205 + (1 - 0.205) * k / 14 for k in range(1, 15)]
    turns = 14
    for side in (-1, 1):
        for s0, s1 in zip(places, places[1:]):
            for k in range(turns):
                spots = [(s0, k / turns), (s1, k / turns), (s1, (k + 1) / turns), (s0, (k + 1) / turns)]
                corners = [skin(s, a, side) for s, a in spots]
                keep = [i for i in range(4) if (corners[i] - corners[i - 1]).length > 1e-6]
                middle = sum(corners, Vector()) / 4
                face([corners[i] for i in keep], [(spots[i][0], spots[i][1] * plans.BODY_SHARE * 0.995) for i in keep], Vector((middle.x, 0, (middle.z - drop) * 0.4)))
    tip = [skin(0.0, k / turns, side) for side, line in ((1, range(turns + 1)), (-1, range(turns - 1, 0, -1))) for k in line]
    face(tip, [(0.004, 0.32)] * len(tip), Vector((0, 1, 0)))

    def fin(tile: str, base: list[Vector], tops: list[Vector], bend: Vector) -> None:
        """Flosse zwischen Ansatz und Spitze, von beiden Seiten sichtbar, leicht gebogen."""
        number, steps = plans.FIN_TILES.index(tile), 3
        columns = len(base)
        table = [[base[c].lerp(tops[c], r / steps) + bend * math.sin(r / steps * math.pi * 0.5) * math.sin((c + 0.5) / columns * math.pi) for c in range(columns)] for r in range(steps + 1)]
        for r in range(steps):
            for c in range(columns - 1):
                spots = [(r, c), (r, c + 1), (r + 1, c + 1), (r + 1, c)]
                corners = [table[i][j] for i, j in spots]
                uvs = [((number + 0.03 + 0.94 * j / (columns - 1)) / len(plans.FIN_TILES), 0.998 - (0.984 - plans.FIN_TOP) * i / steps) for i, j in spots]
                for out in (Vector((1, 0.01, 0.02)), Vector((-1, -0.01, -0.02))):
                    face(corners, uvs, out)
    columns = 6
    for fins, angle, way in ((plan.back, 0.0, 1), (plan.belly, 1.0, -1)):
        for shape in fins:
            base, tops = [], []
            for c in range(columns):
                t = c / (columns - 1)
                foot = skin(shape.begin + (shape.end - shape.begin) * t, angle, 1) - Vector((0, 0, way * 0.004 * long / 0.33))
                base.append(foot)
                tops.append(foot + Vector((0, -shape.sweep * long * (0.75 + 0.45 * t), way * shape.high * long)))
            fin(shape.tile, base, tops, Vector((0.006 * long, 0, 0)))
    for shape in plan.pairs:
        for side in (-1, 1):
            base, tops = [], []
            for c in range(columns):
                t = c / (columns - 1)
                foot = skin(shape.begin + (shape.end - shape.begin) * t, 0.80 if shape.begin < 0.3 else 0.90, side, -0.002)
                base.append(foot)
                spread = Vector((side * 0.62, -shape.sweep / shape.high - 0.35 * t, -0.62)).normalized()
                tops.append(foot + spread * shape.high * long + Vector((0, -0.10 * shape.high * long * t, 0)))
            fin(shape.tile, base, tops, Vector((side * 0.008 * long, 0, 0)))
    out, half = plan.tail
    base, tops = [], []
    for c in range(9):
        t = c / 8
        z = 1 - 2 * t
        base.append(skin(0.985, 0.0, 1).lerp(skin(0.985, 1.0, 1), t))
        tops.append(Vector((0, head_y - long * (1.0 + out), drop + z * half * long)))
    fin("tail", base, tops, Vector((0.012 * long, 0, 0)))

    where, angle, radius = plan.eye
    iris = {"fish_perch": hs.paint(0.72, 0.42, 0.12), "fish_pike": hs.paint(0.76, 0.60, 0.20), "fish_whitefish": hs.paint(0.82, 0.83, 0.80)}.get(name, hs.paint(0.66, 0.50, 0.22))
    for side in (-1, 1):
        middle = skin(where, angle, side)
        ahead, over = skin(where - 0.01, angle, side) - skin(where + 0.01, angle, side), skin(where, angle - 0.03, side) - skin(where, angle + 0.03, side)
        normal = ahead.cross(over).normalized()
        normal = normal if normal.x * side > 0 else -normal
        size = radius * long * 2
        frame = Matrix.Translation(middle) @ normal.to_track_quat("Z", "Y").to_matrix().to_4x4()
        it.blob(item.part, (0, 0, 0), (size, size, size * 0.55), iris, 8, 5, 0.8, "smooth", frame)
        it.blob(item.part, (0, 0, size * 0.10), (size * 0.56, size * 0.56, size * 0.42), hs.paint(0.03, 0.03, 0.035), 7, 4, 1.0, "smooth", frame)
    item.save()


ALL = {make.__name__: make for make in (karte, postkarte, dankeskarte, abzeichen, kompass, lagerbuch, kamera, trinkflasche, schlafsack, kochtopf, angelrute, bogen, pfeil, gitarre,
                                       mundharmonika, halstuch, halstuch_eule, pfadikrawatte, wimpel)}
ALL.update({name: (lambda name=name: fish(name)) for name in plans.FISH})
wanted = [name for name in os.environ.get("ITEMS", "").split(",") if name]
for name, make in ALL.items():
    if not wanted or name in wanted:
        mx.new_scene()
        make()
