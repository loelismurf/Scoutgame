# Wegmarken und Waldorte (Auftrag 7c, Bilder documentation/grafik/bilder/orte/): Hochsitz, Fuchsbau, drei Steinmänner,
# Wegweiser (Pfosten und Arm einzeln), Wegkreuz, Aussichtskanzel und Bachsteg.
#
# Ausführen: python tools/blender/build_models.py waymarks --import
# Nur einzelne bauen: Umgebungsvariable WAYMARKS=cairn,fox_den

import math
import os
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
from house_shapes import OUT, SIDEWAYS, UP, WARM, Wood  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "places"
NONE: Matrix = Matrix()
OLD: Wood = Wood("planks", (0.80, 0.72, 0.62), (1, 3, 5))
SIGN_YELLOW: Wood = Wood("planks_painted", hs.paint(0.93, 0.66, 0.14))


def finish(stage: bs.Stage) -> None:
    stage.build()
    mx.export_model(stage.name, AREA)


# ---------------------------------------------------------------------------------------------- Hochsitz

DECK: float = 3.0               # Höhe der Plattform; dazu passen die Leiterpunkte in scenes/world/places/hochsitz.tscn


def hunting_stand() -> None:
    rng = random.Random(70)
    stage = bs.Stage("hunting_stand")
    part, half_x, y0, y1, cabin = stage.part, 1.15, -1.25, 1.25, 0.35
    for sx in (-1, 1):
        for y in (y0 + 0.12, y1 - 0.12):
            foot, head = Vector((sx * 1.38, y * 1.18, -0.05)), Vector((sx * (half_x - 0.10), y, DECK - 0.1))
            hs.wood_beam(part, NONE, foot, head, (0.21, 0.21), OLD, rng, Vector((0, 1, 0)), 0.03)
            stage.hulls.append([p + Vector((a, b, 0)) for p in (foot, head) for a in (-0.1, 0.1) for b in (-0.1, 0.1)])
            for across in (Vector((-sx, 0, 0)), Vector((0, -math.copysign(1, y), 0))):    # Kopfbänder
                face = Vector((0, 1, 0)) if across.x else Vector((1, 0, 0))
                low = foot.lerp(head, 0.68) + across * 0.05
                bs.brace(part, low, Vector((head.x, head.y, DECK - 0.16)) + across * 0.68, rng, face, (0.13, 0.08))
    for y in (y0 + 0.08, y1 - 0.08):
        hs.wood_beam(part, NONE, (-half_x - 0.12, y, DECK - 0.15), (half_x + 0.12, y, DECK - 0.15), (0.20, 0.18), WARM, rng, UP)
    for x in (-half_x + 0.08, 0, half_x - 0.08):
        hs.wood_beam(part, NONE, (x, y0 - 0.1, DECK - 0.12), (x, y1 + 0.1, DECK - 0.12), (0.16, 0.14), WARM, rng, UP)
    bs.deck(stage, (-half_x - 0.06, half_x + 0.06), (y0 - 0.04, y1 + 0.04), DECK, rng)
    top, wall = DECK + 2.0, DECK + 0.98
    for x in (-half_x + 0.08, half_x - 0.08):
        for y in (y0 + 0.08, cabin):
            hs.wood_beam(part, NONE, (x, y, DECK), (x, y, top), (0.15, 0.15), WARM, rng, OUT, 0.02)
    walls = [((-half_x + 0.05, y0 + 0.05), (half_x - 0.05, y0 + 0.05)), ((-half_x + 0.05, y0 + 0.05), (-half_x + 0.05, cabin)), ((half_x - 0.05, y0 + 0.05), (half_x - 0.05, cabin))]
    for (ax0, ay0), (bx, by) in walls:
        a, b = Vector((ax0, ay0, 0)), Vector((bx, by, 0))
        along = (b - a).normalized()
        count = round((b - a).length / 0.18)
        for i in range(count):                  # Brüstung aus stehenden Brettern
            spot = a.lerp(b, (i + 0.5) / count)
            place = Matrix.Translation(spot + UP * ((DECK + wall) / 2)) @ Matrix.Rotation(math.atan2(along.y, along.x), 4, "Z")
            hs.box(part, ((b - a).length / count - 0.006, 0.04, wall - DECK), place, WARM, rng)
            upper = Matrix.Translation(spot + UP * (top - 0.17)) @ Matrix.Rotation(math.atan2(along.y, along.x), 4, "Z")
            hs.box(part, ((b - a).length / count - 0.006, 0.04, 0.34), upper, WARM, rng)
        face = along.cross(UP)
        for level in (wall, top - 0.36):
            hs.wood_beam(part, NONE, a + UP * level, b + UP * level, (0.10, 0.12), WARM, rng, face)
        stage.slope(a + UP * DECK, b + UP * DECK, 0.1, 0.0, 2.0)
    for x0, x1 in ((-half_x + 0.05, -0.42), (0.42, half_x - 0.05)):     # Geländer vorne, dazwischen die Leiter
        for x in (x0, x1):
            hs.wood_beam(part, NONE, (x, y1 - 0.06, DECK - 0.1), (x, y1 - 0.06, DECK + 1.08), (0.13, 0.13), WARM, rng, OUT, 0.02)
        for level in (0.45, 0.90):
            cs.log(part, Vector((x0, y1 - 0.06, DECK + level)), Vector((x1, y1 - 0.06, DECK + level)), 0.045, rng, 7)
        stage.slope((x0, y1 - 0.06, DECK), (x1, y1 - 0.06, DECK), 0.1, 0.0, 1.0)
    for sx in (-1, 1):
        for level in (0.45, 0.90):
            cs.log(part, Vector((sx * (half_x - 0.05), cabin, DECK + level)), Vector((sx * (half_x - 0.05), y1 - 0.06, DECK + level)), 0.045, rng, 7)
        stage.slope((sx * (half_x - 0.05), cabin, DECK), (sx * (half_x - 0.05), y1, DECK), 0.1, 0.0, 1.0)
        rail_a, rail_b = Vector((sx * 0.30, 2.25, -0.03)), Vector((sx * 0.30, y1 + 0.10, DECK + 0.45))
        hs.wood_beam(part, NONE, rail_a, rail_b, (0.10, 0.08), WARM, rng, SIDEWAYS)
    for i in range(10):
        t = 0.07 + 0.088 * i
        hs.wood_beam(part, NONE, Vector((-0.34, 2.30, -0.03)).lerp(Vector((-0.34, y1 + 0.15, DECK + 0.45)), t), Vector((0.34, 2.30, -0.03)).lerp(Vector((0.34, y1 + 0.15, DECK + 0.45)), t),
                     (0.08, 0.04), WARM, rng, Vector((0, 1, 0.3)))
    hs.box(part, (2.0, 0.34, 0.05), Matrix.Translation((0, y0 + 0.30, DECK + 0.44)), WARM, rng)    # Sitzbank
    for x in (-0.8, 0.8):
        hs.box(part, (0.07, 0.30, 0.42), Matrix.Translation((x, y0 + 0.30, DECK + 0.21)), WARM, rng)
    for x in (-half_x + 0.08, half_x - 0.08):
        hs.wood_beam(part, NONE, (x, y0 - 0.25, top + 0.02), (x, cabin + 0.45, top + 0.02), (0.14, 0.14), WARM, rng, SIDEWAYS)
    for y in (y0 + 0.08, cabin):
        hs.wood_beam(part, NONE, (-half_x - 0.12, y, top + 0.10), (half_x + 0.12, y, top + 0.10), (0.14, 0.12), WARM, rng, OUT)
        hs.wood_beam(part, NONE, (0, y, top + 0.1), (0, y, top + 0.68), (0.12, 0.10), WARM, rng, OUT)
    y_ends = (y0 - 0.45, cabin + 0.60)
    hs.gable_roof(part, half_x + 0.38, y_ends, top - 0.04, top + 0.88, rng, cs.ROOF_TILES, WARM, half_x, rafters=0.7)
    hs.roof_hull(stage, half_x + 0.38, y_ends, top - 0.04, top + 0.88)
    cs.moss(part, 0.5)
    finish(stage)


# ---------------------------------------------------------------------------------------------- Fuchsbau

def fox_den() -> None:
    rng = random.Random(71)
    stage = bs.Stage("fox_den")
    part, reach, tall = stage.part, (2.5, 2.0), 1.35
    hole, hole_width, hole_height = 0.35, 0.44, 0.74            # Mitte (x), halbe Breite, Höhe des Eingangs
    bumps = [(rng.uniform(-2, 2), rng.uniform(-1.6, 1.4), rng.uniform(0.5, 0.9), rng.uniform(-0.12, 0.16)) for _ in range(16)]

    def height(x: float, y: float) -> float:
        far = math.hypot(x / reach[0], y / reach[1])
        if far >= 1.0:
            return -0.06
        front = max(0.0, 1.0 - abs(x - hole) / 0.95) * max(0.0, min((y + 0.1) / 0.5, 1.0))     # vor dem Eingang steiler
        level = tall * (1.0 - far ** (2.4 + 1.4 * front)) ** 0.85
        level += sum(h * math.exp(-((x - a) ** 2 + (y - b) ** 2) / (r * r)) for a, b, r, h in bumps) * (1.0 - far)
        return level

    def open_at(p: Vector) -> bool:
        return p.y > 0.4 and ((p.x - hole) / hole_width) ** 2 + (max(p.z, 0) / hole_height) ** 2 < 1.15

    step, count = 0.16, 17
    for i in range(-count, count):
        for j in range(-count, count):
            corners = [Vector((a * step, b * step, height(a * step, b * step))) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            middle = sum(corners, Vector()) / 4
            if all(p.z < 0 for p in corners) or open_at(middle):
                continue
            bare = math.exp(-((middle.x - hole) ** 2 + (middle.y - 1.5) ** 2) / 0.9) + 0.25 * rng.random()
            if bare > 0.42 or (corners[0] - corners[2]).normalized().z > 0.75:
                shade = rng.uniform(0.80, 1.1)
                part.face(corners, [(p.x / 0.9, p.y / 0.9) for p in corners], "rock", (0.62 * shade, 0.40 * shade, 0.24 * shade))
            else:
                part.face(corners, [(p.x / 1.2, p.y / 1.2) for p in corners], "moss", (rng.uniform(0.8, 1.0),) * 3)
    sides = 14

    def on_slope(x: float, z: float) -> float:
        """Wo die Hügelfläche vorne die Höhe z hat."""
        y = 0.4
        while y < 1.95 and height(x, y) > z + 0.03:
            y += 0.02
        return y

    def arch(grow: float, k: int) -> tuple[float, float]:
        t = k / sides * math.pi
        return hole + math.cos(t) * hole_width * grow, math.sin(t) * hole_height * grow

    mouth = [Vector((x, on_slope(x, z), z)) for x, z in (arch(1.12, k) for k in range(sides + 1))]
    rings = [mouth] + [[Vector((x, y, z)) for x, z in (arch(grow, k) for k in range(sides + 1))] for grow, y in ((0.95, 0.85), (0.85, 0.45), (0.7, 0.05))]
    for outer, inner, light in zip(rings, rings[1:], (0.9, 0.45, 0.15)):     # Röhre, nach hinten dunkler
        for k in range(sides):
            points = [outer[k + 1], inner[k + 1], inner[k], outer[k]]
            part.face(points, [(p.x / 0.9, p.y / 0.9 + p.z) for p in points], "rock", (0.60 * light, 0.38 * light, 0.23 * light))
    back = [Vector((hole + math.cos(k / sides * math.pi) * hole_width * 0.70, 0.06, math.sin(k / sides * math.pi) * hole_height * 0.70)) for k in range(sides + 1)]
    part.face(back[::-1], [mx.swatch_uv("stoff_schwarz")] * len(back), mx.PALETTE_MATERIAL_NAME)
    apron = [Vector((hole + x, y, z)) for x, y, z in ((-0.5, 0.3, 0.03), (0.5, 0.3, 0.03), (0.9, 1.7, 0.03), (0.6, 2.4, -0.01), (-0.6, 2.4, -0.01), (-0.9, 1.7, 0.03))]
    part.face(apron, [(p.x / 0.9, p.y / 0.9) for p in apron], "rock", (0.58, 0.37, 0.22))
    lip = [p + Vector((0, 0.02, 0.03)) for p in mouth]
    ms.tube(part, lip, [0.09 + 0.04 * rng.random() for _ in lip], 6, "rock", colors=[(0.66, 0.42, 0.26)] * len(lip))

    stump = Vector((-0.75, -0.35, height(-0.75, -0.35) - 0.35))
    ms.tube(part, [stump, stump + UP * 0.45, stump + UP * 0.9, stump + UP * 1.35], [0.70, 0.50, 0.44, 0.42], 16, "bark_fir", tile=1.0, repeat=2,
            colors=[(0.75, 0.72, 0.62)] * 4, caps=("", "wood_end"), bumps=0.08, rng=rng)
    ways = [(0.12, 2.3), (0.50, 2.5), (-0.45, 1.6), (1.45, 1.8), (2.0, 1.8), (2.7, 1.6), (3.7, 1.7), (4.7, 1.9), (5.5, 2.4)]
    for angle, length in ways:                  # Wurzeln laufen über den Hügel
        points, radii, bend = [], [], rng.uniform(-0.12, 0.12) if 0.3 < angle < 1.6 else rng.uniform(-0.5, 0.5)
        for k in range(9):
            t = k / 8
            turn = angle + bend * math.sin(t * 3.0)
            x, y = stump.x + math.cos(turn) * (0.30 + t * length), stump.y + math.sin(turn) * (0.30 + t * length) * 0.85
            level = height(x, y)
            radius = 0.17 * (1 - t) ** 0.8 + 0.03
            points.append(Vector((x, y, level + radius * 0.35 + (0.32 * (1 - t * 5) if t < 0.2 else 0))))
            radii.append(radius)
        ms.tube(part, points, radii, 7, "bark_fir", tile=0.9, colors=[(0.95, 0.80, 0.60)] * 9, caps=("", "wood_end"))
    for x, y, size in ((-1.5, 1.35, 0.95), (-0.65, 1.62, 0.55), (1.45, 1.35, 0.6), (1.75, 0.5, 0.8), (-2.05, 0.2, 0.9), (-1.35, -1.35, 0.9), (1.2, -1.3, 1.0)):
        ms.stone(part, (size, size * 0.8, size * 0.62), Matrix.Translation((x, y, max(height(x, y), 0) + size * 0.08)) @ Matrix.Rotation(rng.random() * 6, 4, "Z"), rng, detail=2, moss=0.9)
    for x, y, cell, size in ((0.4, -0.5, "fern", 0.85), (0.9, -0.75, "fern", 0.7), (1.75, -0.1, "alpine_a", 0.5), (-1.7, 0.9, "alpine_b", 0.5), (1.15, 1.6, "meadow_a", 0.45),
                             (-1.05, 1.75, "meadow_b", 0.45), (2.2, 0.6, "alpine_a", 0.5), (-2.2, -0.4, "fern", 0.7), (0.0, -1.5, "fern", 0.8)):
        ps.crossed(part, [cell], 3, size, 0.04, 0.4, rng.random() * 3, at=Vector((x, y, max(height(x, y), 0))))
    for k in range(26):                         # Laub vor dem Bau
        spot, turn, size = Vector((hole + rng.gauss(0, 0.7), rng.uniform(1.6, 2.5), 0.045 + 0.02 * rng.random())), rng.random() * 6.3, rng.uniform(0.05, 0.08)
        points = [spot + Vector((math.cos(turn + a) * r * size, math.sin(turn + a) * r * size, 0)) for a, r in ((0, 1), (1.57, 0.55), (3.14, 1), (4.71, 0.55))]
        part.face(points, [mx.swatch_uv(rng.choice(("laub_herbst", "rost", "erde")))] * 4, mx.PALETTE_MATERIAL_NAME)
    ringed = [[Vector((math.cos(k / 10 * math.tau) * reach[0] * s, math.sin(k / 10 * math.tau) * reach[1] * s, z)) for k in range(10)] for s, z in ((0.93, 0.0), (0.75, 0.75), (0.45, 1.2))]
    stage.hulls.append([p for ring in ringed for p in ring if p.y < 1.45])
    stage.box((stump.x - 0.42, stump.y - 0.42, 0.8), (stump.x + 0.42, stump.y + 0.42, stump.z + 1.35))
    finish(stage)


# ---------------------------------------------------------------------------------------------- Steinmänner

CAIRNS: dict[str, tuple[int, list[tuple[float, float, float]]]] = {     # Startzahl und Steine (Breite, Tiefe, Höhe) von unten
    "cairn_a": (3, [(1.50, 1.20, 0.44), (1.12, 0.92, 0.34), (0.86, 0.72, 0.27), (0.74, 0.60, 0.22), (0.54, 0.46, 0.20), (0.50, 0.34, 0.18)]),
    "cairn_b": (5, [(1.10, 0.95, 0.36), (0.80, 0.70, 0.26), (0.62, 0.50, 0.22), (0.40, 0.36, 0.18), (0.28, 0.24, 0.14)]),
    "cairn_c": (8, [(0.85, 0.72, 0.28), (0.58, 0.50, 0.20), (0.36, 0.30, 0.26)]),
}


def cairn(name: str) -> None:
    seed, stones = CAIRNS[name]
    rng = random.Random(seed)
    stage = bs.Stage(name)
    level, shift = -0.06, Vector((0, 0, 0))
    for index, size in enumerate(stones):
        tilt = Matrix.Rotation(rng.uniform(-0.09, 0.09), 4, "X") @ Matrix.Rotation(rng.uniform(-0.09, 0.09), 4, "Y") @ Matrix.Rotation(rng.random() * 6.3, 4, "Z")
        ms.stone(stage.part, size, Matrix.Translation(shift + UP * (level + size[2] / 2)) @ tilt, rng, detail=3 if index < 2 else 2, cuts=20, moss=0.9 if index == 0 else 0.0, color=(rng.uniform(0.88, 1.05),) * 3)
        level += size[2] * 0.86
        shift += Vector((rng.uniform(-0.05, 0.05), rng.uniform(-0.04, 0.04), 0))
    if name == "cairn_a":
        for x, y in ((0.95, 0.35), (-0.85, 0.55)):
            ms.stone(stage.part, (0.36, 0.28, 0.2), Matrix.Translation((x, y, 0.05)), rng, moss=0.8)
    width = stones[0][0] * 0.42
    stage.box((-width, -width * 0.8, 0), (width, width * 0.8, level * 0.55))
    stage.box((-width * 0.5, -width * 0.45, level * 0.5), (width * 0.5, width * 0.45, level))
    finish(stage)


# ---------------------------------------------------------------------------------------------- Wegweiser und Wegkreuz

def trail_sign() -> None:
    """Pfosten ohne Arme; die setzt scripts/world/trail_sign.gd in die richtige Himmelsrichtung."""
    rng = random.Random(72)
    stage = bs.Stage("trail_sign")
    hs.wood_beam(stage.part, NONE, (0, 0, -0.1), (0, 0, 2.42), (0.17, 0.17), OLD, rng, OUT, 0.028, 5)
    hs.box(stage.part, (0.19, 0.19, 0.03), Matrix.Translation((0, 0, 2.43)), OLD, rng)
    cs.moss(stage.part, 0.45)
    for x, y in ((0.18, 0.08), (-0.15, 0.14), (0.02, -0.19)):
        ms.stone(stage.part, (0.28, 0.24, 0.18), Matrix.Translation((x, y, 0.03)), rng, moss=0.8)
    stage.box((-0.1, -0.1, 0), (0.1, 0.1, 2.42))
    finish(stage)


def trail_sign_arm() -> None:
    """Ein gelber Pfeil, zeigt nach +X. Nullpunkt = Mitte des Pfostens, Mitte der Tafel."""
    rng = random.Random(73)
    stage = bs.Stage("trail_sign_arm")
    part, thick = stage.part, 0.018
    outline = [(-0.12, -0.095), (0.92, -0.095), (1.08, 0.0), (0.92, 0.095), (-0.12, 0.095)]
    color = SIGN_YELLOW.color
    for side in (-1, 1):
        y = 0.105 + side * thick                # die Tafel sitzt vorne am Pfosten
        points = [Vector((x, y, z)) for x, z in (outline if side < 0 else outline[::-1])]
        part.face(points, [(0.3 + (p.z + 0.1) / hs.PLANK_WIDTH, p.x / ms.PLANK_TILE) for p in points], "planks_painted", color)
    for (x0, z0), (x1, z1) in zip(outline, outline[1:] + outline[:1]):
        points = [Vector((x0, 0.105 - thick, z0)), Vector((x0, 0.105 + thick, z0)), Vector((x1, 0.105 + thick, z1)), Vector((x1, 0.105 - thick, z1))]
        part.face(points, [(0, 0)] * 4, "planks_painted", tuple(c * 0.6 for c in color))
    for z in (-0.05, 0.05):
        cs.bolt(part, (0.0, 0.105 + thick, z), (0, 1, 0), 0.024)
    finish(stage)


def wayside_cross() -> None:
    rng = random.Random(74)
    stage = bs.Stage("wayside_cross")
    part = stage.part
    ms.stone(part, (1.05, 0.95, 0.80), Matrix.Translation((0, 0, 0.24)), rng, detail=3, cuts=10, moss=0.7)
    hs.wood_beam(part, NONE, (0, 0, 0.45), (0, 0, 2.55), (0.24, 0.20), WARM, rng, OUT, 0.045, 4)
    hs.wood_beam(part, NONE, (-0.72, 0, 1.92), (0.72, 0, 1.92), (0.22, 0.17), WARM, rng, OUT, 0.045, 3)
    hs.box(part, (0.07, 0.24, 0.07), Matrix.Translation((0, 0, 1.92)), WARM, rng)
    for x, y, cell in ((0.55, 0.45, "meadow_a"), (-0.6, 0.35, "alpine_a"), (0.35, -0.6, "meadow_b"), (-0.45, -0.55, "alpine_b")):
        ps.crossed(part, [cell], 3, 0.45, 0.04, 0.5, rng.random() * 3, at=Vector((x, y, 0)))
    stage.box((-0.48, -0.44, 0), (0.48, 0.44, 0.62))
    stage.box((-0.13, -0.11, 0.6), (0.13, 0.11, 2.55))
    finish(stage)


# ---------------------------------------------------------------------------------------------- Aussichtskanzel

def viewpoint() -> None:
    """Felskanzel, Blick nach +Y. Links und hinten Fels mit Bank, vorne Geländer, Zugang hinten rechts."""
    rng = random.Random(75)
    stage = bs.Stage("viewpoint_adlerkanzel")
    part, floor, deep = stage.part, 0.30, 3.2
    size = (3.7, 3.3)

    def rim(degrees: float, grow: float = 0.0) -> Vector:
        t = math.radians(degrees)
        wobble = 0.10 * math.sin(t * 5 + 1) + 0.07 * math.sin(t * 9)
        return Vector((math.cos(t) * (size[0] + wobble + grow), math.sin(t) * (size[1] + wobble + grow), 0))

    ring = [rim(a) + UP * floor for a in range(0, 360, 12)]
    for a, b in zip(ring, ring[1:] + ring[:1]):
        points = [Vector((0, 0, floor + 0.02)), a, b]
        part.face(points, [(p.x / 2.6, p.y / 2.6) for p in points], "cobble", (0.98, 0.84, 0.66))
    for course in range(8):                     # gestapelter Fels unter der Kante
        top = floor + 0.02 - course * 0.42
        count = 26
        for i in range(count):
            angle = -58 + 284 * (i + 0.5 * (course % 2)) / count
            if course > 3 and not 5 < angle < 175:
                continue
            grow = -0.30 + 0.10 * math.sin(i * 1.7 + course * 2.1) - 0.13 * course * (0.5 + 0.5 * math.sin(math.radians(angle)))
            place = Matrix.Translation(rim(angle, grow) + UP * (top - 0.20)) @ Matrix.Rotation(math.radians(angle + 90) + rng.uniform(-0.1, 0.1), 4, "Z")
            block = (rng.uniform(0.92, 1.15), rng.uniform(0.75, 1.0), 0.44)
            ms.slab(part, block, place @ Matrix.Rotation(rng.uniform(-0.05, 0.05), 4, "X"), rng, 0.045, moss=0.5 if course == 0 else 0.15, color=(rng.uniform(0.82, 1.0),) * 3, jitter=0.07)
    for course in range(6):                     # Felswand links hinten, nach oben schmaler und zurückweichend
        start, end = 146 + course * 5, 262 - course * 11
        count = max(2, round((end - start) / 15))
        for i in range(count):
            angle = start + (end - start) * (i + 0.5) / count
            place = Matrix.Translation(rim(angle, -0.10 + 0.10 * course + rng.uniform(-0.08, 0.10)) + UP * (floor + 0.20 + course * 0.42)) @ Matrix.Rotation(math.radians(angle + 90) + rng.uniform(-0.15, 0.15), 4, "Z")
            ms.slab(part, (rng.uniform(0.95, 1.25), rng.uniform(0.85, 1.15), 0.46), place @ Matrix.Rotation(rng.uniform(-0.09, 0.09), 4, "Y"), rng, 0.05, moss=0.8 if course >= 4 or i in (0, count - 1) else 0.1,
                    color=(rng.uniform(0.85, 1.02),) * 3, jitter=0.09)
    posts = [rim(a, -0.32) + UP * floor for a in (-44, -20, 4, 28, 52, 76, 100, 124, 146)]
    for foot in posts:
        hs.wood_beam(part, NONE, foot - UP * 0.1, foot + UP * 1.0, (0.16, 0.16), WARM, rng, OUT, 0.03)
    for a, b in zip(posts, posts[1:]):
        face = (b - a).normalized().cross(UP)
        for level in (0.45, 0.82):
            hs.wood_beam(part, NONE, a + UP * level, b + UP * level, (0.11, 0.09), WARM, rng, face)
        stage.slope(a, b, 0.14, 0.1, 1.0)
    gate = rim(-92, -0.35) + UP * floor
    hs.wood_beam(part, NONE, gate - UP * 0.1, gate + UP * 0.95, (0.17, 0.17), WARM, rng, OUT, 0.03)
    entry = math.radians(-68)
    out = Vector((math.cos(entry), math.sin(entry), 0))
    turn = Matrix.Rotation(entry + math.pi / 2, 4, "Z")
    for k in range(2):
        spot = rim(-68, 0.10 + 0.36 * k)
        ms.slab(part, (1.7, 0.5, 0.17), Matrix.Translation(spot + UP * (floor - 0.10 - 0.13 * k)) @ turn, rng, 0.03, moss=0.3, color=hs.STONE, jitter=0.02)
    edge = rim(-68, -0.2)
    stage.slope(edge + out * 1.35 - UP * 0.05, edge + UP * floor, 1.9, 0.5)
    frame = Matrix.Translation(rim(203, -1.0) + UP * floor) @ Matrix.Rotation(math.radians(203 - 270), 4, "Z") @ Matrix.Rotation(math.pi, 4, "Z")
    ax.bench(part, stage, frame, 1.9, rng, back=False)
    for angle, grow, cell in ((-55, 0.25, "alpine_a"), (-88, 0.25, "alpine_b"), (-50, 0.5, "meadow_a"), (-96, 0.5, "alpine_a"), (150, 0.5, "alpine_b"), (268, 0.35, "meadow_b"), (262, 0.6, "alpine_a")):
        ps.crossed(part, [cell], 3, 0.55, 0.04, 0.6, rng.random() * 3, at=rim(angle, grow) + UP * (0.0 if grow > 0.4 else floor * 0.5))
    ground = [rim(a, -0.05) for a in range(0, 360, 20)]
    stage.hulls.append([p + UP * z for p in ground for z in (floor, -deep)])
    for start, end in ((150, 185), (185, 222), (222, 258)):
        wall = [rim(a, g) for a in (start, (start + end) / 2, end) for g in (-0.55, 0.6)]
        stage.hulls.append([p + UP * z for p in wall for z in (floor, floor + 2.1)])
    finish(stage)


# ---------------------------------------------------------------------------------------------- Bachsteg

BRIDGE_LENGTH: float = 8.0
BRIDGE_RISE: float = 0.55


def footbridge() -> None:
    """Gewölbter Steg entlang Y. Nullpunkt = Mitte, auf der Höhe der beiden Ufer."""
    rng = random.Random(76)
    stage = bs.Stage("footbridge_stream")
    part, half, wide = stage.part, BRIDGE_LENGTH / 2, 0.85

    def level(y: float) -> float:
        return 0.10 + BRIDGE_RISE * (1.0 - (y / half) ** 2)

    cuts = [-half + BRIDGE_LENGTH * i / 10 for i in range(11)]
    for a, b in zip(cuts, cuts[1:]):
        for x in (-wide + 0.08, wide - 0.08):
            hs.wood_beam(part, NONE, (x, a - 0.02, level(a) - 0.17), (x, b + 0.02, level(b) - 0.17), (0.24, 0.14), WARM, rng, SIDEWAYS, segments=1)
        stage.slope((0, a, level(a)), (0, b, level(b)), 2 * wide, 0.25)
    count = round(BRIDGE_LENGTH / 0.21)
    for i in range(count):
        y = -half + (i + 0.5) * BRIDGE_LENGTH / count
        tilt = math.atan(-2 * BRIDGE_RISE * y / half ** 2)
        size = (2 * wide + rng.uniform(0.02, 0.12), BRIDGE_LENGTH / count - 0.014, 0.055)
        place = Matrix.Translation((rng.uniform(-0.02, 0.02), y, level(y) - 0.028)) @ Matrix.Rotation(tilt, 4, "X")
        hs.box(part, size, place, WARM, rng)
        for x in (-wide + 0.1, wide - 0.1):
            if i % 2 == 0:
                cs.bolt(part, place @ Vector((x, 0, 0.028)), UP, 0.018)
    spots = [-half + 0.15 + (BRIDGE_LENGTH - 0.3) * i / 5 for i in range(6)]
    for x in (-wide - 0.03, wide + 0.03):
        out = math.copysign(1, x)
        for y in spots:
            hs.wood_beam(part, NONE, (x, y, level(y) - 0.36), (x, y, level(y) + 0.98), (0.16, 0.15), WARM, rng, SIDEWAYS, 0.028)
            for z in (-0.17, 0.80):
                cs.bolt(part, (x + out * 0.08, y, level(y) + z), (out, 0, 0), 0.028)
        for a, b in zip(spots, spots[1:]):
            for z in (0.45, 0.82):
                hs.wood_beam(part, NONE, (x, a, level(a) + z), (x, b, level(b) + z), (0.12, 0.08), WARM, rng, SIDEWAYS, segments=1)
            stage.slope((x, a, level(a)), (x, b, level(b)), 0.12, 0.1, 0.95)
    for end in (-1, 1):                         # Widerlager aus Bruchstein mit Deckplatten und einer Stufe
        ms.rubble(part, (2.3, 1.0, 1.9), Vector((0, end * (half - 0.35), -1.88)), rng, moss=0.9)
        for x in (-0.76, 0, 0.76):
            ms.slab(part, (0.74, 0.50, 0.14), Matrix.Translation((x, end * (half + 0.16), 0.02)), rng, 0.02, moss=0.5, color=hs.STONE, jitter=0.015)
        ms.slab(part, (1.5, 0.45, 0.10), Matrix.Translation((0, end * (half + 0.60), -0.02)), rng, 0.02, moss=0.5, color=hs.STONE, jitter=0.02)
        stage.box((-1.15, end * (half - 0.85), -1.9), (1.15, end * (half + 0.40), 0.08))
        stage.slope((0, end * (half + 1.0), -0.08), (0, end * (half + 0.38), 0.09), 1.7, 0.4)
        for x in (-1.25, 1.25):
            ps.crossed(part, [rng.choice(("alpine_a", "meadow_a", "balsam_a"))], 3, 0.6, 0.06, 0.6, rng.random() * 3, at=Vector((x, end * (half + 0.3), 0)))
    cs.moss(part, 0.12)
    finish(stage)


MODELS = {"hunting_stand": hunting_stand, "fox_den": fox_den, "cairn_a": lambda: cairn("cairn_a"), "cairn_b": lambda: cairn("cairn_b"), "cairn_c": lambda: cairn("cairn_c"),
          "trail_sign": trail_sign, "trail_sign_arm": trail_sign_arm, "wayside_cross": wayside_cross, "viewpoint_adlerkanzel": viewpoint, "footbridge_stream": footbridge}
wanted = [name for name in os.environ.get("WAYMARKS", "").split(",") if name]
for name, build in MODELS.items():
    if not wanted or any(name.startswith(one) for one in wanted):
        mx.new_scene()
        build()
