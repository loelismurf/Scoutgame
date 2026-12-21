# Aussichtsturm in fünf Bauetappen (Auftrag 6, Bild documentation/grafik/bilder/bauten/lookout_tower_concept.png).
# Begehbar: zwei Stockwerke mit je zwei Treppenläufen, dann ein Lauf auf die Plattform. Eingang bei +Y (in Godot −Z).
# Die Etappen Stage1_… bis Stage5_… blendet das Spiel einzeln ein (data/buildings/aussichtsturm.tres).
#
# Ausführen: python tools/blender/build_models.py lookout_tower --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

NAME: str = "lookout_tower"
AREA: str = "buildings"
SEED: int = 67

HALF: float = 1.95              # Pfosten von der Mitte
POST: float = 0.27
LEVEL: float = 3.1              # Höhe eines Stockwerks
TOP: float = 8.3                # Boden der Plattform
INNER: float = 1.76             # begehbare Breite innen (halb)
STRIP_Y: float = 1.0            # ab hier nach vorne liegt der Zwischenboden
LANDING_Y: float = -0.9         # bis hierher reicht das Podest hinten
LANE: float = 0.93              # Mitte der Treppenläufe links und rechts
STAIR: float = 1.5              # Breite der Treppe
PLATFORM: float = 2.45          # Plattform von der Mitte
HOLE_Y: tuple[float, float] = (-1.5, 1.45)   # Öffnung für den letzten Treppenlauf (links), mit Kopffreiheit
HOLE_X: tuple[float, float] = (-1.75, -0.12)


def foundation(stage: bs.Stage, rng: random.Random) -> None:
    for x in (-HALF, HALF):
        for y in (-HALF, HALF):
            ms.slab(stage.part, (0.62, 0.62, 0.34), Matrix.Translation((x, y, 0.07)), rng, moss=0.6, jitter=0.03, chamfer=0.03)
            stage.box((x - 0.3, y - 0.3, -0.1), (x + 0.3, y + 0.3, 0.24))
    first = len(stage.part.points)
    for side in (-1, 1):
        cs.beam(stage.part, (side * HALF, -HALF - 0.2, 0.33), (side * HALF, HALF + 0.2, 0.33), (0.20, 0.18), rng, Vector((1, 0, 0)), segments=4, wobble=0.004)
        stage.box((side * HALF - 0.09, -HALF, 0.0), (side * HALF + 0.09, HALF, 0.43))
    cs.beam(stage.part, (-HALF - 0.2, -HALF, 0.36), (HALF + 0.2, -HALF, 0.36), (0.20, 0.20), rng, segments=4, wobble=0.004)
    stage.box((-HALF, -HALF - 0.1, 0.0), (HALF, -HALF + 0.1, 0.46))
    cs.moss(stage.part, 0.5, first)


def posts(stage: bs.Stage, low: float, high: float, rng: random.Random) -> None:
    for x in (-HALF, HALF):
        for y in (-HALF, HALF):
            first = len(stage.part.points)
            cs.beam(stage.part, (x, y, low), (x, y, high), (POST, POST), rng, chamfer=0.03, segments=4, wobble=0.004)
            if low < 0.5:
                cs.moss(stage.part, 0.8, first)
            stage.box((x - POST / 2, y - POST / 2, low), (x + POST / 2, y + POST / 2, high))


def ring_beams(stage: bs.Stage, z: float, rng: random.Random) -> None:
    """Balken rund um den Turm, aussen auf die Pfosten geschraubt."""
    out = HALF + POST / 2
    for side in (-1, 1):
        for a, b, face in (((-out - 0.05, side * out, z), (out + 0.05, side * out, z), Vector((0, side, 0))),
                           ((side * out, -out - 0.05, z), (side * out, out + 0.05, z), Vector((side, 0, 0)))):
            cs.beam(stage.part, a, b, (0.24, 0.09), rng, face, segments=4, wobble=0.003)
            for end, other in ((a, b), (b, a)):
                spot = Vector(end) + (Vector(other) - Vector(end)).normalized() * 0.19 + face * 0.045
                cs.bolt(stage.part, spot, face, 0.042)


def cross_braces(stage: bs.Stage, low: float, high: float, rng: random.Random) -> None:
    """Andreaskreuze links und rechts."""
    for side in (-1, 1):
        x = side * (HALF + 0.03)
        face = Vector((side, 0, 0))
        bs.brace(stage.part, (x, -HALF, low), (x, HALF, high), rng, face, (0.18, 0.07))
        bs.brace(stage.part, (x + side * 0.05, HALF, low), (x + side * 0.05, -HALF, high), rng, face, (0.18, 0.07))
        cs.bolt(stage.part, (x + side * 0.085, 0, (low + high) / 2), face, 0.045)


def storey(stage: bs.Stage, base: float, low: float, crossed: bool, rng: random.Random) -> None:
    """Ein Stockwerk: Pfosten, Treppe links nach hinten, Podest, Treppe rechts nach vorne, Zwischenboden vorne."""
    middle, floor = base + LEVEL / 2, base + LEVEL
    posts(stage, low, floor, rng)
    ring_beams(stage, floor - 0.16, rng)
    if crossed:
        cross_braces(stage, base + 0.45, floor - 0.40, rng)
    bs.flight(stage, (-LANE, STRIP_Y, base), (-LANE, LANDING_Y, middle), STAIR, rng)
    bs.flight(stage, (LANE, LANDING_Y, middle), (LANE, STRIP_Y, floor), STAIR, rng)
    bs.deck(stage, (-INNER, INNER), (-INNER - 0.05, LANDING_Y), middle, rng)
    bs.deck(stage, (-INNER, INNER), (STRIP_Y, INNER + 0.05), floor, rng)
    for x in (-1.0, 1.0):                       # Balken unter Podest und Zwischenboden
        cs.beam(stage.part, (x, -HALF, middle - 0.12), (x, LANDING_Y, middle - 0.12), (0.13, 0.10), rng, Vector((1, 0, 0)))
        cs.beam(stage.part, (x, STRIP_Y, floor - 0.12), (x, HALF, floor - 0.12), (0.13, 0.10), rng, Vector((1, 0, 0)))
    cs.beam(stage.part, (-HALF, LANDING_Y - 0.06, middle - 0.14), (HALF, LANDING_Y - 0.06, middle - 0.14), (0.17, 0.10), rng)
    cs.beam(stage.part, (-HALF, STRIP_Y + 0.06, floor - 0.14), (HALF, STRIP_Y + 0.06, floor - 0.14), (0.17, 0.10), rng)
    for side in (-1, 1):                        # Podestbalken sitzen aussen an den Pfosten
        cs.beam(stage.part, (side * HALF, -HALF, middle - 0.14), (side * HALF, HALF, middle - 0.14), (0.16, 0.09), rng, Vector((1, 0, 0)), segments=3)
    edge = INNER + 0.04
    bs.railing(stage, (-edge, STRIP_Y, base), (-edge, LANDING_Y, middle), rng)
    bs.railing(stage, (edge, LANDING_Y, middle), (edge, STRIP_Y, floor), rng)
    bs.railing(stage, (-0.13, STRIP_Y - 0.05, base + 0.04), (-0.13, LANDING_Y, middle), rng)
    bs.railing(stage, (0.13, LANDING_Y, middle), (0.13, STRIP_Y - 0.05, floor - 0.04), rng)
    bs.railing(stage, (-edge, -edge, middle), (edge, -edge, middle), rng, 4)
    for side in (-1, 1):
        bs.railing(stage, (side * edge, -edge, middle), (side * edge, LANDING_Y, middle), rng)
        bs.railing(stage, (side * edge, STRIP_Y, floor), (side * edge, edge, floor), rng)
    bs.railing(stage, (-edge, edge, floor), (edge, edge, floor), rng, 4)


def upper_frame(stage: bs.Stage, rng: random.Random) -> None:
    base = 2 * LEVEL
    posts(stage, base, TOP - 0.22, rng)
    cross_braces(stage, base + 0.30, TOP - 0.45, rng)
    ring_beams(stage, TOP - 0.34, rng)
    bs.flight(stage, (-LANE, STRIP_Y, base), (-LANE, HOLE_Y[0], TOP), STAIR, rng)
    edge = INNER + 0.04
    bs.railing(stage, (-edge, STRIP_Y, base), (-edge, HOLE_Y[0], TOP), rng, 3)
    bs.railing(stage, (-0.13, STRIP_Y - 0.05, base + 0.04), (-0.13, HOLE_Y[0], TOP), rng, 3)


def platform(stage: bs.Stage, rng: random.Random) -> None:
    part = stage.part
    p = PLATFORM
    bs.deck(stage, (-p, p), (-p, HOLE_Y[0]), TOP, rng)
    bs.deck(stage, (-p, p), (HOLE_Y[1], p), TOP, rng)
    bs.deck(stage, (HOLE_X[1], p), HOLE_Y, TOP, rng)
    bs.deck(stage, (-p, HOLE_X[0]), HOLE_Y, TOP, rng)
    for i in range(6):                          # Balken unter dem Boden
        y = -p + 0.25 + i * (2 * p - 0.5) / 5
        left = HOLE_X[1] if HOLE_Y[0] < y < HOLE_Y[1] else -p + 0.04
        cs.beam(part, (left, y, TOP - 0.13), (p - 0.04, y, TOP - 0.13), (0.15, 0.10), rng, segments=3)
    for side in (-1, 1):
        x = HOLE_X[0] if side < 0 else HOLE_X[1]
        cs.beam(part, (x, HOLE_Y[0], TOP - 0.13), (x, HOLE_Y[1], TOP - 0.13), (0.15, 0.08), rng, Vector((1, 0, 0)))
        for a, b, face in (((-p - 0.05, side * p, TOP - 0.10), (p + 0.05, side * p, TOP - 0.10), Vector((0, side, 0))),
                           ((side * p, -p - 0.05, TOP - 0.10), (side * p, p + 0.05, TOP - 0.10), Vector((side, 0, 0)))):
            cs.beam(part, a, b, (0.32, 0.09), rng, face, segments=4, wobble=0.004)
            for t in (0.06, 0.94):
                cs.bolt(part, Vector(a).lerp(Vector(b), t) + face * 0.045 - Vector((0, 0, 0.02)), face, 0.04)
        for end in (-1, 1):                     # Kopfstreben von den Pfosten zur Plattform
            bs.brace(part, (side * HALF, end * (HALF + 0.06), TOP - 1.0), (side * HALF, end * (p - 0.02), TOP - 0.24), rng, Vector((1, 0, 0)), (0.13, 0.10), False)
            bs.brace(part, (side * (HALF - 0.05), end * HALF, TOP - 1.05), (side * (HALF - 0.75), end * HALF, TOP - 0.36), rng, Vector((0, 1, 0)), (0.13, 0.10), False)
    r = p - 0.08
    for x in (-r, r):
        for y in (-r, r):
            ms.board(part, (0.21, 0.21, 1.42), ms.upright(x, y, TOP - 0.22), rng.choice(cs.WARM), rng, chamfer=0.035, color=cs.tone(rng), segments=3, end_material="wood_end")
            for z in (TOP + 0.98, TOP + 0.08):
                cs.bolt(part, (x + (0.105 if x > 0 else -0.105), y, z), (x, 0, 0), 0.034)
                cs.bolt(part, (x, y + (0.105 if y > 0 else -0.105), z), (0, y, 0), 0.034)
    for side in (-1, 1):
        bs.railing(stage, (-r, side * r, TOP), (r, side * r, TOP), rng, 4, 1.05, 3)
        bs.railing(stage, (side * r, -r, TOP), (side * r, r, TOP), rng, 4, 1.05, 3)
    bs.railing(stage, (HOLE_X[1] + 0.05, HOLE_Y[0], TOP), (HOLE_X[1] + 0.05, HOLE_Y[1] + 0.05, TOP), rng, 3)
    bs.railing(stage, (HOLE_X[0] - 0.05, HOLE_Y[1] + 0.05, TOP), (HOLE_X[1] + 0.05, HOLE_Y[1] + 0.05, TOP), rng, 2)
    bs.railing(stage, (HOLE_X[0] - 0.05, HOLE_Y[0], TOP), (HOLE_X[0] - 0.05, HOLE_Y[1] + 0.05, TOP), rng, 3)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    stages = [bs.Stage(name) for name in ("Stage1_Foundation", "Stage2_FirstFloor", "Stage3_SecondFloor", "Stage4_UpperFrame", "Stage5_Platform")]
    foundation(stages[0], rng)
    storey(stages[1], 0.0, 0.22, True, rng)
    storey(stages[2], LEVEL, LEVEL, False, rng)
    upper_frame(stages[3], rng)
    platform(stages[4], rng)
    for stage in stages:
        stage.build()
    mx.export_model(NAME, AREA)


build()
