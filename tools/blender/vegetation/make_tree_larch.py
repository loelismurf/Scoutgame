# Lärche (Auftrag 3, Bild documentation/grafik/bilder/vegetation/tree_larch_concept.png).
# Lockerer Bergbaum mit hellgrünen Nadeln, rötlicher Rinde und leicht geschwungenem Stamm.
#
# Ausführen: python tools/blender/build_models.py tree_larch --import

import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402

NAME: str = "tree_larch"
AREA: str = "vegetation"
FAR_FROM: float = 85.0         # ab hier zeigt das Spiel das Fernbild
SEED: int = 9

TREE = ps.Conifer(height=18.0, trunk_radius=0.30, crown_start=4.0, crown_radius=2.9, tiers=19, boughs_bottom=6, boughs_top=4,
                  droop=0.34, cell="larch", bark_color=(1.55, 1.05, 0.85), shade=(0.62, 1.08), irregular=0.34, lean=0.45, crowding=1.25, upright_from=0.0)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    ps.conifer(part, TREE, rng)
    ps.roots(part, 0.36, 5, 0.6, "bark_fir", rng, color=(1.2, 1.0, 0.75), height=0.4)
    near = part.build("Near")
    impostor.add_far_stage([near], NAME, width=8.4, height=TREE.height, far_from=FAR_FROM)
    mx.export_model(NAME, AREA)


build()
