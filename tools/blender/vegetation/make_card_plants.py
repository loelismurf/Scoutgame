# Pflanzen aus gekreuzten Karten: Büsche, Blumen, Schilf, Springkraut (Auftrag 3, Bild documentation/grafik/bilder/vegetation/<name>_concept.png).
# Eine Tabelle für alle: Neue Pflanze = Feld in atlas_cells.py + Zeile in PLANTS.
#
# Ausführen: python tools/blender/build_models.py card_plants --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402

AREA: str = "vegetation"
SEED: int = 8
SINK: float = 0.07          # Anteil der Höhe, der im Boden steckt (keine Lücke auf Hängen, Erdrand verdeckt)


class Plant:
    """cells: gemalte Ansichten im Atlas; side: Kantenlänge eines Atlas-Feldes in Metern (≈ Höhe der Pflanze);
    cards: Anzahl gekreuzter Karten; sway: Wind."""

    def __init__(self, cells: list[str], side: float, cards: int, sway: float) -> None:
        self.cells, self.side, self.cards, self.sway = cells, side, cards, sway


PLANTS: dict[str, Plant] = {
    "bush_round": Plant(["round_a", "round_b"], 1.35, 4, 0.35),
    "bush_hazel": Plant(["hazel_a", "hazel_b"], 3.2, 5, 0.6),
    "bush_blackberry": Plant(["blackberry_a", "blackberry_b"], 1.85, 4, 0.4),
    "bush_blackberry_cut": Plant(["blackberry_cut"], 1.3, 3, 0.15),
    "grass_tuft_dry": Plant(["dry_a", "dry_b"], 0.56, 3, 0.8),
    "flowers_meadow": Plant(["meadow_a", "meadow_b"], 0.58, 3, 0.5),
    "flowers_alpine": Plant(["alpine_a", "alpine_b"], 0.40, 3, 0.25),
    "reeds": Plant(["reeds_a", "reeds_b"], 1.70, 4, 0.9),
    "neophyte_balsam": Plant(["balsam_a", "balsam_b"], 1.58, 3, 0.6),
}


def build(name: str, plant: Plant) -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    part = ms.Part()
    # Karten leicht aus der Mitte versetzt: So sieht man von oben kein exaktes Kreuz.
    for k in range(plant.cards):
        shift = ps.around(rng.uniform(0, math.tau)) * plant.side * 0.05
        ps.crossed(part, [plant.cells[k % len(plant.cells)]], 1, plant.side * rng.uniform(0.97, 1.08), SINK * plant.side, plant.sway,
                   turn=k / plant.cards * math.pi, at=shift, bend=0.10, painted=True)
    part.build(name.title().replace("_", ""))
    mx.export_model(name, AREA)


for plant_name, settings in PLANTS.items():
    build(plant_name, settings)
