# Materialien und Lebensmittel (Auftrag 9): was im Rucksack liegt, als kleines Modell (Pivot unten in der Mitte).
# Apfel, Brot, Ei und Wolle haben kein Konzeptbild.
#
# Ausführen: python tools/blender/build_models.py make_goods --import     (einzeln: Umgebungsvariable ITEMS=zopf,apfel)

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
from house_shapes import WARM  # noqa: E402
from item_shapes import STEEL, Item, blob  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

BLUEBERRY: ms.Color = hs.paint(0.24, 0.27, 0.42)
RASPBERRY: ms.Color = hs.paint(0.72, 0.16, 0.24)
LEAF: ms.Color = hs.paint(0.36, 0.50, 0.20)
CRUST: ms.Color = hs.paint(0.74, 0.42, 0.15)
SACKING: ms.Color = hs.paint(0.80, 0.66, 0.47)


def leaf(part: ms.Part, base, tip, wide: float, color: ms.Color = LEAF, lift: float = 0.0) -> None:
    """Blatt aus vier Dreiecken, beidseitig sichtbar."""
    base, tip = Vector(base), Vector(tip)
    side = (tip - base).cross(Vector((0, 0, 1))).normalized() * wide / 2
    middle = (base + tip) / 2 + Vector((0, 0, lift))
    for a, b in ((base, middle - side), (middle - side, tip), (tip, middle + side), (middle + side, base)):
        light = 1.0 if (a - base).length < 1e-6 or (b - tip).length < 1e-6 else 0.82
        for corners in ((a, b, middle), (b, a, middle)):
            part.face(list(corners), [(0.1, 0.1), (0.2, 0.1), (0.15, 0.2)], "plaster", tuple(c * light for c in color))


def holz() -> None:
    rng = random.Random(101)
    item = Item("holz")
    for x, z in ((-0.062, 0.058), (0.062, 0.058), (0.0, 0.165)):
        ms.tube(item.part, [Vector((x, -0.15, z)), Vector((x, 0, z + 0.002)), Vector((x, 0.15, z))], [0.058, 0.060, 0.057], 11, "bark_fir", tile=0.5, repeat=1, caps=("wood_end", "wood_end"), bumps=0.05, rng=rng)
    item.save()


def bretter() -> None:
    rng = random.Random(102)
    item = Item("bretter")
    for k, (x, turn) in enumerate(((0.004, 0.02), (-0.006, -0.03), (0.0, 0.015))):
        hs.wood_beam(item.part, Matrix.Rotation(turn, 4, "Z"), (x, -0.25, 0.016 + k * 0.035), (x, 0.25, 0.016 + k * 0.035), (0.14, 0.030), hs.HONEY, rng, Vector((0, 0, 1)), 0.003, 1)
    item.save()


def stein() -> None:
    rng = random.Random(103)
    item = Item("stein")
    ms.stone(item.part, (0.17, 0.13, 0.15), at(-0.02, -0.03, 0.068), rng, 2, 16, 0.5)
    ms.stone(item.part, (0.09, 0.08, 0.065), at(-0.03, 0.065, 0.030), rng, 2, 6, 0.5, 0.0, (1.15, 1.1, 1.0))
    ms.stone(item.part, (0.11, 0.09, 0.085), at(0.072, 0.045, 0.040), rng, 2, 8, 0.5, 0.0, (1.1, 1.06, 1.0))
    item.save()


def fasern() -> None:
    rng = random.Random(104)
    item = Item("fasern")
    straw = hs.paint(0.80, 0.70, 0.50)
    for k in range(34):
        a, r = rng.uniform(0, math.tau), math.sqrt(rng.random())
        spots = []
        for t, spread in ((-1, 0.055), (-0.55, 0.045), (0, 0.020), (0.55, 0.042), (1, 0.055)):
            spots.append(Vector((t * 0.17 * rng.uniform(0.85, 1.05), math.cos(a) * r * spread + rng.uniform(-0.006, 0.006), 0.045 + math.sin(a) * r * spread * 0.8)))
        light = rng.uniform(0.75, 1.1)
        for turn in (Vector((0, 0.0042, 0.001)), Vector((0, 0.001, 0.0042))):
            rows = [[p - turn * (0.3 if i in (0, 4) else 1), p + turn * (0.3 if i in (0, 4) else 1)] for i, p in enumerate(spots)]
            for flip in (False, True):
                pp.surface(item.part, rows, "plaster", 0.3, tuple(c * light for c in straw), flip=flip)
    cs.wrap(item.part, (0, 0, 0.045), (1, 0, 0), 0.024, 4, 0.0045)
    item.save()


def seil() -> None:
    item = Item("seil")
    for level, (count, radius) in enumerate(((3, 0.125), (3, 0.125), (2, 0.118))):
        for k in range(count):
            cs.ring(item.part, Vector((0.003 * level, 0.002 * k, 0.012 + level * 0.021)), Vector((radius - k * 0.021, 0, 0)), Vector((0, radius - k * 0.021, 0)), 0.0115, 18, 6)
    cs.rope(item.part, [Vector(p) for p in ((0.05, 0.095, 0.058), (0.075, 0.075, 0.078), (0.10, 0.03, 0.064), (0.125, -0.01, 0.045), (0.150, -0.03, 0.014))], 0.0115, 6)
    item.save()


def stoff() -> None:
    item = Item("stoff")
    color = hs.paint(0.58, 0.61, 0.43)
    spiral = []
    for k in range(29):
        a, r = k / 28 * math.tau * 2.25, 0.010 + 0.050 * k / 28
        spiral.append((math.cos(a) * r, math.sin(a) * r + 0.062))
    spiral += [(0.075, 0.020), (0.115, 0.004), (0.165, 0.003)]
    rows = [[Vector((x, y, max(z, 0.003))) for x, z in spiral] for y in (-0.15, 0.15)]
    pp.surface(item.part, rows, "cloth", 0.5, color)
    pp.surface(item.part, rows, "cloth", 0.5, tuple(c * 0.75 for c in color), flip=True)
    for y in (-0.146, 0.146):               # Rolle innen nicht hohl
        pp.disc(item.part, at(0, y, 0.062) @ Matrix.Rotation(-math.copysign(math.pi / 2, y), 4, "X"), 0.052, "cloth", 14, 0.5, tuple(c * 0.55 for c in color))
    item.save()


def naegel() -> None:
    item = Item("naegel")
    iron = hs.paint(0.34, 0.34, 0.36)
    for x, y, turn in ((-0.028, 0.0, 0.5), (0.004, 0.018, -0.2), (0.032, -0.014, 0.9), (0.0, -0.03, 2.4)):
        frame = at(x, y, 0.0065) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y")
        it.turned(item.part, [(0.0004, -0.035), (0.0030, -0.022), (0.0034, 0.030), (0.0070, 0.031), (0.0072, 0.034), (0.0, 0.037)], iron, 6, frame)
    item.save()


def farbe() -> None:
    item = Item("farbe")
    paint = hs.paint(0.62, 0.19, 0.17)
    it.turned(item.part, [(0.052, 0.0), (0.054, 0.003), (0.054, 0.108), (0.058, 0.111), (0.058, 0.116), (0.052, 0.117)], STEEL, 16)
    it.turned(item.part, [(0.052, 0.095), (0.052, 0.117)], tuple(c * 0.6 for c in STEEL), 16, flip=True)
    pp.disc(item.part, at(0, 0, 0.098), 0.0525, "plaster", 16, 0.4, paint)
    for turn, long in ((0.5, 0.040), (0.8, 0.022), (2.3, 0.030)):
        out = Vector((math.cos(turn), math.sin(turn), 0))
        pp.painted_tube(item.part, [out * 0.056 + Vector((0, 0, 0.117)), out * 0.0565 + Vector((0, 0, 0.117 - long))], 0.005, paint, 5)
    lean = at(0.098, 0.03, 0.006) @ Matrix.Rotation(-0.42, 4, "Y")
    hs.box(item.part, (0.036, 0.011, 0.034), lean @ at(0, 0, 0.018), WARM, random.Random(1), "ziegel")
    pp.painted_box(item.part, (0.038, 0.013, 0.026), lean @ at(0, 0, 0.047), STEEL)
    it.stick(item.part, [lean @ Vector((0, 0, z)) for z in (0.058, 0.075, 0.12, 0.155)], [0.012, 0.0065, 0.0075, 0.0085], sides=8)
    item.save()


def beeren() -> None:
    rng = random.Random(105)
    item = Item("beeren")
    spots = [(0, 0, 0)] + [(math.cos(k * 1.047), math.sin(k * 1.047), 0) for k in range(6)] + [(0.55 * math.cos(k * 2.09 + 0.5), 0.55 * math.sin(k * 2.09 + 0.5), 0.8) for k in range(3)] + [(0.05, 0.02, 1.5)]
    for k, (x, y, z) in enumerate(spots):
        red = k in (2, 5, 8, 10)
        middle = Vector((x * 0.0235, y * 0.0235, 0.0115 + z * 0.0165))
        if red:
            blob(item.part, middle, (0.021, 0.021, 0.025), RASPBERRY, 8, 5)
            for j in range(14):             # Himbeere: kleine Kugeln
                lift, turn = rng.uniform(-0.5, 1.2), rng.uniform(0, math.tau)
                out = Vector((math.cos(turn) * math.cos(lift), math.sin(turn) * math.cos(lift), math.sin(lift)))
                blob(item.part, middle + out * 0.0095, (0.008, 0.008, 0.008), tuple(c * rng.uniform(0.9, 1.25) for c in RASPBERRY), 5, 3)
        else:
            blob(item.part, middle, (0.0245, 0.0245, 0.0225), BLUEBERRY, 9, 6, 0.6)
            pp.disc(item.part, Matrix.Translation(middle + Vector((0, 0, 0.0114))), 0.0045, "plaster", 6, 0.2, tuple(c * 0.4 for c in BLUEBERRY))
    leaf(item.part, (-0.012, -0.02, 0.03), (-0.045, -0.045, 0.035), 0.026, lift=0.004)
    leaf(item.part, (-0.02, -0.005, 0.03), (-0.058, 0.0, 0.026), 0.024, tuple(c * 0.85 for c in LEAF), lift=0.004)
    item.save()


def mehl() -> None:
    item = Item("mehl")
    rows = [(0.055, 0.0), (0.075, 0.012), (0.080, 0.060), (0.072, 0.110), (0.066, 0.130), (0.076, 0.148), (0.074, 0.156), (0.064, 0.150)]
    rings = [[Vector((math.cos(k / 14 * math.tau) * r * (1.03 if k % 2 else 0.97), math.sin(k / 14 * math.tau) * r * 0.82 * (1.03 if k % 2 else 0.97), z)) for k in range(14)] for r, z in rows]
    pp.surface(item.part, rings, "cloth", 0.5, SACKING, closed=True, shade=lambda i, j: 0.72 + 0.04 * min(i, 7) if j % 2 else 0.66 + 0.04 * min(i, 7))
    heap = [[Vector((math.cos(k / 14 * math.tau) * r, math.sin(k / 14 * math.tau) * r * 0.82, z)) for k in range(14)] for r, z in ((0.066, 0.143), (0.050, 0.160), (0.028, 0.176), (0.002, 0.182))]
    pp.surface(item.part, heap, "plaster", 0.3, hs.paint(0.97, 0.95, 0.90), closed=True)
    scoop = at(0.085, 0.055, 0.016) @ Matrix.Rotation(0.5, 4, "Z") @ Matrix.Rotation(1.05, 4, "Y")
    half = [[scoop @ Vector((math.cos(a) * 0.018, math.sin(a) * 0.020, z)) for a in [math.pi * (1.0 + k / 6) for k in range(7)]] for z in (-0.035, 0.03)]
    for flip in (False, True):
        pp.surface(item.part, half, "plaster", 0.3, hs.paint(0.66, 0.44, 0.24), flip=flip)
    it.stick(item.part, [scoop @ Vector((0, -0.008, z)) for z in (0.028, 0.045, 0.085)], [0.017, 0.006, 0.007], sides=7)
    item.save()


def milch() -> None:
    item = Item("milch")
    it.turned(item.part, [(0.030, 0.0), (0.033, 0.004), (0.033, 0.085), (0.028, 0.104), (0.020, 0.122)], hs.paint(0.97, 0.95, 0.90), 14)
    pp.disc(item.part, at(0, 0, 0.122), 0.020, "plaster", 14, 0.4, hs.paint(0.97, 0.95, 0.90))
    pp.lathe(item.part, NONE, [(0.032, 0.0), (0.0355, 0.004), (0.0355, 0.086), (0.030, 0.108), (0.0215, 0.128), (0.0205, 0.148), (0.023, 0.152)], "clear_glass", 14, 1.0, (0.95, 0.97, 1.0))
    it.turned(item.part, [(0.0245, 0.150), (0.0255, 0.153), (0.0245, 0.162), (0.0, 0.164)], STEEL, 14)
    item.save()


def gemuese() -> None:
    rng = random.Random(106)
    item = Item("gemuese")
    weave = hs.paint(0.62, 0.43, 0.24)
    sides, rows = 20, [(0.085, 0.0), (0.105, 0.03), (0.120, 0.065), (0.128, 0.10), (0.130, 0.12)]
    for i in range(len(rows) * 2 - 1):      # geflochtene Ringe: abwechselnd aussen und innen
        t = i / (len(rows) * 2 - 2) * (len(rows) - 1)
        a, b, s = rows[int(t)], rows[min(int(t) + 1, len(rows) - 1)], t - int(t)
        r, z = a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s
        points = [Vector((math.cos(k / sides * math.tau) * (r + (0.004 if (k + i) % 2 else -0.004)), math.sin(k / sides * math.tau) * (r + (0.004 if (k + i) % 2 else -0.004)), z + 0.008)) for k in range(sides + 1)]
        ms.tube(item.part, points, [0.0085] * len(points), 5, "plaster", tile=0.3, colors=[tuple(c * (0.85 + 0.3 * (k % 2)) for c in weave) for k in range(sides + 1)])
    it.turned(item.part, [(0.08, 0.002), (0.118, 0.10)], tuple(c * 0.45 for c in weave), 14, flip=True)
    pp.disc(item.part, at(0, 0, 0.085), 0.115, "plaster", 14, 0.4, hs.paint(0.20, 0.13, 0.08))
    arc = [Vector((math.cos(a) * 0.126, 0, 0.115 + math.sin(a) * 0.150)) for a in [math.pi * k / 12 for k in range(13)]]
    ms.tube(item.part, arc, [0.008] * 13, 6, "plaster", tile=0.3, colors=[tuple(c * (0.85 + 0.3 * (k % 2)) for c in weave) for k in range(13)])
    for x, y, s in ((0.01, 0.055, 1.0), (0.045, 0.02, 0.9), (0.0, -0.03, 1.1), (0.03, -0.065, 0.9), (-0.02, 0.015, 0.95)):
        blob(item.part, (x, y, 0.120), (0.070 * s, 0.054 * s, 0.048 * s), hs.paint(0.70, 0.52, 0.30), 8, 5, 0.75)
    for k, (x, y) in enumerate(((-0.055, 0.045), (-0.062, 0.0), (-0.050, -0.045))):      # Rüebli mit Kraut
        low, high = Vector((x + 0.03, y, 0.095)), Vector((x - 0.055, y + 0.01, 0.165))
        axis = (high - low).normalized()
        ms.tube(item.part, [low, low + axis * 0.05, high], [0.004, 0.013, 0.017], 7, "plaster", tile=0.3, colors=[hs.paint(0.90, 0.42, 0.10)] * 3, caps=("", "plaster"))
        for j in range(5):
            leaf(item.part, high, high + axis * 0.05 + Vector((rng.uniform(-0.03, 0.02), rng.uniform(-0.035, 0.035), rng.uniform(0.0, 0.03))), 0.016)
    low, high = Vector((0.055, 0.045, 0.10)), Vector((0.115, 0.035, 0.185))                # Lauch
    ms.tube(item.part, [low, (low + high) / 2, high], [0.014, 0.013, 0.015], 8, "plaster", tile=0.3, colors=[hs.paint(0.92, 0.92, 0.80), hs.paint(0.72, 0.80, 0.50), hs.paint(0.40, 0.56, 0.25)])
    for j in range(5):
        leaf(item.part, high - (high - low) * 0.05, high + Vector((0.035 + 0.01 * (j % 2), (j - 2) * 0.022, 0.05 - 0.008 * abs(j - 2))), 0.022, hs.paint(0.34, 0.52, 0.24))
    item.save()


def kraeuter() -> None:
    rng = random.Random(107)
    item = Item("kraeuter")
    for k in range(11):
        turn = -0.75 + 1.5 * k / 10
        tip = Vector((math.sin(turn) * 0.10, rng.uniform(-0.025, 0.025), 0.018 + math.cos(turn) * 0.0 + 0.012 * (k % 3)))
        start, bend = Vector((-math.sin(turn) * 0.018, -0.075, 0.012)), Vector((0, -0.02, 0.016))
        end = Vector((math.sin(turn) * 0.075, 0.055 + math.cos(turn) * 0.045, tip.z))
        pp.painted_tube(item.part, [start, bend, end], 0.0018, tuple(c * 0.8 for c in LEAF), 4)
        soft = k % 3 == 0
        for j in range(3 if soft else 6):   # Salbei: grosse graue Blätter, sonst kleine grüne
            spot = bend + (end - bend) * (0.35 + 0.65 * (j + 1) / (3 if soft else 6))
            out = Vector((rng.uniform(-1, 1), rng.uniform(0.0, 1), rng.uniform(-0.1, 0.45))).normalized()
            leaf(item.part, spot, spot + out * (0.062 if soft else 0.036), 0.028 if soft else 0.018,
                 hs.paint(0.56, 0.63, 0.46) if soft else tuple(c * rng.uniform(0.8, 1.25) for c in LEAF), 0.004)
    cs.wrap(item.part, (0, -0.022, 0.016), (0, 1, 0), 0.0085, 4, 0.0028)
    item.save()


def pilze() -> None:
    item = Item("pilze")
    for x, y, s, lean in ((-0.022, -0.012, 1.0, 0.08), (0.035, -0.006, 0.78, -0.16)):
        frame = at(x, y, 0) @ Matrix.Rotation(lean, 4, "Y") @ Matrix.Scale(s, 4)
        it.turned(item.part, [(0.012, 0.0), (0.021, 0.006), (0.022, 0.020), (0.016, 0.045), (0.013, 0.058)], hs.paint(0.88, 0.80, 0.66), 10, frame)
        it.turned(item.part, [(0.013, 0.057), (0.036, 0.052), (0.041, 0.056)], hs.paint(0.76, 0.66, 0.45), 14, frame, flip=False)
        it.turned(item.part, [(0.041, 0.056), (0.040, 0.066), (0.030, 0.081), (0.015, 0.089), (0.001, 0.091)], hs.paint(0.42, 0.22, 0.12), 14, frame)
    yellow = hs.paint(0.93, 0.66, 0.16)     # Eierschwamm: Trichter mit welligem Rand
    rows = [[Vector((0.012 + math.cos(k / 14 * math.tau) * r * (1 + w * math.sin(k * 2.7)), 0.042 + math.sin(k / 14 * math.tau) * r * (1 + w * math.sin(k * 1.9)), z + w * 0.03 * math.sin(k * 2.2))) for k in range(14)]
            for r, z, w in ((0.007, 0.0, 0), (0.009, 0.015, 0), (0.014, 0.028, 0.05), (0.030, 0.040, 0.18), (0.027, 0.043, 0.18), (0.010, 0.036, 0.0), (0.001, 0.033, 0.0))]
    pp.surface(item.part, rows, "plaster", 0.3, yellow, closed=True, shade=lambda i, j: (1.0 if j % 2 else 0.8) if i in (2, 3) else 0.95)
    item.save()


def kekse() -> None:
    rng = random.Random(108)
    item = Item("kekse")
    for x, y, z, lean in ((-0.03, 0.0, 0.010, 0.0), (0.035, -0.012, 0.010, 0.05), (0.004, 0.012, 0.029, -0.12), (0.01, 0.052, 0.030, 1.0)):
        frame = at(x, y, z) @ Matrix.Rotation(-lean, 4, "X") @ Matrix.Rotation(rng.uniform(0, 6), 4, "Z")
        rings = [[frame @ Vector((math.cos(k / 13 * math.tau) * r * (1 + 0.05 * math.sin(k * 2.1)), math.sin(k / 13 * math.tau) * r * (1 + 0.05 * math.sin(k * 1.7)), h)) for k in range(13)]
                 for r, h in ((0.030, -0.009), (0.036, -0.003), (0.034, 0.004), (0.022, 0.008), (0.001, 0.009))]
        pp.surface(item.part, rings, "plaster", 0.2, hs.paint(0.80, 0.56, 0.29), closed=True, shade=lambda i, j: 0.75 + 0.07 * i)
        pp.disc(item.part, frame @ at(0, 0, -0.009) @ Matrix.Rotation(math.pi, 4, "X"), 0.030, "plaster", 13, 0.2, hs.paint(0.62, 0.40, 0.18))
        for _ in range(7):
            a, r = rng.uniform(0, math.tau), rng.uniform(0.004, 0.026)
            blob(item.part, (0, 0, 0), (0.008, 0.007, 0.006), hs.paint(0.26, 0.14, 0.08), 5, 3, 0.8, frame=frame @ at(math.cos(a) * r, math.sin(a) * r, 0.0075))
    item.save()


def zopf() -> None:
    """Geflochtener Zopf: überlappende schräge Wülste, links und rechts abwechselnd."""
    item = Item("zopf")
    count = 11
    for k in range(count):
        t = k / (count - 1)
        y = -0.145 + 0.29 * t
        wide = 0.060 * (0.55 + 0.45 * math.sin(math.pi * min(max(t, 0.06), 0.94)) ** 0.6)
        side = 1 if k % 2 else -1
        frame = at(side * wide * 0.33, y, 0.036 * (0.6 + wide * 6)) @ Matrix.Rotation(side * 0.62, 4, "Z") @ Matrix.Rotation(side * 0.18, 4, "Y")
        size = (wide * 1.55, 0.064, 0.060 * (0.62 + wide * 6.2))
        rows = []
        for i in range(7):
            lift = math.pi * i / 6
            r = max(math.sin(lift), 0.02)
            rows.append([frame @ Vector((math.cos(j / 10 * math.tau) * r * size[0] / 2, math.sin(j / 10 * math.tau) * r * size[1] / 2, -math.cos(lift) * size[2] / 2)) for j in range(10)])
        pale, brown = hs.paint(0.90, 0.68, 0.36), hs.paint(0.66, 0.32, 0.09)
        for i in range(6):                  # oben glänzend braun, an den Seiten heller
            color = tuple(p + (b - p) * min(max(0.0, (i - 1) / 2.5), 1.0) for p, b in zip(pale, brown))
            pp.surface(item.part, rows[i:i + 2], "plaster", 0.3, color, closed=True)
    item.save()


def brot() -> None:
    item = Item("brot")
    rows = []
    for i in range(9):
        t = -1 + 2 * i / 8
        r = max(math.sqrt(max(1 - abs(t) ** 2.6, 0)), 0.03)
        rows.append([Vector((math.cos(a) * 0.075 * r, t * 0.125, 0.004 + max(math.sin(a), -0.12) * 0.085 * r + 0.008)) for a in [k / 14 * math.tau for k in range(14)]][::-1])
    pp.surface(item.part, rows, "plaster", 0.3, hs.paint(0.62, 0.36, 0.16), closed=True, shade=lambda i, j: 1.0 if 7 < j < 13 else 0.75)
    for y in (-0.06, 0.0, 0.06):            # Einschnitte, hell und bemehlt
        points = [Vector((x, y + x * 0.35, 0.0935 * math.sqrt(max(1 - (x / 0.078) ** 2, 0)) * math.sqrt(1 - (abs(y) / 0.125) ** 2.6) + 0.013)) for x in (-0.045, -0.022, 0, 0.022, 0.045)]
        pp.painted_tube(item.part, points, 0.0055, hs.paint(0.92, 0.78, 0.54), 5)
    item.save()


def apfel() -> None:
    item = Item("apfel")
    rows = [(0.001, 0.006), (0.014, 0.0), (0.028, 0.008), (0.037, 0.028), (0.039, 0.044), (0.033, 0.062), (0.020, 0.071), (0.009, 0.068), (0.001, 0.060)]
    rings = [[Vector((math.cos(k / 14 * math.tau) * r, math.sin(k / 14 * math.tau) * r, z)) for k in range(14)] for r, z in rows]
    red, yellow = hs.paint(0.76, 0.14, 0.12), hs.paint(0.86, 0.66, 0.22)
    for i in range(8):
        share = (0.35, 0.15, 0, 0, 0, 0.08, 0.3, 0.9)[i]
        pp.surface(item.part, rings[i:i + 2], "plaster", 0.3, tuple(r + (y - r) * share for r, y in zip(red, yellow)), closed=True, shade=lambda _i, j: 1.0 if j % 3 else 0.85)
    pp.painted_tube(item.part, [(0, 0, 0.060), (0.003, 0, 0.078), (0.008, 0, 0.088)], 0.0018, hs.paint(0.34, 0.22, 0.12), 5)
    leaf(item.part, (0.004, 0, 0.078), (0.034, 0.012, 0.084), 0.017, lift=0.005)
    item.save()


def ei() -> None:
    """Drei Eier in einem Büschel Stroh."""
    rng = random.Random(121)
    item = Item("ei")
    for x, y, turn, color in ((-0.026, 0.0, 0.5, (0.90, 0.72, 0.55)), (0.026, 0.004, 2.4, (0.94, 0.84, 0.70)), (0.0, 0.040, 4.1, (0.84, 0.62, 0.45))):
        place = at(x, y, 0.026) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(1.2, 4, "X") @ at(0, 0, -0.026)
        pp.lathe(item.part, place, [(0.001, 0.0), (0.016, 0.005), (0.0225, 0.022), (0.019, 0.041), (0.010, 0.054), (0.001, 0.058)], "plaster", 14, 0.3, hs.paint(*color))
    for _ in range(46):
        turn = rng.uniform(0, math.tau)
        spot = Vector((math.cos(turn) * rng.uniform(0.02, 0.062), 0.014 + math.sin(turn) * rng.uniform(0.02, 0.058), rng.uniform(0.002, 0.014)))
        along = Vector((math.cos(turn + 1.5), math.sin(turn + 1.5), rng.uniform(-0.05, 0.3))) * rng.uniform(0.016, 0.034)
        pp.painted_tube(item.part, [spot - along, spot + along], 0.0014, hs.paint(0.87, 0.71, 0.36), 3)
    item.save()


def wolle() -> None:
    """Ein Bausch geschorene Schafwolle, mit einer Schnur gebunden."""
    rng = random.Random(122)
    item = Item("wolle")
    for k in range(13):
        turn, far = k * 2.4, 0.062 * math.sqrt(k / 13)
        spot = Vector((math.cos(turn) * far, math.sin(turn) * far, 0.040 + (1 - k / 13) * 0.032 + rng.uniform(-0.008, 0.008)))
        size = rng.uniform(0.066, 0.082)
        ball = ms.Part()
        ms.stone(ball, (size, size * 0.95, size * 0.85), Matrix.Translation(spot) @ Matrix.Rotation(rng.uniform(0, 3), 4, "Z"), rng, detail=2, cuts=0)
        pp.recolor(item.part, ball, tuple(c * rng.uniform(0.92, 1.0) for c in hs.paint(0.94, 0.90, 0.81)), "plaster", 0.12)
    ring = [(math.cos(k / 14 * math.tau) * 0.080, 0.0, 0.054 + math.sin(k / 14 * math.tau) * 0.056) for k in range(15)]
    pp.painted_tube(item.part, ring, 0.003, hs.paint(0.66, 0.28, 0.20), 5)
    item.save()


def garn() -> None:
    """Garnknäuel aus Wolle, mit zwei Stricknadeln."""
    rng = random.Random(131)
    item = Item("garn")
    red = hs.paint(0.70, 0.27, 0.20)
    middle = Vector((0, 0, 0.046))
    blob(item.part, middle, (0.084, 0.084, 0.084), tuple(c * 0.7 for c in red), 12, 8, 0.75)
    for k in range(14):                     # Fadenlagen: Ringe in wechselnder Richtung
        axis = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized()
        across = axis.orthogonal().normalized()
        lift = rng.uniform(-0.55, 0.55)
        r = 0.0435 * math.sqrt(1 - lift * lift)
        cs_points = [middle + axis * 0.0435 * lift + (across * math.cos(a) + axis.cross(across) * math.sin(a)) * r for a in [j / 9 * math.tau for j in range(10)]]
        pp.painted_tube(item.part, cs_points, 0.0036, tuple(c * rng.uniform(0.85, 1.2) for c in red), 4)
    pp.painted_tube(item.part, [(0.035, -0.02, 0.012), (0.062, -0.035, 0.004), (0.085, -0.01, 0.004), (0.10, -0.03, 0.004)], 0.0036, red, 4)
    for side in (-1, 1):
        low, high = Vector((side * -0.045, 0.012 * side, 0.018)), Vector((side * 0.075, 0.012 * side, 0.120))
        it.stick(item.part, [low, high], [0.0022, 0.0030], sides=6)
        blob(item.part, high, (0.012, 0.012, 0.012), hs.paint(0.90, 0.72, 0.24), 7, 4)
    item.save()


def _folded(item: Item, layers: list, size: tuple[float, float], thick: float) -> None:
    """Gefaltetes Tuch: Lagen mit runder Kante vorne."""
    for k, color in enumerate(layers):
        x, y, z = size[0] / 2 - 0.002 * (k % 2), size[1] / 2 - 0.0025 * (k % 3), 0.001 + k * thick
        ring = [Vector((0, -y + thick / 2 + math.cos(a) * thick / 2, z + thick / 2 + math.sin(a) * thick / 2)) for a in [math.pi * (1.5 - j / 5) for j in range(6)]]
        ring += [Vector((0, y, z + thick * 0.96)), Vector((0, y, z))]
        rows = [[p + Vector((side * x, 0, 0)) for p in ring] for side in (-1, 1)]
        pp.surface(item.part, rows, "cloth", 0.4, color, closed=True, flip=True, shade=lambda _i, j: 0.82 + 0.06 * (j % 4))
        for side in (-1, 1):
            face = [p + Vector((side * x, 0, 0)) for p in ring]
            face = face if side < 0 else face[::-1]
            item.part.face(face, [(p.y * 3, p.z * 3) for p in face], "cloth", tuple(c * 0.75 for c in color))
            item.part.face(face[::-1], [(p.y * 3, p.z * 3) for p in face[::-1]], "cloth", tuple(c * 0.75 for c in color))


def wolldecke() -> None:
    """Gefaltete Wolldecke mit Streifen."""
    item = Item("wolldecke")
    grey, red, cream = hs.paint(0.50, 0.50, 0.48), hs.paint(0.66, 0.20, 0.17), hs.paint(0.90, 0.86, 0.76)
    _folded(item, [grey, grey, grey, grey, grey], (0.26, 0.19), 0.017)
    for x, wide, color in ((-0.075, 0.022, red), (-0.048, 0.010, cream), (0.075, 0.022, red), (0.048, 0.010, cream)):
        top = 0.001 + 5 * 0.017 + 0.0006
        rows = [[Vector((x + side * wide / 2, y, z)) for y, z in ((-0.0965, 0.010), (-0.0965, top - 0.010), (-0.086, top), (0.094, top))] for side in (-1, 1)]
        pp.surface(item.part, rows, "cloth", 0.4, color)
        pp.surface(item.part, rows, "cloth", 0.4, color, flip=True)
    for side in (-1, 1):                    # Fransen
        for k in range(12):
            y = -0.085 + k * 0.0155
            pp.painted_tube(item.part, [(side * 0.129, y, 0.074), (side * 0.140, y, 0.066), (side * 0.143, y + 0.003, 0.048)], 0.0022, cream, 3)
    item.save()


def blache() -> None:
    """Zeltblache: olivgrünes Tuch, gefaltet und verschnürt, mit Ösen."""
    item = Item("blache")
    green = hs.paint(0.42, 0.47, 0.30)
    _folded(item, [green, tuple(c * 1.08 for c in green), green, tuple(c * 1.08 for c in green)], (0.27, 0.20), 0.016)
    for x in (-0.07, 0.07):
        loop = [Vector((x, y, z)) for y, z in ((-0.104, 0.002), (-0.106, 0.034), (-0.098, 0.068), (0.0, 0.069), (0.100, 0.068), (0.104, 0.034), (0.104, 0.002))]
        pp.painted_tube(item.part, loop, 0.0036, hs.paint(0.86, 0.76, 0.55), 5)
    for side in (-1, 1):
        pp.painted_tube(item.part, [(side * 0.07, -0.02, 0.071), (side * 0.03, -0.045, 0.073), (0.0, -0.015, 0.075)], 0.0036, hs.paint(0.86, 0.76, 0.55), 5)
        pp.painted_tube(item.part, [(0.0, -0.015, 0.075), (side * 0.032, 0.022, 0.073), (side * 0.045, -0.005, 0.071)], 0.0036, hs.paint(0.86, 0.76, 0.55), 5)
        for y in (-0.075, 0.08):            # Ösen
            cs.ring(item.part, Vector((side * 0.118, y, 0.0665)), Vector((0.007, 0, 0)), Vector((0, 0.007, 0)), 0.0020, 10, 4)
    item.save()


def schlangenbrot() -> None:
    """Teig, um einen Stecken gewickelt und über der Glut gebacken."""
    item = Item("schlangenbrot")
    low, high = Vector((0, -0.19, 0.020)), Vector((0, 0.17, 0.026))
    it.stick(item.part, [low, (low + high) / 2, high], [0.0065, 0.0060, 0.0048], sides=7)
    pale, brown = hs.paint(0.88, 0.66, 0.36), hs.paint(0.66, 0.37, 0.14)
    spots, colors, radii = [], [], []
    for k in range(73):
        t = k / 72
        a = t * math.tau * 6
        middle = low + (high - low) * (0.44 + 0.54 * t)
        spots.append(middle + Vector((math.cos(a) * 0.0165, 0, math.sin(a) * 0.0165)))
        share = 0.5 + 0.5 * math.sin(a * 0.5 + 1.2) * 0.8
        colors.append(tuple(p + (b - p) * share for p, b in zip(pale, brown)))
        radii.append(0.0135 * min(1.0, 0.35 + 6 * min(t, 1 - t)))
    ms.tube(item.part, spots, radii, 7, "plaster", tile=0.3, colors=colors, caps=("plaster", "plaster"))
    item.save()


def _bowl(item: Item, color, filling, level: float = 0.046) -> None:
    it.turned(item.part, [(0.034, 0.0), (0.036, 0.006), (0.056, 0.022), (0.071, 0.048), (0.074, 0.060), (0.070, 0.0605)], color, 18)
    it.turned(item.part, [(0.070, 0.0605), (0.066, 0.046), (0.05, 0.024)], tuple(c * 0.8 for c in color), 18)
    pp.disc(item.part, at(0, 0, level), 0.067, "plaster", 18, 0.4, filling)


def gemuesesuppe() -> None:
    rng = random.Random(134)
    item = Item("gemuesesuppe")
    _bowl(item, hs.paint(0.36, 0.52, 0.60), hs.paint(0.86, 0.56, 0.20))
    for k in range(15):
        a, r = k * 2.4, 0.054 * math.sqrt((k + 0.5) / 15)
        spot = at(math.cos(a) * r, math.sin(a) * r, 0.0475) @ Matrix.Rotation(rng.uniform(0, 3), 4, "Z") @ Matrix.Rotation(rng.uniform(-0.3, 0.3), 4, "X")
        if k % 3 == 0:                      # Rüebli
            it.turned(item.part, [(0.0, -0.002), (0.0095, -0.002), (0.0095, 0.003), (0.0, 0.0035)], hs.paint(0.92, 0.42, 0.09), 9, spot)
        elif k % 3 == 1:                    # Kartoffel
            pp.painted_box(item.part, (0.014, 0.013, 0.011), spot, hs.paint(0.93, 0.80, 0.47))
        else:                               # Lauch
            cs.ring(item.part, spot.translation + Vector((0, 0, 0.0015)), Vector((0.0075, 0, 0)), Vector((0, 0.0075, 0)), 0.0022, 9, 4)
    for k in range(6):
        a = k * 1.05 + 0.4
        base = Vector((math.cos(a) * 0.03, math.sin(a) * 0.03, 0.051))
        leaf(item.part, base, base + Vector((math.cos(a * 3) * 0.013, math.sin(a * 3) * 0.013, 0.001)), 0.008)
    it.stick(item.part, [(0.02, 0.0, 0.052), (0.07, 0.02, 0.072), (0.115, 0.036, 0.088)], [0.0045, 0.0040, 0.0052], sides=6)
    item.save()


def beerenkompott() -> None:
    """Einmachglas mit Beeren, Stoffdeckel und Schnur."""
    rng = random.Random(135)
    item = Item("beerenkompott")
    it.turned(item.part, [(0.0, 0.003), (0.034, 0.003), (0.036, 0.008), (0.036, 0.062), (0.0, 0.064)], hs.paint(0.50, 0.07, 0.16), 16)
    for k in range(18):
        a = k * 2.4
        blob(item.part, (math.cos(a) * 0.0315, math.sin(a) * 0.0315, 0.012 + 0.046 * (k / 17)), (0.014, 0.014, 0.014), BLUEBERRY if k % 3 == 0 else tuple(c * rng.uniform(0.75, 1.1) for c in RASPBERRY), 6, 4)
    pp.lathe(item.part, NONE, [(0.036, 0.0), (0.041, 0.005), (0.041, 0.066), (0.035, 0.076), (0.035, 0.084)], "clear_glass", 16, 1.0, (0.97, 0.98, 1.0))
    cloth = hs.paint(0.86, 0.83, 0.74)
    rows = []
    for r, z, wave in ((0.001, 0.0905, 0.0), (0.034, 0.089, 0.0), (0.0385, 0.082, 0.0), (0.0375, 0.075, 0.0), (0.050, 0.063, 0.10)):
        rows.append([Vector((math.cos(k / 24 * math.tau) * r * (1 + wave * math.cos(k * math.pi)), math.sin(k / 24 * math.tau) * r * (1 + wave * math.cos(k * math.pi)), z)) for k in range(24)])
    for flip in (False, True):
        pp.surface(item.part, rows, "cloth", 0.2, cloth if flip else hs.paint(0.80, 0.32, 0.27), closed=True, flip=flip, shade=lambda _i, j: 1.0 if j % 2 else 0.82)
    cs.wrap(item.part, (0, 0, 0.0755), (0, 0, 1), 0.0385, 2, 0.0022)
    item.save()


def _pan(item: Item) -> None:
    iron = hs.paint(0.20, 0.20, 0.21)
    it.turned(item.part, [(0.0, 0.0), (0.070, 0.0), (0.086, 0.024), (0.089, 0.025), (0.0855, 0.0255), (0.070, 0.005), (0.0, 0.005)], iron, 20)
    it.stick(item.part, [(0.0, -0.084, 0.021), (0.0, -0.135, 0.034), (0.0, -0.195, 0.036)], [0.0075, 0.0065, 0.0085], sides=7)


def ruehrei() -> None:
    rng = random.Random(136)
    item = Item("ruehrei")
    _pan(item)
    for k in range(26):
        a, r = k * 2.4, 0.060 * math.sqrt((k + 0.5) / 26)
        blob(item.part, (math.cos(a) * r, math.sin(a) * r, 0.011 + rng.uniform(0, 0.008)), (rng.uniform(0.022, 0.034), rng.uniform(0.018, 0.026), rng.uniform(0.012, 0.018)),
             hs.paint(0.98, rng.uniform(0.74, 0.86), rng.uniform(0.22, 0.45)), 7, 4, 0.8)
    for k in range(13):                     # Schnittlauch
        a, r = k * 2.0, 0.050 * math.sqrt((k + 0.5) / 13)
        spot = Vector((math.cos(a) * r, math.sin(a) * r, 0.0275))
        along = Vector((math.cos(a * 2.7), math.sin(a * 2.7), 0.0)) * 0.0045
        pp.painted_tube(item.part, [spot - along, spot + along], 0.0017, hs.paint(0.24, 0.50, 0.16), 4)
    item.save()


def pilzpfanne() -> None:
    rng = random.Random(137)
    item = Item("pilzpfanne")
    _pan(item)
    pp.disc(item.part, at(0, 0, 0.0085), 0.072, "plaster", 18, 0.4, hs.paint(0.52, 0.33, 0.16))
    for k in range(13):                     # Pilzscheiben: Hut und Stiel
        a, r = k * 2.4, 0.057 * math.sqrt((k + 0.5) / 13)
        frame = at(math.cos(a) * r, math.sin(a) * r, 0.0125 + 0.003 * (k % 3)) @ Matrix.Rotation(rng.uniform(0, 6), 4, "Z") @ Matrix.Rotation(rng.uniform(-0.35, 0.35), 4, "X")
        yellow = k % 3 == 0
        cap = hs.paint(0.93, 0.62, 0.16) if yellow else hs.paint(0.46, 0.26, 0.13)
        blob(item.part, (0, 0.006, 0), (0.028, 0.015, 0.008), cap, 8, 4, 0.85, frame=frame)
        blob(item.part, (0, -0.005, 0), (0.011, 0.020, 0.007), cap if yellow else hs.paint(0.90, 0.80, 0.62), 6, 4, 0.85, frame=frame)
    for k in range(8):
        a = k * 2.2 + 0.5
        base = Vector((math.cos(a) * 0.035, math.sin(a) * 0.035, 0.024))
        leaf(item.part, base, base + Vector((math.cos(a * 3) * 0.015, math.sin(a * 3) * 0.015, 0.002)), 0.009)
    item.save()


def bratfisch() -> None:
    """Gebratene Forelle mit Kräutern und zwei Zitronenscheiben."""
    rng = random.Random(139)
    item = Item("bratfisch")
    _pan(item)
    skin = [hs.paint(0.62, 0.36, 0.14), hs.paint(0.78, 0.50, 0.20), hs.paint(0.46, 0.25, 0.10)]
    body = [(-0.062, 0.010), (-0.050, 0.030), (-0.025, 0.043), (0.005, 0.044), (0.030, 0.032), (0.048, 0.016)]
    for k in range(24):                     # Körper aus knusprigen Schuppen, Kopf links
        x = rng.uniform(-0.058, 0.046)
        wide = next(a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]) for a, b in zip(body, body[1:]) if x <= b[0])
        y = rng.uniform(-0.45, 0.45) * wide
        blob(item.part, (x, y, 0.012 + 0.006 * (1 - abs(y) / wide)), (0.030, 0.020, 0.012), skin[k % 3], 6, 4, 0.8)
    for side in (-1, 1):                    # Schwanzflosse
        blob(item.part, (0.061, side * 0.011, 0.013), (0.026, 0.013, 0.005), skin[2], 6, 4, 0.8, frame=Matrix.Rotation(side * 0.25, 4, "Z"))
    blob(item.part, (-0.052, 0.006, 0.0225), (0.006, 0.006, 0.004), hs.paint(0.95, 0.93, 0.84), 6, 4)
    for k, (x, y) in enumerate(((0.030, -0.045), (-0.012, -0.052))):
        spot = at(x, y, 0.011) @ Matrix.Rotation(0.25 - 0.5 * k, 4, "X")
        it.turned(item.part, [(0.0, 0.0), (0.017, 0.0), (0.0175, 0.003), (0.0145, 0.0042), (0.0, 0.0042)], hs.paint(0.97, 0.84, 0.24), 14, spot)
    for k in range(9):
        a = k * 2.2
        base = Vector((math.cos(a) * 0.030 - 0.005, math.sin(a) * 0.016, 0.0245))
        leaf(item.part, base, base + Vector((math.cos(a * 3) * 0.014, math.sin(a * 3) * 0.014, 0.001)), 0.008)
    item.save()


def kraeutertee() -> None:
    """Emaillebecher mit Tee und einem Zweig Minze."""
    item = Item("kraeutertee")
    white, blue = hs.paint(0.93, 0.93, 0.89), hs.paint(0.16, 0.26, 0.44)
    it.turned(item.part, [(0.0, 0.0), (0.034, 0.0), (0.038, 0.004), (0.039, 0.070)], white, 18)
    it.turned(item.part, [(0.039, 0.070), (0.0415, 0.0725), (0.039, 0.075), (0.0365, 0.0725)], blue, 18)
    it.turned(item.part, [(0.0365, 0.0725), (0.0360, 0.055)], tuple(c * 0.85 for c in white), 18)
    pp.disc(item.part, at(0, 0, 0.062), 0.0365, "plaster", 18, 0.3, hs.paint(0.72, 0.56, 0.16))
    ear = [Vector((0.037 + math.sin(a) * 0.026, 0, 0.038 + math.cos(a) * 0.022)) for a in [math.pi * k / 8 for k in range(9)]]
    pp.painted_tube(item.part, ear, 0.0044, blue, 6)
    stem = [Vector((-0.010, 0.0, 0.060)), Vector((-0.018, 0.006, 0.085)), Vector((-0.022, 0.012, 0.106))]
    pp.painted_tube(item.part, stem, 0.0016, tuple(c * 0.8 for c in LEAF), 4)
    for k in range(9):
        spot = stem[0].lerp(stem[2], 0.35 + 0.65 * k / 8)
        out = Vector((math.cos(k * 2.3), math.sin(k * 2.3), 0.5)).normalized()
        leaf(item.part, spot, spot + out * 0.024, 0.014, tuple(c * (0.85 + 0.12 * (k % 3)) for c in LEAF), 0.003)
    leaf(item.part, (0.004, -0.018, 0.0635), (0.024, -0.012, 0.0635), 0.013)
    item.save()


ALL = (holz, bretter, stein, fasern, seil, stoff, naegel, farbe, beeren, mehl, milch, gemuese, kraeuter, pilze, kekse, zopf, brot, apfel, ei, wolle,
       garn, wolldecke, blache, schlangenbrot, gemuesesuppe, beerenkompott, ruehrei, pilzpfanne, bratfisch, kraeutertee)
wanted = [name for name in os.environ.get("ITEMS", "").split(",") if name]
for make in ALL:
    if not wanted or make.__name__ in wanted:
        mx.new_scene()
        make()
