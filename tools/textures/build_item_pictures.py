# Sammelbild für Gegenstände, deren Oberfläche direkt aus dem Icon-Bild kommt (Fische, Karte, Postkarte, Gitarre …).
# Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_item_pictures.py
#
# Ergebnis: assets/textures/models/item_pictures.png mit 4 × 4 Feldern. Jedes Feld zeigt eine gerade gerückte Fläche.
# Die Reihenfolge der Felder (CELLS) benutzt auch tools/blender/lib/item_shapes.py.

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_icons as icons  # noqa: E402
import build_model_textures as mt  # noqa: E402

CELL: int = 512
PAD: int = 6                    # Rand im Feld, damit beim Verkleinern keine Nachbarn durchscheinen
# Feld → Bild und Ecken der Fläche (oben links, oben rechts, unten rechts, unten links) in einem Bild von 500 × 500.
# Ohne Ecken: Fisch, wird waagrecht gedreht und zugeschnitten.
CELLS: dict[str, tuple[str, list[tuple[float, float]] | None]] = {
    "fish_trout": ("fish_trout", None), "fish_perch": ("fish_perch", None), "fish_pike": ("fish_pike", None),
    "fish_whitefish": ("fish_whitefish", None), "fish_char": ("fish_char", None),
    "postkarte": ("postkarte", [(18, 133), (425, 82), (482, 342), (62, 409)]),
    "dankeskarte": ("dankeskarte", [(106, 91), (384, 134), (364, 458), (66, 400)]),
    "abzeichen": ("abzeichen", [(97, 0), (479, 81), (393, 480), (11, 399)]),
    "karte_a": ("karte", [(17, 190), (135, 125), (202, 378), (72, 441)]),
    "karte_b": ("karte", [(135, 125), (281, 130), (352, 366), (202, 378)]),
    "karte_c": ("karte", [(281, 130), (402, 55), (487, 278), (352, 366)]),
    "kompass": ("kompass", [(284, 30), (466, 114), (250, 471), (36, 349)]),
    "lagerbuch": ("lagerbuch", [(52, 108), (338, 38), (448, 332), (160, 434)]),
    "wimpel": ("wimpel", [(131, 86), (463, 86), (463, 376), (131, 376)]),
    "gitarre": ("gitarre", [(375, -82), (583, 134), (151, 551), (-57, 335)]),
    "kamera": ("kamera", [(56, 178), (447, 116), (445, 370), (60, 417)]),
}


def straighten(picture: np.ndarray, corners: list[tuple[float, float]]) -> np.ndarray:
    """Holt ein schräg gesehenes Viereck als ganzes Feld (perspektivisch entzerrt)."""
    size = CELL - 2 * PAD
    goal = [(0, 0), (1, 0), (1, 1), (0, 1)]
    rows, values = [], []
    for (u, v), (x, y) in zip(goal, corners):
        rows += [[u, v, 1, 0, 0, 0, -u * x, -v * x], [0, 0, 0, u, v, 1, -u * y, -v * y]]
        values += [x, y]
    h = np.append(np.linalg.solve(np.array(rows, dtype=float), np.array(values, dtype=float)), 1).reshape(3, 3)
    grid = (np.arange(size * 2) + 0.5) / (size * 2)
    u, v = np.meshgrid(grid, grid)
    x, y, w = (h[i, 0] * u + h[i, 1] * v + h[i, 2] for i in range(3))
    scale = picture.shape[0] / 500
    taken = mt.sample(picture, x / w * scale, y / w * scale)
    return taken.reshape(size, 2, size, 2, -1).mean(axis=(1, 3))


def fish(picture: np.ndarray) -> list[tuple[float, float]]:
    """Ecken eines Rechtecks um den Fisch, entlang seiner Längsachse (Kopf links)."""
    ys, xs = np.nonzero(picture[..., 3] > 0.4)
    points = np.stack([xs, ys], axis=1)[::7].astype(float) * 500 / picture.shape[0]
    middle = points.mean(axis=0)
    values, axes = np.linalg.eigh(np.cov((points - middle).T))
    along = axes[:, int(values.argmax())]
    along = along * math.copysign(1, along[0])
    down = np.array([-along[1], along[0]])
    a, b = (points - middle) @ along, (points - middle) @ down
    print(f"   Fisch: Länge zu Höhe {(a.max() - a.min()) / (b.max() - b.min()):.2f}")
    return [tuple(middle + along * s + down * t) for s, t in ((a.min(), b.min()), (a.max(), b.min()), (a.max(), b.max()), (a.min(), b.max()))]


def main() -> None:
    atlas = np.zeros((4 * CELL, 4 * CELL, 4), dtype=np.float32)
    for k, (cell, (name, corners)) in enumerate(CELLS.items()):
        picture = mt.load(mt.IMAGES / "gegenstaende" / f"{name}_icon.png")
        picture = icons.cut_white(picture[..., :3], name)
        picture = icons.retouch(picture, name)
        known = picture[..., 3] > 0.9
        picture[..., :3] = mt.fill(np.where(known[..., None], picture[..., :3], 0), known)      # keine weissen Ränder
        taken = straighten(picture, corners if corners is not None else fish(picture))
        y, x = (k // 4) * CELL, (k % 4) * CELL
        square = np.pad(taken, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")
        atlas[y:y + CELL, x:x + CELL] = square
    mt.save("item_pictures", atlas, has_alpha=True)


main()
