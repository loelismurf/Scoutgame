# Sammelgüter der Gebiete und was man daraus macht (E-106). Pivot unten in der Mitte.
#
# Ausführen: python tools/blender/build_models.py make_regional --import     (einzeln: Umgebungsvariable ITEMS=harz)

import math
import os
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import food_shapes as food  # noqa: E402
import gear_shapes as gear  # noqa: E402
import house_shapes as hs  # noqa: E402
import item_shapes as it  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_growth as pg  # noqa: E402
import prop_shapes as pp  # noqa: E402
from item_shapes import Item  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import at  # noqa: E402

SCALES: ms.Color = hs.paint(0.50, 0.33, 0.20)
QUARTZ: ms.Color = hs.paint(0.88, 1.0, 1.12)
RESIN: ms.Color = hs.paint(0.86, 0.55, 0.14)
REED: ms.Color = hs.paint(0.66, 0.68, 0.36)
STRAW: ms.Color = hs.paint(0.80, 0.70, 0.44)
NEEDLES: ms.Color = hs.paint(0.20, 0.36, 0.20)


def cone(part: ms.Part, frame: Matrix, long: float, wide: float, rows: int = 6, sides: int = 7) -> None:
    core = tuple(c * 0.45 for c in SCALES)
    it.turned(part, [(0.0005, 0.0), (wide * 0.62, long * 0.22), (wide * 0.66, long * 0.55), (wide * 0.45, long * 0.90), (0.0005, long * 1.04)], core, sides, frame)
    for row in range(rows + 1):             # Schuppen: jede ein nach aussen gebogenes Blättchen, Reihe um Reihe versetzt
        low = row / (rows + 1)
        size = wide * math.sin(math.pi * (0.20 + 0.70 * low))
        for k in range(sides):
            a, half = (k + 0.5 * (row % 2)) / sides * math.tau, 0.55 * math.tau / sides
            def at_ring(angle: float, r: float, z: float) -> Vector:
                return frame @ Vector((math.cos(angle) * r, math.sin(angle) * r, z))
            left, right = at_ring(a - half, size * 0.72, long * (low + 0.09)), at_ring(a + half, size * 0.72, long * (low + 0.09))
            foot, tip = at_ring(a, size * 0.50, long * low), at_ring(a, size * 1.08, long * (low + 0.21))
            light = tuple(c * (0.85 + 0.25 * ((k + row) % 3) / 2) for c in SCALES)
            for corners in ((foot, right, tip), (foot, tip, left)):
                part.face(list(corners), [(0.1, 0.1), (0.2, 0.1), (0.15, 0.2)], "smooth", [core, light, tuple(c * 1.35 for c in light)] if corners[1] is right else [core, tuple(c * 1.35 for c in light), light])


def crystal(part: ms.Part, frame: Matrix, long: float, radius: float) -> None:
    for k in range(6):
        a, b = (Vector((math.cos(t) * radius, math.sin(t) * radius, 0)) for t in (k / 6 * math.tau, (k + 1) / 6 * math.tau))
        up, tip = Vector((0, 0, long * 0.72)), frame @ Vector((0, 0, long))
        light = tuple(c * (0.72 + 0.30 * ((k * 2) % 3) / 2) for c in QUARTZ)
        part.face([frame @ a, frame @ b, frame @ (b + up), frame @ (a + up)], [(0.1, 0.1), (0.2, 0.1), (0.2, 0.3), (0.1, 0.3)], "crystal", light)
        part.face([frame @ (a + up), frame @ (b + up), tip], [(0.1, 0.1), (0.2, 0.1), (0.15, 0.2)], "crystal", tuple(min(c * 1.12, 1.0) for c in light))


def schilf() -> None:
    rng = random.Random(1)
    item = Item("schilf")
    for k in range(24):
        a, r = k * 2.4, 0.034 * math.sqrt(k / 24)
        y, z = math.cos(a) * r, 0.040 + math.sin(a) * r
        pp.painted_tube(item.part, [(-0.22 + rng.uniform(-0.02, 0.02), y * 1.2, z), (0, y, z), (0.22 + rng.uniform(-0.03, 0.03), y * 1.3, z)], 0.0055, tuple(c * rng.uniform(0.75, 1.1) for c in REED), 5)
    for k in range(4):
        it.blob(item.part, (0.25, (k - 1.5) * 0.020, 0.036 + 0.014 * (k % 2)), (0.075, 0.015, 0.015), hs.paint(0.42, 0.26, 0.15), 6, 4)
    for x in (-0.09, 0.09):
        cs.wrap(item.part, (x, 0, 0.040), (1, 0, 0), 0.041, 2, 0.0045)
    item.save()


def tannzapfen() -> None:
    item = Item("tannzapfen")
    for x, y, turn in ((-0.045, 0.01, 0.3), (0.045, -0.015, 0.75)):
        cone(item.part, at(x, y - 0.05, 0.034) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(-math.pi / 2, 4, "X"), 0.115, 0.034, 8, 9)
    item.save()


def heublumen() -> None:
    """Kleiner Strauss aus Wiesenblumen und Gräsern, mit Schnur gebunden; liegt entlang X, Blüten bei +X."""
    item = Item("heublumen")
    grow = pg.Grower(3, 0.12, sway=0.0, part=item.part, middle=Vector((0.0, 0.0, 0.0)), shade=(0.86, 1.06), reach=0.12)
    kinds = ("daisy", "thyme", "buttercup", "umbel", "harebell", "daisy", "thyme", "buttercup", "alpenrose_flower")
    for k in range(20):
        a, r = k * 2.4, math.sqrt((k + 0.5) / 20)
        top = Vector((0.095 + grow.rng.uniform(-0.030, 0.035), math.cos(a) * r * 0.062, 0.046 + math.sin(a) * r * 0.038))
        foot = Vector((-0.120 + grow.rng.uniform(-0.012, 0.012), -top.y * 0.34, 0.030 - (top.z - 0.046) * 0.45))
        knot = Vector((-0.020, top.y * 0.15, 0.030 + (top.z - 0.046) * 0.18))
        grow.stem([foot, foot.lerp(knot, 0.55), knot, knot.lerp(top, 0.5) + Vector((0, 0, 0.002)), top], (0.0014, 0.0009), "stem_green", 4)
        way = (top - knot).normalized()
        if k % 4 == 3:
            grow.leaf("panicle_grass", knot.lerp(top, 0.55), way, 0.085, 0.024, 0.25, 0, steps=3)
            continue
        kind = kinds[k % len(kinds)]
        size = {"daisy": 0.036, "buttercup": 0.024, "umbel": 0.044, "thyme": 0.028}.get(kind, 0.026)
        if kind == "harebell":
            grow.bell(kind, top, way + Vector((0, 0, -0.5)), 0.024, (0.003, 0.008, 0.013))
        elif kind == "thyme":                   # kugelige Köpfe: Blüten in drei Richtungen
            for facing in (way, Vector((0.3, 0.6, 0.9)), Vector((0.3, -0.6, 0.9))):
                grow.flower(kind, top + facing.normalized() * size * 0.12, facing, size, -0.14)
        else:
            grow.flower(kind, top, way + Vector((0, math.cos(a) * 0.4, 0.75)), size, 0.14)
    for k in range(7):                                      # Blätter zwischen den Stängeln
        a = k * 2.4 + 1
        grow.leaf("blade" if k % 2 else "yarrow", Vector((-0.004, math.cos(a) * 0.010, 0.030 + math.sin(a) * 0.008)), Vector((1.0, math.cos(a) * 0.45, 0.10 + 0.3 * abs(math.sin(a)))), 0.085, 0.012 if k % 2 else 0.026, 0.3, 0, steps=3)
    cs.wrap(item.part, (-0.020, 0, 0.030), (1, 0, 0), 0.0125, 4, 0.0022)
    pp.painted_tube(item.part, gear.smooth_line([(-0.020, 0.012, 0.034), (-0.014, 0.024, 0.024), (-0.006, 0.030, 0.006), (0.004, 0.036, 0.002)], 1), 0.0016, STRAW, 5, "rope")
    item.save()


def bergkristall() -> None:
    item = Item("bergkristall")
    ms.stone(item.part, (0.13, 0.10, 0.045), at(0, 0, 0.022), random.Random(4), 2, 10, 0.3)
    for x, y, lean, turn, long, radius in ((0, 0, 0.1, 0, 0.125, 0.020), (0.030, 0.012, 0.5, 0.4, 0.085, 0.014), (-0.030, 0.0, -0.45, 0.2, 0.095, 0.015), (0.004, -0.028, 0.5, -1.6, 0.070, 0.012), (-0.01, 0.026, 0.5, 1.8, 0.065, 0.011)):
        crystal(item.part, at(x, y, 0.028) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(lean, 4, "Y"), long, radius)
    item.save()


def harz() -> None:
    """Harztropfen auf einem Stück Rinde."""
    item = Item("harz")
    ridges = food.Waves("rinde", 0.05)
    for back in (False, True):                              # Rinde: gewölbt, tief gefurcht, Rand ausgebrochen
        grid, colors = [], []
        for i in range(25):
            line, tones = [], []
            for k in range(17):
                a = (k / 16 * 2 - 1) * 1.35
                x = -0.092 + 0.184 * i / 24
                broken = 1 + 0.10 * ridges.at(Vector((a * 0.05, 1.0, x)) * 1.4) * (1.0 if i in (0, 24) else 0.0)
                furrow = abs(math.sin(a * 6.0 + 1.6 * ridges.at(Vector((x * 0.5, a * 0.03, 0))))) ** 0.6
                rise = 0.0 if back else (0.0075 * furrow + 0.002 * ridges.at(Vector((x * 2, a * 0.1, 3)))) * (1 - (abs(a) / 1.35) ** 6)
                line.append(Vector((x * broken, math.sin(a) * 0.056 * broken, max(0.0005 + math.cos(a) * 0.018 + rise - (0.004 if back else 0.0), 0.0))))
                tones.append((0.62, 0.52, 0.42) if back else tuple(0.55 + 0.50 * furrow for _ in range(3)))
            grid.append(line if back else line[::-1])
            colors.append(tones if back else tones[::-1])
        ms.painted_grid(item.part, grid, colors, "bark_fir", False, tile=0.3)
    for number, (x, y, size, turn) in enumerate(((-0.046, 0.006, 0.038, 0.4), (0.000, -0.008, 0.050, -0.2), (0.047, 0.010, 0.034, 0.1), (0.022, 0.027, 0.021, 0.8), (-0.023, -0.030, 0.020, -0.9), (0.030, -0.026, 0.013, -0.4), (-0.020, 0.020, 0.012, 0.6))):
        food.resin(item.part, Vector((x, y, 0.0245 - abs(y) * 0.14)), (size, size * 0.78, size * 0.52), turn, number)
    item.save()


def schilfmatte() -> None:
    """Gerollte Matte aus Halmen, mit Schnur verwoben."""
    rng = random.Random(6)
    item = Item("schilfmatte")
    spots = []
    for k in range(30):
        a = k / 29 * math.tau * 2.1
        r = 0.018 + 0.040 * k / 29
        spots.append((math.cos(a) * r, 0.062 + math.sin(a) * r))
    spots += [(0.012 + 0.0122 * k, 0.0062) for k in range(11)]
    for y, z in spots:
        pp.painted_tube(item.part, [(-0.17 + rng.uniform(-0.006, 0.006), y, z), (0.17 + rng.uniform(-0.006, 0.006), y, z)], 0.0064, tuple(c * rng.uniform(0.78, 1.08) for c in STRAW), 5)
    for x in (-0.11, 0.11):
        cs.wrap(item.part, (x, 0, 0.062), (1, 0, 0), 0.066, 1, 0.005)
    item.save()


def zapfenkranz() -> None:
    """Kranz aus Tannenreisig mit Zapfen und roter Schleife, steht aufrecht."""
    rng = random.Random(7)
    item = Item("zapfenkranz")
    middle, radius = Vector((0, 0, 0.17)), 0.125
    ring = [middle + Vector((math.cos(k / 16 * math.tau) * radius, 0, math.sin(k / 16 * math.tau) * radius)) for k in range(17)]
    pp.painted_tube(item.part, ring, 0.020, tuple(c * 0.6 for c in NEEDLES), 6)
    for k in range(130):
        a = rng.uniform(0, math.tau)
        out = Vector((math.cos(a), 0, math.sin(a)))
        along = Vector((-math.sin(a), 0, math.cos(a)))
        lift = rng.uniform(0, math.tau)
        push = out * math.cos(lift) + Vector((0, 1, 0)) * math.sin(lift)
        foot = middle + out * radius + push * 0.016
        tip = foot + push * 0.024 + along * 0.045
        wide = push.cross(along).normalized() * 0.006
        color = tuple(c * rng.uniform(0.7, 1.4) for c in NEEDLES)
        for corners in ((foot - wide, foot + wide, tip), (foot + wide, foot - wide, tip)):
            item.part.face(list(corners), [(0.1, 0.1), (0.2, 0.1), (0.15, 0.2)], "smooth", color)
    for k in range(5):
        a = math.pi / 2 + (k + 0.5) / 5 * math.tau
        cone(item.part, Matrix.Translation(middle + Vector((math.cos(a) * radius, 0.022, math.sin(a) * radius))) @ Matrix.Rotation(-math.pi / 2 + 0.5, 4, "X"), 0.050, 0.021, 4, 6)
    for side in (-1, 1):
        it.blob(item.part, (side * 0.026, 0.030, 0.295), (0.050, 0.016, 0.030), it.RED, 8, 5)
        pp.painted_box(item.part, (0.014, 0.003, 0.055), at(side * 0.014, 0.034, 0.262) @ Matrix.Rotation(-side * 0.3, 4, "Y"), it.RED)
    it.blob(item.part, (0, 0.034, 0.294), (0.016, 0.018, 0.018), it.RED, 7, 4)
    item.save()


def kristallanhaenger() -> None:
    item = Item("kristallanhaenger")
    crystal(item.part, at(0, 0.050, 0.018) @ Matrix.Rotation(-math.pi / 2, 4, "X"), 0.095, 0.018)
    it.blob(item.part, (0, 0.050, 0.018), (0.034, 0.012, 0.034), QUARTZ, 6, 4)
    cs.wrap(item.part, (0, 0.060, 0.018), (0, 1, 0), 0.0175, 3, 0.0024)
    loop = [Vector((math.sin(k / 18 * math.tau) * 0.075, -0.020 + math.cos(k / 18 * math.tau) * 0.072, 0.005)) for k in range(19)]
    loop[0].z = loop[-1].z = 0.016
    pp.painted_tube(item.part, loop, 0.0036, hs.paint(0.45, 0.20, 0.16), 6)
    item.save()


def heublumentee() -> None:
    """Emaillebecher mit goldenem Tee und Blüten."""
    item = Item("heublumentee")
    white, green = hs.paint(0.93, 0.93, 0.89), hs.paint(0.22, 0.38, 0.24)
    it.turned(item.part, [(0.0, 0.0), (0.034, 0.0), (0.038, 0.004), (0.039, 0.070)], white, 18)
    it.turned(item.part, [(0.039, 0.070), (0.0415, 0.0725), (0.039, 0.075), (0.0365, 0.0725)], green, 18)
    it.turned(item.part, [(0.0365, 0.0725), (0.0360, 0.055)], tuple(c * 0.85 for c in white), 18)
    pp.disc(item.part, at(0, 0, 0.063), 0.0365, "tinted", 18, 0.3, hs.paint(0.80, 0.52, 0.12))
    ear = [Vector((0.037 + math.sin(a) * 0.026, 0, 0.038 + math.cos(a) * 0.022)) for a in [math.pi * k / 8 for k in range(9)]]
    pp.painted_tube(item.part, ear, 0.0044, green, 6)
    for x, y, color in ((-0.012, 0.010, hs.paint(0.90, 0.72, 0.20)), (0.012, -0.004, hs.paint(0.52, 0.38, 0.70)), (-0.006, -0.018, hs.paint(0.94, 0.92, 0.86))):
        for k in range(6):
            a = k / 6 * math.tau
            it.blob(item.part, (x + math.cos(a) * 0.0055, y + math.sin(a) * 0.0055, 0.0645), (0.007, 0.007, 0.003), color, 5, 3, 0.9)
        it.blob(item.part, (x, y, 0.0660), (0.006, 0.006, 0.004), hs.paint(0.80, 0.55, 0.12), 5, 3)
    item.save()


wanted = [name for name in os.environ.get("ITEMS", "").split(",") if name]
for make in (schilf, tannzapfen, heublumen, bergkristall, harz, schilfmatte, zapfenkranz, kristallanhaenger, heublumentee):
    if not wanted or make.__name__ in wanted:
        mx.new_scene()
        make()
