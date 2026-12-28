# Laub und Verwitterung: Blätter auf dem Dorfbrunnen und im Brunnentrog (Aufgabe «Laub herausfischen»), überwachsene
# Feuerschale vor «Feuer im Kamin» und ein Eimer voll Wasser, der neben jeder Feuerstelle steht.
#
# Ausführen: python tools/blender/build_models.py make_leaf_litter --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import UP  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

# Umriss eines Blattes: Weg entlang der Mittelrippe (0 = Stiel, 1 = Spitze), halbe Breite.
LEAF: list[tuple[float, float]] = [(0.0, 0.02), (0.16, 0.26), (0.38, 0.36), (0.62, 0.30), (0.84, 0.15), (1.0, 0.0)]
AUTUMN: list[ms.Color] = [hs.paint(0.78, 0.50, 0.14), hs.paint(0.70, 0.36, 0.12), hs.paint(0.80, 0.62, 0.20), hs.paint(0.58, 0.28, 0.12), hs.paint(0.62, 0.56, 0.18)]
WET: list[ms.Color] = [hs.paint(0.40, 0.26, 0.13), hs.paint(0.34, 0.22, 0.12), hs.paint(0.46, 0.32, 0.15), hs.paint(0.30, 0.21, 0.13)]
FOUNTAIN_WATER: float = 0.585    # wie WATER in make_village_square.py, einen halben Zentimeter darüber
TROUGH_WATER: float = 0.775      # wie das Wasser in make_alp.py (trough)


def leaf(part: ms.Part, frame: Matrix, size: float, color: ms.Color, curl: float) -> None:
    """Ein gewölbtes Blatt mit Stiel, von oben und unten sichtbar. curl: So viel heben sich Rand und Spitze."""
    dark = tuple(c * 0.62 for c in color)

    def point(t: float, side: float) -> Vector:
        lift = curl * (side * side * 2.2 + (t - 0.4) ** 2 * 0.9)
        return frame @ Vector(((t - 0.5) * size, side * size, lift * size))
    for (t0, w0), (t1, w1) in zip(LEAF, LEAF[1:]):
        for side in (-1, 1):
            corners = [point(t0, 0), point(t1, 0), point(t1, side * w1), point(t0, side * w0)]
            shades = [dark, dark, color, color]
            if side < 0:
                corners, shades = corners[::-1], shades[::-1]
            if w1 == 0.0:
                keep = [k for k in range(4) if k != (2 if side > 0 else 1)]
                corners, shades = [corners[k] for k in keep], [shades[k] for k in keep]
            uvs = [(p.x * 3, p.y * 3) for p in corners]
            part.face(corners, uvs, "smooth", shades)
            part.face(corners[::-1], uvs[::-1], "smooth", [tuple(c * 0.8 for c in shade) for shade in shades[::-1]])
    stalk = [point(0.0, 0), point(-0.12, 0) + UP * 0.02 * size, point(-0.24, 0) + UP * 0.05 * size]
    pp.painted_tube(part, stalk, 0.0016, dark, 4, "smooth")


def lying(x: float, y: float, z: float, rng: random.Random, tilt: float) -> Matrix:
    return (Matrix.Translation((x, y, z)) @ Matrix.Rotation(rng.uniform(0, math.tau), 4, "Z") @ Matrix.Rotation(rng.uniform(-tilt, tilt), 4, "X")
            @ Matrix.Rotation(rng.uniform(-tilt, tilt), 4, "Y"))


def fountain_leaves() -> None:
    """Herbstlaub auf dem Wasser des Dorfbrunnens: Es treibt in zwei Inseln am Rand, ein paar Blätter liegen auf dem Beckenrand."""
    rng = random.Random(301)
    stage = bs.Stage("fountain_leaves")
    for k in range(40):
        turn = rng.choice((0.5, 0.75, 2.4, 3.6)) + rng.gauss(0, 0.34) if k < 36 else rng.uniform(-0.4, math.pi + 0.4)
        reach = min(1.24, 1.24 - abs(rng.gauss(0, 0.20))) if k < 36 else rng.uniform(0.45, 1.2)
        spot = Vector((math.cos(turn) * reach, math.sin(turn) * reach, 0))
        if abs(spot.x) < 0.5 and spot.y < -0.15:    # dort steht die Säule
            continue
        leaf(stage.part, lying(spot.x, spot.y, FOUNTAIN_WATER + 0.0012 * (k % 6), rng, 0.04), rng.uniform(0.085, 0.135), rng.choice(AUTUMN), 0.12)
    for turn in (0.62, 0.9, 2.5, 3.45, 5.6):
        leaf(stage.part, lying(math.cos(turn) * 1.47, math.sin(turn) * 1.47, 0.728, rng, 0.10), rng.uniform(0.09, 0.12), rng.choice(AUTUMN), 0.3)
    pp.finish(stage)


def trough_leaves() -> None:
    """Dasselbe für den Brunnentrog in kleinen Weilern und auf der Alp."""
    rng = random.Random(302)
    stage = bs.Stage("trough_leaves")
    for k in range(24):
        x = max(-1.25, min(0.75, rng.gauss(-0.85, 0.42)))
        leaf(stage.part, lying(x, rng.uniform(-0.22, 0.22), TROUGH_WATER + 0.0012 * (k % 6), rng, 0.04), rng.uniform(0.075, 0.115), rng.choice(AUTUMN), 0.12)
    pp.finish(stage)


def overgrown_fire() -> None:
    """Liegt über der Feuerstelle, bis jemand sie wieder herrichtet: nasses Laub, Moos auf den Steinen, Gras in den Fugen, Äste."""
    rng = random.Random(303)
    stage = bs.Stage("overgrown_fire")
    part = stage.part
    for k in range(9):                              # Haufen aus nassem Laub: Polster als Kern, Blätter darüber
        turn, reach = k / 9 * math.tau, 0.0 if k == 0 else rng.uniform(0.18, 0.36)
        ps.cushion(part, Vector((math.cos(turn) * reach, math.sin(turn) * reach, 0.05)), rng.uniform(0.22, 0.30), rng.uniform(0.12, 0.24), rng, (0.62, 0.50, 0.34))
    for k in range(80):
        turn, reach = rng.uniform(0, math.tau), abs(rng.gauss(0, 0.40))
        if reach > 1.0:
            continue
        height = 0.06 + 0.24 * max(0.0, 1.0 - (reach / 0.5) ** 2) if reach < 0.5 else (0.40 if 0.54 < reach < 0.76 else 0.06)
        if 0.45 < reach < 0.8 and rng.random() < 0.6:
            continue
        leaf(part, lying(math.cos(turn) * reach, math.sin(turn) * reach, height + rng.uniform(0.0, 0.03), rng, 0.45), rng.uniform(0.09, 0.15), rng.choice(WET if rng.random() < 0.7 else AUTUMN), 0.35)
    for k in range(7):                              # Moos auf den Steinen
        turn = k / 7 * math.tau + rng.uniform(-0.2, 0.2)
        ps.cushion(part, Vector((math.cos(turn) * 0.64, math.sin(turn) * 0.64, rng.uniform(0.24, 0.31))), rng.uniform(0.10, 0.17), 0.085, rng, (0.95, 1.0, 0.8))
    for k in range(9):                              # Gras und Kraut wachsen zwischen den Steinen
        turn, reach = k / 9 * math.tau + rng.uniform(-0.25, 0.25), rng.choice((0.42, 0.88, 0.95))
        ps.crossed(part, [rng.choice(("dry_a", "dry_b", "meadow_a", "meadow_b"))], 2, rng.uniform(0.30, 0.52), 0.03, 0.5, turn=rng.uniform(0, 3), at=Vector((math.cos(turn) * reach, math.sin(turn) * reach, 0.03)))
    for start, end, radius in (((-0.85, -0.25, 0.40), (0.55, 0.42, 0.36), 0.026), ((0.1, -0.95, 0.10), (0.35, 0.35, 0.42), 0.020)):
        a, b = Vector(start), Vector(end)
        path = [a.lerp(b, k / 5) + Vector((rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), rng.uniform(-0.02, 0.02))) for k in range(6)]
        ms.tube(part, path, [radius * (1.1 - 0.13 * k) for k in range(6)], 7, "bark_beech", tile=0.6, colors=[(0.62, 0.56, 0.48)] * 6, caps=("wood_end", "wood_end"), bumps=0.1, rng=rng)
    stage.box((-0.1, -0.1, 0), (0.1, 0.1, 0.1))
    pp.finish(stage)


def bucket_water() -> None:
    """Der Wasserspiegel für props/bucket.glb (steht neben jeder Feuerstelle)."""
    stage = bs.Stage("bucket_water")
    points = [Vector((math.cos(k / 14 * math.tau) * 0.131, math.sin(k / 14 * math.tau) * 0.131, 0.245)) for k in range(14)]
    stage.part.face(points, [(p.x + 3.0, p.y + 3.0) for p in points], "water_basin")     # weit weg vom Strahl: ruhiges Wasser
    pp.finish(stage)


for make in (fountain_leaves, trough_leaves, overgrown_fire, bucket_water):
    mx.new_scene()
    make()
