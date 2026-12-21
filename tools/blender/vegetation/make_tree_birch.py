# Birke (Stil-Test, Bild documentation/grafik/bilder/stiltest/tree_birch_concept.png).
# Leicht geschwungener weisser Stamm, bogenförmige Äste, daran hängende Blattkarten, Fernbild ab FAR_FROM.
#
# Ausführen: python tools/blender/build_models.py tree_birch --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Vector  # noqa: E402

NAME: str = "tree_birch"
AREA: str = "vegetation"

HEIGHT: float = 10.0
TRUNK_RADIUS: float = 0.17
BRANCHES: int = 13
BRANCH_START: float = 3.4       # unterster Ast
BRANCH_LENGTH: float = 2.7      # unten; oben kürzer
SPRAYS_PER_BRANCH: int = 5      # hängende Zweige pro Ast (je zwei gekreuzte Karten)
SPRAY_LENGTH: float = 1.75
FAR_FROM: float = 100.0
SEED: int = 8

TRUNK_PATH: list[tuple[float, float, float]] = [
    (0.0, 0.0, 0.0), (0.02, 0.0, 0.4), (0.10, 0.02, 1.8), (0.12, 0.05, 3.4),
    (-0.05, 0.02, 5.2), (-0.18, -0.04, 7.0), (-0.05, 0.0, 8.6), (0.05, 0.0, 9.5)]
TRUNK_SHAPE: list[float] = [1.75, 1.2, 1.0, 0.85, 0.65, 0.42, 0.2, 0.08]
CROWN_CENTER: Vector = Vector((0.0, 0.0, 6.0))
WHITE_BARK: tuple = (1.0, 1.0, 1.0)


def outward(point: Vector) -> Vector:
    away = point - CROWN_CENTER
    return (Vector((away.x * 0.4, away.y * 0.4, max(away.z, -1.0) * 0.18)) + Vector((0, 0, 0.75))).normalized()


def trunk_at(z: float) -> Vector:
    for low, high in zip(TRUNK_PATH, TRUNK_PATH[1:]):
        if z <= high[2]:
            return Vector(low).lerp(Vector(high), (z - low[2]) / (high[2] - low[2]))
    return Vector(TRUNK_PATH[-1])


def branch_point(start: Vector, direction: Vector, reach: float, s: float) -> Vector:
    """Punkt auf einem Ast (s = 0 am Stamm, 1 = Spitze): steigt zuerst und biegt dann nach aussen."""
    return start + direction * reach * s + Vector((0, 0, reach * (0.85 * s - 0.55 * s * s)))


def add_spray(part: ms.Part, top: Vector, size: float, shade: float, rng: random.Random) -> None:
    yaw = rng.uniform(0, math.pi)
    lean = Vector((top.x, top.y, 0.0)) * 0.05
    path = [top + Vector((0, 0, 0.12 * size)), top + lean - Vector((0, 0, 0.45 * size)),
            top + lean * 1.4 - Vector((0, 0, size))]
    for turn in (0.0, math.pi / 2):
        across = Vector((math.cos(yaw + turn), math.sin(yaw + turn), 0.0))
        ms.leaf_card(part, "birch", path, across, size * 1.05, outward, sway=(0.15, 0.95),
                     shade=(shade, shade * 0.88), from_top=True)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ms.tube(part, [Vector(p) for p in TRUNK_PATH], [TRUNK_RADIUS * s for s in TRUNK_SHAPE], 9, "bark_birch",
            tile=1.3, repeat=1, colors=[(0.33, 0.27, 0.22), (0.62, 0.56, 0.5)] + [WHITE_BARK] * 6,
            bumps=0.06, rng=rng)
    for i in range(BRANCHES):
        t = i / (BRANCHES - 1)
        angle = i * 2.4 + rng.uniform(-0.3, 0.3)
        direction = Vector((math.cos(angle), math.sin(angle), 0.0))
        # Kronenform: in der Mitte am breitesten, oben schmal.
        reach = BRANCH_LENGTH * (0.86 + 0.5 * t - 1.05 * t * t) * rng.uniform(0.88, 1.1)
        start = trunk_at(BRANCH_START + (HEIGHT - 1.4 - BRANCH_START) * t)
        path = [branch_point(start, direction, reach, s) for s in (0.0, 0.35, 0.7, 1.0)]
        ms.tube(part, path, [0.065 * (1 - 0.4 * t), 0.045, 0.028, 0.01], 5, "bark_birch", tile=1.3,
                colors=[(0.75, 0.7, 0.66), (0.5, 0.42, 0.36), (0.38, 0.3, 0.24), (0.36, 0.28, 0.2)])
        for k in range(SPRAYS_PER_BRANCH):
            s = 0.3 + 0.75 * k / (SPRAYS_PER_BRANCH - 1)
            shift = Vector((rng.uniform(-0.35, 0.35), rng.uniform(-0.35, 0.35), rng.uniform(0.0, 0.25)))
            add_spray(part, branch_point(start, direction, reach, s) + shift,
                      SPRAY_LENGTH * rng.uniform(0.8, 1.1) * (1 - 0.25 * t), 0.66 + 0.4 * min(s, 1.0), rng)
    for k in range(6):  # Wipfel
        angle = k / 6 * math.tau
        radius = 0.15 if k % 2 else 0.55
        add_spray(part, Vector((math.cos(angle) * radius, math.sin(angle) * radius, HEIGHT - 0.2 - radius * 0.7)),
                  1.35, 1.05, rng)
    near = part.build("Near")
    impostor.add_far_stage([near], NAME, width=7.6, height=HEIGHT, far_from=FAR_FROM)
    mx.export_model(NAME, AREA)


build()
