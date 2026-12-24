# Macht aus den gemalten 2D-Bildern (Auftrag 14, documentation/grafik/bilder/2d/) die Bilder für Fenster, Karte und Schilder.
# Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_2d_art.py
#
# Ergebnis:  assets/icons/badges/<motiv>.png       64 Abzeichen (4 Blätter zu 4 × 4)
#            assets/icons/map/<name>.png           8 Kartenmarkierungen
#            assets/icons/logo/<motiv>.png         weisse Symbole für Abteilungslogos (aus den Wimpelmustern)
#            assets/textures/ui/                   Tagebuchseiten und die Talkarte für das Startmenü
#            assets/textures/models/signs.png      fünf Holzschilder untereinander (für make_signs.py)
#            tools/blender/props/sign_outlines.json   Umriss jedes Schilds, gemessen im Bild
# Einzelne Icons (Fähigkeiten, Wetter, Emotes …) macht build_icons.py.

import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_icons as bi  # noqa: E402
import build_model_textures as mt  # noqa: E402

SOURCE: Path = mt.IMAGES / "2d"
ICONS: Path = mt.REPO_ROOT / "assets" / "icons"
UI: Path = mt.REPO_ROOT / "assets" / "textures" / "ui"
BADGE_SIZE: int = 160
MARKER_SIZE: int = 96
SYMBOL_SIZE: int = 128
PAGE_SIZE: int = 768
## Motive der vier Abzeichen-Blätter, zeilenweise.
BADGES: tuple[str, ...] = (
    "blatt kompass holzhammer malkasten handschlag kochtopf sanitaetstasche lagerfeuer "
    "liste pfahlbau zelt knoten wanderschuh pfote feldstecher berge",
    "tannzapfen eichel fliegenpilz rotkehlchen karte wegweiser bruecke feldflasche "
    "laterne schlafsack rucksack halstuch paddel wasserfall sonnenaufgang mond",
    "edelweiss schmetterling eichhoernchen igel adler murmeltier reh ente "
    "schneeflocke regenwolke regenbogen wind glocke notizbuch schlafmatte bergsee",
    "fuchs steinbock forelle biene erdbeeren heidelbeeren feder eichenblatt "
    "pfeife seil tasse mundharmonika waldhuette kanu steinmaennchen velo")
MARKERS: tuple[str, ...] = ("ziel", "fundort", "wald", "wasser", "lager", "berg", "feuer", "aussicht")
SYMBOLS: dict[str, tuple[int, int]] = {"tanne": (1, 3), "stern": (2, 0), "berge": (2, 1), "tannzapfen": (2, 3)}   # Zeile, Spalte
SIGNS: tuple[str, ...] = ("falkennest", "baeckerei", "laden", "zur_linde", "bahnhof_lindwil")
SIGN_ROW: tuple[int, int] = (1024, 320)         # ein Schild im Atlas


def shrink(square: np.ndarray, size: int) -> np.ndarray:
    """Quadrat mit Deckkraft verkleinern, ohne dunkle Ränder."""
    square = square.copy()
    square[..., :3] *= square[..., 3:]
    steps = max(round(square.shape[0] / size), 1)
    small = mt.resize(square, size * steps, size * steps).reshape(size, steps, size, steps, 4).mean(axis=(1, 3))
    known = small[..., 3] > 0.02
    small[..., :3] = np.where(known[..., None], small[..., :3] / np.maximum(small[..., 3:], 0.02), 0)
    small[..., :3] = mt.fill(small[..., :3], known)
    return np.clip(small, 0, 1)


def badges() -> None:
    """Jedes Abzeichen ist eine runde Scheibe: Mitte und Radius messen, alles ausserhalb weg (dort liegen bunte Krümel)."""
    for sheet, names in enumerate(BADGES, 1):
        picture = mt.load(SOURCE / f"badges_{sheet:02d}_2d.png")
        cell = picture.shape[0] / 4
        y, x = np.mgrid[0:picture.shape[0], 0:picture.shape[1]].astype(np.float32)
        solid = picture[..., 3] > 0.6
        for index, name in enumerate(names.split()):
            row, column = divmod(index, 4)
            own = solid & (np.abs(y - (row + 0.5) * cell) < cell * 0.47) & (np.abs(x - (column + 0.5) * cell) < cell * 0.47)
            cy, cx = [(np.quantile(axis[own], 0.004) + np.quantile(axis[own], 0.996)) / 2 for axis in (y, x)]
            near = solid & (np.hypot(y - cy, x - cx) < cell * 0.52)
            radius = min(np.sqrt(near.sum() / np.pi), cell * 0.492) - cell * 0.006
            alpha = np.clip(radius - np.hypot(y - cy, x - cx) + 0.5, 0, 1)
            half = int(radius + 4)
            top, left = int(round(cy)) - half, int(round(cx)) - half
            square = np.zeros((2 * half, 2 * half, 4), dtype=np.float32)
            y0, x0 = max(top, 0), max(left, 0)
            y1, x1 = min(top + 2 * half, picture.shape[0]), min(left + 2 * half, picture.shape[1])
            known = picture[..., 3] > 0.9
            rgb = picture[y0:y1, x0:x1, :3]
            rgb = mt.fill(np.where(known[y0:y1, x0:x1, None], rgb, 0), known[y0:y1, x0:x1])
            square[y0 - top:y1 - top, x0 - left:x1 - left] = np.dstack([rgb, alpha[y0:y1, x0:x1]])
            bi.write_png(ICONS / "badges" / f"{name}.png", shrink(square, BADGE_SIZE))


def markers() -> None:
    picture = bi.clean_alpha(mt.load(SOURCE / "map_markers_2d.png"))
    labels, sizes = bi.regions(picture[..., 3] > 0.3)
    found = []
    for number in np.argsort(sizes[1:])[::-1][:len(MARKERS)] + 1:
        ys, xs = np.nonzero(labels == number)
        found.append((ys.mean(), xs.mean(), number))
    middle = np.mean([f[0] for f in found])
    found.sort(key=lambda f: (f[0] > middle, f[1]))
    bi.SIZE = MARKER_SIZE
    for name, (_y, _x, number) in zip(MARKERS, found):
        only = picture.copy()
        only[..., 3] = np.where(mt.grow(labels == number, 2), picture[..., 3], 0)
        bi.write_png(ICONS / "map" / f"{name}.png", bi.fit(only))


def symbols() -> None:
    """Weisse Zeichen aus den unteren Wimpeln; der Schein rundherum fällt weg."""
    picture = mt.load(SOURCE / "pennant_patterns_2d.png")
    light = picture[..., :3].mean(axis=2)
    height, width = light.shape
    bi.SIZE = SYMBOL_SIZE
    for name, (row, column) in SYMBOLS.items():
        top, left = int(height * (0.06 + 0.31 * row)), int(width * (0.03 + 0.2375 * column))
        part = light[top:top + int(height * 0.27), left:left + int(width * 0.23)]
        mask = np.clip((part - 0.72) / 0.16, 0, 1)
        labels, sizes = bi.regions(mask > 0.1)
        mask = np.where(sizes[labels] < 60, 0, mask)
        bi.write_png(ICONS / "logo" / f"{name}.png", bi.fit(np.dstack([np.ones(part.shape + (3,), dtype=np.float32), mask])))


def pages() -> None:
    """Seite 1 hat am Rand bunte Flecken: dort das Papier von Seite 2 nehmen."""
    sheets = [mt.load(SOURCE / f"logbook_page_{n:02d}_2d.png")[..., :3] for n in (1, 2, 3)]
    side = sheets[0].shape[0]
    y, x = np.mgrid[0:side, 0:side] / side
    bad = np.clip((0.13 - np.minimum(np.minimum(x, 1 - x), 1 - y)) / 0.05, 0, 1) * (1 - np.clip((y - 0.42) / 0.05, 0, 1) * np.clip((x - 0.28) / 0.05, 0, 1))
    bad = np.maximum(bad, np.clip((0.30 - y) / 0.06, 0, 1) * (np.abs(x - 0.5) > 0.35))[..., None]
    sheets[0] = sheets[0] * (1 - bad) + sheets[1] * bad
    for number, sheet in enumerate(sheets, 1):
        write_picture(UI / f"logbook_page_{number:02d}.png", mt.resize(sheet, PAGE_SIZE, PAGE_SIZE))
    write_picture(UI / "valley_map.png", mt.load(SOURCE / "valley_map_2d.png")[..., :3])


def write_picture(target: Path, rgb: np.ndarray) -> None:
    bi.write_png(target, np.dstack([rgb, np.ones(rgb.shape[:2], dtype=np.float32)]))


def signs() -> None:
    width, height = SIGN_ROW
    atlas = np.zeros((height * len(SIGNS), width, 4), dtype=np.float32)
    outlines: dict[str, list[tuple[float, float, float]]] = {}      # x, oben, unten in Anteilen der Breite
    for row, name in enumerate(SIGNS):
        picture = bi.clean_alpha(mt.load(SOURCE / f"sign_{name}_2d.png"))
        ys, xs = np.nonzero(picture[..., 3] > 0.5)
        crop = picture[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        inside = crop[..., 3] > 0.95
        inside = ~mt.grow(~inside, 3)            # farbiger Saum am Rand weg
        crop[..., :3] = mt.fill(np.where(inside[..., None], crop[..., :3], 0), inside)
        tall = round(width * crop.shape[0] / crop.shape[1])
        assert tall <= height, name
        atlas[row * height:row * height + tall] = mt.resize(crop, width, tall)
        atlas[row * height + tall:(row + 1) * height, :, :3] = atlas[row * height + tall - 1, :, :3]
        outline = atlas[row * height:row * height + tall, :, 3] > 0.5
        columns = np.linspace(4, width - 5, 25).astype(int)
        outlines[name] = [(round(c / width, 4), round(float(np.argmax(outline[:, c])) / width, 4),
                           round(float(tall - np.argmax(outline[::-1, c])) / width, 4)) for c in columns.tolist()]
    target = mt.REPO_ROOT / "tools" / "blender" / "props" / "sign_outlines.json"
    target.write_text(json.dumps(outlines) + "\n", encoding="utf-8", newline="\n")
    mt.save("signs", atlas[..., :3])


if __name__ == "__main__":
    badges()
    markers()
    symbols()
    pages()
    signs()
