# Tanne (Stil-Test, Bild documentation/grafik/bilder/stiltest/tree_pine_concept.png).
# Stamm mit Rindentextur, Äste in Stockwerken als gebogene Blattkarten.
#
# Ausführen: python tools/blender/build_models.py tree_pine --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402

NAME: str = "tree_pine"
AREA: str = "vegetation"
FAR_FROM: float = 85.0         # ab hier zeigt das Spiel das Fernbild
SEED: int = 3

# crown_start: darunter kann man durchlaufen.
TREE = ps.Conifer(height=14.0, trunk_radius=0.27, crown_start=2.5, crown_radius=2.9, tiers=20, boughs_bottom=8, boughs_top=5, droop=0.50)


def build() -> None:
    mx.new_scene()
    part = ms.Part()
    ps.conifer(part, TREE, random.Random(SEED))
    near = part.build("Near")
    impostor.add_far_stage([near], NAME, width=7.4, height=TREE.height, far_from=FAR_FROM)
    mx.export_model(NAME, AREA)


build()
