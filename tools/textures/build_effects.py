# Macht aus den gemalten Effektbildern Texturen für Partikel und Spuren. Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_effects.py
#
# Bilder: documentation/grafik/bilder/effekte/*.png  →  assets/textures/effects/<name>.png
#
#   flame, smoke, dust, cloud  je ein Bild
#   spark, drop                heller Kern mit weichem Rand; Tropfen senkrecht gestellt
#   splash                     Wasserkrone ohne die fliegenden Tropfen (die sind eigene Partikel)
#   leaves                     4 Blätter nebeneinander: grün, gelbgrün, gelb, orange
#   tracks                     3 × 2 Spuren: Schuh links, Schuh rechts, Hund / Fuchs, Reh (Huftiere), Vogel
#   ring                       Regenring auf Wasser und Boden (gerechnet, dazu gibt es kein Bild)

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_icons as icons  # noqa: E402
import build_model_textures as mt  # noqa: E402

SOURCE: Path = mt.IMAGES / "effekte"
TARGET: Path = mt.REPO_ROOT / "assets" / "textures" / "effects"
# Farbtöne der vier Blätter: Faktor für Rot, Grün, Blau
LEAF_TINTS: tuple = ((0.72, 1.0, 0.75), (1.0, 1.05, 0.8), (1.45, 1.08, 0.55), (1.65, 0.78, 0.45))
TRACK_DARK: tuple = (0.20, 0.14, 0.09)      # Spuren sind dunkle Abdrücke, das Bild gibt nur die Form


def cleaned(name: str) -> np.ndarray:
    """Bild ohne die farbigen Krümel am Rand des Motivs. Die Farbe läuft unter den durchsichtigen Rand weiter."""
    picture = mt.load(SOURCE / f"{name}.png")
    alpha = np.clip((picture[..., 3] - 0.35) / 0.6, 0, 1)
    labels, sizes = icons.regions(alpha > 0)
    alpha = np.where(sizes[labels] < max(sizes[1:].max() * 0.004, 40), 0.0, alpha)
    solid = ~mt.grow(alpha < 0.5, 5)            # am äussersten Rand sind die Farben verfälscht
    rgb = mt.fill(np.where(solid[..., None], picture[..., :3], 0), solid)
    inside = mt.grow(solid, 4)
    return np.dstack([rgb, np.where(inside, alpha, 0.0)])


def soften(picture: np.ndarray, radius: int) -> np.ndarray:
    """Weicher Rand nach innen, z. B. für Rauch."""
    alpha = picture[..., 3]
    soft = np.clip(mt.blur(alpha, radius) * 2 - 1, 0, 1)
    return np.dstack([picture[..., :3], np.minimum(alpha, soft ** 0.8)])


def box_of(alpha: np.ndarray) -> tuple[int, int, int, int]:
    ys, xs = np.flatnonzero((alpha > 0.05).any(axis=1)), np.flatnonzero((alpha > 0.05).any(axis=0))
    return ys[0], ys[-1] + 1, xs[0], xs[-1] + 1


def fit(picture: np.ndarray, width: int, height: int, margin: float = 0.04, bottom: bool = False) -> np.ndarray:
    """Motiv zuschneiden und in ein Bild dieser Grösse setzen, Seitenverhältnis bleibt. bottom: steht am unteren Rand."""
    y0, y1, x0, x1 = box_of(picture[..., 3])
    cut = picture[y0:y1, x0:x1].copy()
    share = min(width * (1 - 2 * margin) / cut.shape[1], height * (1 - 2 * margin) / cut.shape[0])
    w, h = max(round(cut.shape[1] * share), 1), max(round(cut.shape[0] * share), 1)
    cut[..., :3] *= cut[..., 3:]
    steps = max(round(1 / share), 1)
    small = mt.resize(cut, w * steps * 2, h * steps * 2).reshape(h, steps * 2, w, steps * 2, 4).mean(axis=(1, 3))
    result = np.zeros((height, width, 4), dtype=np.float32)
    top = height - h - round(height * margin) if bottom else (height - h) // 2
    result[top:top + h, (width - w) // 2:(width - w) // 2 + w] = small
    known = result[..., 3] > 0.02
    result[..., :3] = np.where(known[..., None], result[..., :3] / np.maximum(result[..., 3:], 0.02), 0)
    result[..., :3] = mt.fill(result[..., :3], known)
    return np.clip(result, 0, 1)


def turned(picture: np.ndarray, degrees: float) -> np.ndarray:
    """Um die Bildmitte gedreht (gegen den Uhrzeigersinn)."""
    h, w = picture.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    a = np.radians(degrees)
    dx, dy = x - w / 2, y - h / 2
    sx, sy = np.cos(a) * dx - np.sin(a) * dy + w / 2, np.sin(a) * dx + np.cos(a) * dy + h / 2
    inside = (sx >= 0) & (sx < w - 1) & (sy >= 0) & (sy < h - 1)
    return picture[np.clip(sy, 0, h - 1).astype(int), np.clip(sx, 0, w - 1).astype(int)] * inside[..., None]


def largest(picture: np.ndarray) -> np.ndarray:
    labels, sizes = icons.regions(picture[..., 3] > 0.05)
    sizes[0] = 0
    return np.dstack([picture[..., :3], np.where(labels == sizes.argmax(), picture[..., 3], 0)])


def puff(picture: np.ndarray) -> np.ndarray:
    """Rauchschwade als runde, weiche Wolke: viele davon übereinander ergeben eine zusammenhängende Säule."""
    h, w = picture.shape[:2]
    y, x = (np.mgrid[0:h, 0:w] + 0.5) / (h / 2) - 1
    round_shape = np.clip(1 - np.hypot(x, y), 0, 1)
    round_shape = round_shape * round_shape * (3 - 2 * round_shape)
    shape = np.clip(0.55 * mt.blur(picture[..., 3], 12) + 0.45, 0, 1) * round_shape
    rgb = 0.35 * picture[..., :3] + 0.65 * picture[..., :3].mean(axis=(0, 1))
    return np.dstack([rgb, shape])


def leaves() -> np.ndarray:
    leaf = fit(turned(cleaned("leaf_sprite"), 45), 128, 128)
    row = []
    for tint in LEAF_TINTS:
        row.append(np.dstack([np.clip(leaf[..., :3] * np.array(tint), 0, 1), leaf[..., 3]]))
    return np.concatenate(row, axis=1)


def tracks() -> np.ndarray:
    sheet = cleaned("tracks_2d")
    h, w = sheet.shape[:2]
    rows = []
    for row in range(2):
        cells = []
        for column in range(3):
            cell = sheet[row * h // 2:(row + 1) * h // 2, column * w // 3:(column + 1) * w // 3]
            cell = fit(cell, 128, 128, 0.06)
            light = cell[..., :3].max(axis=2)
            deep = np.clip(1.15 - (light - 0.35) * 0.9, 0.35, 1.0)      # helle Stellen des Bildes sind weniger tief
            cells.append(np.dstack([np.broadcast_to(np.array(TRACK_DARK), cell.shape[:2] + (3,)), cell[..., 3] * deep]))
        rows.append(np.concatenate(cells, axis=1))
    return np.concatenate(rows, axis=0)


def ring() -> np.ndarray:
    y, x = (np.mgrid[0:128, 0:128] + 0.5) / 64 - 1
    r = np.hypot(x, y)
    alpha = np.exp(-((r - 0.82) / 0.07) ** 2) + 0.45 * np.exp(-((r - 0.5) / 0.06) ** 2)
    return np.dstack([np.full((128, 128, 3), 1.0), np.clip(alpha, 0, 1) * (r < 1)])


def spark() -> np.ndarray:
    y, x = (np.mgrid[0:64, 0:64] + 0.5) / 32 - 1
    r = np.hypot(x, y)
    core, glow = np.exp(-(r / 0.22) ** 2), np.exp(-(r / 0.5) ** 2) * np.clip(1 - r, 0, 1)
    source = cleaned("spark_sprite")
    orange = source[..., :3][source[..., 3] > 0.9].mean(axis=0)
    color = orange * (1 - core[..., None]) + np.array((1.0, 0.95, 0.75)) * core[..., None]
    return np.dstack([color, np.clip(core + glow * 0.8, 0, 1)])


def drop() -> np.ndarray:
    streak = turned(cleaned("rain_sprite"), -36)
    return fit(streak, 32, 128, 0.02)


def main() -> None:
    pictures = {
        "flame": fit(cleaned("fire_sprite"), 256, 512, 0.03, bottom=True),
        "smoke": puff(fit(soften(cleaned("smoke_sprite"), 22), 256, 256)),
        "dust": fit(soften(cleaned("dust_sprite"), 14), 256, 128),
        "cloud": fit(soften(cleaned("cloud_sprite"), 10), 512, 256),
        "splash": fit(largest(cleaned("splash_sprite")), 256, 128, 0.02, bottom=True),
        "leaves": leaves(), "tracks": tracks(), "ring": ring(), "spark": spark(), "drop": drop(),
    }
    for name, pixels in pictures.items():
        icons.write_png(TARGET / f"{name}.png", pixels)
        print(f"   [build_effects] {name}.png  {pixels.shape[1]} x {pixels.shape[0]}")


if __name__ == "__main__":
    main()
