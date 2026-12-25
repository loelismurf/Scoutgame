# Macht aus den gemalten Bildern Icons mit durchsichtigem Hintergrund, 512 × 512 Pixel.
# Läuft IN Blender (wegen numpy). Ohne Angabe werden alle gebaut, sonst nur die genannten:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_icons.py -- zopf holz
#
# Bilder:   documentation/grafik/bilder/gegenstaende/<name>_icon.png  →  assets/icons/items/<name>.png
#           documentation/grafik/bilder/2d/<name>_icon.png            →  assets/icons/ui/<name>.png
#
# Manche Bilder haben schon einen durchsichtigen Hintergrund, die anderen einen weissen (oder ein aufgemaltes
# Karomuster). Den weissen Hintergrund findet das Skript vom Bildrand her und in eingeschlossenen Löchern
# (z. B. unter dem Henkel des Kochtopfs).

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_model_textures as mt  # noqa: E402

SIZE: int = 512
MARGIN: float = 0.05                    # freier Rand um das Motiv, Anteil der Icongrösse
TARGET: Path = mt.REPO_ROOT / "assets" / "icons"
SOURCES: dict[str, str] = {"gegenstaende": "items", "2d": "ui"}
NEAR_WHITE: float = 0.965               # so hell ist der weisse Hintergrund mindestens
HOLE_AREA: int = 350                    # kleinere weisse Flecken im Motiv sind Glanzlichter, keine Löcher
# Umgefärbte Fassungen eines Icons: Quelle, Farbe des grünen Stoffs, Farbe des gelben Saums
VARIANTS: dict[str, tuple[str, tuple, tuple]] = {
    "halstuch_eule": ("halstuch", (0.72, 0.30, 0.25), (0.84, 0.72, 0.56)),
    "pfadikrawatte": ("halstuch", (0.80, 0.14, 0.14), (0.96, 0.95, 0.91)),
}
KEEP_WHITE: set[str] = {"kompass", "postkarte", "dankeskarte", "mehl", "karte", "kamera", "taschenlampe", "mundharmonika"}   # ohne Löcher


def regions(mask: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Zusammenhängende Flächen: Nummer je Pixel (0 = nicht in der Maske) und Grösse je Nummer.
    Arbeitet zeilenweise mit Läufen, damit es auch in Python schnell ist."""
    parent: list[int] = [0]

    def root(i: int) -> int:
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    labels = np.zeros(mask.shape, dtype=np.int32)
    above: list[tuple[int, int, int]] = []
    for y in range(mask.shape[0]):
        edges = np.flatnonzero(np.diff(np.concatenate(([0], mask[y].astype(np.int8), [0]))))
        row, k = [], 0
        for start, end in zip(edges[::2].tolist(), edges[1::2].tolist()):
            number = 0
            while k < len(above) and above[k][1] <= start:
                k += 1
            j = k
            while j < len(above) and above[j][0] < end:
                other = root(above[j][2])
                if number == 0:
                    number = other
                elif other != number:
                    parent[max(other, number)] = min(other, number)
                    number = min(other, number)
                j += 1
            if number == 0:
                number = len(parent)
                parent.append(number)
            row.append((start, end, number))
            labels[y, start:end] = number
        above = row
    lookup = np.array([root(i) for i in range(len(parent))], dtype=np.int32)
    labels = lookup[labels]
    return labels, np.bincount(labels.ravel(), minlength=len(parent))


def background(rgb: np.ndarray, name: str) -> np.ndarray:
    """Maske des weissen oder karierten Hintergrunds."""
    low, high = rgb.min(axis=2), rgb.max(axis=2)
    white = (low > NEAR_WHITE) & (high - low < 0.02)
    if name == "mehl":                  # aufgemaltes Karomuster: helle graue Kästchen
        white = (low > 0.80) & (high - low < 0.018)
    labels, sizes = regions(white)
    border = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    keep = np.zeros(len(sizes), dtype=bool)
    keep[border] = True
    if name not in KEEP_WHITE:
        keep |= sizes > HOLE_AREA
    keep[0] = False
    return keep[labels]


def cut_white(rgb: np.ndarray, name: str) -> np.ndarray:
    """Deckkraft und Farbe ohne Weiss: Randpixel sind eine Mischung aus Motiv und weissem Papier."""
    outside = background(rgb, name)
    near = mt.grow(outside, 3)
    alpha = np.where(outside, 0.0, 1.0)
    edge = near & ~outside
    mixed = np.clip((1.0 - rgb.min(axis=2)) / 0.45, 0.02, 1.0)
    alpha = np.where(edge, mixed, alpha)
    color = np.where(edge[..., None], np.clip((rgb - (1 - alpha[..., None])) / np.maximum(alpha[..., None], 0.02), 0, 1), rgb)
    return np.dstack([color, alpha])


def retouch(picture: np.ndarray, name: str) -> np.ndarray:
    """Auf dem Haus der Postkarte ist ein Zeichen, das an ein Verbandslogo erinnert: durch das Holz daneben ersetzen."""
    if name == "postkarte":
        y, x = np.mgrid[0:picture.shape[0], 0:picture.shape[1]]
        spot = np.hypot(x - 347 * 2.048, y - 229 * 2.048) < 30
        picture = picture.copy()
        picture[..., :3] = np.where(spot[..., None], mt.fill(np.where(spot[..., None], 0, picture[..., :3]), ~spot), picture[..., :3])
    return picture


def clean_alpha(picture: np.ndarray) -> np.ndarray:
    """Bild mit eigener Deckkraft: farbige Krümel neben dem Motiv entfernen."""
    alpha = np.clip((picture[..., 3] - 0.25) / 0.6, 0, 1)
    labels, sizes = regions(alpha > 0)
    alpha = np.where(sizes[labels] < sizes[1:].max() * 0.02, 0.0, alpha)
    rgb = picture[..., :3]
    vivid = (rgb.max(axis=2) - rgb.min(axis=2) > 0.75) & mt.grow(alpha < 0.05, 6)
    return np.dstack([rgb, np.where(vivid, 0.0, alpha)])


def fit(picture: np.ndarray) -> np.ndarray:
    """Auf das Motiv zuschneiden, in ein Quadrat setzen und verkleinern (Farben nach Deckkraft gewichtet)."""
    alpha = picture[..., 3]
    ys, xs = np.flatnonzero((alpha > 0.1).any(axis=1)), np.flatnonzero((alpha > 0.1).any(axis=0))
    y0, y1, x0, x1 = ys[0], ys[-1] + 1, xs[0], xs[-1] + 1
    side = int(max(y1 - y0, x1 - x0) / (1 - 2 * MARGIN))
    square = np.zeros((side, side, 4), dtype=np.float32)
    top, left = (side - (y1 - y0)) // 2, (side - (x1 - x0)) // 2
    square[top:top + y1 - y0, left:left + x1 - x0] = picture[y0:y1, x0:x1]
    square[..., :3] *= square[..., 3:]
    steps = max(round(side / SIZE), 1)          # erst fein genug vergrössern, dann Kästchen mitteln
    big = mt.resize(square, SIZE * steps * 2, SIZE * steps * 2)
    small = big.reshape(SIZE, steps * 2, SIZE, steps * 2, 4).mean(axis=(1, 3))
    known = small[..., 3] > 0.02
    small[..., :3] = np.where(known[..., None], small[..., :3] / np.maximum(small[..., 3:], 0.02), 0)
    small[..., :3] = mt.fill(small[..., :3], known)
    return np.clip(small, 0, 1)


def dye(icon: np.ndarray, cloth: tuple, border: tuple) -> np.ndarray:
    """Färbt grünen Stoff und gelben Saum um, Falten und Schatten bleiben."""
    light = icon[..., :3].max(axis=2)
    is_border = np.clip((icon[..., 0] - icon[..., 1]) * 8 + 0.5, 0, 1)[..., None]
    dyed = (np.clip(light / 0.36, 0, 1.6)[..., None] * np.array(cloth) * (1 - is_border)
            + np.clip(light / 0.80, 0, 1.2)[..., None] * np.array(border) * is_border)
    return np.dstack([np.clip(dyed, 0, 1), icon[..., 3]])


def build(source: Path, target: Path) -> None:
    name = target.stem
    picture = mt.load(source)
    has_alpha = float((picture[..., 3] < 0.5).mean()) > 0.02
    if not has_alpha:
        picture = retouch(cut_white(picture[..., :3], name), name)
    icon = fit(clean_alpha(picture) if has_alpha or name == "mehl" else picture)
    write_png(target, icon)
    for variant, (base, cloth, border) in VARIANTS.items():
        if base == name:
            write_png(target.with_name(f"{variant}.png"), dye(icon, cloth, border))
    print(f"   [build_icons] {target.relative_to(mt.REPO_ROOT).as_posix()}")


def write_png(target: Path, pixels: np.ndarray) -> None:
    import bpy
    target.parent.mkdir(parents=True, exist_ok=True)
    image = bpy.data.images.new(target.stem, pixels.shape[1], pixels.shape[0], alpha=True)
    image.alpha_mode = "STRAIGHT"
    image.pixels.foreach_set(pixels[::-1].astype(np.float32).ravel())
    image.filepath_raw = str(target)
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)
    settings = target.with_name(target.name + ".import")
    if not settings.exists():               # für die Grafikkarte komprimiert (BC7), mit Mipmaps: Icons werden verschieden gross gezeigt
        settings.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                            "compress/mode=2\ncompress/high_quality=true\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n",
                            encoding="utf-8", newline="\n")


if __name__ == "__main__":
    wanted = set(sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else set()
    for folder, area in SOURCES.items():
        for picture_path in sorted((mt.IMAGES / folder).glob("*_icon.png")):
            icon_name = picture_path.stem.removesuffix("_icon")
            if not wanted or icon_name in wanted:
                build(picture_path, TARGET / area / f"{icon_name}.png")
