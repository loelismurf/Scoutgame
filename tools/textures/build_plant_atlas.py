# Baut den Pflanzen-Atlas (Auftrag 3) den Sammelstellen-Atlas (Auftrag 4) und den Schmuck-Atlas (Auftrag 5) aus den Konzeptblättern. Läuft IN Blender:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_plant_atlas.py
#
# Ergebnis in assets/textures/models/: plants_atlas.png (8 × 4 Felder zu 512 px) und gathering_atlas.png (4 × 2 Felder), decor_atlas.png (1 Feld).
#   VIEWS   gemalte Ansichten (Büsche, Blumen, Schilf …): aus dem Konzeptblatt ausgeschnitten, Hintergrund durchsichtig
#   Zweige  Buche, Ahorn und Lärche: viele kleine Zweige zu einem grossen Büschel zusammengesetzt (je 2 × 2 Felder)
# Welches Feld welchen Namen hat, steht nur in tools/blender/lib/atlas_cells.py.

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender" / "lib"))
import build_model_textures as mt  # noqa: E402
from atlas_cells import CELL, SHEETS  # noqa: E402

VEGETATION: Path = mt.IMAGES / "vegetation"
MARGIN: int = 10          # freier Rand pro Feld, damit in der Ferne nichts vom Nachbarfeld durchscheint

# Name → (Konzeptblatt, Ausschnitt (x0, y0, x1, y1), Sättigung, Farbfaktor)
SOFT: tuple = (0.88, 0.92, 0.86)
VIEWS: dict[str, tuple[str, tuple[int, int, int, int], float, tuple]] = {
    "blackberry_a": ("bush_blackberry", (20, 0, 775, 652), 0.85, SOFT),
    "blackberry_b": ("bush_blackberry", (820, 0, 1515, 652), 0.85, SOFT),
    "blackberry_cut": ("bush_blackberry", (120, 690, 690, 985), 0.85, SOFT),
    "hazel_a": ("bush_hazel", (10, 215, 445, 695), 0.85, SOFT),
    "hazel_b": ("bush_hazel", (715, 215, 1130, 695), 0.85, SOFT),
    "round_a": ("bush_round", (5, 250, 412, 690), 0.85, SOFT),
    "round_b": ("bush_round", (770, 250, 1150, 690), 0.85, SOFT),
    "meadow_a": ("flowers_meadow", (40, 0, 700, 478), 0.92, (0.95, 0.95, 0.95)),
    "meadow_b": ("flowers_meadow", (60, 480, 710, 995), 0.92, (0.95, 0.95, 0.95)),
    "alpine_a": ("flowers_alpine", (100, 0, 695, 488), 0.92, (0.95, 0.95, 0.95)),
    "alpine_b": ("flowers_alpine", (835, 500, 1405, 995), 0.92, (0.95, 0.95, 0.95)),
    "dry_a": ("grass_tuft_dry", (20, 190, 468, 775), 0.80, (0.95, 0.95, 0.90)),
    "dry_b": ("grass_tuft_dry", (755, 190, 1160, 775), 0.80, (0.95, 0.95, 0.90)),
    "reeds_a": ("reeds", (20, 140, 430, 845), 0.85, SOFT),
    "reeds_b": ("reeds", (740, 140, 1135, 845), 0.85, SOFT),
    "balsam_a": ("neophyte_balsam", (5, 40, 470, 960), 0.90, (0.93, 0.93, 0.93)),
    "balsam_b": ("neophyte_balsam", (755, 40, 1190, 960), 0.90, (0.93, 0.93, 0.93)),
    "lily_top": ("water_lily", (790, 550, 1530, 955), 0.90, (0.90, 0.92, 0.88)),
    "lily_flower": ("water_lily", (1160, 170, 1405, 294), 0.95, (0.97, 0.97, 0.97)),
    "mushroom": ("mushroom_cluster", (15, 265, 392, 715), 0.92, (0.95, 0.95, 0.95)),
}

# Sammelstellen: gleich aufgebaut, Konzeptblätter in bilder/sammeln/
GATHERING_VIEWS: dict[str, tuple[str, tuple[int, int, int, int], float, tuple]] = {
    "berries_full_a": ("gather_beerenstrauch", (100, 0, 730, 498), 0.90, SOFT),
    "berries_full_b": ("gather_beerenstrauch", (100, 508, 730, 1010), 0.90, SOFT),
    "berries_empty_a": ("gather_beerenstrauch", (815, 0, 1440, 498), 0.90, SOFT),
    "berries_empty_b": ("gather_beerenstrauch", (815, 508, 1440, 1010), 0.90, SOFT),
    "nettles_full": ("gather_brennnesseln", (30, 15, 775, 462), 0.80, SOFT),
    "nettles_cut": ("gather_brennnesseln", (800, 300, 1510, 462), 0.80, SOFT),
    "herbs_full": ("gather_herbs", (15, 15, 740, 456), 0.90, (0.93, 0.93, 0.93)),
    "herbs_cut": ("gather_herbs", (800, 190, 1525, 456), 0.90, (0.93, 0.93, 0.93)),
}

# Blumen und Schmuck an Gebäuden, Konzeptblätter in bilder/bausatz/
DECOR_VIEWS: dict[str, tuple[str, tuple[int, int, int, int], float, tuple]] = {
    "geraniums": ("kit_holz_details_style", (500, 526, 998, 732), 0.90, (0.92, 0.92, 0.90)),
}


def cut_view(sheet: np.ndarray, box: tuple[int, int, int, int]) -> np.ndarray:
    """Schneidet eine Ansicht aus und macht den grauen Hintergrund durchsichtig. Farben am Rand kommen von innen."""
    x0, y0, x1, y1 = box
    rgb = sheet[y0:y1, x0:x1, :3]
    background = np.median(np.vstack([sheet[2:14, :, :3].reshape(-1, 3), sheet[-14:-2, :, :3].reshape(-1, 3)]), axis=0)
    distance = np.abs(rgb - background).max(axis=2)
    alpha = np.clip((distance - 0.09) / 0.10, 0.0, 1.0)
    rows, columns = np.where(alpha > 0.5)
    window = (slice(rows.min(), rows.max() + 1), slice(columns.min(), columns.max() + 1))
    return np.dstack([mt.fill(rgb, alpha > 0.95), alpha])[window]


def fit(piece: np.ndarray, size: int) -> np.ndarray:
    """Setzt eine Ansicht so gross wie möglich in ein Feld: waagrecht in der Mitte, unten bündig."""
    space = size - 2 * MARGIN
    scale = min(space / piece.shape[1], space / piece.shape[0])
    width, height = int(piece.shape[1] * scale), int(piece.shape[0] * scale)
    cell = np.zeros((size, size, 4), dtype=np.float32)
    left = (size - width) // 2
    small = mt.resize(piece, width, height)
    cell[..., :3] = small[..., :3].mean(axis=(0, 1))
    cell[size - MARGIN - height:size - MARGIN, left:left + width] = small
    return cell


def leaf_cluster(twig: np.ndarray, pivot: tuple[float, float], lean: float, rings: list[tuple], seed: int) -> np.ndarray:
    """Rundes Laubbüschel: Zweige in Ringen um die Mitte, aussen zuerst. rings: (Anzahl, Abstand, Grösse, Helligkeit)."""
    size = CELL * 2
    rng = np.random.default_rng(seed)
    result = np.zeros((size, size, 4), dtype=np.float32)
    for count, distance, scale, brightness in rings:
        for i in range(count):
            angle = (i + rng.uniform(-0.25, 0.25)) / count * 360.0
            a = np.radians(angle)
            place = (size / 2 + np.sin(a) * distance, size / 2 - np.cos(a) * distance)
            mt.stamp(result, twig, pivot, place, angle - lean + rng.uniform(-18, 18), scale * rng.uniform(0.9, 1.12),
                     brightness * rng.uniform(0.88, 1.10))
    return result


def larch_bough(twig: np.ndarray) -> np.ndarray:
    """Lärchenast: wie der Tannenast, aber locker und mit durchhängenden kurzen Zweigen."""
    size = CELL * 2
    rng = np.random.default_rng(21)
    result = np.zeros((size, size, 4), dtype=np.float32)
    steps = 9
    for i in range(steps):
        t = i / (steps - 1)
        for side in (-1, 1):
            mt.stamp(result, twig, (232, 482), (size / 2, size - 60 - t * 760), side * (64 - 22 * t + rng.uniform(-8, 8)),
                     (0.62 - 0.30 * t) * rng.uniform(0.85, 1.12), 0.74 + 0.36 * t, mirror=side < 0)
        mt.stamp(result, twig, (232, 482), (size / 2, size - 40 - t * 760), rng.uniform(-10, 10), 0.40 - 0.1 * t, 0.8 + 0.3 * t)
    mt.stamp(result, twig, (232, 482), (size / 2, 250), 0.0, 0.42, 1.1)
    return result


def graded(piece: np.ndarray, saturation: float, tint: tuple) -> np.ndarray:
    gray = mt.luminance(piece[..., :3])[..., None]
    piece[..., :3] = np.clip((gray + (piece[..., :3] - gray) * saturation) * np.array(tint), 0, 1)
    return piece


def new_atlas(material: str) -> np.ndarray:
    columns, rows = SHEETS[material][0]
    return np.zeros((rows * CELL, columns * CELL, 4), dtype=np.float32)


def place(atlas: np.ndarray, material: str, name: str, pixels: np.ndarray) -> None:
    column, row, span = SHEETS[material][1][name]
    atlas[row * CELL:(row + span) * CELL, column * CELL:(column + span) * CELL] = pixels


def add_views(atlas: np.ndarray, material: str, folder: Path, views: dict) -> None:
    """Schneidet alle Ansichten einer Tabelle aus und legt sie in ihre Felder."""
    sheets: dict[str, np.ndarray] = {}
    for name, (sheet_name, box, saturation, tint) in views.items():
        if sheet_name not in sheets:
            sheets[sheet_name] = mt.load(next(folder.glob(f"{sheet_name}*.png")))
        size = CELL * SHEETS[material][1][name][2]
        place(atlas, material, name, graded(fit(cut_view(sheets[sheet_name], box), size), saturation, tint))


def main() -> None:
    atlas = new_atlas("plants")
    add_views(atlas, "plants", VEGETATION, VIEWS)
    leaves = mt.load(VEGETATION / "leaves_cards_2d.png")
    beech = mt.cut_out(leaves, (508, 4, 1004, 506))
    maple = mt.cut_out(leaves, (10, 500, 496, 1004))
    fir = mt.cut_out(leaves, (12, 8, 502, 502))
    place(atlas, "plants", "beech", graded(leaf_cluster(beech, (40, 466), 38.0, [(13, 235, 0.42, 0.74), (11, 155, 0.44, 0.88), (8, 70, 0.42, 1.0),
                                                                 (4, 10, 0.40, 1.1)], 31), 0.80, (0.72, 0.90, 0.74)))
    place(atlas, "plants", "maple", graded(leaf_cluster(maple, (92, 492), 32.0, [(12, 225, 0.42, 0.74), (10, 150, 0.44, 0.88), (8, 70, 0.42, 1.0),
                                                                (4, 10, 0.40, 1.1)], 32), 0.80, (0.80, 0.90, 0.74)))
    place(atlas, "plants", "larch", graded(larch_bough(fir), 0.95, (1.02, 1.12, 0.72)))
    mt.save("plants_atlas", atlas, has_alpha=True)

    atlas = new_atlas("gathering")
    add_views(atlas, "gathering", mt.IMAGES / "sammeln", GATHERING_VIEWS)
    mt.save("gathering_atlas", atlas, has_alpha=True)

    atlas = new_atlas("decor")
    add_views(atlas, "decor", mt.IMAGES / "bausatz", DECOR_VIEWS)
    mt.save("decor_atlas", atlas, has_alpha=True)


if __name__ == "__main__":
    try:
        main()
    except Exception:
        import traceback
        traceback.print_exc()
        sys.exit(1)
