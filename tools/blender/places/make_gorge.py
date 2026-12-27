# Tannbachschlucht (Auftrag 7d, Bilder orte/gorge_scene.png, gorge_walls_concept.png, bridge_ruins_concept.png):
# Felswände mit Wasserfall und die Ruine der alten Hängebrücke. Beide passen genau ins Gelände: Form und Höhen kommen aus
# tools/world/terrain_shape.py. Der Ursprung beider Modelle ist ORIGIN (Welt-Koordinaten, siehe make_world.py).
#
# Ausführen: python tools/blender/build_models.py make_gorge --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "world"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
import terrain_shape as ts  # noqa: E402
from house_shapes import SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "places"
ORIGIN: tuple[float, float, float] = ts.GORGE_ORIGIN
BRIDGE_Z: float = ts.GORGE_BRIDGE_Z
FOOT: float = 5.0               # Abstand der Felswand von der Mitte: unten und oben
TOP: float = 6.3
DECK: tuple[float, ...] = (8.0, 10.5, 13.5, 16.0)       # bewachsene Oberseite bis über den Geländerand hinaus
LAYER: float = 0.5              # Höhe einer Gesteinsbank
ROCK: ms.Color = (1.10, 1.02, 0.90)
STREAM: float = 1.7             # halbe Breite des Wasserfalls


class Spot:
    """Ein Punkt der Mittellinie mit Richtung zur Felswand (Welt-Koordinaten x, z)."""

    def __init__(self, x: float, z: float, out: tuple[float, float], along: float) -> None:
        self.x, self.z, self.out, self.along = x, z, out, along
        self.depth = ts.GORGE["depth"][0] + (ts.GORGE["depth"][1] - ts.GORGE["depth"][0]) * along
        self.behind = 0.0       # wie weit dieser Punkt der Rundung hinter dem Wasserfall seitlich vom Bach liegt
        self.head = False

    def at(self, distance: float) -> tuple[float, float]:
        return self.x + self.out[0] * distance, self.z + self.out[1] * distance

    def point(self, distance: float, height: float) -> Vector:
        x, z = self.at(distance)
        return local(x, height, z)

    def rim(self, distance: float) -> float:
        """Höhe des Geländes am Rand; beim Bach oben an der Fallkante liegt sein Bett tiefer."""
        height = ts.shape_height(*self.at(distance))
        if self.head:
            side = abs(self.out[0] * HEAD_SIDE[0] + self.out[1] * HEAD_SIDE[1]) * distance
            height -= 1.3 * (1.0 - ts.smoothstep(STREAM, STREAM + 1.6, side))
        return height


def local(x: float, y: float, z: float) -> Vector:
    return Vector((x - ORIGIN[0], -(z - ORIGIN[2]), y - ORIGIN[1]))


def direction(a: tuple[float, float], b: tuple[float, float]) -> tuple[float, float]:
    length = math.hypot(b[0] - a[0], b[1] - a[1])
    return (b[0] - a[0]) / length, (b[1] - a[1]) / length


LINE: list[tuple[float, float]] = ts.GORGE["points"]
HEAD_AHEAD: tuple[float, float] = direction(LINE[0], LINE[1])       # Fliessrichtung am Wasserfall
HEAD_SIDE: tuple[float, float] = (-HEAD_AHEAD[1], HEAD_AHEAD[0])


def center_line() -> list[tuple[float, float, tuple[float, float], float]]:
    """Mittellinie in Schritten von 1 m: x, z, Fliessrichtung, Anteil entlang der Schlucht."""
    lengths = [math.dist(a, b) for a, b in zip(LINE, LINE[1:])]
    total, walked, result = sum(lengths), 0.0, []
    for (a, b), length in zip(zip(LINE, LINE[1:]), lengths):
        ahead, count = direction(a, b), round(length)
        for k in range(count):
            share = k / count
            result.append((a[0] + (b[0] - a[0]) * share, a[1] + (b[1] - a[1]) * share, ahead, (walked + length * share) / total))
        walked += length
    return result


def contour() -> list[Spot]:
    """Rand der Schlucht: links bachaufwärts, um den Wasserfall herum, rechts bachabwärts."""
    line = [entry for entry in center_line() if entry[3] < 0.95]
    left = [Spot(x, z, (-ahead[1], ahead[0]), along) for x, z, ahead, along in reversed(line)]
    right = [Spot(x, z, (ahead[1], -ahead[0]), along) for x, z, ahead, along in line]
    head = []
    for k in range(1, 18):
        turn = k / 18 * math.pi
        out = tuple(HEAD_SIDE[i] * math.cos(turn) - HEAD_AHEAD[i] * math.sin(turn) for i in range(2))
        spot = Spot(*LINE[0], out, 0.0)
        spot.head = True
        head.append(spot)
    return left + head + right


def strata(level: int) -> float:
    return (0.16, 0.05, 0.24, 0.0, 0.18, -0.06, 0.12, 0.02)[level % 8]


def ground(point: Vector, dark: float) -> ms.Color:
    """Bodenschichten für das Material terrain_ground: Gras, Waldboden, trockenes Gras (oben wie im Gelände trockener)."""
    dry = ts.smoothstep(32.0, 38.0, point.z + ORIGIN[1])
    return ((1.0 - dry) * (1.0 - dark), dark, dry * (1.0 - dark))


def walls(part: ms.Part, spots: list[Spot], rng: random.Random) -> list[list[Vector]]:
    """Felswände in waagrechten Bänken und die bewachsene Oberseite. Gibt je Punkt die vordere Oberkante zurück."""
    low = min(ts.shape_height(*s.at(TOP)) - s.depth for s in spots) - 2.0
    high = max(s.rim(TOP) for s in spots)
    levels = [math.floor(low / LAYER) * LAYER + k * LAYER for k in range(int((high - low) / LAYER) + 3)]
    blocks = {(i // 3, k): rng.uniform(-0.16, 0.20) for i in range(len(spots) + 3) for k in range(len(levels))}
    grid, tops = [], []
    walked = 0.0
    for i, spot in enumerate(spots):
        if i:
            walked += (spot.point(TOP, 0.0) - spots[i - 1].point(TOP, 0.0)).length
        top, floor = spot.rim(TOP), ts.shape_height(*spot.at(TOP)) - spot.depth
        bulge = 0.45 * math.sin(walked * 0.31) + 0.30 * math.sin(walked * 0.83 + 1.7)
        rough = min(max(top - floor, 0.0) / 3.0, 1.0)
        column = []
        for k, level in enumerate(levels):
            height = min(max(level, floor - 1.8), top)
            share = min(max((height - floor) / max(top - floor, 0.1), 0.0), 1.0)
            inward = strata(k) + blocks[(i // 3, k)] + bulge * (1.0 - share * 0.5) + rng.uniform(-0.06, 0.06)
            distance = FOOT + (TOP - FOOT) * share - inward * rough * (0.0 if height >= top else 1.0)
            shade = 0.70 + 0.30 * min(share * 2.5, 1.0)
            column.append((spot.point(distance, height), (walked / 4.0, height / 2.0), tuple(c * shade * rng.uniform(0.94, 1.05) for c in ROCK), height))
        grid.append(column)
        tops.append(spot.point(TOP, top))
    for a, b in zip(grid, grid[1:]):
        for k in range(len(levels) - 1):
            corners = [a[k], b[k], b[k + 1], a[k + 1]]
            if max(corners[2][3] - corners[1][3], corners[3][3] - corners[0][3]) < 0.01:
                continue
            part.face([c[0] for c in corners], [c[1] for c in corners], "cliff", [c[2] for c in corners])
    rings = (TOP,) + DECK
    bumps = [[rng.uniform(0.08, 0.34) if DECK[0] <= d <= DECK[1] else 0.12 for d in rings] for _ in spots]     # unebener Boden
    shades = [[rng.uniform(0.0, 0.35) for _ in rings] for _ in spots]
    for i, (a, b) in enumerate(zip(spots, spots[1:])):
        for r in range(len(rings) - 1):
            corners = [(a, i, r), (b, i + 1, r), (b, i + 1, r + 1), (a, i, r + 1)]
            points = [s.point(rings[k], s.rim(rings[k]) + (0.0 if k == 0 else -0.7 if k == len(rings) - 1 else bumps[j][k])) for s, j, k in corners]
            tints = [ground(p, shades[j][k]) for p, (_s, j, k) in zip(points, corners)]
            part.face(points, [((p.x * 0.8 + p.y * 0.6) / 3.4, (p.y * 0.8 - p.x * 0.6) / 3.4) for p in points], "terrain_ground", tints)
    return tops


def waterfall(part: ms.Part, rng: random.Random) -> None:
    head = Spot(*LINE[0], (-HEAD_AHEAD[0], -HEAD_AHEAD[1]), 0.0)
    level = ts.shape_height(*head.at(TOP)) - 0.55
    floor = ts.shape_height(*LINE[0]) - head.depth - 0.4
    fall = [(14.0, ts.shape_height(*head.at(14.0)) - 0.50), (10.0, ts.shape_height(*head.at(10.0)) - 0.52), (TOP - 0.2, level), (TOP - 1.0, level - 0.25),
            (TOP - 1.5, level - 1.3)]
    fall += [(TOP - 1.6 - 0.12 * k, level - 1.3 - (level - 1.3 - floor) * k / 5) for k in range(1, 6)]
    columns = 9

    def bent(k: int, j: float, out: float) -> Vector:
        distance, height = fall[k]
        side = (j / (columns - 1) * 2 - 1) * STREAM
        ripple = 0.10 * math.sin(j * 2.1 + k * 0.7) if k > 2 else 0.0
        x, z = head.at(distance - ripple - out)
        return local(x + HEAD_SIDE[0] * side, height + out * 0.3, z + HEAD_SIDE[1] * side)

    # Sekunden vom Anfang bis zu jeder Reihe; der Shader (assets/materials/waterfall.gdshader) lässt das Wasser damit fliessen.
    seconds = [0.0]
    for (d0, h0), (d1, h1) in zip(fall, fall[1:]):
        speed = 1.6 + math.sqrt(2 * 9.81 * max(level - (h0 + h1) / 2, 0)) * 0.6
        seconds.append(seconds[-1] + math.hypot(d1 - d0, h1 - h0) / speed)
    seconds = [t - seconds[2] + 0.5 for t in seconds]                       # 0.5 = Kante

    def course(k: int, j: int) -> tuple[float, float]:
        return (j / (columns - 1) * 2 - 1) * STREAM, 1.0 - seconds[k]       # glTF dreht v um

    for k in range(len(fall) - 1):
        for j in range(columns - 1):
            corners = [(k, j), (k, j + 1), (k + 1, j + 1), (k + 1, j)]
            part.face([bent(row, column, 0) for row, column in corners], [course(row, column) for row, column in corners], "waterfall")
    for _ in range(22):                         # Schaum am Fuss
        side, ahead, size = rng.uniform(-2.0, 2.0), rng.uniform(3.0, 4.6), rng.uniform(0.25, 0.7)
        x, z = head.at(ahead)
        hs.ball(part, local(x + HEAD_SIDE[0] * side, floor + 0.5, z + HEAD_SIDE[1] * side), (size, size, size * 0.45), "schnee", 7, 4)


def decorate(part: ms.Part, spots: list[Spot], rng: random.Random) -> None:
    """Felsbrocken am Bach, Farne an den Wänden, Blumen und Gras am Rand."""
    for spot in spots[2:-2:2]:
        floor = ts.shape_height(spot.x, spot.z) - spot.depth
        if not spot.head and rng.random() < 0.75:
            size = rng.uniform(0.5, 1.5)
            at = spot.point(rng.uniform(1.7, 3.8), floor - 0.35 + size * 0.12)
            ms.stone(part, (size, size * 0.8, size * 0.65), Matrix.Translation(at) @ Matrix.Rotation(rng.random() * 6, 4, "Z"), rng, moss=0.8, color=ROCK)
        if rng.random() < 0.45 and spot.depth > 2.0:
            ps.crossed(part, ["fern"], 1, rng.uniform(0.6, 1.0), 0.1, 0.8, rng.random() * 3, at=spot.point(rng.uniform(4.0, 4.6), floor - 0.05))
        distance = rng.uniform(6.8, 11.0)
        if not (spot.head and abs(spot.out[0]) < 0.75):
            cell = rng.choice(("fern", "alpine_a", "alpine_b", "meadow_a", "balsam_a", "alpine_b"))
            ps.crossed(part, [cell], 1 if cell == "fern" else 2, rng.uniform(0.45, 0.8), 0.05, 0.7, rng.random() * 3, at=spot.point(distance, spot.rim(distance) + 0.12))
        if rng.random() < 0.22 and not spot.head:
            size = rng.uniform(0.7, 1.6)
            ms.stone(part, (size, size * 0.9, size * 0.7), Matrix.Translation(spot.point(distance, spot.rim(distance) + 0.1)), rng, moss=0.9, color=ROCK)


def gorge() -> None:
    rng = random.Random(120)
    stage = bs.Stage("gorge_tannbach")
    spots = contour()
    walls(stage.part, spots, rng)
    waterfall(stage.part, rng)
    decorate(stage.part, spots, rng)
    for i in range(0, len(spots) - 1, 3):
        ends = [spots[i], spots[min(i + 3, len(spots) - 1)]]
        if min(s.depth for s in ends) < 0.8:
            continue
        hull = []
        for spot in ends:
            floor = ts.shape_height(*spot.at(TOP)) - spot.depth
            hull += [spot.point(FOOT, floor - 1.0), spot.point(TOP, spot.rim(TOP)), spot.point(12.0, spot.rim(12.0) + 0.14), spot.point(12.0, floor - 1.0)]
        stage.hulls.append(hull)
    stage.build(smooth_angle=26.0)
    mx.export_model(stage.name, AREA)


# ---------------------------------------------------------------------------------------------- Brückenruine

def gate(part: ms.Part, frame: Matrix, rng: random.Random) -> list[Vector]:
    """Tor aus zwei dicken Pfosten; frame: +X zeigt zur Schlucht. Gibt die Stellen zurück, an denen die Handseile beginnen."""
    ropes = []
    for side in (-1, 1):
        y = side * 0.95
        hs.wood_beam(part, frame, (0, y, -1.0), (0, y, 1.75), (0.32, 0.32), WARM, rng, SIDEWAYS, 0.05)
        hs.wood_beam(part, frame, (-0.12, y, 1.25), (-0.95, y, -0.15), (0.18, 0.18), WARM, rng, SIDEWAYS, 0.03)
        for z in (0.25, 1.30):
            cs.wrap(part, frame @ Vector((0, y, z)), (0, 0, 1), 0.21, 4 if z > 1 else 2, 0.028)
        for z in (0.55, 1.05):
            cs.bolt(part, frame @ Vector((0.17, y, z)), frame.to_3x3() @ Vector((1, 0, 0)), 0.035)
        ropes.append(frame @ Vector((0.2, y, 1.30)))
    hs.wood_beam(part, frame, (0, -1.15, 1.0), (0, 1.15, 1.0), (0.22, 0.20), WARM, rng, UP, 0.04)
    return ropes


def broken_plank(part: ms.Part, frame: Matrix, length: float, rng: random.Random, torn: bool) -> None:
    """Brett quer zur Brücke, liegt um den Ursprung des frame; torn: ein Ende ist zersplittert."""
    hs.box(part, (0.30, length, 0.07), frame, WARM, rng)
    if torn:
        for k in range(3):
            tip = [Vector((-0.13 + 0.09 * k, length / 2, 0.03)), Vector((-0.05 + 0.09 * k, length / 2, 0.03)), Vector((-0.09 + 0.09 * k, length / 2 + rng.uniform(0.12, 0.3), 0.0))]
            for points in (tip, tip[::-1]):
                part.face([frame @ p for p in points], [(p.x, p.y) for p in points], "planks_fresh")


def bridge() -> None:
    rng = random.Random(121)
    stage = bs.Stage("bridge_ruins")
    part = stage.part
    x, z, ahead, along = min(center_line(), key=lambda entry: abs(entry[1] - BRIDGE_Z))
    ends, reach = [], 13.2
    for side, count in ((-1, 12), (1, 9)):      # Westen, Osten: so viele Bretter sind noch da
        spot = Spot(x, z, (side * abs(ahead[1]), -side * ahead[0] * (1 if ahead[1] > 0 else -1)), along)
        ground = spot.point(reach, ts.shape_height(*spot.at(reach)))
        inward = Vector((-spot.out[0], spot.out[1], 0)).normalized()
        frame = Matrix.Translation(ground) @ Matrix((inward, UP.cross(inward), UP)).transposed().to_4x4()
        ropes = gate(part, frame, rng)
        for post in (-0.95, 0.95):
            corner = frame @ Vector((0, post, 0))
            stage.box(corner - Vector((0.2, 0.2, 1.0)), corner + Vector((0.2, 0.2, 1.75)))

        def sag(distance: float) -> float:      # Lauffläche hängt zur Mitte hin durch
            return 0.12 - 0.010 * distance * distance

        for k in range(count):
            d = 0.35 + k * 0.62
            loose = k >= count - 2
            tilt = Matrix.Rotation(rng.uniform(0.15, 0.4) * (1 if loose else 0.1), 4, "Y") @ Matrix.Rotation(rng.uniform(-0.25, 0.25) * (1 if loose else 0.12), 4, "Z")
            for shift in (0.0, 0.31):
                broken_plank(part, frame @ Matrix.Translation((d + shift, 0, sag(d))) @ tilt, 1.75 - 0.35 * loose, rng, loose or rng.random() < 0.2)
        last = 0.35 + (count - 2) * 0.62
        a, b = frame @ Vector((-0.3, 0, 0.0)), frame @ Vector((last, 0, sag(last)))
        stage.slope(a, b, 1.8, 0.2, 0.05)
        tips = []
        for side_y in (-0.85, 0.85):
            cs.rope(part, [frame @ Vector((d, side_y, sag(d) - 0.06)) for d in [last * k / 6 for k in range(7)]] + [frame @ Vector((last + 0.5, side_y, sag(last) - 0.9))], 0.035, 6)
        for start, y in zip(ropes, (-0.95, 0.95)):
            hand = [start.lerp(frame @ Vector((last + 0.6, y * 0.92, sag(last) + 0.55)), k / 8) - UP * (0.35 * math.sin(k / 8 * math.pi)) for k in range(9)]
            cs.rope(part, hand, 0.035, 6)
            tips.append(hand[-1])
            for k in range(2, 9, 2):            # Hängeseile
                low = hand[k] - UP * (hand[k].z - (frame @ Vector((0, 0, sag(last * k / 8) - 0.05))).z)
                cs.rope(part, [hand[k], (hand[k] + low) / 2 + frame.to_3x3() @ Vector((0.03, 0, 0)), low], 0.018, 5)
                cs.wrap(part, hand[k], (hand[k] - hand[k - 1]).normalized(), 0.04, 2, 0.02)
            cs.rope(part, [hand[-1], hand[-1] + frame.to_3x3() @ Vector((0.25, 0, -0.6)), hand[-1] + frame.to_3x3() @ Vector((0.22, 0.05, -2.2 - rng.random()))], 0.026, 5)
        ends.append((tips, frame, last))
    start, stop = ends[0][0][0], min(ends[1][0], key=lambda p: (p - ends[0][0][0]).length)      # ein letztes Seil spannt noch über die Schlucht
    span = [start.lerp(stop, k / 14) - UP * (2.4 * math.sin(k / 14 * math.pi)) for k in range(15)]
    cs.rope(part, span, 0.032, 6)
    for k in (3, 5, 10):
        length = rng.uniform(0.8, 1.6)
        cs.wrap(part, span[k], (span[k + 1] - span[k]).normalized(), 0.035, 2, 0.02)
        cs.rope(part, [span[k], span[k] - UP * length], 0.02, 5)
        if k != 3:
            broken_plank(part, Matrix.Translation(span[k] - UP * length) @ Matrix.Rotation(rng.uniform(-0.7, 0.7), 4, "X") @ Matrix.Rotation(rng.random() * 3, 4, "Z"), 1.3, rng, True)
    stage.build()
    mx.export_model(stage.name, AREA)


for build in (gorge, bridge):
    mx.new_scene()
    build()
