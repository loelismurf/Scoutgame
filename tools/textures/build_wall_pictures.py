# Bilder für die Wand und die Bilderbücher im Pfadiheim: «Fotos» aus dem Spiel selbst (E-120). Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_wall_pictures.py
#
# Vorlagen in documentation/grafik/bilder/wandbilder/: aufgenommen mit tests/visual_tour.tscn -- --nur=wandbilder --grafik=max
# --groesse=1440x1008, die Eule mit build_owl_picture.py. «karte» ist die gemalte Talkarte.
# Ergebnis: assets/textures/models/wall_pictures.jpg, Felder in der Reihenfolge von WALL_PICTURES (tools/blender/lib/atlas_cells.py).

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender" / "lib"))
import build_model_textures as mt  # noqa: E402
from atlas_cells import WALL_PICTURES, WALL_PICTURES_GRID, WALL_PICTURES_PAD  # noqa: E402

CELL: tuple[int, int] = (680, 488)
FINE: int = 2
BRIGHTER: dict[str, float] = {"wald": 0.72, "eule": 0.85}         # Gamma für dunkle Vorlagen


def picture_of(name: str, width: int, height: int) -> np.ndarray:
    if name == "karte":
        picture = mt.load(mt.IMAGES / "2d" / "valley_map_2d.png")[150:, :, :3]
        wide = min(picture.shape[1], round(picture.shape[0] * width / height))
        left = (picture.shape[1] - wide) // 2
        picture = mt.grade(picture[:, left:left + wide], 0.55, (1.02, 0.95, 0.80), 0.9)       # vergilbt
    else:
        picture = mt.load(mt.IMAGES / "wandbilder" / f"{name}.jpg")[..., :3]
        picture = mt.grade(picture, 1.05, (1.0, 0.98, 0.95), 1.04)                             # wie ein Abzug auf Papier
    if name in BRIGHTER:
        picture = np.clip(picture, 0, 1) ** BRIGHTER[name]
    return mt.resize(picture, width * FINE, height * FINE).reshape(height, FINE, width, FINE, 3).mean(axis=(1, 3))


columns, rows = WALL_PICTURES_GRID
inner = (CELL[0] - 2 * WALL_PICTURES_PAD, CELL[1] - 2 * WALL_PICTURES_PAD)
atlas = np.ones((rows * CELL[1], columns * CELL[0], 3), np.float32) * 0.5
for k, name in enumerate(WALL_PICTURES):
    y, x = k // columns * CELL[1], k % columns * CELL[0]
    pad = (WALL_PICTURES_PAD, WALL_PICTURES_PAD)
    atlas[y:y + CELL[1], x:x + CELL[0]] = np.pad(picture_of(name, *inner), (pad, pad, (0, 0)), mode="edge")
mt.save("wall_pictures", atlas, is_jpeg=True)
