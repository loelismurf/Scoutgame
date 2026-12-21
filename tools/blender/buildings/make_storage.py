# Materialregal mit Schindeldach und Holzunterstand mit Scheitern
# (Auftrag 6, Bilder documentation/grafik/bilder/bauten/storage_rack_concept.png und woodpile_concept.png).
# Kollision in scenes/guilds/department_storage.tscn und scenes/interactables/task_woodpile.tscn.
#
# Ausführen: python tools/blender/build_models.py storage --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "buildings"

# --- Materialregal
RACK_HALF: float = 1.32         # Pfosten von der Mitte
RACK_DEPTH: float = 0.36
SHELVES: tuple[float, float] = (0.28, 1.02)
EAVE: float = 1.75

# --- Holzunterstand
PILE_WIDTH: float = 1.6
PILE_DEPTH: float = 0.62
PILE_HEIGHT: float = 1.15
SPLIT: float = 0.088            # Radius eines Scheits


def gable_roof(part: ms.Part, rng: random.Random, half_x: float, half_y: float, eave: float, ridge: float) -> None:
    """Satteldach mit First entlang X."""
    cs.shingle_slope(part, (half_x, half_y, eave), (-half_x, half_y, eave), (half_x, 0, ridge), rng)
    cs.shingle_slope(part, (-half_x, -half_y, eave), (half_x, -half_y, eave), (-half_x, 0, ridge), rng)
    cs.log(part, (-half_x - 0.06, 0, ridge + 0.02), (half_x + 0.06, 0, ridge + 0.02), 0.07, rng, 10)
    slope = Vector((0, half_y, eave - ridge))
    for x in (-half_x + 0.05, half_x - 0.05):
        for side in (-1, 1):
            down = Vector((0, slope.y * side, slope.z))
            cs.beam(part, Vector((x, 0, ridge - 0.07)), Vector((x, 0, ridge - 0.07)) + down * 1.02, (0.07, 0.10), rng, Vector((0, side * -slope.z, slope.y)))


def frame(part: ms.Part, rng: random.Random, half_x: float, half_y: float, height: float, brace: float) -> None:
    for x in (-half_x, half_x):
        for y in (-half_y, half_y):
            cs.beam(part, (x, y, 0), (x, y, height), (0.12, 0.12), rng, chamfer=0.014, segments=9, wobble=0.003)
            cs.beam(part, (x - math.copysign(0.03, x), y, height - brace), (x - math.copysign(brace, x), y, height - 0.03), (0.075, 0.06), rng)
        cs.beam(part, (x, -half_y - 0.10, height - 0.02), (x, half_y + 0.10, height - 0.02), (0.10, 0.09), rng, Vector((1, 0, 0)))
    for y in (-half_y, half_y):
        cs.beam(part, (-half_x - 0.12, y, height + 0.02), (half_x + 0.12, y, height + 0.02), (0.11, 0.10), rng, segments=3, wobble=0.004)
    cs.moss(part, 0.22)


def tool_crate(part: ms.Part, x: float, z: float, rng: random.Random) -> None:
    """Offene Kiste mit Hammer, Beil und Schaufel."""
    cs.crate(part, (0.62, 0.42, 0.20), (x, 0, z), rng, rows=2, lid=False)
    for dx, lean, kind in ((-0.18, 0.22, "hammer"), (-0.03, -0.12, "axe"), (0.12, 0.18, "shovel"), (0.2, 0.42, "hammer")):
        foot = Vector((x + dx, rng.uniform(-0.08, 0.08), z + 0.05))
        direction = Vector((lean, rng.uniform(-0.1, 0.1), 1)).normalized()
        head = foot + direction * 0.42
        cs.log(part, foot, head, 0.015, rng, 6)
        place = Matrix.Translation(head) @ Matrix.Rotation(math.atan2(direction.x, direction.z), 4, "Y")
        size = {"hammer": (0.13, 0.045, 0.05), "axe": (0.15, 0.022, 0.09), "shovel": (0.12, 0.012, 0.17)}[kind]
        ms.solid(part, size, place @ Matrix.Translation((0.03 if kind == "axe" else 0.0, 0, 0.05 if kind == "shovel" else 0.0)), "stahl")


def bedroll(part: ms.Part, x: float, z: float, radius: float = 0.12) -> None:
    """Gerollte Blache mit zwei Seilen, liegt quer im Regal."""
    ends = [Vector((x, y, z + radius)) for y in (-0.34, -0.1, 0.1, 0.34)]
    ms.tube(part, ends, [radius * f for f in (0.97, 1.0, 1.0, 0.97)], 12, "canvas", tile=cs.CANVAS_TILE, colors=[ms.WHITE] * 4)
    for y, sign in ((-0.34, -1), (0.34, 1)):
        for step, light in ((1.0, 0.75), (0.72, 0.45), (0.46, 0.8), (0.22, 0.4)):  # Ringe der Rolle, hell und dunkel
            reach = radius * step * 0.97
            disc = [Vector((x + math.cos(k / 12 * math.tau) * reach, y + sign * (1 - step) * 0.01, z + radius + math.sin(k / 12 * math.tau) * reach))
                    for k in range(12)]
            if sign > 0:
                disc.reverse()
            part.face(disc, [(p.x, p.z) for p in disc], "canvas", (light,) * 3)
    for y in (-0.18, 0.18):
        cs.wrap(part, (x, y, z + radius), (0, 1, 0), radius, 2, 0.009)


def storage_rack(part: ms.Part, rng: random.Random) -> None:
    frame(part, rng, RACK_HALF, RACK_DEPTH, EAVE, 0.34)
    for z in SHELVES:
        for x in (-RACK_HALF, RACK_HALF):
            cs.beam(part, (x, -RACK_DEPTH - 0.04, z - 0.05), (x, RACK_DEPTH + 0.04, z - 0.05), (0.08, 0.05), rng, Vector((1, 0, 0)))
            for y in (-1, 1):
                cs.bolt(part, (x, y * (RACK_DEPTH + 0.06), z - 0.04), (0, y, 0))
        for i in range(4):
            y = (i + 0.5) / 4 * 0.80 - 0.40
            reach = RACK_HALF + (0.07 if abs(y) < 0.2 else -0.06)       # die äusseren Bretter enden zwischen den Pfosten
            cs.beam(part, (-reach, y, z), (reach, y, z), (0.196, 0.035), rng, Vector((0, 0, 1)), segments=3, wobble=0.003)
    cs.beam(part, (-RACK_HALF, -RACK_DEPTH - 0.075, 0.30), (RACK_HALF, -RACK_DEPTH - 0.075, EAVE - 0.1), (0.10, 0.03), rng)
    low, high = SHELVES[0] + 0.018, SHELVES[1] + 0.018
    cs.crate(part, (0.62, 0.50, 0.46), (0.86, 0, low), rng, 0.04)
    tool_crate(part, 0.02, low, rng)
    cs.crate(part, (0.52, 0.48, 0.36), (-0.86, 0, low), rng, -0.06)
    cs.crate(part, (0.62, 0.50, 0.42), (0.86, 0, high), rng, -0.03)
    for x, z in ((0.32, high), (0.06, high), (0.19, high + 0.205)):
        bedroll(part, x, z)
    cs.coil(part, (-0.74, 0, high), 0.20, 6, 0.030)
    cs.coil(part, (-0.74, 0, high), 0.13, 6, 0.030)
    gable_roof(part, rng, 1.56, 0.66, EAVE + 0.02, 2.38)


def split_log(part: ms.Part, x: float, z: float, rng: random.Random) -> None:
    """Gespaltenes Scheit entlang Y: halb oder geviertelt, Rinde auf der runden Seite."""
    half = PILE_DEPTH / 2 + rng.uniform(-0.03, 0.03)
    span = rng.choice((math.pi, math.pi * 0.7, math.pi * 0.7))
    start = rng.uniform(0, math.tau)
    radius = SPLIT * rng.uniform(1.0, 1.18) * (1.0 if span > 3 else 1.25)
    arc = 5
    outline = [Vector((math.cos(start + span * k / (arc - 1)), 0, math.sin(start + span * k / (arc - 1)))) * radius for k in range(arc)]
    if span < 3:
        outline.append(Vector((0, 0, 0)))
    middle = sum(outline, Vector((0, 0, 0))) / len(outline)
    points = [p - middle + Vector((x, 0, z)) for p in outline]
    deep, shade = Vector((0, half, 0)), rng.uniform(0.85, 1.12)
    for k in range(len(points)):
        a, b, bark = points[k], points[(k + 1) % len(points)], k < arc - 1
        u0, u1 = k * 0.12, k * 0.12 + 0.12
        part.face([a + deep, b + deep, b - deep, a - deep], [(u0, 0), (u1, 0), (u1, half * 2.5), (u0, half * 2.5)],
                  "bark_fir" if bark else "log_peeled", (1.0, 0.95, 0.9) if bark else (shade,) * 3)
    for shift, order in ((-deep, 1), (deep, -1)):
        face = [p + shift for p in points][::order]
        uvs = [((p.x - x) / radius * 0.3 + 0.5, (p.z - z) / radius * 0.3 + 0.5) for p in face]
        part.face(face, uvs, "wood_end", (shade * 1.05, shade, shade * 0.92))


def woodpile(part: ms.Part, rng: random.Random) -> None:
    half = PILE_WIDTH / 2
    frame(part, rng, half + 0.08, PILE_DEPTH / 2 - 0.02, 1.52, 0.26)
    for y in (-0.2, 0.2):       # Unterlage hält das Holz vom Boden weg
        cs.beam(part, (-half - 0.05, y, 0.05), (half + 0.05, y, 0.05), (0.09, 0.09), rng)
    # Dunkler Kern, damit man nicht durch die Lücken sieht
    ms.solid(part, (PILE_WIDTH - 0.12, PILE_DEPTH - 0.16, PILE_HEIGHT - 0.20), Matrix.Translation((0, 0, 0.08 + PILE_HEIGHT / 2)), "holz_dunkel")
    pitch, row_height = SPLIT * 1.62, SPLIT * 1.32
    rows = int((PILE_HEIGHT - 0.02) / row_height)
    for r in range(rows):
        count = int((PILE_WIDTH - 0.06) / pitch) - (r % 2)
        for i in range(count):
            x = (i - (count - 1) / 2) * pitch
            split_log(part, x + rng.uniform(-0.01, 0.01), 0.16 + r * row_height + rng.uniform(-0.01, 0.01), rng)
    gable_roof(part, rng, half + 0.30, 0.62, 1.50, 2.02)


for name, builder, seed in (("storage_rack", storage_rack, 70), ("woodpile", woodpile, 71)):
    mx.new_scene()
    shape = ms.Part()
    builder(shape, random.Random(seed))
    shape.build("Model", smooth_angle=35.0)
    mx.export_model(name, AREA)
