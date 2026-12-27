# Sammelbild für Gegenstände mit viel Zeichnung: Fische, Karte, Kompass und Gitarre sind gerechnet (item_drawings.py, E-120), Lagerbuch,
# Wimpel, Abzeichen und Dankeskarte kommen aus dem Konzeptbild.
# Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_item_pictures.py
#
# Ergebnis: assets/textures/models/item_pictures.png mit 4 × 4 Feldern. Jedes Feld zeigt eine gerade gerückte Fläche.
# Die Reihenfolge der Felder (CELLS) benutzt auch tools/blender/lib/item_shapes.py.

import sys
from collections.abc import Callable
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_icons as icons  # noqa: E402
import build_model_textures as mt  # noqa: E402
import item_drawings as drawings  # noqa: E402

CELL: int = 512
PAD: int = 6                    # Rand im Feld, damit beim Verkleinern keine Nachbarn durchscheinen
# Felder, 4 pro Reihe. Entweder ein Ausschnitt aus einem Konzeptbild von 500 × 500 (Name, Ecken oben links, oben rechts, unten rechts,
# unten links), eine Funktion aus item_drawings.py (E-120) oder ein Stück der Wanderkarte (Anteil von links bis rechts).
Cell = tuple[str, list[tuple[float, float]]] | Callable[[int], np.ndarray]


def fish(name: str) -> Callable[[int], np.ndarray]:
    return lambda size: drawings.fish(name, size)


def hiking_map(begin: float, end: float) -> Callable[[int], np.ndarray]:
    def cut(size: int) -> np.ndarray:
        picture = mt.load(mt.IMAGES / "karten" / "wanderkarte.png")
        width = picture.shape[1]
        return smooth_size(picture[:, int(width * begin):int(width * end)], size, size)
    return cut


def postcard(size: int) -> np.ndarray:
    """Ansichtskarte: Foto von der Alp mit weissem Rand."""
    card = np.ones((size, size, 4), np.float32) * np.array([0.95, 0.94, 0.90, 1], np.float32)
    edge_x, edge_y = round(size * 0.035), round(size * 0.05)
    card[edge_y:-edge_y, edge_x:-edge_x] = smooth_size(mt.load(mt.IMAGES / "wandbilder" / "berge.jpg"), size - 2 * edge_x, size - 2 * edge_y)
    return card


CELLS: dict[str, Cell] = {
    "fish_trout": fish("fish_trout"), "fish_perch": fish("fish_perch"), "fish_pike": fish("fish_pike"), "fish_whitefish": fish("fish_whitefish"), "fish_char": fish("fish_char"),
    "postkarte": postcard,
    "dankeskarte": ("dankeskarte", [(106, 91), (384, 134), (364, 458), (66, 400)]),
    "abzeichen": ("abzeichen", [(97, 0), (479, 81), (393, 480), (11, 399)]),
    "karte_a": hiking_map(0, 1 / 3), "karte_b": hiking_map(1 / 3, 2 / 3), "karte_c": hiking_map(2 / 3, 1),
    "kompass": drawings.compass,
    "lagerbuch": ("lagerbuch", [(52, 108), (338, 38), (448, 332), (160, 434)]),
    "wimpel": ("wimpel", [(131, 86), (463, 86), (463, 376), (131, 376)]),
    "gitarre": drawings.guitar_top, "holz_dunkel": drawings.dark_wood,
}


def smooth_size(picture: np.ndarray, width: int, height: int) -> np.ndarray:
    """Verkleinert mit Mittelwert, damit feine Linien nicht zerfallen."""
    return mt.resize(picture, width * 3, height * 3).reshape(height, 3, width, 3, -1).mean(axis=(1, 3))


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


def place(atlas: np.ndarray, k: int, taken: np.ndarray) -> None:
    y, x = (k // 4) * CELL, (k % 4) * CELL
    atlas[y:y + CELL, x:x + CELL] = np.pad(taken, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")


def main() -> None:
    atlas = np.zeros((4 * CELL, 4 * CELL, 4), dtype=np.float32)
    for k, source in enumerate(CELLS.values()):
        if callable(source):
            place(atlas, k, source(CELL - 2 * PAD))
            continue
        name, corners = source
        picture = mt.load(mt.IMAGES / "gegenstaende" / f"{name}_icon.png")
        picture = icons.cut_white(picture[..., :3], name)
        picture = icons.retouch(picture, name)
        known = picture[..., 3] > 0.9
        picture[..., :3] = mt.fill(np.where(known[..., None], picture[..., :3], 0), known)      # keine weissen Ränder
        place(atlas, k, straighten(picture, corners))
    mt.save("item_pictures", atlas, has_alpha=True)


main()
