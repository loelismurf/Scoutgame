# Natürliche Oberflächen für Rinde, Holz, Stein, Stoff, Seil, Stroh und Moos (E-118). Läuft IN Blender:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_natural_surfaces.py -- [Namen]
#
# Ersetzt die gemalten Bilder aus build_model_textures.py unter gleichem Namen (als JPEG). Vorlagen sind Fotos, die schon im
# Projekt liegen (Boden aus ambientCG, Bretter von Poly Haven); was es dort nicht gibt, ist gerechnet: Rinden, Gewebe, Seil,
# Schnittholz. Alle Bilder sind kachelbar. Die EINTEILUNG von Bruchstein und Schindeln bleibt, daran hängen die Modelle.

import sys
from collections.abc import Callable
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_house_textures as ht  # noqa: E402
import build_model_textures as mt  # noqa: E402

SIZE: int = ht.SIZE
TERRAIN: Path = mt.REPO_ROOT / "assets" / "textures" / "terrain"
GRASS, ROCK = 0, 3                      # Lagen im Bodenbild
noise, smooth = ht.noise, ht.smooth
# Blau im ORM = Metall.
# Farbe, Höhe (etwa 0–1), Stärke der Normalen, Rauheit (tief, hoch), Grösse des Bildes (Breite, Höhe)
Surface = tuple[np.ndarray, np.ndarray, float, tuple[float, float], tuple[int, int]]


def rgb(*color: float) -> np.ndarray:
    return np.array(color) / 255.0


def mix(a: np.ndarray, b: np.ndarray, share: np.ndarray) -> np.ndarray:
    return a + (b - a) * share[..., None]


def fractal(x: int, y: int, seed: int, octaves: int = 4, fade: float = 0.6) -> np.ndarray:
    """Rauschen in mehreren Grössen, Streuung etwa 1."""
    total = sum(noise(x * 2 ** i, y * 2 ** i, seed + i) * fade ** i for i in range(octaves))
    return total / total.std()


def warp(picture: np.ndarray, right: np.ndarray, down: np.ndarray) -> np.ndarray:
    """Verschiebt das Bild punktweise (Bildpunkte)."""
    y, x = np.indices(picture.shape[:2])
    return picture[np.round(y + down).astype(int) % SIZE, np.round(x + right).astype(int) % SIZE]


def cells(nx: int, ny: int, seed: int, right: np.ndarray | float = 0.0, down: np.ndarray | float = 0.0) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Unregelmässige Zellen: Abstand zum Rand (0 = Rand), Nummer der Zelle, Lage oben–unten in der Zelle (−1 bis 1)."""
    rng = np.random.default_rng(seed)
    jitter = rng.uniform(-0.42, 0.42, (ny, nx, 2))
    y, x = np.indices((SIZE, SIZE)).astype(np.float32)
    x, y = (x + right) / SIZE * nx, (y + down) / SIZE * ny
    cx, cy = np.floor(x).astype(int), np.floor(y).astype(int)
    first, second = np.full((SIZE, SIZE), 9.0), np.full((SIZE, SIZE), 9.0)
    owner, level = np.zeros((SIZE, SIZE), dtype=int), np.zeros((SIZE, SIZE))
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            ix, iy = (cx + dx) % nx, (cy + dy) % ny
            px, py = cx + dx + 0.5 + jitter[iy, ix, 0], cy + dy + 0.5 + jitter[iy, ix, 1]
            distance = np.hypot(x - px, y - py)
            closer = distance < first
            second = np.where(closer, first, np.minimum(second, distance))
            owner = np.where(closer, iy * nx + ix, owner)
            level = np.where(closer, y - py, level)
            first = np.where(closer, distance, first)
    return second - first, owner, np.clip(level * 1.4, -1, 1)


def terrain(layer: int, kind: str = "albedo_height") -> np.ndarray:
    picture = mt.load(TERRAIN / f"terrain_{kind}.webp")
    edge = picture.shape[1]
    return picture[layer * edge:(layer + 1) * edge]


def even(picture: np.ndarray, radius: int, amount: float) -> np.ndarray:
    """Grosse helle und dunkle Flecken abschwächen, damit die Wiederholung nicht auffällt."""
    small = mt.resize(picture, picture.shape[1] // 8, picture.shape[0] // 8)
    small = np.stack([mt.blur(small[..., c], max(radius // 8, 1)) for c in range(3)], -1)
    broad = mt.resize(small, picture.shape[1], picture.shape[0])
    return picture * (1 - amount + amount * picture.mean((0, 1)) / np.maximum(broad, 0.02))


def grey(picture: np.ndarray, share: float) -> np.ndarray:
    light = mt.luminance(picture)[..., None]
    return picture * (1 - share) + light * share


# ------------------------------------------------------------------------------------------ Rinden

def bark_fir() -> Surface:
    """Rottanne: dünne, rundliche Schuppen in Lagen, unten abgehoben, graubraun mit rötlichen Bruchstellen."""
    sway, lift = fractal(5, 7, 1) * 16, fractal(9, 14, 5) * 12
    height, tone, fresh = np.zeros((SIZE, SIZE)), np.zeros((SIZE, SIZE)), np.zeros((SIZE, SIZE))
    for nx, ny, seed, high in ((9, 15, 11, 0.45), (15, 25, 12, 0.32), (27, 44, 13, 0.20)):
        border, owner, level = cells(nx, ny, seed, sway + fractal(40, 40, seed, 3) * 5, lift + fractal(40, 40, seed + 40, 3) * 5)
        rng = np.random.default_rng(seed)
        own = rng.uniform(0, 1, nx * ny)[owner]
        plate = smooth(0.02, 0.22, border)
        height += high * plate * (0.35 + 0.65 * own) * (0.72 + 0.28 * level)     # unten steht die Schuppe ab
        tone += (own - 0.5) * plate * (0.9 if nx < 20 else 0.6)
        fresh = np.maximum(fresh, (own > 0.86) * smooth(0.10, 0.3, border) * smooth(-0.3, 0.6, fractal(14, 14, seed + 7)))
    grain = 0.6 * fractal(70, 110, 21, 4, 0.8) + 0.4 * noise(700, 500, 25)
    height += 0.035 * grain
    deep = 1 - smooth(0.10, 0.42, height)
    color = mix(rgb(104, 88, 76), rgb(140, 126, 113), smooth(-0.9, 0.9, tone + 0.25 * grain))
    color = mix(color, rgb(132, 88, 64), fresh * 0.55)
    color = mix(color, rgb(48, 36, 29), deep * 0.85)
    lichen = smooth(0.9, 1.9, fractal(8, 6, 30, 5, 0.75)) * (1 - deep)
    color = mix(color, rgb(146, 152, 132), lichen * 0.5)
    return color * (1 + 0.07 * grain)[..., None], height, 34.0, (1.0, 0.9), (2048, 2048)


def bark_beech() -> Surface:
    """Buche und Ahorn: glatt und silbergrau, waagrechte Runzeln, Flechten und feine Risse."""
    # Die Runzeln kommen nur stellenweise vor, sonst sieht der Stamm geringelt aus.
    wrinkle = warp(fractal(9, 60, 1, 3, 0.7), np.zeros((SIZE, SIZE)), fractal(4, 6, 6) * 22) * smooth(0.0, 1.6, fractal(4, 4, 51, 3))
    fine = 0.6 * fractal(90, 90, 8, 4, 0.85) + 0.4 * noise(300, 800, 12)
    broad = fractal(3, 3, 14, 4)
    warts = smooth(1.9, 2.6, fractal(46, 60, 19, 2))
    cracks = np.exp(-(np.abs(fractal(9, 3, 23, 4)) / 0.035) ** 2) * smooth(0.6, 1.3, fractal(4, 3, 28))
    color = mix(rgb(118, 114, 106), rgb(158, 154, 145), smooth(-1.3, 1.3, broad + 0.10 * wrinkle))
    color = mix(color, rgb(116, 124, 96), smooth(0.4, 1.8, fractal(4, 5, 33, 5)) * 0.45)             # grüner Algenbelag
    spots = smooth(0.95, 1.15, fractal(11, 9, 41, 5, 0.7))
    color = mix(color, rgb(186, 188, 178), spots * 0.6)
    color = mix(color, rgb(78, 72, 64), np.clip(warts * 0.5 + cracks * 0.75, 0, 1))
    height = 0.5 + 0.018 * wrinkle + 0.022 * fine + 0.03 * broad + 0.05 * spots + 0.10 * warts - 0.22 * cracks
    return color * (1 + 0.055 * fine + 0.015 * wrinkle)[..., None], height, 26.0, (0.95, 0.8), (2048, 2048)


def bark_birch() -> Surface:
    """Birke: papierweiss mit waagrechten Rindenporen, abrollenden Streifen und schwarzen, rissigen Stellen."""
    paper = warp(fractal(4, 120, 1, 3, 0.75), np.zeros((SIZE, SIZE)), fractal(3, 5, 5) * 10)
    fine = 0.5 * fractal(60, 200, 9, 4, 0.8) + 0.5 * noise(500, 700, 13)
    rng = np.random.default_rng(3)
    pores = np.zeros((SIZE, SIZE))
    for _ in range(620):
        x, y = rng.integers(0, SIZE, 2)
        long, tall = rng.uniform(20, 150) * rng.uniform(0.5, 1.2), rng.uniform(2.5, 6.0)
        rows, columns = np.arange(-int(tall * 2), int(tall * 2) + 1), np.arange(-int(long), int(long) + 1)
        shape = np.clip(1.2 - (columns / long)[None] ** 2 - (rows / tall)[:, None] ** 2, 0, 1)
        at = np.ix_((y + rows) % SIZE, (x + columns) % SIZE)
        pores[at] = np.maximum(pores[at], shape * rng.uniform(0.45, 1.0))
    pores = warp(pores, np.zeros((SIZE, SIZE)), fractal(12, 12, 17) * 5)
    rough = smooth(1.25, 1.65, fractal(4, 7, 22, 5, 0.62))
    black = rough * smooth(-0.6, 0.3, fractal(26, 40, 29, 4))
    peel = smooth(0.0, 0.05, np.mod(fractal(3, 9, 35, 4, 0.5) * 1.4, 1.0)) * 0.5 + 0.5
    color = mix(rgb(206, 198, 186), rgb(232, 228, 220), smooth(-1.2, 1.2, fractal(3, 6, 40) + 0.4 * paper))
    color = mix(color, rgb(214, 180, 152), smooth(0.7, 1.9, fractal(4, 16, 46)) * 0.5)              # rosa Innenrinde
    color = mix(color, rgb(70, 60, 54), pores * 0.8)
    color = mix(color, rgb(44, 39, 36), black * 0.92)
    height = 0.5 + 0.03 * paper + 0.02 * fine + 0.10 * peel - 0.06 * pores + 0.16 * rough * fractal(30, 18, 52, 4) * 0.6
    return color * (1 + 0.03 * fine + 0.03 * paper)[..., None], height, 20.0, (0.92, 0.72), (2048, 2048)


# ------------------------------------------------------------------------------------------ Holz

def fibres(across: int, along: int, seed: int) -> np.ndarray:
    """Holzfasern: quer sehr fein, längs lang. Streuung etwa 1."""
    total = sum(noise(across * 2 ** i, along * 2 ** i, seed + i) * 0.8 ** i for i in range(4))
    return total / total.std()


def grain(seed: int, rings: float, knots: int) -> tuple[np.ndarray, np.ndarray]:
    """Jahrringe eines aufgeschnittenen Stammes, um Äste herumgebogen: (Maserung 0–1, Äste 0–1)."""
    rng = np.random.default_rng(seed)
    y, x = np.indices((SIZE, SIZE)).astype(np.float32) / SIZE
    field = fractal(2, 1, seed, 2, 0.3) * 0.55 + fractal(6, 3, seed + 9, 3, 0.5) * 0.10
    eyes = np.zeros((SIZE, SIZE))
    for _ in range(knots):
        dx = np.abs((x - rng.uniform() + 0.5) % 1 - 0.5) * 9.0
        dy = np.abs((y - rng.uniform() + 0.5) % 1 - 0.5) * 24.0
        away = np.hypot(dx, dy * 0.7)
        field += 0.9 * np.exp(-away * 1.8)
        eyes = np.maximum(eyes, 1 - smooth(0.12, 0.26, away))
    phase = np.mod(field * rings, 1.0)
    return phase ** 2.2 * smooth(0.0, 0.10, 1 - phase), eyes


def log_peeled() -> Surface:
    """Geschältes Rundholz: helles, leicht vergrautes Fichtenholz mit Trockenrissen."""
    late, eyes = grain(5, 7.0, 5)
    fibre = fibres(130, 4, 20)
    cracks = np.exp(-(np.abs(fibres(7, 1, 30)) / 0.022) ** 2) * smooth(0.3, 1.0, fractal(4, 3, 35))
    color = mix(rgb(188, 156, 114), rgb(150, 112, 74), late * 0.65)
    color = mix(color, rgb(150, 140, 124), smooth(-0.8, 1.6, fractal(4, 2, 40, 4)) * 0.5)          # vergraut
    color = mix(color, rgb(98, 66, 42), eyes * 0.8)
    color = mix(color, rgb(62, 46, 34), cracks * 0.85)
    height = 0.5 - 0.05 * late + 0.045 * fibre - 0.35 * cracks + 0.06 * eyes
    return color * (1 + 0.06 * fibre)[..., None], height, 12.0, (0.95, 0.78), (512, 2048)


def wood_dead() -> Surface:
    """Totholz ohne Rinde: silbergrau, faserig, tief gerissen, stellenweise morsch."""
    turn = fractal(3, 1, 2, 3, 0.4) * 26
    fibre = warp(fibres(90, 4, 10), turn, np.zeros((SIZE, SIZE)))
    furrow = warp(fibres(22, 2, 18), turn, np.zeros((SIZE, SIZE)))
    cracks = np.exp(-(np.abs(warp(fibres(12, 1, 26), turn, np.zeros((SIZE, SIZE)))) / 0.035) ** 2) * smooth(-0.2, 0.8, fractal(5, 3, 31))
    rot = smooth(0.7, 1.9, fractal(3, 3, 36, 5))
    color = mix(rgb(134, 126, 115), rgb(178, 171, 159), smooth(-1.4, 1.4, furrow + 0.5 * fibre))
    color = mix(color, rgb(120, 92, 66), rot * 0.7)
    color = mix(color, rgb(52, 45, 38), cracks * 0.9)
    height = 0.5 + 0.10 * furrow + 0.05 * fibre - 0.40 * cracks
    return color * (1 + 0.07 * fibre)[..., None], height, 20.0, (1.0, 0.86), (2048, 2048)


def planks_fresh() -> Surface:
    """Frisch gesägte Bretter: sechs nebeneinander, jedes mit eigener Maserung und Sägespuren."""
    late, eyes = grain(8, 5.0, 0)
    rng = np.random.default_rng(12)
    color, height = np.zeros((SIZE, SIZE, 3)), np.zeros((SIZE, SIZE))
    fibre = fibres(420, 5, 20)
    saw = noise(3, 330, 27) * 0.6 + noise(5, 700, 28) * 0.4
    for i in range(6):
        x0, x1 = round(i * SIZE / 6), round((i + 1) * SIZE / 6)
        late, eyes = grain(60 + i, 5.0, 0)
        first = int(rng.integers(0, SIZE - (x1 - x0)))
        part = late[:, first:first + x1 - x0]
        board = mix(rgb(203, 168, 122), rgb(166, 124, 80), part * 0.6)
        yy, xx = np.indices(part.shape)
        eye = np.hypot((xx - rng.uniform(60, x1 - x0 - 60)) / 30, (yy - rng.uniform(200, SIZE - 200)) / 38)
        if i % 2 == 0:
            board = mix(board, rgb(112, 72, 42), (1 - smooth(0.6, 1.1, eye)) * 0.85)
        color[:, x0:x1] = board * rng.uniform(0.90, 1.06)
        height[:, x0:x1] = 0.5 - 0.03 * part
    place = (np.arange(SIZE) + 0.5) / SIZE * 6 % 1.0
    away = np.minimum(place, 1 - place) * SIZE / 6
    seam = np.exp(-(away / 4.5) ** 2)[None, :]
    height = height + 0.03 * fibre + 0.015 * saw - 0.5 * seam
    return color * ((1 + 0.05 * fibre + 0.012 * saw) * (1 - 0.75 * seam))[..., None], height, 9.0, (0.92, 0.75), (2048, 2048)


def wood_end() -> Surface:
    """Schnittfläche eines Stammes: enge, ungleiche Jahrringe um einen versetzten Kern, Trockenrisse, Rinde am Rand."""
    y, x = np.indices((SIZE, SIZE)).astype(np.float32) / (SIZE - 1) * 2 - 1
    wobble = fractal(3, 3, 1, 3, 0.4)
    out = np.hypot(x, y) * (1 + 0.012 * wobble)
    cx, cy = 0.10, -0.07
    ring = np.hypot(x - cx * (1 - out), y - cy * (1 - out)) * (1 + 0.02 * wobble)
    angle = np.arctan2(y - cy, x - cx)
    widths = np.random.default_rng(2).uniform(0.6, 1.5, 46)
    stops = np.concatenate([[0], np.cumsum(widths)]) / widths.sum() * 0.94
    index = np.clip(np.searchsorted(stops, ring.ravel()).reshape(ring.shape) - 1, 0, 45)
    part = np.clip((ring - stops[index]) / np.diff(stops)[index], 0, 1)
    late = part ** 3 * smooth(0.0, 0.08, 1 - part)
    rough = 0.6 * fractal(60, 60, 8, 4, 0.8) + 0.4 * noise(12, 460, 14)
    color = mix(rgb(190, 158, 114), rgb(134, 96, 60), late * 0.75)
    color = mix(color, rgb(150, 110, 74), (1 - smooth(0.42, 0.50, ring + 0.02 * wobble)) * 0.45)     # Kernholz
    color = mix(color, rgb(136, 126, 112), smooth(-0.5, 1.6, fractal(3, 3, 19, 4)) * 0.45)
    cracks = np.zeros((SIZE, SIZE))
    rng = np.random.default_rng(4)
    for i in range(17):
        turn = rng.uniform(-np.pi, np.pi) + 0.06 * fractal(3, 3, 60 + i, 2)
        away = np.abs(np.angle(np.exp(1j * (angle - turn)))) * ring
        start, stop = (0.02, rng.uniform(0.5, 0.95)) if i < 4 else (rng.uniform(0.3, 0.7), 0.95)
        wide = (0.008 if i < 4 else 0.004) * smooth(start - 0.05, start + 0.25, ring) + 0.0008
        cracks = np.maximum(cracks, np.exp(-(away / wide) ** 2) * (ring > start) * (1 - smooth(stop - 0.1, stop, ring)))
    color = mix(color, rgb(40, 28, 20), cracks * 0.9)
    bark = smooth(0.925, 0.94, out + 0.006 * rough)
    color = mix(color, rgb(82, 66, 54), bark)
    height = 0.5 - 0.05 * late + 0.03 * rough - 0.4 * cracks + 0.1 * bark
    return color * (1 + 0.05 * rough)[..., None], height, 10.0, (0.95, 0.85), (1024, 1024)


def renewed(name: str, saturation: float, tint: np.ndarray, own: float) -> tuple[np.ndarray, np.ndarray]:
    """Bild aus build_model_textures.py: nur die Einteilung (Steine, Schindeln) bleibt, die gemalten Glanzlichter gehen weg."""
    mt.build_surface(name, mt.SURFACES[name])
    old = mt.resize(mt.load(mt.TARGET / f"{name}_albedo.png")[..., :3], SIZE, SIZE)
    for kind in ("albedo", "normal", "orm"):
        for ending in (".png", ".png.import"):
            (mt.TARGET / f"{name}_{kind}{ending}").unlink(missing_ok=True)
    soft = np.stack([mt.blur(old[..., c], 5) for c in range(3)], -1)
    base = soft + (old - soft) * own
    return np.clip(grey(base, 1 - saturation) * tint, 0, 1), mt.luminance(soft)


def shingles() -> Surface:
    base, light = renewed("shingles", 0.35, np.array([1.12, 1.16, 1.20]), 0.35)
    fibre = fibres(300, 6, 20)
    split = np.exp(-(np.abs(fibres(40, 3, 26)) / 0.03) ** 2) * smooth(0.1, 0.9, fractal(12, 8, 31))
    color = base * (1 + 0.11 * fibre - 0.4 * split)[..., None]
    color = mix(color, rgb(98, 104, 74), smooth(1.0, 1.9, fractal(5, 6, 37, 5, 0.75)) * 0.55)
    return color, light + 0.035 * fibre - 0.12 * split, 9.0, (1.0, 0.86), (2048, 2048)


# ------------------------------------------------------------------------------------------ Stein, Stroh, Moos

def rock_photo() -> tuple[np.ndarray, np.ndarray]:
    """Foto der Felswand aus dem Boden (Farbe, Höhe), auf SIZE vergrössert und gleichmässig hell."""
    picture = terrain(ROCK)
    picture = mt.resize(picture, SIZE, SIZE)
    return even(picture[..., :3], 200, 0.6), picture[..., 3]


def rock() -> Surface:
    """Bruchfläche eines Kalksteins: Foto, dazu Körner, helle Adern und Flechten."""
    photo, high = rock_photo()
    grain_ = 0.6 * fractal(120, 120, 5, 4, 0.85) + 0.4 * noise(900, 900, 11)
    light = mt.luminance(photo)
    color = (light / light.mean())[..., None] ** 0.75 * mix(rgb(138, 134, 126), rgb(154, 143, 126), smooth(-1, 1.5, fractal(3, 3, 15)))
    veins = np.exp(-(np.abs(fractal(4, 4, 20, 4, 0.5)) / 0.02) ** 2) * smooth(0.3, 1.2, fractal(3, 3, 25))
    color = mix(color, rgb(200, 196, 186), veins * 0.4)
    color = mix(color, rgb(168, 168, 138), smooth(1.1, 1.5, fractal(7, 7, 29, 5, 0.75)) * 0.5)
    return color * (1 + 0.07 * grain_)[..., None], high * 0.55 + 0.02 * grain_, 16.0, (0.98, 0.84), (1024, 1024)


def cliff() -> Surface:
    """Felswand mit waagrechten Bändern: das Foto, dazu Moos."""
    photo, high = rock_photo()
    y, x = np.indices((SIZE, 2 * SIZE))
    # Die Bänder im Foto steigen nach rechts um die Hälfte an. Über zwei Breiten geschert liegen sie waagrecht und bleiben kachelbar.
    photo, high = photo[(y - x // 2) % SIZE, x % SIZE], high[(y - x // 2) % SIZE, x % SIZE]
    grain_ = 0.6 * fractal(120, 120, 5, 4, 0.85) + 0.4 * noise(900, 900, 11)
    color = grey(photo, 0.4) * np.array([1.42, 1.36, 1.28])
    grain_ = np.hstack([grain_, grain_])
    moss = np.tile(smooth(0.8, 1.7, fractal(6, 14, 33, 5, 0.7)), 2)
    color = mix(color, rgb(92, 98, 58), moss * 0.55)
    return color * (1 + 0.06 * grain_)[..., None], high * 0.7 + 0.02 * grain_, 18.0, (1.0, 0.85), (2048, 1024)


def rubble() -> Surface:
    """Bruchsteinmauer: Steine an der gleichen Stelle wie bisher, ihre Fläche aus dem Felsfoto, sandiger Mörtel."""
    base, light = renewed("rubble", 0.55, np.array([1.02, 1.03, 1.05]), 0.25)
    photo, high = rock_photo()
    detail = mt.luminance(even(photo, 60, 0.9))
    grain_ = 0.5 * fractal(130, 130, 5, 4, 0.85) + 0.5 * noise(900, 900, 11)
    color = base * ((detail / detail.mean()) ** 0.55 * (1 + 0.06 * grain_))[..., None]
    color = mix(color, rgb(112, 116, 84), smooth(1.2, 2.0, fractal(6, 6, 40, 5, 0.75)) * 0.45)
    return color, light + high * 0.22 + 0.02 * grain_, 9.0, (1.0, 0.86), (2048, 2048)


def straw() -> Surface:
    """Stroh: die berechneten Halme, aber matt und ausgebleicht statt goldgelb."""
    color, height, _rough = ht.straw()
    light = mt.luminance(color)
    color = grey(color, 0.42) * np.array([1.22, 1.20, 1.28])
    color = mix(color, rgb(96, 74, 48), smooth(0.8, 1.9, fractal(5, 4, 60)) * 0.35 * (1 - light))
    return color, mt.blur(height, 1), 10.0, (1.0, 0.82), (2048, 2048)


def moss() -> Surface:
    """Moospolster: dichtes Grasfoto stark verkleinert, dazu Kissen und braune Stellen."""
    picture = terrain(GRASS)
    small = mt.resize(picture, SIZE // 4, SIZE // 4)
    many = np.tile(small, (4, 4, 1))
    light = mt.luminance(even(many[..., :3], 60, 0.8))
    cushion = 1 - cells(9, 9, 4, fractal(5, 5, 6) * 30, fractal(5, 5, 9) * 30)[0]
    color = mix(rgb(58, 70, 24), rgb(116, 126, 48), smooth(-1.4, 1.4, (light - light.mean()) / light.std() - cushion + 0.5))
    color = mix(color, rgb(104, 86, 48), smooth(0.9, 1.9, fractal(5, 5, 20, 5, 0.75)) * 0.5)
    height = 0.4 * (1 - cushion) + 0.35 * many[..., 3]
    return color[:SIZE // 2], height[:SIZE // 2], 14.0, (1.0, 0.95), (1024, 512)


# ------------------------------------------------------------------------------------------ Gewebe

def weave(threads: int, seed: int) -> tuple[np.ndarray, np.ndarray]:
    """Leinwandbindung: (Höhe 0–1, Ton je Faden um 0). Fäden sind verschieden dick und nie ganz gerade."""
    rng = np.random.default_rng(seed)
    y, x = np.indices((SIZE, SIZE)).astype(np.float32)
    x = x / SIZE * threads + 0.16 * fractal(6, 30, seed + 1, 3)
    y = y / SIZE * threads + 0.16 * fractal(30, 6, seed + 5, 3)
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    over = (ix + iy) % 2 == 0
    fx, fy = x - ix - 0.5, y - iy - 0.5
    thick = rng.uniform(0.82, 1.0, (2, threads))
    upright = np.sqrt(np.clip(1 - (2 * fx / thick[0][ix % threads]) ** 2, 0, 1)) * (0.62 + 0.38 * np.cos(np.pi * fy))
    lying = np.sqrt(np.clip(1 - (2 * fy / thick[1][iy % threads]) ** 2, 0, 1)) * (0.62 + 0.38 * np.cos(np.pi * fx))
    tones = rng.normal(0, 1, (2, threads))
    return np.where(over, upright, lying), np.where(over, tones[0][ix % threads], tones[1][iy % threads])


def fabric(color: np.ndarray, threads: int, uneven: float, dirt: float, seed: int) -> Surface:
    height, tone = weave(threads, seed)
    fuzz = 0.5 * fractal(150, 150, seed + 20, 3, 0.9) + 0.5 * noise(1000, 1000, seed + 24)
    stains = fractal(3, 3, seed + 30, 5)
    folds = fractal(5, 4, seed + 40, 3, 0.45)
    light = (0.84 + 0.22 * height) * (1 + uneven * tone + 0.035 * fuzz - dirt * smooth(0.0, 2.0, stains))
    return color * light[..., None], height * 0.30 + 0.02 * fuzz + folds * 0.10, 5.0, (1.0, 0.88), (2048, 2048)


def rope() -> Surface:
    """Hanfseil: drei Litzen, um die Achse gedreht, jede aus schrägen Fasern, dazu abstehende Härchen."""
    y, x = np.indices((SIZE, SIZE)).astype(np.float32) / SIZE
    phase = 3 * x + 15 * y                                    # drei Litzen auf einem Umfang
    across = np.mod(phase, 1.0) - 0.5
    strand = np.sqrt(np.clip(1 - (2 * across) ** 2, 0, 1))
    fibre = 0.0
    for i, (turns, rows) in enumerate(((60, -110), (130, -190), (210, -420))):
        fibre = fibre + np.sin(2 * np.pi * (turns * x + rows * y) + 2.2 * fractal(8, 40, 10 + i, 3)) * (0.7 - 0.15 * i)
    fuzz = fractal(30, 160, 20, 4, 0.85)
    light = (0.40 + 0.66 * strand) * (1 + 0.09 * fibre + 0.07 * fuzz)
    color = mix(rgb(150, 126, 92), rgb(178, 158, 124), smooth(-1.2, 1.2, fractal(4, 12, 30)))
    return color * light[..., None], 0.8 * strand + 0.05 * fibre + 0.03 * fuzz, 12.0, (1.0, 0.9), (256, 2048)


# ------------------------------------------------------------------------------------------ Metall, Lack, Leder, Glattes
# Alle vier sind fast farblos: Die Farbe kommt aus den Eckfarben des Modells (prop_shapes.tinted).

def scratches(count: int, seed: int, long: float) -> np.ndarray:
    """Feine gerade Kratzer in alle Richtungen (0–1)."""
    rng = np.random.default_rng(seed)
    result = np.zeros((SIZE, SIZE))
    for _ in range(count):
        length, angle = rng.exponential(long) + 20, rng.uniform(0, np.pi)
        steps = np.arange(int(length))
        x = (rng.uniform(0, SIZE) + steps * np.cos(angle)).astype(int) % SIZE
        y = (rng.uniform(0, SIZE) + steps * np.sin(angle)).astype(int) % SIZE
        result[y, x] = np.maximum(result[y, x], rng.uniform(0.3, 1.0) * np.sin(np.pi * steps / length))
    return np.clip(mt.blur(result, 1) * 3.0, 0, 1)


def metal() -> Surface:
    """Gebrauchtes Metall: feine Kratzer, matte Griffspuren, dunkle Flecken."""
    lines, wear = scratches(1500, 1, 260), fractal(5, 5, 2, 5, 0.7)
    grain_ = noise(900, 900, 9)
    light = 0.92 + 0.05 * wear + 0.02 * grain_ - 0.20 * smooth(0.9, 2.2, fractal(9, 9, 12, 5, 0.75)) + 0.06 * lines
    # Höhe steuert hier vor allem den Glanz: tief = matt.
    return np.ones(3) * light[..., None], 0.5 + 0.10 * wear + 0.02 * grain_ - 0.03 * lines, 3.0, (0.62, 0.30), (1024, 1024)


def lacquer() -> Surface:
    """Gestrichenes Blech oder Holz: leicht wellige Farbe mit Schmutz und einzelnen Abplatzern."""
    chips = smooth(2.15, 2.3, fractal(24, 24, 3, 5, 0.75))
    dirt = smooth(0.2, 2.0, fractal(4, 4, 11, 5, 0.7))
    lines = scratches(260, 5, 160)
    light = 0.98 - 0.16 * dirt - 0.62 * chips + 0.05 * lines
    return np.array([1.0, 0.99, 0.97]) * light[..., None], 0.6 + 0.05 * fractal(40, 40, 21, 3) - 0.10 * dirt - 0.35 * chips, 5.0, (0.85, 0.38), (1024, 1024)


def leather() -> Surface:
    """Leder: Narben aus kleinen Zellen, dazu Falten und blanke Stellen."""
    border, owner, _level = cells(110, 110, 4, fractal(20, 20, 6) * 6, fractal(20, 20, 10) * 6)
    tones = np.random.default_rng(5).uniform(-1, 1, 110 * 110)[owner]
    scar, worn = smooth(0.0, 0.35, border), smooth(-0.5, 1.8, fractal(4, 4, 14, 5, 0.65))
    folds = np.exp(-(np.abs(fractal(8, 6, 25, 4)) / 0.05) ** 2) * 0.5
    light = 0.74 + 0.16 * scar + 0.03 * tones + 0.14 * worn - 0.20 * folds
    return np.array([1.0, 0.98, 0.95]) * light[..., None], 0.35 * scar + 0.2 * worn - 0.25 * folds, 7.0, (0.9, 0.5), (1024, 1024)


def smooth_skin() -> Surface:
    """Glatte Dinge: Obst, Gemüse, Keramik, Kunststoff, Wachs. Nur feine Sprenkel und kaum sichtbare Dellen."""
    speck = smooth(1.5, 2.4, fractal(70, 70, 3, 3, 0.8))
    broad, fine = fractal(6, 6, 9, 5, 0.65), noise(700, 700, 17)
    light = 0.95 + 0.045 * broad + 0.015 * fine - 0.10 * speck
    warm = 1 + 0.012 * fractal(5, 5, 23, 3)[..., None] * np.array([1.0, 0.2, -1.0])
    return warm * light[..., None], 0.5 + 0.04 * broad + 0.015 * fine - 0.05 * speck, 4.0, (0.75, 0.42), (1024, 1024)


BUILD: dict[str, Callable[[], Surface]] = {
    "bark_fir": bark_fir, "bark_beech": bark_beech, "bark_birch": bark_birch,
    "log_peeled": log_peeled, "wood_dead": wood_dead, "planks_fresh": planks_fresh, "wood_end": wood_end, "shingles": shingles,
    "rock": rock, "cliff": cliff, "rubble": rubble, "straw": straw, "moss": moss, "rope": rope,
    "canvas": lambda: fabric(rgb(116, 118, 86), 420, 0.05, 0.10, 3),
    "metal": metal, "lacquer": lacquer, "leather": leather, "smooth": smooth_skin,
    # Heller, farbloser Stoff: Fahnen, Kissen und Vorhänge bekommen ihre Farbe über die Eckfarben.
    "cloth": lambda: fabric(rgb(246, 244, 240), 480, 0.03, 0.05, 7),
}


def shrink(picture: np.ndarray, width: int, height: int) -> np.ndarray:
    """Verkleinert um ganze Faktoren (Mittelwert)."""
    a, b = picture.shape[0] // height, picture.shape[1] // width
    return picture.reshape(height, a, width, b, -1).mean((1, 3))


def write(name: str) -> None:
    color, height, strength, (deep, high), (width, tall) = BUILD[name]()
    if (color.shape[1], color.shape[0]) != (width, tall):
        color, height = shrink(color, width, tall), shrink(height[..., None], width, tall)[..., 0]
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    normal = np.dstack([-dx, dy, np.ones_like(dx)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    spread = np.clip((height - np.percentile(height, 1)) / max(np.ptp(np.percentile(height, (1, 99))), 1e-5), 0, 1)
    occlusion = np.clip(1.0 + (height - mt.blur(height, 10)) * 2.5, 0.35, 1.0)
    mt.save(f"{name}_albedo", np.clip(color, 0, 1), is_jpeg=True)
    mt.save(f"{name}_normal", normal * 0.5 + 0.5, is_normal=True, is_jpeg=True)
    mt.save(f"{name}_orm", np.dstack([occlusion, deep + (high - deep) * spread, np.full_like(height, float(name == "metal"))]), is_jpeg=True)


if __name__ == "__main__":
    for surface in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or list(BUILD):
        write(surface)
