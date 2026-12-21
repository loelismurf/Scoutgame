# Hohe alte Fichte (Auftrag 3, Bild documentation/grafik/bilder/vegetation/tree_pine_tall_concept.png).
# Wie die Tanne, aber höher und schlanker, mit stark hängenden dunklen Ästen und Wurzelanläufen.
#
# Ausführen: python tools/blender/build_models.py tree_pine_tall --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402

NAME: str = "tree_pine_tall"
AREA: str = "vegetation"
FAR_FROM: float = 85.0         # ab hier zeigt das Spiel das Fernbild
SEED: int = 14

TREE = ps.Conifer(height=22.0, trunk_radius=0.42, crown_start=5.2, crown_radius=3.6, tiers=27, boughs_bottom=9, boughs_top=5,
                  droop=0.56, bark_color=(1.05, 0.98, 0.88), root_flare=1.5, shade=(0.40, 0.98), irregular=0.26, crowding=1.15, upright_from=0.55)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ps.conifer(part, TREE, rng)
    ps.roots(part, 0.5, 6, 0.9, "bark_fir", rng, color=(0.62, 0.72, 0.5))
    near = part.build("Near")
    impostor.add_far_stage([near], NAME, width=9.6, height=TREE.height, far_from=FAR_FROM)
    mx.export_model(NAME, AREA)


build()
