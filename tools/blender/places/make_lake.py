# Am See (Auftrag 7d, Bilder documentation/grafik/bilder/orte/lake_jetty, swim_area, volleyball_court): Bootssteg,
# Badeplatz (Bank, Pfosten mit Rettungsring, Steine), Absperrseil mit Schwimmern und Beachvolleyball-Feld.
#
# Ausführen: python tools/blender/build_models.py make_lake --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import annex_shapes as ax  # noqa: E402
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from house_shapes import OUT, SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "places"
NONE: Matrix = Matrix()
SAND: ms.Color = hs.paint(0.90, 0.74, 0.50)


def finish(stage: bs.Stage) -> None:
    stage.build()
    mx.export_model(stage.name, AREA)


def jetty() -> None:
    """Steg entlang X vom Ufer (x = 0) 12 m in den See; Lauffläche auf 0.2 m, Pfosten reichen 3 m tief."""
    rng = random.Random(110)
    stage = bs.Stage("lake_jetty")
    part, top, walk, deep = stage.part, 0.20, 0.85, -3.0
    head = (9.2, 12.0, 1.6)                     # Kopf des Stegs: von x, bis x, halbe Breite

    def planks(x0: float, x1: float, half: float) -> None:
        count = round((x1 - x0) / 0.22)
        for i in range(count):
            x = x0 + (i + 0.5) * (x1 - x0) / count
            hs.box(part, ((x1 - x0) / count - 0.012, 2 * half + rng.uniform(0.0, 0.07), 0.06), Matrix.Translation((x, rng.uniform(-0.02, 0.02), top - 0.03)), WARM, rng)
            if i % 3 == 0:
                for side in (-1, 1):
                    cs.bolt(part, (x, side * (half - 0.14), top), UP, 0.018)
        stage.box((x0, -half, top - 0.25), (x1, half, top))

    planks(0.0, head[0], walk)
    planks(head[0], head[1], head[2])
    for side in (-1, 1):
        hs.wood_beam(part, NONE, (0, side * (walk - 0.12), top - 0.15), (head[0], side * (walk - 0.12), top - 0.15), (0.18, 0.12), WARM, rng, SIDEWAYS)
        hs.wood_beam(part, NONE, (head[0], side * (head[2] - 0.1), top - 0.15), (head[1], side * (head[2] - 0.1), top - 0.15), (0.18, 0.12), WARM, rng, SIDEWAYS)
    for x, half in ((0.5, walk), (3.4, walk), (6.3, walk), (9.35, head[2]), (11.8, head[2])):
        for side in (-1, 1):
            y = side * (half - 0.08)
            cs.log(part, Vector((x, y, deep)), Vector((x, y, top - 0.06)), 0.13, rng, 9)
            if x < 11:
                hs.wood_beam(part, NONE, (x, y, -0.75), (x + 0.95, y, top - 0.2), (0.11, 0.08), WARM, rng, SIDEWAYS)
        hs.wood_beam(part, NONE, (x, -half, top - 0.32), (x, half, top - 0.32), (0.16, 0.12), WARM, rng, Vector((1, 0, 0)))
    for x in (9.9, 11.3):                       # Belegklampen
        for shift in (-0.08, 0.08):
            hs.box(part, (0.05, 0.05, 0.09), Matrix.Translation((x + shift, -1.35, top + 0.04)), WARM, rng, "eisen")
        hs.pipe(part, [Vector((x - 0.2, -1.35, top + 0.10)), Vector((x + 0.2, -1.35, top + 0.10))], 0.03, "eisen", 6)
    for side in (-1, 1):                        # Badeleiter am Kopf
        hs.wood_beam(part, NONE, (head[1] + 0.07, side * 0.32, -1.5), (head[1] + 0.07, side * 0.32, top + 0.75), (0.11, 0.09), WARM, rng, SIDEWAYS, 0.03)
    for k in range(6):
        cs.log(part, Vector((head[1] + 0.07, -0.34, -1.25 + 0.30 * k)), Vector((head[1] + 0.07, 0.34, -1.25 + 0.30 * k)), 0.035, rng, 7)
    finish(stage)


def life_ring(part: ms.Part, center: Vector) -> None:
    """Rettungsring, schaut nach +Y; rot und weiss."""
    sides, tube, radius = 20, 8, 0.27
    for k in range(sides):
        swatch = "stoff_rot" if (k // 2.5) % 2 < 1 else "papier"
        for j in range(tube):
            corners = []
            for a, b in ((k, j), (k + 1, j), (k + 1, j + 1), (k, j + 1)):
                t, u = a / sides * math.tau, b / tube * math.tau
                r = radius + math.cos(u) * 0.085
                corners.append(center + Vector((math.cos(t) * r, math.sin(u) * 0.07, math.sin(t) * r)))
            part.face(corners[::-1], [mx.swatch_uv(swatch)] * 4, mx.PALETTE_MATERIAL_NAME)
    cs.rope(part, [center + Vector((math.cos(k / 16 * math.tau) * (0.37 + 0.03 * (k % 2)), 0.02, math.sin(k / 16 * math.tau) * (0.37 + 0.03 * (k % 2)))) for k in range(17)], 0.012, 4)


def swim_area() -> None:
    """Badeplatz am Ufer, Wasser liegt in Richtung +Y: Bank, Pfosten mit Rettungsring, Steine und Pflanzen."""
    rng = random.Random(111)
    stage = bs.Stage("swim_area")
    part = stage.part
    frame = Matrix.Translation((-1.9, -1.2, 0)) @ Matrix.Rotation(math.pi, 4, "Z")
    ax.bench(part, stage, frame, 2.0, rng, back=False)
    hs.wood_beam(part, NONE, (0.4, -1.3, -0.1), (0.4, -1.3, 1.85), (0.17, 0.17), WARM, rng, OUT, 0.03)
    cs.wrap(part, (0.4, -1.3, 1.62), (0, 0, 1), 0.12, 2, 0.014)
    cs.rope(part, [Vector((0.4, -1.19, 1.62)), Vector((0.25, -1.17, 1.45)), Vector((0.22, -1.16, 1.30))], 0.012, 4)
    cs.rope(part, [Vector((0.4, -1.19, 1.62)), Vector((0.55, -1.17, 1.45)), Vector((0.58, -1.16, 1.30))], 0.012, 4)
    life_ring(part, Vector((0.4, -1.13, 1.10)))
    stage.box((0.3, -1.4, 0), (0.5, -1.0, 1.85))
    for k in range(24):                         # Steinkranz um die Badebucht, nach vorne offen
        turn = math.pi + (k + 0.5) / 24 * math.pi
        size = rng.uniform(0.28, 0.62)
        at = Vector((math.cos(turn) * rng.uniform(4.6, 5.2), math.sin(turn) * rng.uniform(2.6, 3.1), size * 0.12))
        ms.stone(part, (size, size * 0.85, size * 0.6), Matrix.Translation(at) @ Matrix.Rotation(rng.random() * 6, 4, "Z"), rng, moss=0.6)
    for x, y, z, size in ((3.6, -2.4, 0.3, (1.7, 0.9, 0.55)), (3.9, -2.5, 0.75, (1.2, 0.75, 0.42)), (4.9, -1.7, 0.3, (0.9, 0.8, 0.6))):
        ms.slab(part, size, Matrix.Translation((x, y, z)) @ Matrix.Rotation(rng.uniform(-0.3, 0.3), 4, "Z"), rng, 0.06, moss=0.8, jitter=0.08)
    stage.box((2.8, -2.95, 0), (5.3, -1.4, 0.9))
    for x, y, cell, size in ((-3.6, -2.0, "alpine_a", 0.6), (-0.5, -2.3, "meadow_a", 0.55), (1.6, -2.4, "alpine_b", 0.6), (2.6, -2.2, "meadow_b", 0.55), (-4.7, -0.4, "reeds_a", 1.1), (5.1, -0.4, "reeds_b", 1.1),
                             (-4.9, 0.3, "reeds_b", 1.0), (4.4, -3.0, "alpine_a", 0.6)):
        ps.crossed(part, [cell], 3, size, 0.05, 0.6, rng.random() * 3, at=Vector((x, y, 0)))
    finish(stage)


def swim_rope() -> None:
    """Absperrseil entlang X, 14 m, schwimmt auf der Wasserfläche (Höhe 0)."""
    rng = random.Random(112)
    stage = bs.Stage("swim_rope")
    part, half = stage.part, 7.0
    points = [Vector((-half + 2 * half * k / 24, 1.6 * (1 - (2 * k / 24 - 1) ** 2), 0.03 + 0.015 * math.sin(k * 1.3))) for k in range(25)]
    cs.rope(part, points, 0.022, 5)
    for k in range(2, 24, 3):
        way = (points[k + 1] - points[k - 1]).normalized()
        source = ms.Part()
        ms.tube(source, [points[k] + way * s for s in (-0.17, -0.13, 0.13, 0.17)], [0.06, 0.10, 0.10, 0.06], 10, "x", caps=("x", "x"))
        cs.iron(part, source, "stoff_rot" if k % 2 else "papier")
    for side in (-1, 1):
        ms.stone(part, (1.1, 0.9, 1.1), Matrix.Translation((side * (half + 0.25), 0, -0.15)), rng, detail=3, moss=0.7)
        cs.wrap(part, (side * (half + 0.2), 0, 0.12), (0, 0, 1), 0.46, 2, 0.022, 0.85)
        stage.box((side * (half + 0.25) - 0.4, -0.35, -0.6), (side * (half + 0.25) + 0.4, 0.35, 0.3))
    finish(stage)


def volleyball_court() -> None:
    """Sandfeld 16 × 8 m (entlang X) mit Linien, Netz und Ball."""
    rng = random.Random(113)
    stage = bs.Stage("volleyball_court")
    part, long, wide = stage.part, 8.0, 4.0
    edge = 1.4

    def ground(x: float, y: float) -> float:
        rim = max(abs(x) - long, abs(y) - wide)
        return 0.07 - 0.10 * max(rim, 0.0) / edge + 0.012 * math.sin(x * 3.1 + y * 1.3) + 0.010 * math.sin(y * 4.7)

    columns, rows = 34, 20
    for i in range(columns):
        for j in range(rows):
            quad = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            corners = [((a / columns * 2 - 1) * (long + edge), (b / rows * 2 - 1) * (wide + edge)) for a, b in quad]
            shade = rng.uniform(0.95, 1.03)
            part.face([Vector((x, y, ground(x, y))) for x, y in corners], [(x / 3.2, y / 3.2) for x, y in corners], "plaster", tuple(c * shade for c in SAND))
    for x0, y0, x1, y1 in ((-long, -wide, long, -wide), (-long, wide, long, wide), (-long, -wide, -long, wide), (long, -wide, long, wide)):
        pieces = 12
        for k in range(pieces):                 # blaues Feldband
            a, b = Vector((x0, y0, 0)).lerp(Vector((x1, y1, 0)), k / pieces), Vector((x0, y0, 0)).lerp(Vector((x1, y1, 0)), (k + 1) / pieces)
            side = (b - a).normalized().cross(UP) * 0.04
            points = [a + side, b + side, b - side, a - side]
            part.face([p + UP * (ground(p.x, p.y) + 0.018) for p in points], [mx.swatch_uv("stoff_blau")] * 4, mx.PALETTE_MATERIAL_NAME)
    for side in (-1, 1):
        y = side * (wide + 0.55)
        cs.log(part, Vector((0, y, -0.1)), Vector((0, y, 2.55)), 0.12, rng, 10)
        for z in (1.45, 2.40):
            cs.wrap(part, (0, y, z), (0, 0, 1), 0.13, 3, 0.016)
            cs.rope(part, [Vector((0, y, z)), Vector((0, side * wide, z))], 0.010, 4)
        stage.box((-0.12, y - 0.12, 0), (0.12, y + 0.12, 2.55))
    low, high, uv = 1.45, 2.42, mx.swatch_uv("stoff_grau")
    for flip in (1, -1):                        # Netz aus feinen Streifen, von beiden Seiten sichtbar
        def ribbon(a: Vector, b: Vector, thick: Vector, swatch=uv) -> None:
            points = [a - thick, b - thick, b + thick, a + thick]
            part.face(points if flip > 0 else points[::-1], [swatch] * 4, mx.PALETTE_MATERIAL_NAME)
        for k in range(41):
            y = -wide + 2 * wide * k / 40
            ribbon(Vector((0, y, low)), Vector((0, y, high)), Vector((0, 0.007, 0)))
        for k in range(1, 6):
            z = low + (high - low) * k / 6
            ribbon(Vector((0, -wide, z)), Vector((0, wide, z)), Vector((0, 0, 0.007)))
        for z in (low, high):
            ribbon(Vector((0, -wide, z)), Vector((0, wide, z)), Vector((0, 0, 0.035)), mx.swatch_uv("papier"))
    stage.box((-0.03, -wide, low), (0.03, wide, high))
    ball = Vector((3.2, -1.9, ground(3.2, -1.9) + 0.105))
    hs.ball(part, ball, (0.21, 0.21, 0.21), "papier", 12, 8)
    for k in range(3):
        turn = Matrix.Rotation(k * 1.05, 4, "X") @ Matrix.Rotation(k * 0.9, 4, "Z")
        cs.ring(part, ball, turn @ Vector((0.105, 0, 0)), turn @ Vector((0, 0, 0.105)), 0.004, 14, 4)
    for k in range(30):
        turn = (k + rng.uniform(-0.3, 0.3)) / 30 * math.tau
        x, y = math.cos(turn) * (long + edge + 0.3), math.sin(turn) * (wide + edge + 0.3)
        x, y = max(-long - edge, min(long + edge, x * 1.25)), max(-wide - edge, min(wide + edge, y * 1.25))
        if k % 3 == 0:
            size = rng.uniform(0.3, 0.6)
            ms.stone(part, (size, size * 0.8, size * 0.5), Matrix.Translation((x, y, 0.04)) @ Matrix.Rotation(rng.random() * 6, 4, "Z"), rng, moss=0.8)
        else:
            ps.crossed(part, [rng.choice(("meadow_a", "alpine_a", "dry_a", "meadow_b", "alpine_b"))], 3, rng.uniform(0.45, 0.65), 0.05, 0.6, rng.random() * 3, at=Vector((x, y, 0)))
    finish(stage)


for build in (jetty, swim_area, swim_rope, volleyball_court):
    mx.new_scene()
    build()
