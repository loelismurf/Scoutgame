# Tanne (Stil-Test, Bild documentation/grafik/bilder/stiltest/tree_pine_concept.png).
# Stamm mit Rindentextur, Äste in Stockwerken als gebogene Blattkarten, Fernbild ab FAR_FROM Metern.
#
# Ausführen: python tools/blender/build_models.py tree_pine --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Vector  # noqa: E402

NAME: str = "tree_pine"
AREA: str = "vegetation"

HEIGHT: float = 14.0            # Meter
TRUNK_RADIUS: float = 0.27      # auf Brusthöhe
ROOT_FLARE: float = 1.7         # so viel dicker ist der Stamm am Boden
CROWN_START: float = 2.5        # unterste Äste (darunter kann man durchlaufen)
CROWN_RADIUS: float = 2.9       # Länge der untersten Äste
TIERS: int = 20                 # Stockwerke
BOUGHS_BOTTOM: int = 8          # Äste im untersten Stockwerk
BOUGHS_TOP: int = 5
DROOP: float = 0.50             # wie stark die Äste hängen
FAR_FROM: float = 100.0         # ab hier zeigt das Spiel das Fernbild
SEED: int = 3

LIGHT: tuple = (1.0, 1.0, 1.0)


def outward(point: Vector) -> Vector:
    return (Vector((point.x, point.y, 0.0)) * 0.55 + Vector((0, 0, 0.75))).normalized()


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    heights = [0.0, 0.35, 1.2, 4.0, 8.0, HEIGHT - 0.6]
    radii = [TRUNK_RADIUS * f for f in (ROOT_FLARE, 1.15, 1.0, 0.78, 0.36, 0.06)]
    ms.tube(part, [Vector((0, 0, z)) for z in heights], radii, 9, "bark_fir", tile=1.6, repeat=2,
            colors=[(0.7, 0.7, 0.65), LIGHT, LIGHT, (0.8, 0.8, 0.8), (0.6, 0.6, 0.6), (0.6, 0.6, 0.6)],
            bumps=0.08, rng=rng)
    turn = 0.0
    for tier in range(TIERS):
        t = tier / (TIERS - 1)
        z = CROWN_START + (HEIGHT - 1.0 - CROWN_START) * t ** 0.92
        length = CROWN_RADIUS * (1.0 - t) ** 0.85 + 0.62
        count = round(BOUGHS_BOTTOM + (BOUGHS_TOP - BOUGHS_BOTTOM) * t)
        turn += 0.7
        for k in range(count):
            angle = turn + (k + rng.uniform(-0.22, 0.22)) / count * math.tau
            direction = Vector((math.cos(angle), math.sin(angle), 0.0))
            reach = length * rng.uniform(0.82, 1.12)
            path = []
            for s in (0.0, 0.4, 0.75, 1.0):
                rise = reach * (0.16 * s + 0.45 * t * s - DROOP * s * s)  # oben zeigen die Äste aufwärts
                path.append(direction * reach * s + Vector((0, 0, z + rise)))
            ms.leaf_card(part, "fir", path, direction.cross(Vector((0, 0, 1))), reach * (0.95 + 0.35 * t), outward,
                         sway=(0.0, 0.25 + 0.5 * t), shade=(0.50, 1.12), fold=reach * 0.09)
    for angle in (0.0, math.pi / 2):  # Spitze: zwei gekreuzte Zweige
        across = Vector((math.cos(angle), math.sin(angle), 0))
        ms.leaf_card(part, "fir", [Vector((0, 0, HEIGHT - 2.0)), Vector((0, 0, HEIGHT))], across, 1.0, outward,
                     sway=(0.6, 0.9), shade=(0.8, 1.1))
    near = part.build("Near")
    impostor.add_far_stage([near], NAME, width=7.4, height=HEIGHT, far_from=FAR_FROM)
    mx.export_model(NAME, AREA)


build()
