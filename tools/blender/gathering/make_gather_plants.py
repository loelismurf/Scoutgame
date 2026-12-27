# Beerenstrauch, Brennnesseln und Kräuter, voll und abgesammelt: gewachsen aus einzelnen Blättern, Blüten und Beeren (E-119).
# Die Baupläne stehen in lib/grown_plants.py.
#
# Objekte jeder Sammelstelle (scripts/world/gather_point.gd schaltet sie um):
#   Full      nur sichtbar, wenn es etwas zu sammeln gibt
#   Depleted  nur sichtbar, wenn abgesammelt ist
#   Base      immer sichtbar
#
# Ausführen: python tools/blender/build_models.py gather_plants --import

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import grown_plants as gr  # noqa: E402
import model_export as mx  # noqa: E402
import plant_growth as pg  # noqa: E402

AREA: str = "gathering"
SEED: int = 4               # gleiche Startzahl in beiden Zuständen: Der Strauch springt beim Sammeln nicht


# Modell → Zustand → (Bauplan, Höhe in Metern, Wind, Radius fürs Licht)
PLANTS: dict[str, dict[str, tuple]] = {
    "gather_beerenstrauch": {"Full": (lambda g: gr.berry_bush(g, True), 1.15, 0.3, 0.65), "Depleted": (lambda g: gr.berry_bush(g, False), 1.15, 0.3, 0.65)},
    "gather_brennnesseln": {"Full": (gr.nettles, 1.05, 0.5, 0.42), "Depleted": (lambda g: gr.cut_stalks(g, 26, 0.36), 0.18, 0.1, 0.42)},
    "gather_herbs": {"Full": (gr.herbs, 0.38, 0.4, 0.25), "Depleted": (lambda g: gr.stubble(g, 70, 0.23), 0.12, 0.1, 0.25)},
}

for model, states in PLANTS.items():
    mx.new_scene()
    for state, (plant, height, sway, reach) in states.items():
        grower = pg.Grower(SEED, height, sway=sway, reach=reach)
        plant(grower)
        grower.part.build(state)
    mx.export_model(model, AREA, lods=False)        # Godots vereinfachte Stufen reissen Löcher in einzelne Blätter
