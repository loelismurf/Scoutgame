# Zeichnet die Wanderkarte des Tannentals aus dem echten Gelände des Spiels: Höhenlinien, Schummerung, Wald, Bäche, See und Wege.
# Läuft IN Blender (wegen numpy); vorher tools/world/export_map_data.gd ausführen, wenn sich das Gelände geändert hat.
#
#   & "D:\\Programme\\Blender\\blender.exe" --background --factory-startup --python tools/textures/build_hiking_map.py
#
# Ergebnis: documentation/grafik/bilder/karten/wanderkarte.png (liest build_item_pictures.py)

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_model_textures as mt  # noqa: E402

FOLDER: Path = mt.IMAGES / "karten"
FINE: int = 3               # Bildpunkte pro Meter
STEP: float = 2.0           # Meter Höhe zwischen zwei Linien, jede fünfte ist dick
FOREST_EDGE: int = -12      # östliche Grenze des Waldgebiets (x in Metern); auf der Karte läuft sie unregelmässig aus
WEST: int = -380            # x der ersten Spalte (AREA in export_map_data.gd)
GRID: int = 100             # Meter zwischen den Gitterlinien
PAPER, GREEN, BLUE, BROWN = ((0.900, 0.880, 0.810), (0.600, 0.735, 0.470), (0.160, 0.420, 0.680), (0.560, 0.330, 0.160))


def line(distance: np.ndarray, width: float) -> np.ndarray:
    """Deckung einer Linie; distance und width in Bildpunkten."""
    return np.clip(width / 2 + 0.5 - np.abs(distance), 0, 1)


def soft(channel: np.ndarray, radius: int) -> np.ndarray:
    """Weichzeichner, der am Bildrand nicht auf die andere Seite greift."""
    room = 3 * radius
    return mt.blur(np.pad(channel, room, mode="edge"), radius)[room:-room, room:-room]


def paint(picture: np.ndarray, color: tuple, share: np.ndarray) -> None:
    picture += (np.array(color, np.float32) - picture) * share[..., None]


def main() -> None:
    data = mt.load(FOLDER / "tannental_gelaende.exr")[..., :3]
    wide = data.shape[1] // 2
    size = (wide * FINE, data.shape[0] * FINE)
    left, right = mt.resize(data[:, :wide], *size), mt.resize(data[:, wide:], *size)
    height, path, stream = left[..., 0], left[..., 1] * FINE, left[..., 2] * FINE
    forest, lake, square = right[..., 0], right[..., 1], right[..., 2]
    height = soft(height, 2 * FINE)
    east = np.arange(height.shape[1]) / FINE + WEST - FOREST_EDGE
    rng = np.random.default_rng(4)
    ragged = soft(np.repeat(np.repeat(rng.uniform(-1, 1, (height.shape[0] // 24 + 1, height.shape[1] // 24 + 1)), 24, 0), 24, 1)[:height.shape[0], :height.shape[1]].astype(np.float32), 9)
    forest = forest * (east[None, :] < -16 + 46 * ragged)
    slope_y, slope_x = np.gradient(height, 1 / FINE)
    steep = np.maximum(np.hypot(slope_x, slope_y), 1e-4)

    picture = np.ones((*height.shape, 3), np.float32) * np.array(PAPER, np.float32)
    wood = np.clip((soft(forest, FINE) - 0.45) * 8, 0, 1)
    paint(picture, GREEN, wood)
    paint(picture, (0.45, 0.60, 0.36), line((soft(forest, FINE) - 0.5) * 30, 2.2) * 0.7)
    light = (-slope_x * 0.75 - slope_y * 0.65) * 0.9            # Licht aus Nordwesten wie auf Landeskarten
    picture *= np.clip(1.0 + light, 0.55, 1.04)[..., None]
    water = np.clip((soft(lake, 2) - 0.45) * 8, 0, 1)
    for every, width, strong in ((1, 1.6, 0.62), (5, 3.4, 0.92)):
        step = STEP * every
        off = (height / step - np.round(height / step)) * step / steep * FINE
        paint(picture, BROWN, line(off, width) * strong * (steep > 0.012) * (1 - water))
    paint(picture, (0.56, 0.76, 0.89), water)
    paint(picture, BLUE, line((soft(lake, 2) - 0.5) * 12, 4.0))
    paint(picture, (0.90, 0.88, 0.84), np.clip(square, 0, 1))
    paint(picture, BLUE, np.clip(-0.2 * FINE - stream, 0, 1) * (1 - water))
    land = 1 - water
    paint(picture, (0.16, 0.14, 0.13), np.clip(3.2 - path, 0, 1) * land)            # Weg: heller Kern mit schwarzem Rand
    paint(picture, (0.985, 0.965, 0.900), np.clip(0.6 - path, 0, 1) * land)
    rows, columns = np.mgrid[0:height.shape[0], 0:height.shape[1]]
    paint(picture, (0.25, 0.27, 0.30), np.maximum(columns % (GRID * FINE) < 1, rows % (GRID * FINE) < 1) * 0.35)

    edge = 34                                                   # weisser Rand mit Rahmen
    frame = np.ones((height.shape[0] + 2 * edge, height.shape[1] + 2 * edge, 3), np.float32) * np.array((0.90, 0.89, 0.84), np.float32)
    frame[edge - 4:-edge + 4, edge - 4:-edge + 4] = (0.15, 0.15, 0.16)
    frame[edge:-edge, edge:-edge] = picture
    mt.TARGET, before = FOLDER, mt.TARGET
    try:
        mt.write_import_settings = lambda *_: None              # nur Vorlage, kein Spielinhalt
        mt.save("wanderkarte", np.clip(frame, 0, 1))
    finally:
        mt.TARGET = before


main()
