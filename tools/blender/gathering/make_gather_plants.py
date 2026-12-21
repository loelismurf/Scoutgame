# Beerenstrauch, Brennnesseln und Kräuter (Auftrag 4, Bild documentation/grafik/bilder/sammeln/gather_<name>_concept.png).
# Gemalte Ansichten auf gekreuzten Karten, voll und abgesammelt.
#
# Objekte jeder Sammelstelle (scripts/world/gather_point.gd schaltet sie um):
#   Full      nur sichtbar, wenn es etwas zu sammeln gibt
#   Depleted  nur sichtbar, wenn abgesammelt ist
#   Base      immer sichtbar
#
# Ausführen: python tools/blender/build_models.py gather_plants --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402

AREA: str = "gathering"
SEED: int = 4
SINK: float = 0.05          # Anteil der Kartengrösse, der im Boden steckt



class State:
    """Ein Zustand: Atlas-Felder, Kantenlänge eines Feldes in Metern, Anzahl Karten und ihre Streuung um die Mitte (Meter).
    spread 0 = Kreuz um den Stamm (Strauch); grösser = Karten über eine Fläche verteilt (Nesseln, Kräuter)."""

    def __init__(self, cells: list[str], side: float, cards: int, spread: float, sway: float) -> None:
        self.cells, self.side, self.cards, self.spread, self.sway = cells, side, cards, spread, sway


PLANTS: dict[str, dict[str, State]] = {
    "gather_beerenstrauch": {"Full": State(["berries_full_a", "berries_full_b"], 1.50, 4, 0.07, 0.35),
                             "Depleted": State(["berries_empty_a", "berries_empty_b"], 1.50, 4, 0.07, 0.35)},
    "gather_brennnesseln": {"Full": State(["nettles_full"], 1.35, 8, 0.30, 0.5),
                            "Depleted": State(["nettles_cut"], 0.60, 15, 0.46, 0.1)},
    "gather_herbs": {"Full": State(["herbs_full"], 0.50, 8, 0.17, 0.4),
                     "Depleted": State(["herbs_cut"], 0.34, 11, 0.21, 0.15)},
}


def add_state(name: str, state: State) -> None:
    rng = random.Random(SEED)       # gleiche Karten in beiden Zuständen: Der Strauch springt beim Sammeln nicht
    part = ms.Part()
    for k in range(state.cards):
        place = ps.around(k * 2.39996 + rng.uniform(-0.4, 0.4)) * state.spread * math.sqrt(k / (state.cards - 1))
        turn = k / state.cards * math.pi + rng.uniform(-0.2, 0.2)
        ps.crossed(part, [state.cells[k % len(state.cells)]], 1, state.side * rng.uniform(0.94, 1.06), SINK * state.side, state.sway,
                   turn=turn, at=place, bend=0.08)
    part.build(name)


for model, states in PLANTS.items():
    mx.new_scene()
    for state_name, state in states.items():
        add_state(state_name, state)
    mx.export_model(model, AREA)
