# Oberflächen der Häuser aus Foto-Materialien (Poly Haven, CC0): Putz, Bretter, Ziegel, Schiefer, Pflaster. Läuft IN Blender:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_photo_surfaces.py -- <Rohdaten> [Namen]
#
# <Rohdaten>: Ordner mit <Name>_albedo.jpg, <Name>_normal.jpg (OpenGL) und <Name>_orm.jpg in 2K (Namen: SOURCES). Er liegt nicht im
# Projekt. Die Bilder ersetzen die berechneten aus build_house_textures.py und build_model_textures.py unter gleichem Namen.
#
# Die EINTEILUNG bleibt (6 Bretter, 8 Reihen auf dem Dach), denn daran hängen die Modelle. Auch die mittlere Farbe bleibt nah
# bei der alten, weil die Häuser ihre Farbtöne darüber legen (Eckenfarben). Vom Foto kommen Maserung, Flecken und Unebenheiten.

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_house_textures as ht  # noqa: E402
import build_model_textures as mt  # noqa: E402

SOURCES = ("yellow_plaster", "white_plaster_rough_01", "weathered_planks", "grey_roof_tiles_02", "cobblestone_floor_04", "clay_roof_tiles_02")
RAW = Path(sys.argv[sys.argv.index("--") + 1])
SIZE: int = 2048
BOARDS: int = 6
# Mittlere Farbe der bisherigen Bretter. Die Häuser legen ihre Farbtöne darüber, darum bleiben die neuen in der Nähe.
WOOD = {name: np.array(color) for name, color in {
    "planks": (0.597, 0.447, 0.318), "planks_dark": (0.4, 0.28, 0.205), "planks_painted": (0.944, 0.944, 0.944)}.items()}

Maps = tuple[np.ndarray, np.ndarray, np.ndarray]    # Farbe, Normale, ORM (0–1, Zeile 0 = oben)


def photo(name: str) -> Maps:
    return tuple(mt.load(RAW / f"{name}_{kind}.jpg")[..., :3] for kind in ("albedo", "normal", "orm"))


def even(rgb: np.ndarray, radius: int, amount: float) -> np.ndarray:
    """Grosse helle und dunkle Flecken abschwächen, damit man die Wiederholung nicht sieht (grosse Flecken macht der Shader)."""
    small = mt.resize(rgb, rgb.shape[1] // 8, rgb.shape[0] // 8)       # klein gerechnet geht es viel schneller
    small = np.stack([mt.blur(small[..., c], max(radius // 8, 1)) for c in range(3)], -1)
    broad = mt.resize(small, rgb.shape[1], rgb.shape[0])
    return rgb * (1 - amount + amount * rgb.mean((0, 1)) / np.maximum(broad, 0.02))


def toned(rgb: np.ndarray, target: np.ndarray, own_color: float, contrast: float = 1.0) -> np.ndarray:
    """Mittlere Farbe = target. own_color: so viel vom Farbspiel des Fotos bleibt (der Rest ist nur hell und dunkel)."""
    light = mt.luminance(rgb)
    grey = (light / light.mean())[..., None]
    colored = rgb / rgb.mean((0, 1))
    share = grey * (1 - own_color) + colored * own_color
    return np.clip(target * np.clip(share, 0.05, 3.0) ** contrast, 0, 1)


def write(name: str, maps: Maps) -> None:
    rgb, normal, orm = maps
    mt.save(f"{name}_albedo", np.clip(rgb, 0, 1))
    mt.save(f"{name}_normal", np.clip(normal, 0, 1), is_normal=True)
    mt.save(f"{name}_orm", np.clip(np.stack([orm[..., 0], orm[..., 1], np.zeros(orm.shape[:2])], -1), 0, 1), is_normal=True)
    print("fertig:", name)


def add_normals(a: np.ndarray, b: np.ndarray, strength: float = 1.0) -> np.ndarray:
    xy = (a[..., :2] - 0.5) + (b[..., :2] - 0.5) * strength
    z = np.sqrt(np.clip(0.25 - (xy ** 2).sum(-1), 0.01, None))
    return np.concatenate([xy + 0.5, z[..., None] + 0.5], -1)


def plaster() -> Maps:
    """Alter Kalkputz: Farbe und Kratzer vom gelben Putz, die grobe Körnung vom rauen."""
    rgb, normal, orm = photo("yellow_plaster")
    rough_rgb, rough_normal, _ = photo("white_plaster_rough_01")
    grain = mt.luminance(even(rough_rgb, 60, 1.0))
    base = toned(even(rgb, 170, 0.75), np.array([0.95, 0.91, 0.84]), 0.2, 0.7)
    return base * (0.72 + 0.28 * grain / grain.mean())[..., None], add_normals(normal, rough_normal, 0.8), orm


def boards() -> list[Maps]:
    """Die einzelnen Bretter des Fotos, an den dunklen Fugen getrennt."""
    rgb, normal, orm = photo("weathered_planks")
    column = mt.luminance(rgb).mean(0)
    wide = np.convolve(np.pad(column, 60, mode="wrap"), np.ones(121) / 121, "valid")
    dark = column / wide
    seams: list[int] = []
    for x in np.argsort(dark):
        if dark[x] > 0.72:
            break
        if all(min(abs(x - s), SIZE - abs(x - s)) > 120 for s in seams):
            seams.append(int(x))
    seams.sort()
    print("Fugen:", seams)
    found = [tuple(m[:, a + 3:b - 3] for m in (rgb, normal, orm)) for a, b in zip(seams, seams[1:]) if 150 < b - a < 420]
    # Bretter mit einer grossen hellen Absplitterung weglassen: Die sähe man auf jeder Wand wieder.
    chips = [float(mt.blur(mt.luminance(b[0]), 14).max() / mt.luminance(b[0]).mean()) for b in found]
    order = np.argsort(chips)
    return [found[i] for i in order[:BOARDS]]


def planks(name: str, target: np.ndarray, own_color: float, contrast: float, seed: int, size: int = SIZE) -> Maps:
    """Sechs Bretter nebeneinander. Fuge und runde Kanten wie bisher, die Maserung kommt vom Foto."""
    rng = np.random.default_rng(seed)
    source = boards()
    order = rng.permutation(len(source))
    result = [np.zeros((size, size, 3)) for _ in range(3)]
    for i in range(BOARDS):
        x0, x1 = round(i * size / BOARDS), round((i + 1) * size / BOARDS)
        piece = source[order[i % len(source)]]
        shift, flip = int(rng.integers(0, SIZE)), rng.random() < 0.5
        for k, m in enumerate(piece):
            m = np.roll(mt.resize(m, x1 - x0, size), shift * size // SIZE, axis=0)
            if flip and i >= len(source):
                m = m[:, ::-1]
            if k == 0:
                m = toned(m, target * rng.uniform(0.86, 1.12), own_color, contrast)
            result[k][:, x0:x1] = m
    rgb, normal, orm = result
    place = (np.arange(size) + 0.5) / size * BOARDS % 1.0
    away = np.minimum(place, 1 - place) * size / BOARDS / (size / 1024)      # Bildpunkte bis zur Fuge
    seam = np.exp(-(away / 2.2) ** 2)[None, :]
    lean = np.exp(-away / 4.0) * np.where(place < 0.5, -1.0, 1.0) * 0.28
    normal[..., 0] += lean[None, :]
    orm[..., 0] *= 1 - 0.75 * seam
    return rgb * (1 - 0.78 * seam)[..., None], normal, orm


def roof_tiles() -> Maps:
    """Hohlziegel: Form wie bisher, Farben der echten Ziegel, dazu Körnung, Russ und Flechten."""
    rgb, _, _ = photo("clay_roof_tiles_02")
    pixels = rgb.reshape(-1, 3)[::37]
    order = np.argsort(mt.luminance(pixels))
    inner = order[int(len(order) * 0.35):int(len(order) * 0.93)]
    tones = np.array([pixels[p].mean(0) for p in np.array_split(inner, 24)])
    tones = tones * 0.65 + mt.luminance(tones)[:, None] * 0.35                       # weniger grelles Orange
    ht.shades = lambda name, count=24: tones
    color, height, rough = ht.roof_tiles()
    grain_rgb, grain_normal, _ = photo("white_plaster_rough_01")
    grain = mt.luminance(even(grain_rgb, 40, 1.0))
    color = color * (0.45 + 0.55 * grain / grain.mean())[..., None]
    stains = mt.luminance(even(photo("yellow_plaster")[0], 120, 1.0))
    stains = (stains - stains.mean()) / stains.std()
    cloud = sum(ht.noise(n, n, 50 + n) * w for n, w in ((4, 0.7), (11, 0.5), (29, 0.4), (83, 0.35), (211, 0.3)))
    soot = ht.smooth(-0.5, 1.3, cloud - 0.25 * stains)[..., None]
    lichen = (ht.smooth(0.75, 1.0, cloud * 0.4 + ht.noise(97, 97, 53) * 0.7 + ht.noise(230, 230, 54) * 0.5))[..., None]
    color = color * (1 - 0.5 * soot)
    color = color * (1 - 0.6 * lichen) + np.array([0.50, 0.50, 0.38]) * 0.6 * lichen
    mt.save_surface("roof_tiles", np.clip(color, 0, 1), height, 9.0, rough)
    normal = add_normals(mt.load(mt.TARGET / "roof_tiles_normal.png")[..., :3], grain_normal, 0.7)
    return color, normal, mt.load(mt.TARGET / "roof_tiles_orm.png")[..., :3]


def slate() -> Maps:
    """Schiefer: acht Reihen aus dem Foto, geschnitten an den Fugen der Reihen."""
    maps = photo("grey_roof_tiles_02")
    row = mt.luminance(maps[0]).mean(1)
    step = SIZE / 11
    offsets = [sum(row[int(o + k * step) % SIZE] for k in range(11)) for o in range(int(step))]
    top = int(np.argmin(offsets))
    print("Schiefer: Fuge bei", top)
    rgb, normal, orm = (mt.resize(np.roll(m, -top, axis=0)[:round(8 * step)], SIZE, SIZE) for m in maps)
    return toned(even(rgb, 200, 0.5), rgb.mean((0, 1)) * 0.92, 0.9), normal, orm


def cobble() -> Maps:
    rgb, normal, orm = photo("cobblestone_floor_04")
    grey = mt.luminance(rgb)[..., None]
    rgb = grey * 0.35 + rgb * 0.65
    return toned(even(rgb, 200, 0.6), rgb.mean((0, 1)) * 0.9, 0.95), normal, orm


BUILD = {
    "plaster": plaster, "roof_tiles": roof_tiles, "slate": slate, "cobble": cobble,
    "planks": lambda: planks("planks", WOOD["planks"] * np.array([0.92, 0.96, 1.02]), 0.55, 1.05, 1),
    "planks_dark": lambda: planks("planks_dark", WOOD["planks_dark"] * np.array([0.95, 1.0, 1.06]), 0.6, 1.1, 2),
    "planks_painted": lambda: planks("planks_painted", WOOD["planks_painted"], 0.0, 0.45, 3),
}

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 2:] or list(BUILD)
    for surface in wanted:
        write(surface, BUILD[surface]())
