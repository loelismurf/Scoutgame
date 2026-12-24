# Dorfplatz von Lindwil: Brunnen und Marktstand (Auftrag 7, Bilder lw_fountain_concept.png und lw_market_stall_concept.png).
#
# Ausführen: python tools/blender/build_models.py village_square --import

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
from house_shapes import WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "places"
SANDSTONE: ms.Color = (0.74, 0.63, 0.45)
RADIUS: float = 1.55                    # Brunnenbecken aussen
RIM: float = 0.72                       # Höhe des Beckenrandes
WATER: float = 0.58
PLAZA_RADIUS: float = 13.5              # wie «paved_radius» der Fläche Dorfplatz in tools/world/make_world.py
FOUNTAIN: tuple[float, float] = (-8.0, 0.0)     # Lage des Brunnens auf dem Platz
COBBLE_TILE: float = 2.6
PAVING_TINT: ms.Color = (1.0, 0.90, 0.76)


def lathe(part: ms.Part, rows: list[tuple[float, float]], sides: int, color: ms.Color) -> None:
    """Drehkörper aus Sandstein; rows: (Radius, Höhe) von unten nach oben oder über den Rand nach innen."""
    length = 0.0
    for (r0, z0), (r1, z1) in zip(rows, rows[1:]):
        step = math.hypot(r1 - r0, z1 - z0)
        for k in range(sides):
            a, b = k / sides * math.tau, (k + 1) / sides * math.tau
            corners = [(r0, a, z0), (r0, b, z0), (r1, b, z1), (r1, a, z1)]
            uvs = [(k * 1.3 * RADIUS / sides * 2, length), ((k + 1) * 1.3 * RADIUS / sides * 2, length),
                   ((k + 1) * 1.3 * RADIUS / sides * 2, length + step), (k * 1.3 * RADIUS / sides * 2, length + step)]
            shades = []
            for radius, _turn, z in corners:
                moss = max(0.0, 1.0 - z / 0.30) if radius > RADIUS * 0.9 else 0.0
                shades.append(tuple(c * (1 - moss + moss * m) for c, m in zip(color, ms.MOSS_TINT)))
            part.face([Vector((math.cos(t) * r, math.sin(t) * r, z)) for r, t, z in corners], [(u / 1.6, v / 1.6) for u, v in uvs], "plaster", shades)
        length += step


def block(part: ms.Part, size: tuple[float, float, float], at: tuple[float, float, float], rng: random.Random, chamfer: float = 0.02) -> None:
    """Behauener Sandsteinquader mit gebrochenen Kanten; at = Mitte unten."""
    x, y, z = size[0] / 2, size[1] / 2, size[2]
    rows = [(x - chamfer, y - chamfer, 0.0), (x, y, chamfer), (x, y, z - chamfer), (x - chamfer, y - chamfer, z)]
    shade = tuple(c * rng.uniform(0.95, 1.06) for c in SANDSTONE)
    corners = [[Vector((at[0] + sx * a, at[1] + sy * b, at[2] + c)) for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))] for a, b, c in rows]
    for low, high in zip(corners, corners[1:]):
        for k in range(4):
            n = (k + 1) % 4
            wide = (low[k] - low[n]).length
            part.face([low[k], low[n], high[n], high[k]], [(k * 0.37, low[k].z / 1.6), (k * 0.37 + wide / 1.6, low[k].z / 1.6), (k * 0.37 + wide / 1.6, high[k].z / 1.6), (k * 0.37, high[k].z / 1.6)], "plaster", shade)
    part.face(corners[-1], [(p.x / 1.6, p.y / 1.6) for p in corners[-1]], "plaster", shade)


def fountain() -> None:
    """Runder Sandsteinbrunnen mit Säule, Kugel und einem Wasserstrahl nach vorne."""
    rng = random.Random(82)
    stage = bs.Stage("lw_fountain")
    part, sides = stage.part, 30
    lathe(part, [(RADIUS, 0.0), (RADIUS - 0.03, 0.55), (RADIUS + 0.05, 0.57), (RADIUS + 0.07, 0.60), (RADIUS + 0.07, RIM - 0.03), (RADIUS + 0.03, RIM),
                 (RADIUS - 0.19, RIM), (RADIUS - 0.22, RIM - 0.03), (RADIUS - 0.22, 0.35)], sides, SANDSTONE)
    for k in range(10):                             # Fugen zwischen den Beckensteinen
        turn = Matrix.Rotation((k + 0.5) / 10 * math.tau, 4, "Z")
        ms.solid(part, (0.012, 0.012, 0.55), turn @ Matrix.Translation((0, RADIUS - 0.004, 0.0)), "stein_dunkel")
        ms.solid(part, (0.010, 0.26, 0.012), turn @ Matrix.Translation((0, RADIUS - 0.06, RIM - 0.010)), "stein_dunkel")
    rim = [Vector((math.cos(k / sides * math.tau) * (RADIUS - 0.2), math.sin(k / sides * math.tau) * (RADIUS - 0.2), WATER)) for k in range(sides)]
    part.face(rim, [(p.x, p.y) for p in rim], "water_basin")
    back = -0.62
    block(part, (0.72, 0.72, 0.62), (0, back, 0.35), rng, 0.03)
    block(part, (0.58, 0.58, 1.30), (0, back, 0.95), rng)
    for x in (-0.19, 0.19):                         # Zierleisten und Schild auf der Vorderseite
        block(part, (0.05, 0.03, 0.95), (x, back + 0.30, 1.12), rng, 0.008)
    block(part, (0.43, 0.03, 0.05), (0, back + 0.30, 2.05), rng, 0.008)
    block(part, (0.72, 0.72, 0.09), (0, back, 2.24), rng, 0.025)
    block(part, (0.60, 0.60, 0.08), (0, back, 2.33), rng, 0.025)
    block(part, (0.36, 0.36, 0.07), (0, back, 2.41), rng, 0.02)
    lathe_ball(part, Vector((0, back, 2.63)), 0.19)
    hs.pipe(part, [(0, back + 0.27, 1.22), (0, back + 0.52, 1.24), (0, back + 0.60, 1.20), (0, back + 0.62, 1.12)], 0.035, "messing", 8)
    ring = ms.Part()
    ms.tube(ring, [Vector((0, back + 0.29, 1.22)), Vector((0, back + 0.32, 1.22))], [0.09, 0.08], 10, "x", caps=("", "x"))
    cs.iron(part, ring, "messing")
    stream = [Vector((0, back + 0.62 + 0.05 * t * t, 1.12 - (1.12 - WATER) * t)) for t in (0.0, 0.3, 0.6, 1.0)]
    jet = ms.Part()
    ms.tube(jet, stream, [0.018, 0.016, 0.018, 0.028], 6, "x")
    cs.iron(part, jet, "eis")
    ring_uv = mx.swatch_uv("wasser_flach")
    for radius in (0.12, 0.22):                     # Wellenringe um den Strahl
        points = [Vector((math.cos(k / 14 * math.tau), math.sin(k / 14 * math.tau), 0)) for k in range(14)]
        for a, b in zip(points, points[1:] + points[:1]):
            center = Vector((0, stream[-1].y, WATER + 0.004))
            part.face([center + a * radius, center + b * radius, center + b * (radius - 0.02), center + a * (radius - 0.02)][::-1], [ring_uv] * 4, mx.PALETTE_MATERIAL_NAME)
    for k in range(8):                              # Kollision: Ring aus Quadern, Säule
        a, b = k / 8 * math.tau, (k + 1) / 8 * math.tau
        stage.hulls.append([Vector((math.cos(t) * r, math.sin(t) * r, z)) for t in (a, b) for r in (RADIUS + 0.05, RADIUS - 0.25) for z in (0, RIM)])
    stage.box((-1.3, -1.3, 0), (1.3, 1.3, 0.3))
    stage.box((-0.36, back - 0.36, 0), (0.36, back + 0.36, 2.8))
    stage.build()
    mx.export_model("lw_fountain", AREA)


def lathe_ball(part: ms.Part, at: Vector, radius: float) -> None:
    sides, rings = 14, 8

    def point(ring: int, k: int) -> Vector:
        lift, turn = math.pi * ring / rings, k / sides * math.tau
        return at + Vector((math.sin(lift) * math.cos(turn), math.sin(lift) * math.sin(turn), -math.cos(lift))) * radius

    for r in range(rings):
        for k in range(sides):
            corners = [(r, k), (r, k + 1), (r + 1, k + 1), (r + 1, k)]
            corners = corners[1:] if r == 0 else (corners[:3] if r == rings - 1 else corners)
            part.face([point(*c) for c in corners], [(c[1] / sides * 0.7, c[0] / rings * 0.35) for c in corners], "plaster", SANDSTONE)


def basket(part: ms.Part, at: Vector, radius: float, height: float) -> None:
    """Geflochtener Korb: Ringe aus Seil auf einer Schale."""
    levels = 5
    path = [at + Vector((0, 0, height * k / levels)) for k in range(levels + 1)]
    radii = [radius * (0.72 + 0.28 * k / levels) for k in range(levels + 1)]
    ms.tube(part, path, radii, 16, "rope", tile=0.25, repeat=10, colors=[(0.80, 0.60, 0.38)] * (levels + 1))
    inside = [at + Vector((math.cos(k / 16 * math.tau) * radius * 0.95, math.sin(k / 16 * math.tau) * radius * 0.95, height * 0.75)) for k in range(16)]
    part.face(inside, [mx.swatch_uv("holz_dunkel")] * 16, mx.PALETTE_MATERIAL_NAME)
    rim = [at + Vector((math.cos(k / 16 * math.tau) * radius, math.sin(k / 16 * math.tau) * radius, height)) for k in range(17)]
    ms.tube(part, rim, [0.022] * 17, 5, "rope", tile=0.3, repeat=1, colors=[(0.85, 0.66, 0.42)] * 17)


def heap(part: ms.Part, at: Vector, radius: float, kinds: list[str], rng: random.Random) -> None:
    """Haufen aus Gemüse oder Obst in einem Korb."""
    for layer, (count, share) in enumerate(((10, 0.68), (5, 0.36), (1, 0.0))):
        for k in range(count):
            turn = (k + rng.random() * 0.4) / count * math.tau
            swatches, size, tall = ax.GOODS[kinds[int(k / count * len(kinds))]]
            size = max(size, 0.11)
            spot = at + Vector((math.cos(turn) * radius * share, math.sin(turn) * radius * share, 0.02 + layer * 0.075))
            hs.ball(part, spot, (size * 1.15, size * 1.15, max(tall, 0.10) * 1.1), rng.choice(swatches), 7, 4)


def market_stall() -> None:
    """Marktstand: Tisch auf Böcken, gestreifte Plane auf zwei Pfosten, zwei Körbe. Verkauft wird nach vorne (+Y)."""
    rng = random.Random(83)
    stage = bs.Stage("lw_market_stall")
    part, half, table = stage.part, 1.45, 0.92
    for x in (-half + 0.12, half - 0.12):
        cs.log(part, Vector((x, -0.42, 0)), Vector((x, -0.42, 2.62)), 0.085, rng, 9)
        hs.wood_beam(part, Matrix(), (x, -0.42, 1.75), (x, 0.30, 2.28), (0.09, 0.09), WARM, rng, Vector((1, 0, 0)))
        for side in (-1, 1):                        # Böcke mit gespreizten Beinen
            foot = Vector((x + side * 0.24, 0, 0))
            for y in (-0.30, 0.30):
                hs.wood_beam(part, Matrix(), foot + Vector((0, y * 1.25, 0)), Vector((x + side * 0.06, y * 0.75, table - 0.08)), (0.11, 0.08), WARM, rng, Vector((0, 1, 0)))
        hs.wood_beam(part, Matrix(), (x, -0.36, table - 0.13), (x, 0.36, table - 0.13), (0.12, 0.12), WARM, rng, Vector((1, 0, 0)))
        hs.wood_beam(part, Matrix(), (x, -0.32, 0.30), (x, 0.32, 0.30), (0.09, 0.06), WARM, rng, Vector((1, 0, 0)))
    hs.wood_beam(part, Matrix(), (-half + 0.1, 0, 0.36), (half - 0.1, 0, 0.36), (0.12, 0.07), WARM, rng, Vector((0, 1, 0)))
    for i in range(4):
        y = -0.36 + 0.24 * i
        hs.wood_beam(part, Matrix(), (-half - 0.08, y, table - 0.035), (half + 0.08, y, table - 0.035), (0.23, 0.07), WARM, rng, Vector((0, 0, 1)))
    cs.log(part, Vector((-half - 0.12, -0.42, 2.52)), Vector((half + 0.12, -0.42, 2.52)), 0.06, rng, 8)
    cs.log(part, Vector((-half - 0.12, 0.92, 2.02)), Vector((half + 0.12, 0.92, 2.02)), 0.045, rng, 8)
    for x in (-half + 0.12, half - 0.12):
        hs.wood_beam(part, Matrix(), (x, -0.42, 2.46), (x, 0.92, 1.97), (0.07, 0.07), WARM, rng, Vector((1, 0, 0)))
    green = hs.paint(0.42, 0.55, 0.30)
    ax.awning(part, Matrix.Translation((0, -0.42, 0)) @ Matrix.Rotation(math.pi, 4, "Z"), (-half - 0.05, half + 0.05), 2.60, 1.42, 0.52, (green, ax.CREAM), rng, 0.30, arms=False)
    for x, kinds in ((-0.88, ["carrots", "potatoes", "beets"]), (0.88, ["apples"])):
        spot = Vector((x, 0.02, table))
        basket(part, spot, 0.31, 0.19)
        heap(part, spot + Vector((0, 0, 0.17)), 0.31, kinds, rng)
    ax.crate_of(part, stage, Matrix.Translation((0.0, 0.05, table)), (0.55, 0.42, 0.20), "cabbage", rng)
    stage.box((-half, -0.5, 0), (half, 0.5, table))
    for x in (-half + 0.12, half - 0.12):
        stage.box((x - 0.09, -0.51, 0), (x + 0.09, -0.33, 2.6))
    stage.build()
    mx.export_model("lw_market_stall", AREA)


def paving_ring(part: ms.Part, center: Vector, rows: list[tuple[float, float]], sides: int, along: bool, rng: random.Random) -> None:
    """Pflasterring; rows: (Radius, Höhe) von innen nach aussen. along = Steine laufen im Kreis mit (Randreihe)."""
    shades = [[rng.uniform(0.90, 1.06) for _ in range(sides)] for _ in rows]
    for row, ((r0, z0), (r1, z1)) in enumerate(zip(rows, rows[1:])):
        for k in range(sides):
            n = k + 1
            keys = [(row, k), (row + 1, k), (row + 1, n), (row, n)]
            points = [center + Vector((math.cos(j / sides * math.tau) * rows[i][0], math.sin(j / sides * math.tau) * rows[i][0], rows[i][1])) for i, j in keys]
            if along:
                around = round(rows[-1][0] * math.tau / COBBLE_TILE)
                uvs = [(j / sides * around, rows[i][0] / COBBLE_TILE) for i, j in keys]
            else:
                uvs = [(p.x / COBBLE_TILE, p.y / COBBLE_TILE) for p in points]
            colors = [tuple(shades[i][j % sides] * c for c in PAVING_TINT) for i, j in keys]
            if r0 < 0.01:
                points, uvs, colors = points[:3], uvs[:3], colors[:3]
            part.face(points, uvs, "cobble", colors)


def plaza() -> None:
    """Pflasterung des Dorfplatzes: Kreis mit Randreihe und einem Ring um den Brunnen. Ohne Kollision, wie die Wege."""
    rng = random.Random(84)
    stage = bs.Stage("lw_plaza")
    edge = PLAZA_RADIUS - 0.7
    paving_ring(stage.part, Vector(), [(0.0, 0.10), (3.0, 0.10), (6.0, 0.10), (9.0, 0.10), (edge, 0.10)], 48, False, rng)
    paving_ring(stage.part, Vector(), [(edge, 0.10), (PLAZA_RADIUS, 0.10), (PLAZA_RADIUS + 0.12, -0.10)], 48, True, rng)
    paving_ring(stage.part, Vector((FOUNTAIN[0], FOUNTAIN[1], 0)), [(1.4, 0.115), (2.5, 0.115), (2.56, 0.09)], 32, True, rng)
    stage.build()
    mx.export_model("lw_plaza", AREA)


for build in (fountain, market_stall, plaza):
    mx.new_scene()
    build()
