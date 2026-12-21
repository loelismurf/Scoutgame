# Macht aus einem Konzeptblatt (Figur von vorn, grauer Hintergrund) die Textur einer Figur.
# Läuft IN Blender:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_character_texture.py
#
# Ergebnis: assets/textures/models/char_scout_teen.png, 2048 × 1024:
#   linke Hälfte   Vorderseite: das gemalte Bild, Halstuch entfernt (das ist ein eigenes, färbbares Modellteil),
#                  Hintergrund mit den Randfarben gefüllt, damit an den Kanten kein Grau durchscheint
#   rechte Hälfte  Rückseite: gleiche Umrisse, aber Haare statt Gesicht und Hemd ohne Taschen und Knöpfe
#   Ecken links    vier Stoffmuster (PATCHES) für Rucksack, Haarsträhnen, Riemen
# Das Modellskript tools/blender/characters/make_char_scout_teen.py legt die Textur von vorn auf den Körper.

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_model_textures as mt  # noqa: E402

NAME: str = "char_scout_teen"
CONCEPT: Path = mt.IMAGES / "stiltest" / "char_scout_teen_concept.png"
SIZE: int = 1024

# Stoffmuster: Name → (Ausschnitt im Konzeptblatt, Ecke in der Textur). Jedes Muster ist PATCH_SIZE gross.
PATCH_SIZE: int = 200
PATCHES: dict[str, tuple[tuple[int, int, int, int], tuple[int, int]]] = {
    "hair": ((480, 40, 545, 72), (20, 20)),
    "shirt": ((440, 360, 510, 445), (804, 20)),
    "cloth": ((426, 520, 490, 640), (20, 804)),
    "leather": ((374, 930, 428, 966), (804, 804)),
}


def grow(mask: np.ndarray, steps: int, limit: np.ndarray | None = None) -> np.ndarray:
    """Vergrössert eine Fläche um «steps» Pixel, höchstens bis zur Fläche «limit»."""
    for _ in range(steps):
        wider = mask.copy()
        wider[1:] |= mask[:-1]
        wider[:-1] |= mask[1:]
        wider[:, 1:] |= mask[:, :-1]
        wider[:, :-1] |= mask[:, 1:]
        if limit is not None:
            wider &= limit
        if wider.sum() == mask.sum():
            break
        mask = wider
    return mask


def fill(rgb: np.ndarray, known: np.ndarray) -> np.ndarray:
    """Füllt unbekannte Pixel mit den Farben der Umgebung (immer gröbere Verkleinerungen des Bildes)."""
    weight = known.astype(np.float32)[..., None]
    if min(rgb.shape[:2]) <= 2:
        mean = (rgb * weight).sum(axis=(0, 1)) / max(weight.sum(), 1e-4)
        return rgb * weight + mean * (1 - weight)
    height, width = rgb.shape[0] // 2, rgb.shape[1] // 2
    blocks = (rgb * weight).reshape(height, 2, width, 2, 3).sum(axis=(1, 3))
    count = weight.reshape(height, 2, width, 2, 1).sum(axis=(1, 3))
    small = fill(blocks / np.maximum(count, 1e-4), count[..., 0] > 0)
    return rgb * weight + mt.resize(small, rgb.shape[1], rgb.shape[0]) * (1 - weight)


def noise(height: int, width: int, cell_y: int, cell_x: int, seed: int) -> np.ndarray:
    """Weiches Rauschen −1 bis 1 mit Flecken von ungefähr cell_y × cell_x Pixeln."""
    grid = np.random.default_rng(seed).uniform(-1, 1, (height // cell_y + 3, width // cell_x + 3, 1))
    return mt.resize(grid.astype(np.float32), width, height)[..., 0]


def fabric(image: np.ndarray, box: tuple[int, int, int, int], height: int, width: int) -> np.ndarray:
    """Stoff oder Leder: mittlere Farbe des Ausschnitts, feine Struktur und schwache weiche Falten."""
    x0, y0, x1, y1 = box
    color = np.median(image[y0:y1, x0:x1].reshape(-1, 3), axis=0)
    value = 1.0 + 0.05 * noise(height, width, 2, 2, 1) + 0.05 * noise(height, width, 7, 5, 2) \
        + 0.10 * noise(height, width, 60, 28, 3)
    return color * value[..., None]


def strands(image: np.ndarray, box: tuple[int, int, int, int], height: int, width: int) -> np.ndarray:
    """Haare: senkrechte Strähnen zwischen der dunklen und der hellen Haarfarbe des Ausschnitts."""
    x0, y0, x1, y1 = box
    pixels = image[y0:y1, x0:x1].reshape(-1, 3)
    order = np.argsort(mt.luminance(pixels))
    quarter = len(order) // 4
    dark, bright = pixels[order[:quarter]].mean(axis=0), pixels[order[-quarter:]].mean(axis=0)
    value = 0.5 + 0.45 * noise(height, width, 70, 9, 4) + 0.35 * noise(height, width, 50, 3, 5)
    return dark + (bright - dark) * np.clip(value, 0, 1.15)[..., None]


def main() -> None:
    concept = mt.load(CONCEPT)[..., :3]
    background = concept[4:40, 4:200].mean(axis=(0, 1))
    similar = np.abs(concept - background).max(axis=2) < 0.075
    border = np.zeros_like(similar)
    border[0], border[-1], border[:, 0], border[:, -1] = True, True, True, True
    figure = ~grow(grow(border & similar, 3000, similar), 5)

    # Vorderseite ohne Halstuch: blaue Pixel und den Knoten herausnehmen und aus der Umgebung füllen.
    rows, columns = np.mgrid[0:SIZE, 0:SIZE]
    tie = (concept[..., 2] > concept[..., 0] - 0.02) & (rows > 165) & (rows < 385) & (columns > 420) & (columns < 600)
    tie |= (rows > 240) & (rows < 275) & (columns > 505) & (columns < 545)
    front = fill(concept, figure & ~grow(tie, 6))

    # Rückseite: Hemd und Haare aus Mustern, sonst wie vorn.
    back = front.copy()
    shade = 1.0 - 0.22 * np.clip(np.abs(columns - 513) / 95.0, 0, 1) ** 2
    shirt = fabric(concept, PATCHES["shirt"][0], SIZE, SIZE) * shade[..., None]
    hair = strands(concept, PATCHES["hair"][0], SIZE, SIZE) * (1.0 - 0.3 * np.clip((rows - 60) / 120.0, 0, 1))[..., None]
    torso = (rows > 192) & (rows < 482) & (columns > 418) & (columns < 610)
    head = (rows < 168) & (columns > 380) & (columns < 650)
    back = np.where(torso[..., None], shirt, back)
    back = np.where(head[..., None], hair, back)

    for name, (box, (x, y)) in PATCHES.items():
        make = strands if name == "hair" else fabric
        front[y:y + PATCH_SIZE, x:x + PATCH_SIZE] = make(concept, box, PATCH_SIZE, PATCH_SIZE)
    mt.save(NAME, np.hstack([front, back]))


main()
