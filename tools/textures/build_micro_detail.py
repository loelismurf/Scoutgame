# Berechnet die feine Struktur, die Holz, Stein, Putz und Stoff in der Nähe zeigen. Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_micro_detail.py
#
# Ergebnis: assets/textures/models/micro_detail.png, kachelbar. Rot/Grün = Normale, Blau = Helligkeit; 0.5 = unverändert.
# Benutzt von assets/materials/surface.gdshader. Dort bestimmt «detail_repeat», ob Körner oder Fasern entstehen.

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_model_textures as mt  # noqa: E402

SIZE: int = 1024
OCTAVES: tuple[tuple[int, float], ...] = ((24, 0.5), (60, 0.7), (130, 0.8), (290, 0.7), (512, 0.5))   # Flecken pro Seite, Stärke


def noise(cells: int, rng: np.random.Generator) -> np.ndarray:
    grid = rng.uniform(-1, 1, (cells, cells))
    place = np.arange(SIZE) / SIZE * cells
    first = np.floor(place).astype(int)
    part = place - first
    part = part * part * (3 - 2 * part)
    rows = grid[first % cells] * (1 - part)[:, None] + grid[(first + 1) % cells] * part[:, None]
    return rows[:, first % cells] * (1 - part) + rows[:, (first + 1) % cells] * part


random = np.random.default_rng(41)
height = sum(strength * noise(cells, random) for cells, strength in OCTAVES)
pores = np.clip(noise(110, random) - 0.45, 0, 1) * 3.0          # einzelne kleine Löcher
height = height - pores
height = (height - height.mean()) / height.std()
slope_x = np.roll(height, -1, 1) - np.roll(height, 1, 1)
slope_y = np.roll(height, -1, 0) - np.roll(height, 1, 0)
picture = np.dstack([0.5 - slope_x * 0.16, 0.5 + slope_y * 0.16, 0.5 + height * 0.15])
mt.save("micro_detail", np.clip(picture, 0, 1).astype(np.float32))
