# Werkzeuge und Dinge in der Hand (Auftrag 9): Beil und Pickel aus Holz und Stein (ohne Konzeptbild), Hammer, Säge,
# Gartenschere, Taschenmesser, Hebel-Ast, Zeltpflock, Wanderstock, Kochlöffel, Taschenlampe, Fackel, Laterne.
# Bereitliegende Werkzeuge (data/work_tools/): Schermaschine, Sichel, offenes Messer, Striegel.
#
# Ausführen: python tools/blender/build_models.py make_tools --import     (einzeln: Umgebungsvariable ITEMS=beil,pickel)

import math
import os
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import gear_shapes as gear  # noqa: E402
import house_shapes as hs  # noqa: E402
import item_shapes as it  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import WARM  # noqa: E402
from item_shapes import DARK, FRONT, GREEN, RED, STEEL, Item  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

SIDE_ON: Matrix = Matrix.Rotation(math.pi / 2, 4, "Z")      # Umriss (x, z) liegt danach in der Ebene des Stiels, +x zeigt nach vorne (+Y)
RAW_WOOD: ms.Color = hs.paint(0.84, 0.77, 0.68)


def beil() -> None:
    item = Item("beil")
    it.stick(item.part, [(0, 0.012, -0.14), (0, 0.0, -0.05), (0, -0.004, 0.12), (0, 0.004, 0.30), (0, 0.006, 0.42)], [0.018, 0.0155, 0.016, 0.0165, 0.019], RAW_WOOD)
    it.head(item.part, [(-0.052, 0.34, 0.017, 0.026), (-0.035, 0.34, 0.026, 0.034), (0.0, 0.34, 0.030, 0.036), (0.05, 0.338, 0.026, 0.044), (0.10, 0.334, 0.013, 0.058), (0.122, 0.332, 0.002, 0.062)])
    it.lashing(item.part, 0.34, 0.019, 0.050, 4)
    for side in (-1, 1):
        for turn in (-1, 1):
            cs.rope(item.part, [Vector((side * 0.0315, -0.034, 0.34 + turn * 0.036)), Vector((side * 0.034, 0, 0.34)), Vector((side * 0.031, 0.034, 0.34 - turn * 0.038))], 0.0055, 5)
    item.save()


def pickel() -> None:
    item = Item("pickel")
    it.stick(item.part, [(0, 0, -0.20), (0, 0.004, -0.05), (0, -0.003, 0.18), (0, 0, 0.36), (0, 0, 0.50)], [0.020, 0.0165, 0.017, 0.018, 0.021], RAW_WOOD)
    it.head(item.part, [(-0.205, 0.372, 0.003, 0.004), (-0.17, 0.390, 0.011, 0.013), (-0.10, 0.414, 0.021, 0.023), (0, 0.428, 0.031, 0.034),
                        (0.10, 0.414, 0.021, 0.023), (0.17, 0.390, 0.012, 0.013), (0.205, 0.372, 0.003, 0.004)])
    it.lashing(item.part, 0.428, 0.021, 0.046, 4)
    for side in (-1, 1):
        for turn in (-1, 1):
            cs.rope(item.part, [Vector((side * 0.030, -0.036, 0.428 + turn * 0.034)), Vector((side * 0.0345, 0, 0.428)), Vector((side * 0.030, 0.036, 0.428 - turn * 0.034))], 0.0055, 5)
    item.save()


def hammer() -> None:
    item = Item("hammer")
    it.stick(item.part, [(0, 0, -0.11), (0, 0, -0.10), (0, 0, -0.03), (0, 0, 0.09), (0, 0, 0.215)], [0.013, 0.0175, 0.0165, 0.012, 0.0125])
    steel = "tinted"
    it.head(item.part, [(-0.012, 0.215, 0.014, 0.017), (0.012, 0.215, 0.014, 0.017), (0.024, 0.215, 0.010, 0.012), (0.042, 0.215, 0.010, 0.012), (0.046, 0.215, 0.0155, 0.017), (0.064, 0.215, 0.0155, 0.017)], steel, it.hs.paint(0.42, 0.42, 0.42))
    for side in (-1, 1):                    # Klaue
        rows = [(-0.012, 0.217, 0.013), (-0.045, 0.222, 0.010), (-0.075, 0.208, 0.006), (-0.095, 0.186, 0.002)]
        points = [[Vector((side * x, y, z + dz)) for x, dz in ((0.002, -t), (0.012, -t), (0.012, t), (0.002, t))] for y, z, t in rows]
        pp.surface(item.part, points, steel, 0.4, it.hs.paint(0.42, 0.42, 0.42), closed=True, flip=side < 0)
    item.save()


def saege() -> None:
    item = Item("saege")
    blade = [(0.045, 0.028), (0.075, -0.052)]
    teeth = []
    for k in range(27):
        x = 0.075 + k * 0.0145
        low = -0.052 + 0.028 * k / 27
        teeth += [(x, low), (x + 0.0072, low + 0.008)]
    outline = blade[1:] + teeth[1:] + [(0.47, -0.022), (0.475, 0.006), (0.45, 0.022), blade[0]]
    frame = Matrix(((0, 1, 0, 0), (0, 0, -1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))      # x → +Z, z → −Y (Zähne zeigen nach vorne)
    pp.shape(item.part, frame, outline, 0.003, "tinted", STEEL, 0.6)
    grip = [(-0.045, 0.052), (-0.052, 0.036), (-0.030, 0.018), (-0.034, -0.030), (-0.058, -0.048), (-0.050, -0.066), (-0.012, -0.062), (0.025, -0.052),
            (0.080, -0.050), (0.092, -0.030), (0.066, 0.004), (0.072, 0.030), (0.040, 0.046), (0.0, 0.058)]
    pp.shape(item.part, frame, grip, 0.024, "planks_fresh", it.BROWN_WOOD, 0.8)
    for side in (-1, 1):                    # Griffloch als dunkle Fläche auf beiden Seiten
        hole = [(-0.012, 0.030), (-0.010, -0.034), (0.020, -0.034), (0.030, 0.0), (0.022, 0.030)]
        shift = Matrix.Translation((side * 0.0125, 0, 0))
        pp.shape(item.part, shift @ frame, hole, 0.001, "tinted", hs.paint(0.16, 0.09, 0.05))
        for x, z in ((0.056, 0.026), (0.066, -0.034)):
            cs.bolt(item.part, shift @ frame @ Vector((x, 0, z)), (side, 0, 0), 0.007)
    item.save()


def gartenschere() -> None:
    item = Item("gartenschere")
    gear.shears(item.part, SIDE_ON)
    item.save()


def taschenmesser() -> None:
    item = Item("taschenmesser")
    gear.pocket_knife(item.part, SIDE_ON)
    item.save()


def hebel_ast() -> None:
    rng = random.Random(91)
    item = Item("hebel_ast")
    points = [Vector((rng.uniform(-0.012, 0.012), rng.uniform(-0.012, 0.012), -0.35 + 1.35 * k / 7)) for k in range(8)]
    ms.tube(item.part, points, [0.030, 0.031, 0.029, 0.030, 0.027, 0.028, 0.025, 0.024], 9, "bark_beech", tile=0.7, colors=[(0.95, 0.80, 0.62)] * 8, caps=("wood_end", "wood_end"), bumps=0.05, rng=rng)
    for z, turn in ((-0.1, 0.4), (0.30, 2.6), (0.62, 4.4)):
        out = Vector((math.cos(turn), math.sin(turn), 0.5)).normalized()
        base = Vector((0, 0, z)) + out * 0.018
        ms.tube(item.part, [base, base + out * 0.035], [0.012, 0.009], 6, "bark_beech", tile=0.5, colors=[(0.9, 0.76, 0.6)] * 2, caps=("", "wood_end"))
    item.save()


def zeltpflock() -> None:
    item = Item("zeltpflock")
    outline = [(-0.004, -0.17), (0.004, -0.17), (0.017, -0.06), (0.018, 0.045), (0.008, 0.052), (0.008, 0.062), (0.019, 0.074), (0.016, 0.100), (-0.016, 0.100), (-0.018, 0.0)]
    pp.shape(item.part, SIDE_ON, outline, 0.026, "planks_fresh", it.BROWN_WOOD, 0.7)
    item.save()


def wanderstock() -> None:
    item = Item("wanderstock")
    bend = [(0.0, -1.02), (0.008, -0.85), (-0.012, -0.62), (0.010, -0.38), (-0.006, -0.14), (0.004, 0.05), (-0.004, 0.17), (0.0, 0.215), (0.003, 0.235)]
    it.stick(item.part, [(x, x * 0.6, z) for x, z in bend], [0.0105, 0.013, 0.0145, 0.0150, 0.0165, 0.0170, 0.0180, 0.0260, 0.0150], sides=9)
    for z in (-0.62, -0.38, -0.14):
        blob_at = Vector((0.010 if z != -0.62 else -0.018, 0.012, z + 0.02))
        it.blob(item.part, blob_at, (0.018, 0.018, 0.028), hs.paint(0.50, 0.32, 0.17), 6, 4)
    it.turned(item.part, [(0.0, -1.055), (0.006, -1.05), (0.0125, -1.02), (0.0125, -0.985)], hs.paint(0.30, 0.29, 0.28), 8)
    cs.wrap(item.part, (-0.003, -0.002, 0.10), (0, 0, 1), 0.0185, 5, 0.0045)
    item.save()


def kochloeffel() -> None:
    item = Item("kochloeffel")
    it.stick(item.part, [(0, 0, -0.10), (0, 0, 0.05), (0, 0, 0.20)], [0.0085, 0.0070, 0.0065])
    rows = []
    for i in range(6):                      # Laffe: flache Schale, schaut nach vorne
        s = i / 5
        rows.append([Vector((math.cos(k / 12 * math.tau) * 0.030 * s, -0.012 * (1 - s * s), 0.235 + math.sin(k / 12 * math.tau) * 0.042 * s)) for k in range(12)])
    rows[0] = [p + Vector((0.0004 * math.cos(k), 0, 0.0004 * math.sin(k))) for k, p in enumerate(rows[0])]
    pp.surface(item.part, rows, "tinted", 0.5, hs.paint(0.62, 0.42, 0.24), closed=True, flip=True)
    outer = [[p + Vector((0, -0.005, 0)) for p in row] for row in rows]
    pp.surface(item.part, outer, "tinted", 0.5, hs.paint(0.70, 0.49, 0.29), closed=True)
    pp.surface(item.part, [outer[-1], rows[-1]], "tinted", 0.5, hs.paint(0.74, 0.53, 0.32), closed=True)
    item.save()


def taschenlampe() -> None:
    item = Item("taschenlampe")
    gear.torch(item.part)
    item.save()


def fackel() -> None:
    item = Item("fackel")
    it.stick(item.part, [(0, 0, -0.16), (0.003, 0, 0.0), (-0.002, 0, 0.15), (0, 0, 0.27)], [0.0175, 0.0185, 0.020, 0.022], hs.paint(0.66, 0.46, 0.30))
    wraps = []
    for k in range(6):
        z = 0.20 + k * 0.021
        r = 0.026 + 0.006 * math.sin(k / 5 * math.pi * 0.8)
        wraps += [(r - 0.004, z), (r + 0.002, z + 0.005), (r + 0.002, z + 0.016), (r - 0.003, z + 0.020)]
    it.turned(item.part, wraps + [(0.018, 0.330), (0.0, 0.335)], hs.paint(0.20, 0.15, 0.12), 10, Matrix.Rotation(0.06, 4, "X"), "cloth", tile=0.3)
    item.save()


def laterne_hand() -> None:
    """Sturmlaterne am Bügel; Griff oben, Flamme bei z −0.205."""
    item = Item("laterne_hand")
    part = item.part
    down = at(0, 0, -0.355)
    it.turned(part, [(0.0, 0.0), (0.062, 0.0), (0.064, 0.008), (0.064, 0.060), (0.055, 0.074), (0.036, 0.080)], GREEN, 16, down)
    it.turned(part, [(0.066, 0.002), (0.067, 0.006), (0.066, 0.012)], STEEL, 16, down)
    it.turned(part, [(0.036, 0.078), (0.040, 0.084), (0.040, 0.092), (0.034, 0.095)], DARK, 14, down)
    glass = [(0.036, 0.092), (0.048, 0.110), (0.054, 0.135), (0.050, 0.162), (0.038, 0.182)]
    pp.lathe(part, down, glass, "clear_glass", 14, 1.0, (0.95, 0.95, 0.88))
    it.turned(part, [(0.014, 0.094), (0.016, 0.110), (0.010, 0.114)], hs.paint(0.70, 0.52, 0.22), 10, down)
    it.turned(part, [(0.040, 0.180), (0.042, 0.184), (0.042, 0.200), (0.052, 0.203), (0.050, 0.212), (0.034, 0.232), (0.014, 0.240), (0.014, 0.250), (0.0, 0.254)], GREEN, 14, down)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        hs.pipe(part, [down @ Vector((math.cos(a) * r, math.sin(a) * r, z)) for r, z in ((0.040, 0.086), (0.056, 0.115), (0.060, 0.140), (0.055, 0.168), (0.042, 0.188))], 0.0022, "eisen", 5)
    for z, r in ((0.120, 0.058), (0.152, 0.059)):
        hs.pipe(part, [down @ Vector((math.cos(k / 14 * math.tau) * r, math.sin(k / 14 * math.tau) * r, z)) for k in range(15)], 0.0020, "eisen", 5)
    hs.pipe(part, [Vector((math.cos(a) * 0.056, 0, -0.165 + math.sin(a) * 0.165)) for a in [math.pi * k / 12 for k in range(13)]], 0.0032, "eisen", 6)
    for side in (-1, 1):
        cs.bolt(part, down @ Vector((side * 0.052, 0, 0.192)), (side, 0, 0), 0.009)
    knob = down @ Matrix.Translation((0.03, 0.055, 0.045)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
    it.turned(part, [(0.010, 0.0), (0.010, 0.016), (0.0, 0.018)], STEEL, 10, knob)
    item.save()


def schermaschine() -> None:
    """Akku-Schermaschine: griffiges Gehäuse, vorne der breite Kamm. Der Kamm liegt mit der Seite +Y in der Wolle."""
    item = Item("schermaschine")
    part = item.part
    across = Vector((1, 0, 0))
    gear.limb(part, [Vector((0, 0, z)) for z in (-0.145, -0.125, -0.098)], [(0.023, 0.023), (0.027, 0.026), (0.026, 0.025)], across, DARK, "smooth", 14)
    gear.limb(part, gear.smooth_line([(0, 0, -0.100), (0, 0, -0.055), (0, -0.002, 0.0), (0, 0, 0.055), (0, 0.006, 0.098)], 1),
              [(0.026, 0.025), (0.029, 0.027), (0.029, 0.027), (0.028, 0.026), (0.030, 0.026), (0.033, 0.024), (0.034, 0.018), (0.034, 0.014)], across, GREEN, "smooth", 16)
    gear.limb(part, [Vector((0, 0.008, 0.092)), Vector((0, 0.013, 0.112)), Vector((0, 0.017, 0.128))], [(0.033, 0.012), (0.038, 0.007), (0.040, 0.004)], across, STEEL, "metal", 14)
    gear.plate(part, at(0, 0.014, 0), [(-0.041, 0.112), (0.041, 0.112), (0.043, 0.136), (-0.043, 0.136)], 0.006, 0.001, scaled_steel(0.92), "metal")
    for k in range(12):                     # Kamm
        x = -0.0385 + 0.007 * k
        it.rod(part, [(x, 0.017, 0.128), (x, 0.019, 0.150), (x * 1.02, 0.018, 0.172)], 0.0021, scaled_steel(1.08), 5)
    it.blob(part, (0, -0.027, 0.030), (0.0085, 0.006, 0.016), RED, 8, 5)
    item.save()


def scaled_steel(factor: float) -> ms.Color:
    return tuple(min(value * factor, 1.0) for value in STEEL)


def sichel() -> None:
    """Handsichel: Die Innenseite des Bogens (+Y) ist geschliffen."""
    item = Item("sichel")
    it.stick(item.part, [(0, 0, -0.085), (0, 0.002, -0.03), (0, 0, 0.03), (0, 0, 0.065)], [0.0170, 0.0150, 0.0160, 0.0130], RAW_WOOD)
    outer = [(0.004, 0.058), (-0.034, 0.120), (-0.046, 0.200), (-0.020, 0.275), (0.045, 0.325), (0.120, 0.330), (0.185, 0.290), (0.215, 0.245)]
    inner = [(0.170, 0.278), (0.115, 0.296), (0.055, 0.288), (0.008, 0.248), (-0.012, 0.195), (-0.004, 0.130), (0.018, 0.068)]
    gear.plate(item.part, SIDE_ON, gear.rounded((outer + inner)[::-1], 1), 0.0042, 0.0020, scaled_steel(0.95), "metal")
    it.turned(item.part, [(0.0165, 0.052), (0.0175, 0.056), (0.0165, 0.070), (0.0, 0.072)], scaled_steel(0.7), 12)
    item.save()


def messer() -> None:
    """Das Taschenmesser mit offener Klinge."""
    item = Item("messer")
    half = 0.0115
    capsule = [(math.cos(a) * half, math.sin(a) * half + math.copysign(0.040, math.sin(a)) - 0.012) for a in ((k + 0.5) / 24 * math.tau for k in range(24))]
    for side in (-1, 1):
        gear.plate(item.part, at(side * 0.0055, 0, 0) @ SIDE_ON, capsule, 0.0070, 0.0024, RED, "smooth", 0.0026)
    gear.plate(item.part, SIDE_ON, [(x * 0.95, z * 0.99) for x, z in capsule], 0.0052, 0.0004, scaled_steel(0.9), "metal")
    blade = [(-0.0072, 0.034), (0.0080, 0.034), (0.0092, 0.060), (0.0070, 0.088), (-0.0010, 0.112), (-0.0068, 0.120), (-0.0078, 0.090)]
    gear.plate(item.part, SIDE_ON, gear.rounded(blade, 1), 0.0026, 0.0022, scaled_steel(1.1), "metal", 0.0011)
    item.save()


def striegel() -> None:
    """Bürste fürs Fell: Holzrücken in der Hand, die Borsten schauen nach +Y."""
    item = Item("striegel")
    oval = [(math.cos(k / 28 * math.tau) * 0.036, math.sin(k / 28 * math.tau) * 0.066) for k in range(28)]
    gear.plate(item.part, at(0, 0.020, 0), oval, 0.016, 0.004, hs.paint(0.62, 0.40, 0.22), "smooth")
    gear.plate(item.part, at(0, 0.039, 0), [(x * 0.88, z * 0.92) for x, z in oval], 0.024, 0.004, hs.paint(0.24, 0.17, 0.11), "smooth")
    item.save()


ALL = (beil, pickel, hammer, saege, gartenschere, taschenmesser, hebel_ast, zeltpflock, wanderstock, kochloeffel, taschenlampe, fackel, laterne_hand,
       schermaschine, sichel, messer, striegel)
wanted = [name for name in os.environ.get("ITEMS", "").split(",") if name]
for make in ALL:
    if not wanted or make.__name__ in wanted:
        mx.new_scene()
        make()
