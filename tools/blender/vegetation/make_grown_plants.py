# Büsche, Blumen, Schilf, Springkraut und Seerosen aus einzelnen Blättern und Blüten (E-119), für die Profile Hoch, Ultra und Max.
# Die Baupläne stehen in lib/grown_plants.py, die Teile in lib/plant_growth.py. data/world/nature_scans.tres setzt sie an die Stelle der einfachen Kartenmodelle (make_card_plants.py, make_water_lily.py).
#
# Ausführen: blender --background --factory-startup --python tools/blender/vegetation/make_grown_plants.py -- [Name] …

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402
import plant_growth as pg  # noqa: E402
from grown_plants import alpine, balsam, blackberry, blackberry_cut, lily, meadow, reeds  # noqa: E402

AREA: str = "scans"

# Name → (Funktion, Höhe, Startzahl, Stufen, Wind, Radius fürs Licht)
PLANTS: dict[str, tuple] = {
    "grown_bush_blackberry": (blackberry, 1.15, 3, pg.BUSH_STAGES, 0.4, 0.9),
    "grown_bush_blackberry_cut": (blackberry_cut, 0.25, 5, pg.FLOWER_STAGES, 0.1, 0.45),
    "grown_flowers_meadow": (meadow, 0.40, 7, pg.FLOWER_STAGES, 0.45, 0.25),
    "grown_flowers_alpine": (alpine, 0.28, 9, pg.FLOWER_STAGES, 0.15, 0.24),
    "grown_reeds": (reeds, 1.70, 11, pg.BUSH_STAGES, 0.9, 0.35),
    "grown_neophyte_balsam": (balsam, 1.40, 13, pg.BUSH_STAGES, 0.6, 0.30),
    "grown_water_lily": (lily, 0.10, 15, pg.FLOWER_STAGES, 0.04, 0.6),
}


def build(name: str) -> None:
    plant, height, seed, stages, sway, reach = PLANTS[name]
    mx.new_scene()
    pg.build_stages(seed, height, plant, stages, sway=sway, reach=reach)
    mx.export_model(name, AREA, lods=False)


names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for plant_name in names or PLANTS:
    build(plant_name)
