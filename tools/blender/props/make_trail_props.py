# Dinge am Weg, für die es kein eigenes Konzeptbild gibt (Auftrag 8, gleicher Stil wie die Bilder): Leiter, abgebrochene
# Äste, Stein mit Wegzeichen, Sitzstamm, Futterkrippe, Gipfelbuch-Kiste, Grenzstein, Storchennest und Wimpelstange.
# Ersetzen die letzten Klötzchen-Formen in scenes/interactables/, scenes/world/landmarks/ und scenes/story/sites/.
#
# Ausführen: python tools/blender/build_models.py make_trail_props --import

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
import plant_shapes as ps  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

AHEAD: Vector = Vector((0, 1, 0))
FRONT: Matrix = Matrix.Rotation(math.pi, 4, "Z")


def ladder() -> None:
    """Leiter, 3.2 m, leicht nach hinten (−Y) gelehnt."""
    rng = random.Random(180)
    stage = bs.Stage("ladder")
    lean = Vector((0, -0.32, 3.2))
    for side in (-1, 1):
        cs.log(stage.part, Vector((side * 0.27, 0, 0)), Vector((side * 0.22, 0, 0)) + lean, 0.038, rng, 8, 0.032)
    for k in range(10):
        t = 0.09 + k * 0.095
        half = 0.27 - 0.05 * t + 0.05
        cs.log(stage.part, lean * t - SIDEWAYS * half, lean * t + SIDEWAYS * half, 0.020, rng, 6)
        for side in (-1, 1):
            cs.ring(stage.part, lean * t + SIDEWAYS * side * (half - 0.05), AHEAD * 0.048, UP * 0.032, 0.009, 7, 3)
    stage.hulls.append([Vector((x, 0, 0)) + lean * t + AHEAD * y for x in (-0.3, 0.3) for t in (0, 1) for y in (-0.04, 0.04)])
    pp.finish(stage)


def fallen_branches() -> None:
    """Äste, die der Sturm auf den Weg geworfen hat."""
    rng = random.Random(181)
    stage = bs.Stage("fallen_branches")
    part = stage.part

    def limb(start: Vector, direction: Vector, length: float, radius: float, depth: int) -> None:
        path, radii = [start], [radius]
        for k in range(1, 5):
            direction = (direction + Vector((rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), rng.uniform(-0.12, 0.12)))).normalized()
            path.append(path[-1] + direction * length / 4)
            radii.append(radius * (1 - k / 4 * 0.75))
        for p, r in zip(path, radii):
            p.z = max(p.z, r * 0.8)
        ms.tube(part, path, radii, 7 if depth == 0 else 5, "bark_beech", tile=0.9, colors=[(0.86, 0.78, 0.68)] * 5, caps=("wood_end", "wood_end" if depth == 0 else ""), bumps=0.08, rng=rng)
        for k in range(2, 5):
            if depth < 2:
                side = Vector((-direction.y, direction.x, 0)) * rng.choice((-1, 1))
                limb(path[k] * 1.0, (direction * 0.7 + side * rng.uniform(0.6, 1.0) + UP * rng.uniform(0.1, 0.4)).normalized(), length * rng.uniform(0.32, 0.45), radii[k] * 0.75 + 0.004, depth + 1)
            elif k == 4:
                ps.crossed(part, [rng.choice(("hazel_a", "hazel_b"))], 1, rng.uniform(0.32, 0.45), 0.08, 0.5, turn=rng.uniform(0, 3), at=path[k])
    limb(Vector((-0.95, -0.10, 0.07)), Vector((1, 0.12, 0)), 1.9, 0.070, 0)
    limb(Vector((-0.50, 0.42, 0.05)), Vector((0.9, -0.5, 0.02)), 1.35, 0.048, 1)
    limb(Vector((0.85, 0.30, 0.05)), Vector((-0.8, 0.25, 0.03)), 1.1, 0.040, 1)
    stage.box((-0.95, -0.35, 0), (0.95, 0.45, 0.22))
    pp.finish(stage)


def waymark_stone() -> None:
    """Stein mit altem Wegzeichen (weiss-rot-weiss), das neu gemalt werden soll."""
    rng = random.Random(182)
    stage = bs.Stage("waymark_stone")
    part = stage.part
    ms.stone(part, (0.95, 0.66, 0.92), at(0, -0.02, 0.36), rng, 2, 3, moss=0.35)
    for x, y, s in ((0.52, 0.12, 0.30), (-0.50, 0.18, 0.24)):
        ms.stone(part, (s, s * 0.8, s * 0.7), at(x, y, s * 0.2), rng, 1, 2, moss=0.5)
    front = max(p.y for p in part.points if abs(p.x) < 0.2 and 0.35 < p.z < 0.7)
    ms.slab(part, (0.36, 0.10, 0.30), at(0, front - 0.075, 0.50), rng, 0.02, color=(1.05, 1.02, 0.98), jitter=0.008)
    for z, height, swatch in ((0.575, 0.055, "markierung_weiss"), (0.505, 0.075, "markierung_rot"), (0.435, 0.055, "markierung_weiss")):
        outline = [(-0.13 + rng.uniform(-0.01, 0.01), -height / 2), (0.12 + rng.uniform(-0.01, 0.01), -height / 2 + rng.uniform(-0.006, 0.006)), (0.13, height / 2), (-0.12, height / 2 + rng.uniform(-0.006, 0.006))]
        pp.shape(part, at(0, front - 0.021, z) @ FRONT, outline, 0.002, "@" + swatch, back=False)
    ps.crossed(part, ["fern"], 2, 0.5, 0.03, 0.5, turn=0.3, at=Vector((-0.42, 0.30, 0)))
    stage.hulls.append([Vector((math.cos(k / 8 * math.tau) * 0.44, math.sin(k / 8 * math.tau) * 0.32, z)) for k in range(8) for z in (0, 0.72)])
    pp.finish(stage)


def rest_log() -> None:
    """Sitzstamm am Feuer: halber Stamm mit glatter Sitzfläche auf zwei Klötzen. Sitzhöhe 0.45 m."""
    rng = random.Random(183)
    stage = bs.Stage("rest_log")
    part, half, radius, top = stage.part, 1.1, 0.24, 0.45
    angles = [math.pi + math.pi * k / 8 for k in range(9)]
    rows = [[Vector((x, math.cos(a) * radius * wide, top - 0.05 + math.sin(a) * radius * wide)) for a in angles] for x, wide in ((-half, 0.97), (-0.35, 1.0), (0.4, 1.02), (half, 0.98))]
    pp.surface(part, rows, "bark_fir", 1.1, (0.95, 0.9, 0.85))
    for k in range(3):
        y = (k - 1) * 0.15
        hs.wood_beam(part, NONE, (-half + 0.004, y, top - 0.028), (half - 0.004, y, top - 0.028), (0.152, 0.056), hs.HONEY, rng, UP, 0.012, 2)
    for x, order in ((-half, 1), (half, -1)):
        row = rows[0] if x < 0 else rows[-1]
        part.face(row[::order], [(0.5 + p.y / 0.55, 0.9 + (p.z - top) / 0.55) for p in row[::order]], "wood_end")
    for x in (-0.68, 0.68):
        for y in (-0.13, 0.13):
            cs.log(part, (x, y * 1.4, 0), (x, y * 0.7, 0.26), 0.075, rng, 8, foot=0.12)
    stage.box((-half, -0.24, 0), (half, 0.24, top))
    pp.finish(stage)


def game_feeder() -> None:
    """Futterkrippe für Wild: Heuraufe unter einem Schindeldach."""
    rng = random.Random(184)
    stage = bs.Stage("game_feeder")
    part = stage.part
    for x in (-0.85, 0.85):
        for y in (-0.42, 0.42):
            cs.log(part, (x, y, 0), (x, y, 1.80), 0.06, rng, 8, foot=0.3)
        cs.log(part, (x, -0.50, 1.78), (x, 0.50, 1.78), 0.045, rng, 7)
        cs.log(part, (x, -0.50, 0.62), (x, 0.50, 0.62), 0.045, rng, 7)
    for y in (-0.42, 0.42):
        cs.log(part, (-1.0, y, 1.80), (1.0, y, 1.80), 0.05, rng, 8)
        cs.log(part, (-0.95, y * 0.95, 1.18), (0.95, y * 0.95, 1.18), 0.035, rng, 7)
        for k in range(11):                     # V-förmige Raufe
            x = -0.75 + 0.15 * k
            cs.log(part, (x, y * 0.12, 0.62), (x, y * 0.92, 1.18), 0.016, rng, 5)
    cs.log(part, (-0.95, 0, 0.62), (0.95, 0, 0.62), 0.05, rng, 8)
    hay = [[Vector((x, y * (1 + rng.uniform(-0.04, 0.04)), z + rng.uniform(-0.02, 0.02))) for y, z in ((-0.03, 0.66), (-0.32, 1.10), (-0.26, 1.24), (0.0, 1.32), (0.26, 1.24), (0.32, 1.10), (0.03, 0.66))] for x in (-0.80, -0.4, 0.0, 0.4, 0.80)]
    pp.surface(part, hay, "straw", 0.7, (0.92, 1.0, 0.72), flip=True)
    pp.surface(part, hay, "straw", 0.7, (0.92, 1.0, 0.72))
    for row, order in ((hay[0], 1), (hay[-1], -1)):
        part.face(row[::order], [(p.y, p.z) for p in row[::order]], "straw", (0.85, 0.92, 0.66))
    for side in (-1, 1):                        # Futtertrog unten
        hs.wood_beam(part, NONE, (-0.85, side * 0.20, 0.36), (0.85, side * 0.20, 0.36), (0.20, 0.03), WARM, rng, AHEAD, 0.006, 1)
        hs.box(part, (0.03, 0.40, 0.20), at(side * 0.84, 0, 0.36), WARM, rng)
        cs.log(part, (side * 0.70, -0.42, 0.24), (side * 0.70, 0.42, 0.24), 0.04, rng, 6)
    hs.box(part, (1.66, 0.38, 0.03), at(0, 0, 0.29), WARM, rng)
    pp.small_roof(part, (1.20, 0.72), 1.72, 0.50, rng, WARM)
    stage.box((-0.92, -0.48, 0), (0.92, 0.48, 1.25))
    stage.box((-1.2, -0.72, 1.72), (1.2, 0.72, 2.25))
    pp.finish(stage)


def summit_box() -> None:
    """Blechkiste mit dem Gipfelbuch, Deckel offen."""
    rng = random.Random(185)
    stage = bs.Stage("summit_box")
    part, tin = stage.part, hs.paint(0.45, 0.50, 0.50)
    w, d, h = 0.42, 0.30, 0.18
    for size, spot in (((w, d, 0.012), (0, 0, 0.012)), ((w, 0.012, h), (0, d / 2, h / 2)), ((w, 0.012, h), (0, -d / 2, h / 2)), ((0.012, d, h), (w / 2, 0, h / 2)), ((0.012, d, h), (-w / 2, 0, h / 2))):
        pp.painted_box(part, size, at(*spot), tin)
    lid = at(0, -d / 2, h) @ Matrix.Rotation(math.radians(105), 4, "X") @ at(0, d / 2, 0)
    pp.painted_box(part, (w + 0.02, d + 0.02, 0.012), lid, tuple(c * 1.1 for c in tin))
    red, white = hs.paint(0.70, 0.16, 0.14), hs.paint(0.92, 0.90, 0.85)
    for size, color, lift in (((0.20, 0.20, 0.004), white, -0.008), ((0.20, 0.07, 0.004), red, -0.010)):
        pp.painted_box(part, size, lid @ at(0, 0, lift), color)
    book = at(0.02, 0.0, 0.06) @ Matrix.Rotation(0.12, 4, "Z")
    pp.painted_box(part, (0.24, 0.18, 0.05), book, hs.paint(0.92, 0.86, 0.74), "cloth")
    for z in (-0.028, 0.028):
        pp.painted_box(part, (0.25, 0.19, 0.008), book @ at(0, 0, z), hs.paint(0.40, 0.22, 0.14), "cloth")
    hs.pipe(part, [Vector((-0.08, 0.11, 0.105)), Vector((0.10, 0.10, 0.105))], 0.006, "stoff_gelb", 6)
    for x, y in ((-0.30, 0.10), (0.30, 0.05), (0.05, 0.27)):
        ms.stone(part, (0.20, 0.17, 0.13), at(x, y, 0.03), rng, 1, 2)
    stage.box((-w / 2, -d / 2, 0), (w / 2, d / 2, h))
    pp.finish(stage)


def boundary_stone() -> None:
    """Alter Grenzstein mit eingehauener Tanne und Jahrzahl-Strichen."""
    rng = random.Random(186)
    stage = bs.Stage("boundary_stone")
    part = stage.part
    tilt = Matrix.Rotation(0.05, 4, "X") @ Matrix.Rotation(-0.04, 4, "Y")
    ms.slab(part, (0.46, 0.28, 0.92), tilt @ at(0, 0, 0.42), rng, 0.045, moss=0.35, color=hs.STONE, jitter=0.018)
    ms.slab(part, (0.34, 0.22, 0.14), tilt @ at(0, 0, 0.92), rng, 0.05, moss=0.1, color=hs.STONE, jitter=0.012)
    face = tilt @ at(0, 0.153, 0) @ FRONT
    for z, w in ((0.50, 0.105), (0.585, 0.080), (0.665, 0.052)):
        pp.shape(part, face @ at(0, 0, z), [(-w, 0), (w, 0), (0, 0.13)], 0.003, "@stein_dunkel", back=False)
    pp.shape(part, face @ at(0, 0, 0.45), [(-0.014, 0), (0.014, 0), (0.014, 0.05), (-0.014, 0.05)], 0.003, "@stein_dunkel", back=False)
    for k in range(4):
        pp.shape(part, face @ at(-0.075 + 0.05 * k, 0, 0.32), [(-0.007, 0), (0.007, 0), (0.007, 0.08), (-0.007, 0.08)], 0.003, "@stein_dunkel", back=False)
    for x, y, s in ((-0.34, 0.10, 0.22), (0.33, 0.16, 0.26), (0.10, -0.28, 0.24)):
        ms.stone(part, (s, s * 0.8, s * 0.65), at(x, y, s * 0.15), rng, 1, 2, moss=0.5)
    for spot in ((0.22, 0.26, 0), (-0.30, -0.16, 0)):
        ps.crossed(part, ["dry_a", "meadow_a"], 2, 0.34, 0.03, 0.5, turn=rng.uniform(0, 3), at=Vector(spot))
    stage.box((-0.24, -0.16, 0), (0.24, 0.16, 1.0))
    pp.finish(stage)


def stork_nest() -> None:
    """Storchennest auf einem 6 m hohen Pfahl mit Wagenrad."""
    rng = random.Random(187)
    stage = bs.Stage("stork_nest")
    part = stage.part
    cs.log(part, (0, 0, 0), (0, 0, 6.0), 0.13, rng, 10, 0.10, foot=0.6)
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        out = Vector((math.cos(a), math.sin(a), 0))
        cs.log(part, out * 0.08 + UP * 5.35, out * 0.62 + UP * 5.95, 0.035, rng, 6)
    pp.lathe(part, at(0, 0, 6.0), [(0.62, -0.04), (0.70, -0.04), (0.70, 0.04), (0.62, 0.04), (0.62, -0.04)], "planks", 16, 0.9, WARM.color)
    for k in range(8):
        a = k * math.pi / 4
        out = Vector((math.cos(a), math.sin(a), 0))
        hs.wood_beam(part, NONE, out * 0.06 + UP * 6.0, out * 0.64 + UP * 6.0, (0.05, 0.05), WARM, rng, UP, 0.008, 1)
    rows = [(0.45, 0.02), (0.72, 0.12), (0.86, 0.28), (0.84, 0.42), (0.72, 0.47)]
    pp.lathe(part, at(0, 0, 6.0), rows, "straw", 16, 0.8, (0.62, 0.48, 0.38))
    pp.lathe(part, at(0, 0, 6.0), [(0.0, 0.30), (0.40, 0.33), (0.72, 0.47)], "straw", 16, 0.8, (1.0, 0.92, 0.7), flip=True)
    for k in range(70):                         # Zweige rundum
        a = rng.uniform(0, math.tau)
        out, side = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        spot = out * rng.uniform(0.74, 0.86) + UP * (6.0 + rng.uniform(0.10, 0.46))
        way = (side * rng.choice((-1, 1)) + out * rng.uniform(-0.1, 0.5) + UP * rng.uniform(-0.3, 0.3)).normalized()
        length = rng.uniform(0.22, 0.42)
        ms.tube(part, [spot - way * length / 2, spot + way * length / 2], [0.011, 0.006], 3, "bark_beech", tile=0.6, colors=[(0.75, 0.62, 0.5)] * 2)
    stage.box((-0.12, -0.12, 0), (0.12, 0.12, 5.9))
    pp.finish(stage)


def pennant_pole() -> None:
    """Stange mit rotem Wimpel, zeigt von weitem den Ort einer Geschichte. 5.6 m hoch."""
    rng = random.Random(188)
    stage = bs.Stage("pennant_pole")
    part = stage.part
    cs.log(part, (0, 0, 0), (0, 0, 5.5), 0.065, rng, 8, 0.045)
    hs.ball(part, Vector((0, 0, 5.55)), (0.13, 0.13, 0.13), "messing", 8, 5)
    white, red = hs.paint(0.93, 0.90, 0.84), hs.paint(0.76, 0.18, 0.15)
    pp.lathe(part, NONE, [(0.054, 4.10), (0.056, 4.10), (0.055, 4.28), (0.053, 4.28)], "cloth", 8, 0.6, white)

    def wave(s: float, t: float) -> Vector:
        x = s * 1.35
        half = 0.36 * (1 - s)
        return Vector((-0.05 - x, 0.10 * s * math.sin(s * 6.0), 4.95 + (t - 0.5) * 2 * half - 0.10 * s))
    cs.sheet(part, lambda s, t: wave(s * 0.97, t), 7, 3, (1.35, 0.72), "cloth", lambda s, t: 0.82 + 0.18 * math.cos(s * 6.0), 0.006, red)
    for z in (4.62, 5.28):
        cs.wrap(part, (0, 0, z), UP, 0.05, 2, 0.008)
    for k in range(5):
        a = k * math.tau / 5
        ms.stone(part, (0.22, 0.18, 0.16), at(math.cos(a) * 0.16, math.sin(a) * 0.16, 0.05), rng, 1, 2, moss=0.3)
    stage.box((-0.07, -0.07, 0), (0.07, 0.07, 5.5))
    pp.finish(stage)


for make in (ladder, fallen_branches, waymark_stone, rest_log, game_feeder, summit_box, boundary_stone, stork_nest, pennant_pole):
    mx.new_scene()
    make()
