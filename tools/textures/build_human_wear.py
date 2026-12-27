# Bilder für Haare, Kleider und Schuhe der Menschen aus dem freien MakeHuman-Paket (CC0). Läuft IN Blender:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_human_wear.py -- <MakeHuman-Dateien> [Namen]
#
#   human_wear_<name>.jpg          Stoff als Verhältnis zur mittleren Farbe des Teils (geteilt durch GAIN): So lässt er sich beliebig färben,
#                                  Falten, Nähte, Knöpfe und gewaschene Stellen bleiben. Die Farbe steht in der Eckenfarbe (make_npcs.py).
#   human_wear_<name>_normal.jpg   Falten als Relief
#   human_hair_<name>.png          Haare: Helligkeit als Verhältnis zur Mitte, Deckkraft = einzelne Haare
#
# Die Netze dazu baut tools/blender/humans/build_wear.py. Schriftzüge und Zeichen auf den Vorlagen werden übermalt.

import glob
import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender" / "humans"))
import build_model_textures as mt  # noqa: E402

ARGUMENTS = sys.argv[sys.argv.index("--") + 1:]
RAW = Path(ARGUMENTS[0])
WEAR = mt.REPO_ROOT / "tools" / "blender" / "humans" / "wear"
GAIN: float = 3.0                                # wie WEAR_GAIN in human_wear.gdshader (linear)
SIZE: int = 2048

# Stück → Vorlage, Teile ohne Farbton (nur Hell und Dunkel, sonst schimmert die alte Farbe durch), übermalte Zeichen (Mitte x, y, Halbmesser in UV)
CLOTHES: dict[str, tuple[str, tuple[int, ...], list[tuple[float, float, float]]]] = {
    "longsleeve": ("male_casualsuit02", (0,), [(0.515, 0.80, 0.115)]), "shirt": ("male_casualsuit03", (0,), []),
    "tee": ("male_casualsuit04", (1,), [(0.515, 0.80, 0.115)]), "jacket": ("male_casualsuit05", (0, 2, 3), []),
    "suit": ("male_elegantsuit01", (0, 1, 2), []), "dungarees": ("male_worksuit01", (0, 1), []),
    "tee_f": ("female_casualsuit01", (0,), [(0.79, 0.78, 0.105)]), "blouse": ("female_elegantsuit01", (0, 1), []),
    "shoes_leather": ("shoes01", (), []), "shoes_hiking": ("shoes02", (), []), "shoes_black": ("shoes04", (), [])}
HAIR: dict[str, str] = {
    "short": "short04", "messy": "short02", "curly_short": "short01", "side": "short03", "bob": "bob01", "bob_light": "bob02",
    "long": "long01", "ponytail": "ponytail01", "braid": "braid01", "afro": "afro01"}


def linear(srgb: np.ndarray) -> np.ndarray:
    return np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)


def srgb(value: np.ndarray) -> np.ndarray:
    value = np.clip(value, 0, 1)
    return np.where(value <= 0.0031308, value * 12.92, 1.055 * value ** (1 / 2.4) - 0.055)


def find(folder: str, ending: str) -> Path | None:
    files = [f for f in glob.glob(f"{RAW.as_posix()}/**/{folder}/*{ending}", recursive=True)]
    return Path(files[0]) if files else None


def save_jpeg(name: str, pixels: np.ndarray, is_normal: bool) -> None:
    height, width = pixels.shape[:2]
    image = bpy.data.images.new(name, width, height)
    image.pixels.foreach_set(np.dstack([pixels, np.ones((height, width))])[::-1].astype(np.float32).ravel())
    path = mt.TARGET / f"{name}.jpg"
    image.filepath_raw, image.file_format = str(path), "JPEG"
    image.save(quality=92)
    mt.write_import_settings(path, is_normal, False)


def part_map(name: str) -> np.ndarray:
    """Nummer des Teils (Hemd, Hose …) je Bildpunkt, −1 = nicht benutzt. Zeile 0 = oben."""
    data = np.load(WEAR / f"{name}.npz")
    result = np.full((SIZE, SIZE), -1, dtype=np.int32)
    for face, corners, part in zip(data["faces"], data["uvs"], data["parts"]):
        ring = corners[face >= 0] * SIZE
        low, high = np.floor(ring.min(0)).astype(int), np.ceil(ring.max(0)).astype(int) + 1
        x, y = np.meshgrid(np.arange(max(low[0], 0), min(high[0], SIZE)), np.arange(max(low[1], 0), min(high[1], SIZE)))
        inside = np.zeros(x.shape, dtype=bool)
        for i in range(1, len(ring) - 1):                     # Dreiecke der Fläche
            a, b, c = ring[0], ring[i], ring[i + 1]
            sides = [(q[0] - p[0]) * (y + 0.5 - p[1]) - (q[1] - p[1]) * (x + 0.5 - p[0]) for p, q in ((a, b), (b, c), (c, a))]
            inside |= np.all([s >= -2 for s in sides], axis=0) | np.all([s <= 2 for s in sides], axis=0)
        result[SIZE - 1 - y[inside], x[inside]] = part
    return result


def paint_over(image: np.ndarray, spots: list[tuple[float, float, float]], uvs_used: np.ndarray) -> np.ndarray:
    """Ersetzt runde Stellen durch den Stoff daneben (gleiche Reihe, um den Durchmesser versetzt), weich eingeblendet."""
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    for u, v, radius in spots:
        away = np.hypot(x - u * SIZE, (SIZE - y) - v * SIZE) / (radius * SIZE)
        cover = np.clip((1.12 - away) / 0.12, 0, 1)[..., None]
        ring = (away > 1.15) & (away < 1.45) & uvs_used
        plain = np.median(image[ring], axis=0)
        rng = np.random.default_rng(3)
        grain = mt.blur(rng.normal(0, 0.10, (SIZE, SIZE)).astype(np.float32), 1)[..., None]
        image = image * (1 - cover) + plain * (1 + grain) * cover
    return image


def clothes(name: str) -> None:
    source, plain_parts, spots = CLOTHES[name]
    color = linear(mt.resize(mt.load(find(source, "_diffuse.png"))[..., :3], SIZE, SIZE).astype(np.float64))
    shade_file, normal_file = find(source, "_ao.png"), find(source, "_normal.png")
    where = part_map(name)
    color = paint_over(color, spots, where >= 0)
    ratio = np.ones_like(color)
    for part in np.unique(where[where >= 0]):
        used = where == part
        wide = mt.grow(used, 6)                              # Rand mitnehmen, sonst blitzt an den Nähten der Hintergrund
        tone = np.maximum(np.median(color[used], axis=0), 0.004)
        piece = color / tone
        piece = piece * 0.45 + (piece @ np.array([0.3, 0.59, 0.11]))[..., None] * 0.55      # sonst schimmert die alte Farbe durch
        if part in plain_parts:
            grey = color @ np.array([0.3, 0.59, 0.11])
            grey = grey / max(float(np.median(grey[used])), 0.004)
            piece = np.repeat(np.where(grey > 1, 1 + (np.minimum(grey, 6) - 1) * 0.16, grey)[..., None], 3, axis=2)      # Streifen nur angedeutet
        fresh = wide & (used | (where < 0))
        ratio[fresh] = piece[fresh]
    if shade_file is not None:
        shade = mt.resize(mt.load(shade_file)[..., :3], SIZE, SIZE)[..., :1]
        ratio = ratio * np.clip(shade, 0.25, 1) ** 0.9
    save_jpeg(f"human_wear_{name}", srgb(ratio / GAIN), False)
    if normal_file is not None:
        save_jpeg(f"human_wear_{name}_normal", mt.resize(mt.load(normal_file)[..., :3], SIZE, SIZE), True)
    print(name, "Relief" if normal_file else "ohne Relief", "Teile", np.unique(where), "genutzt", round(float((where >= 0).mean()), 2))


def hair(name: str) -> None:
    pixels = mt.load(find(HAIR[name], "_diffuse.png"))
    light, alpha = linear(pixels[..., :3]) @ np.array([0.3, 0.59, 0.11]), pixels[..., 3]
    solid = alpha > 0.6
    middle = np.quantile(light[solid & (light > 0.0015)], 0.6)
    ratio = np.where(alpha > 0.02, light / middle, 1.0)
    ratio = np.clip(ratio, 0.0, 6.0) ** (0.62 if name in ("short", "curly_short", "afro", "braid", "bob") else 0.8)      # schwarze Vorlagen: Kontrast mildern
    grey = srgb(np.clip(ratio, 0.08, GAIN) / GAIN)
    known = alpha > 0.25                                      # Farbe über den Rand hinausziehen, sonst entstehen dunkle Säume
    alpha = alpha * (part_map("hair_" + name) >= 0)           # ohne Schriftzug am Bildrand
    rgb = mt.fill(np.repeat(grey[..., None], 3, axis=2).astype(np.float32), known)
    mt.save(f"human_hair_{name}", np.dstack([rgb, alpha]), has_alpha=True)
    print("Haar", name, "Mitte", round(float(middle), 4), "deckend", round(float(solid.mean()), 2))


wanted = ARGUMENTS[1:]
for piece_name in CLOTHES:
    if not wanted or piece_name in wanted:
        clothes(piece_name)
for style in HAIR:
    if not wanted or "hair_" + style in wanted:
        hair(style)
