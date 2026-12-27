# Macht aus den Konzeptbildern (documentation/grafik/bilder/) die Texturen der Modelle.
# Läuft IN Blender (dort sind numpy und das Laden von Bildern eingebaut):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_model_textures.py
#
# Nur einzelne Oberflächen: am Ende « -- rubble rope» anhängen (Namen aus SURFACES).
#
# Ergebnis in assets/textures/models/:
#   <name>_albedo.png   Farbe, kachelbar
#   <name>_normal.png   Oberflächen-Richtung (OpenGL), aus der Helligkeit abgeleitet
#   <name>_orm.png      Rot = Umgebungsverdeckung, Grün = Rauheit, Blau = Metall (0)
#   foliage_atlas.png   Laub mit Transparenz, 2 × 2 Felder (siehe build_foliage_atlas)
#
# Farben anpassen: Tabelle SURFACES unten (Sättigung, Helligkeit, Farbton) – dann Skript neu ausführen.

import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from texture_import import write_import_settings  # noqa: E402

REPO_ROOT: Path = Path(__file__).resolve().parents[2]
IMAGES: Path = REPO_ROOT / "documentation" / "grafik" / "bilder"
TARGET: Path = REPO_ROOT / "assets" / "textures" / "models"

# Pro Oberfläche: Bild, Ausschnitt (x0, y0, x1, y1) in Pixeln oder None, Grösse der Textur, Sättigung,
# Farbfaktor (R, G, B), Kontrast, Stärke der Normalen, Rauheit (dunkel, hell), «flatten» = grosse
# Hell-Dunkel-Verläufe entfernen (nötig bei Ausschnitten aus Konzeptblättern mit gemaltem Licht).
# Freiwillig: «boards» = Zeilen (von, bis) liegender Bretter; sie werden aufgestellt und gleich breit nebeneinander
# gelegt. «blend» = Anteil des Bildes, der für die nahtlose Wiederholung überblendet wird (Standard 0,2).
SURFACES: dict[str, dict] = {
    "planks": {"image": "stiltest/kit_holz_planks_texture.png", "crop": None, "size": (1024, 1024),
               "saturation": 0.72, "tint": (0.90, 0.86, 0.82), "contrast": 1.0, "normal": 3.0,
               "roughness": (0.95, 0.78), "flatten": False, "tile_x": False},
    "bark_fir": {"image": "vegetation/bark_fir_texture.png", "crop": None, "size": (1024, 1024),
                 "saturation": 1.2, "tint": (0.72, 0.58, 0.47), "contrast": 1.9, "normal": 10.0,
                 "roughness": (1.0, 0.88), "flatten": False, "tile_x": True},
    "bark_birch": {"image": "vegetation/bark_birch_texture.png", "crop": None, "size": (1024, 1024),
                   "saturation": 0.75, "tint": (0.94, 0.94, 0.94), "contrast": 1.25, "normal": 6.0,
                   "roughness": (0.95, 0.75), "flatten": False, "tile_x": True},
    "rock": {"image": "stiltest/rock_small_concept.png", "crop": (300, 430, 640, 700), "size": (512, 512),
             "saturation": 0.8, "tint": (0.98, 0.98, 0.98), "contrast": 1.1, "normal": 4.0,
             "roughness": (0.98, 0.85), "flatten": True, "tile_x": True},
    "bark_beech": {"image": "vegetation/bark_beech_texture.png", "crop": None, "size": (1024, 1024),
                   "saturation": 0.8, "tint": (0.92, 0.93, 0.92), "contrast": 1.3, "normal": 8.0,
                   "roughness": (0.95, 0.8), "flatten": False, "tile_x": True},
    "moss": {"image": "vegetation/moss_patch_concept.png", "crop": (200, 190, 560, 330), "size": (512, 256),
             "saturation": 0.8, "tint": (0.85, 0.90, 0.85), "contrast": 1.2, "normal": 5.0,
             "roughness": (1.0, 0.95), "flatten": True, "tile_x": True},
    "cliff": {"image": "vegetation/rock_cliff_kit_style.png", "crop": (0, 822, 1536, 1020), "size": (1024, 512),
              "saturation": 0.8, "tint": (0.95, 0.96, 0.96), "contrast": 1.1, "normal": 5.0,
              "roughness": (0.98, 0.85), "flatten": False, "tile_x": True, "stack": 2},
    "wood_dead": {"image": "vegetation/bark_fir_texture.png", "crop": None, "size": (1024, 1024),
                  "saturation": 0.35, "tint": (1.12, 1.08, 1.02), "contrast": 1.25, "normal": 8.0,
                  "roughness": (0.98, 0.85), "flatten": False, "tile_x": True},
    # --- Bausätze (Auftrag 5) ---
    "planks_dark": {"image": "bausatz/kit_holz_planks_dark_texture.png", "crop": None, "size": (1024, 1024),
                    "boards": [(150, 296), (296, 443), (443, 582), (582, 722), (722, 875), (875, 1024)], "blend": 0.1,
                    "saturation": 0.8, "tint": (1.0, 0.97, 0.95), "contrast": 1.0, "normal": 3.0,
                    "roughness": (0.95, 0.8), "flatten": False, "tile_x": False},
    "planks_fresh": {"image": "bausatz/kit_holz_planks_fresh_texture.png", "crop": None, "size": (1024, 1024),
                     "boards": [(125, 254), (254, 387), (387, 510), (510, 636), (636, 767), (767, 893)], "blend": 0.1,
                     "saturation": 0.75, "tint": (0.90, 0.88, 0.86), "contrast": 1.0, "normal": 3.0,
                     "roughness": (0.9, 0.75), "flatten": False, "tile_x": False},
    # Helle, farblose Bretter aus demselben Bild: gestrichenes Holz (Fensterläden, Bahnhof) bekommt seine Farbe über
    # die Vertex-Farben.
    "planks_painted": {"image": "stiltest/kit_holz_planks_texture.png", "crop": None, "size": (1024, 1024),
                       "saturation": 0.0, "tint": (1.75, 1.75, 1.75), "contrast": 0.62, "normal": 3.0,
                       "roughness": (0.9, 0.7), "flatten": True, "tile_x": False},
    "log_peeled": {"image": "bausatz/kit_holz_planks_fresh_texture.png", "crop": None, "size": (256, 1024),
                   "boards": [(646, 758)], "blend": 0.15,
                   "saturation": 0.72, "tint": (0.80, 0.72, 0.66), "contrast": 1.7, "normal": 3.0,
                   "roughness": (0.9, 0.75), "flatten": False, "tile_x": True},
    "shingles": {"image": "bausatz/kit_holz_shingles_texture.png", "crop": (0, 88, 1024, 938), "size": (1024, 1024),
                 "blend": 0.03, "saturation": 0.75, "tint": (0.85, 0.82, 0.80), "contrast": 1.0, "normal": 4.0,
                 "roughness": (0.98, 0.82), "flatten": False, "tile_x": True},
    "rubble": {"image": "bausatz/kit_stein_rubble_texture.png", "crop": None, "size": (1024, 1024),
               "blend": 0.05, "saturation": 1.0, "tint": (0.84, 0.80, 0.75), "contrast": 1.15, "normal": 4.5,
               "roughness": (0.98, 0.85), "flatten": False, "tile_x": True},
    "rope": {"image": "bausatz/kit_pionier_rope_texture.png", "crop": (0, 129, 1024, 196), "size": (128, 1024),
             "boards": [(0, 67)], "blend": 0.08, "saturation": 0.7, "tint": (0.95, 0.93, 0.90), "contrast": 1.1, "normal": 3.0,
             "roughness": (1.0, 0.9), "flatten": False, "tile_x": False},
    "canvas": {"image": "bausatz/kit_pionier_canvas_texture.png", "crop": None, "size": (1024, 1024),
               "blend": 0.05, "saturation": 0.75, "tint": (0.95, 0.97, 0.95), "contrast": 1.0, "normal": 4.0,
               "roughness": (1.0, 0.9), "flatten": False, "tile_x": True},
    # Heller, farbloser Stoff aus demselben Bild: Fahnen und Wimpel bekommen ihre Farbe über die Vertex-Farben.
    "cloth": {"image": "bausatz/kit_pionier_canvas_texture.png", "crop": None, "size": (1024, 1024),
              "blend": 0.05, "saturation": 0.0, "tint": (2.35, 2.35, 2.35), "contrast": 0.8, "normal": 4.0,
              "roughness": (1.0, 0.9), "flatten": True, "tile_x": True},
}

ATLAS_CELL: int = 1024


# ------------------------------------------------------------------------------------------ Bilder lesen/schreiben

def load(path: Path) -> np.ndarray:
    """Bild als Feld (Höhe, Breite, 4) mit Werten 0–1, erste Zeile oben, Farben wie in der Datei (sRGB)."""
    image = bpy.data.images.load(str(path))
    width, height = image.size
    pixels = np.empty(width * height * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return pixels.reshape(height, width, 4)[::-1].copy()


def save(name: str, pixels: np.ndarray, is_normal: bool = False, has_alpha: bool = False, is_jpeg: bool = False) -> None:
    """is_jpeg: viel kleinere Datei, für Reliefs mit feinem Rauschen (Fell)."""
    height, width = pixels.shape[:2]
    if pixels.shape[2] == 3:
        pixels = np.dstack([pixels, np.ones((height, width), dtype=np.float32)])
    image = bpy.data.images.new(name, width, height, alpha=has_alpha)
    image.alpha_mode = "STRAIGHT"
    image.pixels.foreach_set(np.clip(pixels[::-1], 0.0, 1.0).astype(np.float32).ravel())
    path = TARGET / f"{name}.{'jpg' if is_jpeg else 'png'}"
    image.filepath_raw = str(path)
    image.file_format = "JPEG" if is_jpeg else "PNG"
    image.save(quality=90)
    bpy.data.images.remove(image)
    write_import_settings(path, is_normal, has_alpha)
    print(f"[model_textures] {path.relative_to(REPO_ROOT).as_posix()}: {width} × {height}")


# ------------------------------------------------------------------------------------------ Bildbearbeitung

def sample(image: np.ndarray, x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """Farbwerte an beliebigen Stellen (bilinear); ausserhalb des Bildes 0."""
    height, width = image.shape[:2]
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[..., None], (y - y0)[..., None]

    def at(ix: np.ndarray, iy: np.ndarray) -> np.ndarray:
        inside = (ix >= 0) & (ix < width) & (iy >= 0) & (iy < height)
        return image[np.clip(iy, 0, height - 1), np.clip(ix, 0, width - 1)] * inside[..., None]

    return ((at(x0, y0) * (1 - fx) + at(x0 + 1, y0) * fx) * (1 - fy)
            + (at(x0, y0 + 1) * (1 - fx) + at(x0 + 1, y0 + 1) * fx) * fy)


def resize(image: np.ndarray, width: int, height: int) -> np.ndarray:
    x = (np.arange(width) + 0.5) * image.shape[1] / width - 0.5
    y = (np.arange(height) + 0.5) * image.shape[0] / height - 0.5
    grid_x, grid_y = np.meshgrid(np.clip(x, 0, image.shape[1] - 1.001), np.clip(y, 0, image.shape[0] - 1.001))
    return sample(image, grid_x, grid_y)


def blur(channel: np.ndarray, radius: int) -> np.ndarray:
    """Weichzeichner über den Rand hinweg (kachelbar): dreimal Mittelwert, fast wie Gauss."""
    result = channel
    for _ in range(3):
        for axis in (0, 1):
            total = np.zeros_like(result)
            for offset in range(-radius, radius + 1):
                total += np.roll(result, offset, axis)
            result = total / (2 * radius + 1)
    return result


def make_tileable(image: np.ndarray, axis: int, share: float = 0.2) -> np.ndarray:
    """Blendet das Bildende weich in den Anfang über, damit sich die Textur ohne Kante wiederholt."""
    image = np.moveaxis(image, axis, 0)
    band = int(image.shape[0] * share)
    kept = image[:-band].copy()
    t = np.linspace(0.0, 1.0, band)[:, None, None]
    t = t * t * (3 - 2 * t)
    kept[:band] = image[-band:] * (1 - t) + image[:band] * t
    return np.moveaxis(kept, 0, axis)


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
    if rgb.shape[0] % 2 or rgb.shape[1] % 2:  # ungerade Grösse: letzte Zeile/Spalte verdoppeln
        odd = ((0, rgb.shape[0] % 2), (0, rgb.shape[1] % 2))
        return fill(np.pad(rgb, (*odd, (0, 0)), "edge"), np.pad(known, odd, "edge"))[:rgb.shape[0], :rgb.shape[1]]
    height, width = rgb.shape[0] // 2, rgb.shape[1] // 2
    blocks = (rgb * weight).reshape(height, 2, width, 2, 3).sum(axis=(1, 3))
    count = weight.reshape(height, 2, width, 2, 1).sum(axis=(1, 3))
    small = fill(blocks / np.maximum(count, 1e-4), count[..., 0] > 0)
    return rgb * weight + resize(small, rgb.shape[1], rgb.shape[0]) * (1 - weight)


def luminance(rgb: np.ndarray) -> np.ndarray:
    return rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)


def grade(rgb: np.ndarray, saturation: float, tint: tuple, contrast: float) -> np.ndarray:
    gray = luminance(rgb)[..., None]
    rgb = gray + (rgb - gray) * saturation
    mean = rgb.mean(axis=(0, 1), keepdims=True)
    return np.clip((mean + (rgb - mean) * contrast) * np.array(tint), 0.0, 1.0)


# ------------------------------------------------------------------------------------------ Oberflächen

def build_surface(name: str, settings: dict) -> None:
    rgb = load(IMAGES / settings["image"])[..., :3]
    if settings["crop"] is not None:
        x0, y0, x1, y1 = settings["crop"]
        rgb = rgb[y0:y1, x0:x1]
    if settings["flatten"]:
        light = blur(luminance(rgb), 24)[..., None]
        rgb = rgb * (light.mean() / np.maximum(light, 0.05))
    if "boards" in settings:
        width = settings["size"][0] // len(settings["boards"]) + 1
        rgb = np.hstack([resize(np.rot90(rgb[y0:y1]), width, rgb.shape[1]) for y0, y1 in settings["boards"]])
    blend = settings.get("blend", 0.2)
    rgb = make_tileable(rgb, 0, blend)
    if settings["tile_x"]:
        rgb = make_tileable(rgb, 1, blend)
    if settings.get("stack", 1) > 1:  # flache Streifen mehrfach übereinander, seitlich versetzt
        rgb = np.vstack([np.roll(rgb, i * rgb.shape[1] * 2 // 5, 1) for i in range(settings["stack"])])
    rgb = resize(rgb, *settings["size"])
    rgb = grade(rgb, settings["saturation"], settings["tint"], settings["contrast"])
    save_surface(name, rgb, blur(luminance(rgb), 1), settings["normal"], settings["roughness"])


def save_surface(name: str, rgb: np.ndarray, height: np.ndarray, strength: float, roughness: tuple[float, float]) -> None:
    """Speichert Farbe, Normalen (aus dem Höhenbild, «strength» = Stärke) und ORM einer Oberfläche.
    roughness: Rauheit an den tiefsten und an den höchsten Stellen."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    normal = np.dstack([-dx, dy, np.ones_like(dx)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    spread = (height - height.min()) / max(np.ptp(height), 1e-5)
    occlusion = np.clip(1.0 + (height - blur(height, 8)) * 3.0, 0.45, 1.0)
    dark, bright = roughness
    save(f"{name}_albedo", rgb)
    save(f"{name}_normal", normal * 0.5 + 0.5, is_normal=True)
    save(f"{name}_orm", np.dstack([occlusion, dark + (bright - dark) * spread, np.zeros_like(height)]))


def build_wood_end() -> None:
    """Schnittfläche eines Stammes: Jahrringe und Risse, Farben wie im Bild «sitzbank»."""
    size = 256
    y, x = np.mgrid[0:size, 0:size] / (size - 1) * 2 - 1
    angle = np.arctan2(y, x)
    radius = np.hypot(x, y) * (1 + 0.035 * np.sin(3 * angle + 0.7) + 0.02 * np.sin(7 * angle))
    rings = 0.5 + 0.5 * np.sin(radius * 58 + 2.0 * np.sin(2 * angle + 1.0))
    light, dark = np.array([0.76, 0.56, 0.33]), np.array([0.56, 0.36, 0.19])
    rgb = light + (dark - light) * (rings ** 2 * 0.6 + 0.35 * np.clip(radius, 0, 1) ** 4)[..., None]
    rng = np.random.default_rng(4)
    for crack in np.linspace(-np.pi, np.pi, 7, endpoint=False) + rng.uniform(-0.3, 0.3, 7):
        distance = np.abs(np.angle(np.exp(1j * (angle - crack)))) * radius
        inner = rng.uniform(0.05, 0.4)
        rgb *= (1 - 0.65 * np.exp(-(distance / 0.012) ** 2) * (radius > inner))[..., None]
    rgb[radius > 0.93] *= 0.62
    save("wood_end_albedo", rgb)


# ------------------------------------------------------------------------------------------ Laub

def cut_out(sheet: np.ndarray, box: tuple[int, int, int, int]) -> np.ndarray:
    """Schneidet ein Blattbüschel aus und macht den schwarzen Hintergrund durchsichtig."""
    x0, y0, x1, y1 = box
    rgb = sheet[y0:y1, x0:x1, :3]
    alpha = np.clip((rgb.max(axis=2) - 0.07) / 0.11, 0.0, 1.0)
    return np.dstack([rgb, alpha * main_shape(alpha > 0.05)])


def main_shape(mask: np.ndarray) -> np.ndarray:
    """Nur die Form um die Bildmitte behalten: entfernt Blattspitzen der Nachbarn am Rand des Ausschnitts."""
    height, width = mask.shape
    shape = np.zeros_like(mask)
    shape[height // 3:height * 2 // 3, width // 3:width * 2 // 3] = True
    shape &= mask
    count = 0
    while shape.sum() != count:  # wächst in alle Richtungen, bis nichts mehr dazukommt
        count = shape.sum()
        for _ in range(8):
            grown = shape.copy()
            grown[1:] |= shape[:-1]
            grown[:-1] |= shape[1:]
            grown[:, 1:] |= shape[:, :-1]
            grown[:, :-1] |= shape[:, 1:]
            shape = grown & mask
    return shape


def stamp(target: np.ndarray, piece: np.ndarray, pivot: tuple[float, float], place: tuple[float, float],
          angle: float, scale: float, brightness: float = 1.0, mirror: bool = False) -> None:
    """Setzt «piece» gedreht (Grad, im Uhrzeigersinn) auf das Zielbild; «pivot» landet auf «place»."""
    height, width = target.shape[:2]
    y, x = np.mgrid[0:height, 0:width].astype(np.float32)
    x, y = (x - place[0]) / scale, (y - place[1]) / scale
    a = np.radians(angle)
    source_x, source_y = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a)
    if mirror:
        source_x = -source_x
    color = sample(piece, source_x + pivot[0], source_y + pivot[1])
    alpha = color[..., 3:4]
    base = target[..., 3:4]
    total = alpha + base * (1 - alpha)
    target[..., :3] = np.where(total > 1e-4, (color[..., :3] * brightness * alpha
                               + target[..., :3] * base * (1 - alpha)) / np.maximum(total, 1e-4), target[..., :3])
    target[..., 3:4] = total


def build_foliage_atlas() -> None:
    """2 × 2 Felder zu 1024 px: oben links Tannenast, oben rechts Birkenzweig, unten links Farnwedel,
    unten rechts Grasbüschel. Die Modellskripte kennen die Felder aus atlas_cells.py."""
    sheet = load(IMAGES / "vegetation" / "leaves_cards_2d.png")
    rng = np.random.default_rng(11)
    cell = ATLAS_CELL

    # Tannenast: viele kleine Zweige links und rechts einer Achse, Ansatz unten in der Mitte.
    twig = cut_out(sheet, (12, 8, 502, 502))
    fir = np.zeros((cell, cell, 4), dtype=np.float32)
    steps = 11
    for i in range(steps):
        t = i / (steps - 1)
        for side in (-1, 1):
            scale = (0.80 - 0.42 * t) * rng.uniform(0.92, 1.08)
            stamp(fir, twig, (232, 482), (cell / 2, cell - 90 - t * 700), side * (72 - 30 * t + rng.uniform(-5, 5)),
                  scale, 0.62 + 0.38 * t, mirror=side < 0)
        # Mittelzweig verdeckt die Achse, sonst bliebe dort eine Lücke.
        stamp(fir, twig, (232, 482), (cell / 2, cell - 60 - t * 700), rng.uniform(-8, 8), 0.55 - 0.2 * t, 0.66 + 0.38 * t)
    stamp(fir, twig, (232, 482), (cell / 2, 330), 0.0, 0.62, 1.05)

    # Birkenzweig: hängende Büschel, Ansatz oben in der Mitte.
    birch_twig = cut_out(sheet, (1024, 4, 1512, 504))
    birch = np.zeros((cell, cell, 4), dtype=np.float32)
    for row, count in enumerate((3, 4, 4, 3, 2)):
        for i in range(count):
            offset = (i - (count - 1) / 2) * (190 if row < 4 else 160)
            stamp(birch, birch_twig, (320, 60), (cell / 2 + offset + rng.uniform(-30, 30), 30 + row * 165),
                  rng.uniform(-22, 22) - offset * 0.035, rng.uniform(0.48, 0.6), rng.uniform(0.72, 1.05),
                  mirror=bool(rng.integers(2)))

    # Farnwedel: aufgerichtet, Ansatz unten in der Mitte.
    frond = cut_out(sheet, (488, 516, 1016, 1016))
    fern = np.zeros((cell, cell, 4), dtype=np.float32)
    stamp(fern, frond, (78, 492), (cell / 2, cell - 12), -41.0, 1.42)

    # Grasbüschel: Ansatz unten in der Mitte.
    tuft = cut_out(sheet, (1000, 498, 1532, 1000))
    grass = np.zeros((cell, cell, 4), dtype=np.float32)
    stamp(grass, tuft, (272, 498), (cell / 2, cell - 6), 0.0, 1.88)

    for piece, saturation, tint in ((fir, 0.78, (0.78, 0.86, 0.80)), (birch, 0.82, (0.74, 0.92, 0.80)),
                                    (fern, 0.78, (0.80, 0.86, 0.78)), (grass, 0.74, (0.90, 0.90, 0.82))):
        gray = luminance(piece[..., :3])[..., None]
        piece[..., :3] = np.clip((gray + (piece[..., :3] - gray) * saturation) * np.array(tint), 0, 1)
    save("foliage_atlas", np.vstack([np.hstack([fir, birch]), np.hstack([fern, grass])]), has_alpha=True)


def main() -> None:
    TARGET.mkdir(parents=True, exist_ok=True)
    chosen = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in chosen or SURFACES:
        build_surface(name, SURFACES[name])
    if chosen:
        return
    build_wood_end()
    build_foliage_atlas()


if __name__ == "__main__":  # nur beim direkten Ausführen; build_character_texture.py benutzt die Funktionen oben
    try:
        main()
    except Exception:
        import traceback
        traceback.print_exc()
        sys.exit(1)
