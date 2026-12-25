# Berechnet Oberflächen: Putz, Dachziegel, Schiefer, Pflastersteine und Stroh. Läuft IN Blender:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_house_textures.py
#
# Nur einzelne: am Ende « -- roof_tiles slate» anhängen (Namen aus SURFACES).
#
# In den Konzeptbildern sind Dächer und Wände nur klein und mit Licht und Schatten gemalt. Darum entstehen die
# Muster hier rechnerisch; die FARBEN stammen aus Ausschnitten der Bilder (COLORS). Alle Texturen sind kachelbar.
# Ergebnis: assets/textures/models/<name>_{albedo,normal,orm}.png (Bedeutung siehe build_model_textures.py).
#
# Einteilung der Dächer (muss zu tools/blender/lib/house_shapes.py passen): 8 Reihen, die unterste beginnt bei v = 0.

import sys
from collections.abc import Callable
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_model_textures as mt  # noqa: E402

SIZE: int = 2048
DETAIL: float = SIZE / 1024            # Halmlängen und Stärke der Normalen gelten für 1024 Pixel
ROOF_ROWS: int = 8
TILE_COLUMNS: int = 8
SLATE_COLUMNS: int = 6
COBBLES: int = 13               # Steine pro Seite

# Name → (Bild, Ausschnitt x0, y0, x1, y1): liefert die Farben der Oberfläche.
COLORS: dict[str, tuple[str, tuple[int, int, int, int]]] = {
    "plaster": ("lw_town_hall_concept.png", (365, 740, 450, 890)),
    "roof_tiles": ("lw_bakery_concept.png", (980, 60, 1270, 170)),
    "slate": ("lw_town_hall_concept.png", (950, 125, 1220, 215)),
    "cobble": ("lindwil_square_scene.png", (420, 820, 1000, 1000)),
    "straw": ("../requisiten/hay_bale_concept.png", (300, 420, 420, 600)),
}

Surface = tuple[np.ndarray, np.ndarray, tuple[float, float]]


def shades(name: str, count: int = 24) -> np.ndarray:
    """Farben des Ausschnitts, von dunkel nach hell sortiert (ohne die dunkelsten Fugen und hellsten Lichter)."""
    file_name, (x0, y0, x1, y1) = COLORS[name]
    pixels = mt.load(mt.IMAGES / "orte" / file_name)[y0:y1, x0:x1, :3].reshape(-1, 3)
    order = np.argsort(mt.luminance(pixels))
    inner = order[int(len(order) * 0.25):int(len(order) * 0.92)]
    return np.array([pixels[part].mean(axis=0) for part in np.array_split(inner, count)])


def noise(cells_x: int, cells_y: int, seed: int) -> np.ndarray:
    """Weiches Rauschen −1 bis 1, kachelbar, mit cells_x × cells_y Flecken."""
    grid = np.random.default_rng(seed).uniform(-1, 1, (cells_y, cells_x))
    y, x = np.meshgrid(np.arange(SIZE) / SIZE * cells_y, np.arange(SIZE) / SIZE * cells_x, indexing="ij")
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)

    def at(ix: np.ndarray, iy: np.ndarray) -> np.ndarray:
        return grid[iy % cells_y, ix % cells_x]

    return (at(x0, y0) * (1 - fx) + at(x0 + 1, y0) * fx) * (1 - fy) + (at(x0, y0 + 1) * (1 - fx) + at(x0 + 1, y0 + 1) * fx) * fy


def smooth(low: float, high: float, value: np.ndarray) -> np.ndarray:
    t = np.clip((value - low) / (high - low), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def grid() -> tuple[np.ndarray, np.ndarray]:
    """u nach rechts, v nach OBEN (wie in Blender), beide 0–1."""
    v, u = np.meshgrid(1.0 - (np.arange(SIZE) + 0.5) / SIZE, (np.arange(SIZE) + 0.5) / SIZE, indexing="ij")
    return u, v


def plaster() -> Surface:
    """Kalkputz: fast einfarbig, feine Kellenspuren, einzelne dunklere Flecken und Haarrisse."""
    colors = shades("plaster")
    base = np.median(colors, axis=0)
    strokes = 0.5 * noise(14, 26, 1) + 0.35 * noise(40, 64, 2) + 0.25 * noise(150, 150, 3)
    patches = smooth(0.35, 0.8, noise(5, 5, 4) + 0.4 * noise(23, 23, 5))
    cracks = np.exp(-(np.abs(noise(7, 6, 6) + 0.25 * noise(40, 40, 7)) / 0.012) ** 2) * smooth(0.25, 0.7, noise(4, 4, 8))
    sand = 0.6 * noise(420, 420, 31) + 0.4 * noise(900, 900, 32)      # Sandkörner im Kalk
    value = 1.0 + 0.045 * strokes - 0.045 * patches - 0.16 * cracks + 0.035 * sand
    warm = 1.0 - patches[..., None] * np.array([0.0, 0.01, 0.03])
    height = 0.5 + 0.12 * strokes - 0.10 * patches - 0.5 * cracks + 0.035 * sand
    return base * value[..., None] * warm, height, (1.0, 0.9)


def roof_tiles() -> Surface:
    """Hohlziegel in Reihen: jeder Ziegel gewölbt, unten rund, mit eigener Farbe und etwas Alter."""
    colors = shades("roof_tiles")
    u, v = grid()
    column, row = np.floor(u * TILE_COLUMNS), np.floor(v * ROOF_ROWS)
    across, up = u * TILE_COLUMNS - column - 0.5, v * ROOF_ROWS - row
    lip = 0.05 + 0.36 * across ** 2         # Unterkante, in der Mitte am tiefsten
    below = up < lip                        # hier schaut noch der Ziegel der unteren Reihe hervor
    row = np.where(below, (row - 1) % ROOF_ROWS, row)
    up = np.where(below, up + 1.0, up)
    rng = np.random.default_rng(3)
    tone = rng.permutation(np.linspace(0, len(colors) - 1, ROOF_ROWS * TILE_COLUMNS)).reshape(ROOF_ROWS, TILE_COLUMNS)
    rgb = colors[tone[row.astype(int), column.astype(int)].astype(int)]
    dome = np.sqrt(np.clip(1.0 - (across * 2) ** 2, 0.0, 1.0))
    shadow = np.where(below, 0.52, 1.0) * (1.0 - 0.45 * smooth(0.40, 0.5, np.abs(across)))
    edge = np.exp(-((up - lip - 0.045) / 0.035) ** 2) * ~below
    worn = 0.45 * noise(60, 24, 9) + 0.4 * noise(170, 90, 10) + 0.35 * noise(620, 520, 33)      # zuletzt: poröser Ton
    dirt = smooth(0.25, 0.85, noise(6, 6, 11) + 0.4 * noise(40, 40, 12))
    value = shadow * (0.80 + 0.26 * dome) * (1.0 + 0.09 * worn + 0.16 * edge - 0.18 * dirt)
    height = 0.75 * dome + 0.18 * (1.0 - up) + 0.04 * worn - 0.45 * below
    return rgb * value[..., None], height, (0.95, 0.78)


def slate() -> Surface:
    """Schieferplatten: ungleich breit, von Reihe zu Reihe versetzt, mit gelbgrünen Flechten."""
    colors = shades("slate")
    u, v = grid()
    row, up = np.floor(v * ROOF_ROWS).astype(int), v * ROOF_ROWS % 1.0
    rng = np.random.default_rng(5)
    rgb, seam = np.zeros((SIZE, SIZE, 3)), np.zeros((SIZE, SIZE))
    tilt = np.zeros((SIZE, SIZE))
    for r in range(ROOF_ROWS):
        stops = (np.arange(SLATE_COLUMNS) + rng.uniform(-0.24, 0.24, SLATE_COLUMNS)) / SLATE_COLUMNS + (r % 2) * 0.5 / SLATE_COLUMNS
        shift = (u - stops[0]) % 1.0
        inner = np.sort((stops - stops[0]) % 1.0)
        index = np.searchsorted(inner, shift, side="right") - 1
        ends = np.append(inner, 1.0)
        gap = np.minimum(shift - ends[index], ends[index + 1] - shift) * SLATE_COLUMNS
        here = row == r
        tones = colors[rng.integers(4, len(colors), SLATE_COLUMNS)] * rng.uniform(0.86, 1.08, (SLATE_COLUMNS, 1))
        rgb = np.where(here[..., None], tones[index], rgb)
        seam = np.where(here, gap, seam)
        tilt = np.where(here, rng.uniform(-0.05, 0.05, SLATE_COLUMNS)[index] * (up - 0.5), tilt)
    ragged = 0.03 * noise(48, 8, 13)
    gap = 1.0 - smooth(0.012, 0.05, seam)
    low = 1.0 - smooth(0.02, 0.07, up + ragged)
    rough = 0.45 * noise(90, 40, 14) + 0.4 * noise(220, 160, 15) + 0.35 * noise(260, 900, 34)    # zuletzt: Spaltflächen
    lichen = smooth(0.42, 0.62, noise(18, 18, 16) + 0.55 * noise(70, 70, 17)) * smooth(-0.1, 0.5, noise(4, 4, 18))
    value = (1.0 + 0.10 * rough) * (1.0 - 0.55 * np.maximum(gap, low)) * (1.0 + 0.10 * np.exp(-((up - 0.10) / 0.04) ** 2))
    rgb = rgb * value[..., None]
    rgb = rgb * (1 - 0.55 * lichen[..., None]) + np.array([0.52, 0.50, 0.24]) * 0.55 * lichen[..., None]
    height = 0.6 - 0.35 * np.maximum(gap, low) + 0.16 * (1.0 - up) + 0.06 * rough + tilt
    return rgb, height, (0.95, 0.70)


def cobble() -> Surface:
    """Kopfsteinpflaster: gerundete Steine aus einem verschobenen Raster, Erde und Moos in den Fugen."""
    colors = shades("cobble")
    u, v = grid()
    rng = np.random.default_rng(8)
    jitter = rng.uniform(-0.30, 0.30, (COBBLES, COBBLES, 2))
    x, y = u * COBBLES, v * COBBLES
    cx, cy = np.floor(x).astype(int), np.floor(y).astype(int)
    first, second = np.full((SIZE, SIZE), 9.0), np.full((SIZE, SIZE), 9.0)
    owner = np.zeros((SIZE, SIZE), dtype=int)
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            ix, iy = (cx + dx) % COBBLES, (cy + dy) % COBBLES
            shift = (iy % 2) * 0.5
            px, py = cx + dx + 0.25 + shift + jitter[iy, ix, 0], cy + dy + 0.5 + jitter[iy, ix, 1] * 0.7
            distance = np.sqrt(((x - px) * 0.86) ** 2 + (y - py) ** 2)
            closer = distance < first
            second = np.where(closer, first, np.minimum(second, distance))
            owner = np.where(closer, iy * COBBLES + ix, owner)
            first = np.where(closer, distance, first)
    border = second - first + 0.05 * noise(80, 80, 19)
    stone = smooth(0.05, 0.20, border)
    dome = smooth(0.05, 0.55, border)
    tones = colors[rng.integers(3, len(colors), COBBLES * COBBLES)] * rng.uniform(0.88, 1.08, (COBBLES * COBBLES, 1))
    grain = 0.45 * noise(120, 120, 20) + 0.4 * noise(300, 300, 21) + 0.4 * noise(850, 850, 35)   # zuletzt: Körner im Stein
    moss = smooth(0.0, 0.7, noise(6, 6, 22))[..., None]
    joint = np.array([0.36, 0.31, 0.22]) * (1 - moss) + np.array([0.33, 0.38, 0.16]) * moss
    rgb = tones[owner] * (0.82 + 0.22 * dome + 0.08 * grain)[..., None]
    rgb = rgb * stone[..., None] + joint * (0.9 + 0.2 * grain)[..., None] * (1 - stone[..., None])
    return rgb, 0.8 * dome + 0.05 * grain, (0.98, 0.78)


def straw() -> Surface:
    """Stroh: viele kurze Halme übereinander, ungefähr senkrecht (v), jeder mit eigener Farbe."""
    colors = shades("straw")
    rng = np.random.default_rng(24)
    rgb = np.ones((SIZE, SIZE, 3)) * colors[0] * 0.55
    height = np.zeros((SIZE, SIZE))
    count = 4200
    for i in range(count):
        length, width = int(rng.uniform(90, 230) * DETAIL), rng.uniform(4.0, 7.5) * DETAIL
        lean, bend = rng.normal(0, 0.20), rng.normal(0, 0.0006) / DETAIL
        x, y = rng.uniform(0, SIZE), rng.integers(0, SIZE)
        t = np.arange(length)
        center = x + t * lean + bend * (t - length / 2) ** 2
        taper = np.clip(np.minimum(t + 4, (length - t)) / (26.0 * DETAIL), 0.15, 1.0)
        reach = np.arange(-int(5 * DETAIL), int(5 * DETAIL) + 1)
        px = np.round(center[:, None] + reach[None, :]).astype(int)
        side = (px - center[:, None]) / (width * taper[:, None] / 2)
        hit = np.abs(side) < 1.0
        py = np.repeat(((y + t) % SIZE)[:, None], len(reach), 1)[hit]
        level = i / count
        tone = colors[int(np.clip(rng.normal(0.35 + 0.35 * level, 0.22), 0, 1) * (len(colors) - 1))]
        fibre = 1.0 + 0.10 * np.sin(side[hit] * 7.0 + i)        # Längsrillen im Halm
        light = fibre * (0.62 + 0.42 * level) * (1.0 - 0.38 * np.abs(side[hit]) ** 2 - 0.10 * side[hit])
        rgb[py, px[hit] % SIZE] = tone * light[:, None]
        height[py, px[hit] % SIZE] = 0.7 * level + 0.3 * (1 - side[hit] ** 2)
    return rgb, height, (1.0, 0.85)


# Name → (Funktion, Sättigung, Farbfaktor, Kontrast, Stärke der Normalen)
SURFACES: dict[str, tuple[Callable[[], Surface], float, tuple[float, float, float], float, float]] = {
    "plaster": (plaster, 0.72, (1.02, 1.02, 1.02), 1.0, 5.0),
    "roof_tiles": (roof_tiles, 0.80, (0.90, 0.86, 0.84), 0.85, 6.0),
    "slate": (slate, 0.90, (1.0, 1.0, 1.0), 1.0, 6.0),
    "straw": (straw, 0.85, (1.0, 1.0, 1.0), 1.0, 5.0),
    "cobble": (cobble, 0.42, (0.90, 0.91, 0.93), 0.72, 6.0),
}


def main() -> None:
    chosen = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in chosen or SURFACES:
        make, saturation, tint, contrast, strength = SURFACES[name]
        rgb, height, roughness = make()
        rgb = mt.grade(np.clip(rgb, 0.0, 1.0).astype(np.float32), saturation, tint, contrast)
        mt.save_surface(name, rgb, mt.blur(height.astype(np.float32), 1), strength * DETAIL, roughness)


if __name__ == "__main__":
    try:
        main()
    except Exception:
        import traceback
        traceback.print_exc()
        sys.exit(1)
