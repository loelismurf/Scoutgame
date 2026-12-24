# Geräte für Hof und Wald (Auftrag 8, Bilder documentation/grafik/bilder/requisiten/): Schubkarre, Heugabel, Rechen,
# Besen, Sägebock mit Stamm und Glockengestell. Gabel, Rechen und Besen stehen aufrecht, damit man sie anlehnen kann.
#
# Ausführen: python tools/blender/build_models.py make_farm_tools --import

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
import prop_shapes as pp  # noqa: E402
from house_shapes import HONEY, SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

HANDLE: ms.Color = (1.0, 0.92, 0.80)


def handle(part: ms.Part, points: list, radius: float, sides: int = 7, color: ms.Color = HANDLE) -> None:
    """Holzstiel mit gerundeten Enden."""
    points = [Vector(p) for p in points]
    first, last = (points[1] - points[0]).normalized(), (points[-1] - points[-2]).normalized()
    path = [points[0], points[0] + first * radius * 0.6, *points[1:-1], points[-1] - last * radius * 0.6, points[-1]]
    radii = [radius * 0.6] + [radius] * (len(path) - 2) + [radius * 0.6]
    ms.tube(part, path, radii, sides, "log_peeled", tile=0.9, colors=[color] * len(path), caps=("wood_end", "wood_end"))


def wheelbarrow() -> None:
    """Rad vorne (+Y), Griffe hinten."""
    rng = random.Random(87)
    stage = bs.Stage("wheelbarrow")
    part, paint = stage.part, pp.METAL_GREEN
    hub = Vector((0, 0.62, 0.19))
    turn = Matrix.Translation(hub) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    pp.lathe(part, turn, [(0.135, -0.035), (0.180, -0.038), (0.192, -0.015), (0.192, 0.015), (0.180, 0.038), (0.135, 0.035)], "@stoff_schwarz", 18)
    pp.lathe(part, turn, [(0.03, -0.03), (0.06, -0.022), (0.12, -0.022), (0.137, -0.036)], "@stein_hell", 14)
    pp.lathe(part, turn, [(0.03, 0.03), (0.06, 0.022), (0.12, 0.022), (0.137, 0.036)], "@stein_hell", 14, flip=True)
    hs.pipe(part, [hub + SIDEWAYS * -0.15, hub + SIDEWAYS * 0.15], 0.016, "eisen", 6)
    for side in (-1, 1):                        # Holme
        points = [(side * 0.13, 0.70, 0.20), (side * 0.16, 0.36, 0.30), (side * 0.25, -0.30, 0.46), (side * 0.27, -0.55, 0.56), (side * 0.275, -0.82, 0.60)]
        for a, b in zip(points, points[1:]):
            hs.wood_beam(part, NONE, a, b, (0.052, 0.040), WARM, rng, SIDEWAYS, 0.012, 1)
        leg = Vector((side * 0.215, -0.10, 0.40))
        foot = Vector((side * 0.25, -0.20, 0.0))
        hs.wood_beam(part, NONE, foot, leg, (0.05, 0.035), hs.GREEN, rng, SIDEWAYS, 0.008, 1)
        hs.box(part, (0.06, 0.075, 0.02), at(foot.x, foot.y, 0.01), WARM, rng, "eisen")
        hs.wood_beam(part, NONE, (side * 0.23, 0.05, 0.38), foot + UP * 0.10, (0.03, 0.02), hs.GREEN, rng, SIDEWAYS, 0.004, 1)
    hs.wood_beam(part, NONE, (-0.23, -0.17, 0.14), (0.23, -0.17, 0.14), (0.04, 0.03), hs.GREEN, rng, Vector((0, 1, 0)), 0.006, 1)
    # Wanne: Boden, schräge Wände, umgebogener Rand
    base = [(-0.17, -0.22, 0.44), (0.17, -0.22, 0.44), (0.14, 0.24, 0.36), (-0.14, 0.24, 0.36)]
    rim = [(-0.31, -0.40, 0.70), (0.31, -0.40, 0.70), (0.27, 0.56, 0.66), (-0.27, 0.56, 0.66)]

    def ring(share: float, grow: float = 0.0, lift: float = 0.0) -> list[Vector]:
        points = [Vector(a).lerp(Vector(b), share) for a, b in zip(base, rim)]
        center = sum(points, Vector()) / 4
        result = []
        for k in range(4):                      # runde Ecken: drei Punkte pro Ecke
            here, before, after = points[k], points[k - 1], points[(k + 1) % 4]
            cut = 0.05 + 0.04 * share
            a, b = here + (before - here).normalized() * cut, here + (after - here).normalized() * cut
            result += [a, (a + b) / 2 * 0.45 + here * 0.55, b]
        return [p + (Vector((p.x, p.y - center.y, 0)).normalized() * grow) + UP * lift for p in result]
    pp.surface(part, [ring(0), ring(0.5), ring(1.0), ring(1.0, 0.022, -0.004), ring(1.0, 0.022, -0.02)], "plaster", 0.8, paint, closed=True)
    inner = [ring(0, -0.004, 0.008), ring(0.5, -0.006, 0.004), ring(1.0, 0.0, 0.0)]
    pp.surface(part, inner, "plaster", 0.8, tuple(c * 0.75 for c in paint), closed=True, flip=True)
    part.face(ring(0)[::-1], [(p.x, p.y) for p in ring(0)][::-1], "plaster", tuple(c * 0.6 for c in paint))
    soil = ring(0.42, -0.004, 0.02)
    part.face(soil, [mx.swatch_uv("erde")] * len(soil), mx.PALETTE_MATERIAL_NAME)
    for _ in range(7):
        spot = Vector((rng.uniform(-0.12, 0.12), rng.uniform(-0.18, 0.22), 0.555 - rng.uniform(0, 0.02)))
        hs.ball(part, spot, (rng.uniform(0.07, 0.13), rng.uniform(0.07, 0.13), 0.06), "erde", 5, 3)
    stage.hulls.append([Vector(p) for p in base + rim])
    stage.box((-0.04, 0.42, 0), (0.04, 0.82, 0.38))
    stage.box((-0.28, -0.24, 0), (0.28, -0.12, 0.44))
    pp.finish(stage)


def pitchfork() -> None:
    stage = bs.Stage("pitchfork")
    part = stage.part
    handle(part, [(0, 0, 0.36), (0.004, 0.012, 0.8), (-0.004, 0.0, 1.25), (0.0, -0.05, 1.62)], 0.017)
    hs.turned(part, Vector((0, 0, 0.30)), [(0.012, 0), (0.021, 0.02), (0.021, 0.13)], "eisen", 8)
    for side in (-1, 1):
        for reach in (0.035, 0.105):
            points = [(0, 0, 0.32), (side * reach * 0.7, 0.012, 0.300), (side * reach, 0.028, 0.24), (side * reach * 1.04, 0.045, 0.12), (side * reach * 0.98, 0.012, 0.0)]
            source = ms.Part()
            ms.tube(source, [Vector(p) for p in points], [0.009, 0.009, 0.0085, 0.007, 0.002], 5, "x")
            cs.iron(part, source)
    pp.finish(stage)


def rake() -> None:
    stage = bs.Stage("rake")
    part, rng = stage.part, random.Random(89)
    handle(part, [(0, 0, 0.10), (0, 0, 0.7), (0, 0, 1.65)], 0.016)
    hs.turned(part, Vector((0, 0, 0.055)), [(0.014, 0), (0.021, 0.01), (0.021, 0.13)], "eisen", 8)
    hs.box(part, (0.40, 0.022, 0.032), at(0, 0, 0.055), WARM, rng, "eisen")
    for k in range(11):
        x = -0.185 + 0.037 * k
        source = ms.Part()
        ms.tube(source, [Vector((x, 0.0, 0.055)), Vector((x, 0.05, 0.045)), Vector((x, 0.095, 0.0))], [0.007, 0.006, 0.002], 4, "x")
        cs.iron(part, source)
    pp.finish(stage)


def broom() -> None:
    stage = bs.Stage("broom")
    part, rng = stage.part, random.Random(90)
    handle(part, [(0, 0, 0.42), (0.008, 0.004, 0.8), (-0.006, 0, 1.2), (0.004, 0, 1.55)], 0.016)
    rows = [(0.105, 0.0), (0.110, 0.06), (0.080, 0.22), (0.045, 0.34), (0.036, 0.40), (0.040, 0.46), (0.018, 0.52)]
    pp.lathe(part, NONE, rows, "straw", 12, 0.55, (0.80, 0.66, 0.50))
    part.face([Vector((math.cos(-k / 12 * math.tau) * 0.105, math.sin(-k / 12 * math.tau) * 0.105, 0)) for k in range(12)], [(0.5, 0.5)] * 12, "straw", (0.4, 0.33, 0.25))
    for k in range(44):                         # abstehende Reiser
        turn, start = rng.uniform(0, math.tau), rng.uniform(0.0, 0.26)
        out = Vector((math.cos(turn), math.sin(turn), 0))
        radius = 0.11 - start * 0.2
        a, b = out * radius + UP * (start + 0.12), out * (radius + rng.uniform(0.02, 0.05)) + UP * (start - 0.02 if start > 0.04 else 0.0)
        wide = out.cross(UP) * 0.006
        for order in (1, -1):
            part.face([a - wide, a + wide, b][::order], [(0.1, 0.4), (0.12, 0.4), (0.11, 0.1)], "straw", (0.95, 0.8, 0.6))
    for z, r in ((0.24, 0.078), (0.255, 0.074), (0.40, 0.038), (0.414, 0.038)):
        cs.ring(part, UP * z, Vector((r, 0, 0)), Vector((0, r, 0)), 0.0065, 10, 4)
    pp.finish(stage)


def sawhorse() -> None:
    """Sägebock mit eingelegtem Stamm."""
    rng = random.Random(91)
    stage = bs.Stage("sawhorse")
    part = stage.part
    for x in (-0.42, 0.42):
        for side in (-1, 1):
            a, b = Vector((x + side * 0.032, side * 0.36, 0)), Vector((x + side * 0.032, -side * 0.24, 0.98))
            hs.wood_beam(part, NONE, a, b, (0.085, 0.062), WARM, rng, SIDEWAYS, 0.012, 1)
        cs.bolt(part, (x + math.copysign(0.066, x), 0.0, 0.585), (x, 0, 0), 0.018)
    for y in (-0.105, 0.105):
        hs.wood_beam(part, NONE, (-0.40, y * 1.75, 0.36), (0.40, y * 1.75, 0.36), (0.09, 0.035), WARM, rng, Vector((0, 1, 0)), 0.008, 1)
    source = ms.Part()
    ms.tube(source, [Vector((x, 0, 0.735)) for x in (-0.80, -0.3, 0.3, 0.85)], [0.105, 0.108, 0.104, 0.10], 10, "bark_fir", tile=1.0, repeat=1, caps=("wood_end", "wood_end"), bumps=0.05, rng=rng)
    hs.merge(part, source, NONE)
    stage.box((-0.47, -0.32, 0), (0.47, 0.32, 0.62))
    stage.box((-0.80, -0.11, 0.62), (0.85, 0.11, 0.86))
    pp.finish(stage)


def bell(part: ms.Part, top: Vector, size: float) -> None:
    """Kuhglocke an einem Lederriemen; size = Höhe der Glocke."""
    for side in (-1, 1):
        pp.leather(part, [top + Vector((0, side * 0.045, 0.02)), top + Vector((0, side * 0.045, -0.12)), top + Vector((0, side * 0.012, -0.20))], 0.045 + size * 0.08, SIDEWAYS)
    hs.box(part, (0.05 + size * 0.08, 0.008, 0.035), at(top.x, top.y + 0.050, top.z - 0.06), WARM, random.Random(1), "messing")
    spot = Matrix.Translation(top - UP * 0.21) @ Matrix.Diagonal((1.0, 0.86, 1.0, 1.0))
    r = size * 0.5
    bronze = hs.paint(0.62, 0.47, 0.26)
    pp.lathe(part, spot, [(r * 1.10, -size), (r * 1.14, -size * 0.97), (r * 0.98, -size * 0.84), (r * 0.88, -size * 0.45), (r * 0.72, -size * 0.16), (r * 0.35, -0.01), (0.0, 0.0)], "plaster", 12, 0.6, bronze)
    pp.lathe(part, spot, [(r * 1.10, -size), (r * 0.8, -size * 0.6)], "@holz_dunkel", 12, flip=True)
    hs.ball(part, top - UP * (0.21 + size * 1.0), (r * 0.42, r * 0.42, r * 0.42), "eisen", 6, 4)


def cowbell_rack() -> None:
    rng = random.Random(92)
    stage = bs.Stage("cowbell_rack")
    part = stage.part
    for side in (-1, 1):
        x = side * 0.95
        hs.box(part, (0.16, 0.80, 0.12), at(x, 0, 0.06), WARM, rng)
        hs.wood_beam(part, NONE, (x, 0, 0.12), (x, 0, 1.62), (0.13, 0.13), WARM, rng, Vector((0, 1, 0)), 0.016, 2)
        for turn in (0, 1):
            pp.shape(part, at(x, 0, 1.62) @ Matrix.Rotation(turn * math.pi / 2, 4, "Z"), [(-0.064, 0), (0.064, 0), (0, 0.075)], 0.10, "wood_end", tile=0.3)
        for y in (-1, 1):
            hs.wood_beam(part, NONE, (x, y * 0.34, 0.11), (x, y * 0.05, 0.52), (0.08, 0.06), WARM, rng, SIDEWAYS, 0.010, 1)
            cs.bolt(part, (x + side * 0.032, y * 0.12, 0.42), (side, 0, 0), 0.016)
        cs.bolt(part, (x + side * 0.066, 0, 1.38), (side, 0, 0), 0.02)
    cs.log(part, (-1.12, 0, 1.38), (1.12, 0, 1.38), 0.05, rng, 8)
    for x, size in ((-0.62, 0.34), (-0.16, 0.26), (0.22, 0.21), (0.55, 0.17)):
        bell(part, Vector((x, 0, 1.40)), size)
    cs.moss(part, 0.14)
    stage.box((-1.05, -0.40, 0), (-0.86, 0.40, 1.65))
    stage.box((0.86, -0.40, 0), (1.05, 0.40, 1.65))
    stage.box((-0.86, -0.16, 0.7), (0.86, 0.16, 1.45))
    pp.finish(stage)


for make in (wheelbarrow, pitchfork, rake, broom, sawhorse, cowbell_rack):
    mx.new_scene()
    make()
