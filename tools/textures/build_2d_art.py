# Macht aus den gemalten 2D-Bildern (Auftrag 14, documentation/grafik/bilder/2d/) die Bilder für Fenster, Karte und Schilder.
# Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_2d_art.py
#
# Ergebnis:  assets/icons/badges/<motiv>.png       64 Abzeichen (4 Blätter zu 4 × 4)
#            assets/textures/ui/                   Tagebuchseiten und die Talkarte für das Startmenü
#            assets/textures/models/signs.png      fünf Holzschilder untereinander (für make_signs.py)
#            tools/blender/props/sign_outlines.json   Umriss jedes Schilds, gemessen im Bild
# Kartenmarkierungen und Logo-Symbole sind Vektorgrafik: tools/icons/build_vector_icons.py.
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
BADGE_SIZE: int = 256        # so gross ist ein Abzeichen im gemalten Blatt, mehr steckt nicht drin
PAGE_SIZE: int = 1024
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
    _carved(atlas[..., :3])


def _carved(painted: np.ndarray) -> None:
    """Schilder aus echtem Holz (E-118): Die Schrift des gemalten Bilds ist die Vorlage, ausgefräst und dunkel gebeizt in
    Bretter mit Foto-Maserung (Oberfläche planks aus build_photo_surfaces.py). Speichert Farbe, Normale und ORM."""
    width, height = SIGN_ROW
    wood = np.rot90(mt.load(mt.TARGET / "planks_albedo.png")[..., :3])       # Bretter liegen waagrecht
    strip = wood.shape[0] // 6
    light = mt.luminance(painted)
    color, depth = np.zeros_like(painted), np.zeros(light.shape, dtype=np.float32)
    for row, name in enumerate(SIGNS):
        part = slice(row * height, (row + 1) * height)
        tone = light[part]
        # Schrift: viel dunkler (am Bahnhof heller) als das Holz rundum. Nur im mittleren Feld, dort sind keine Schrauben.
        around = mt.blur(tone, 40)
        is_light = name.startswith("bahnhof")
        letters = np.clip(((tone - around) if is_light else (around - tone)) / 0.10 - 0.9, 0, 1)
        field = np.zeros_like(tone)
        field[int(height * 0.13):int(height * 0.84), int(width * 0.09):int(width * 0.91)] = 1
        letters = np.clip(mt.blur(letters * field, 2) * 2.2 - 0.6, 0, 1)
        start = (row * 2) % 6 * strip + 6
        board = mt.resize(wood[start:start + strip * 2 - 12, :width * 2], width, height)
        board = np.clip(board * np.array([1.18, 1.12, 1.04]), 0, 1)
        ink = np.array([0.90, 0.87, 0.78]) if is_light else np.array([0.13, 0.085, 0.055])
        edge = np.clip(mt.blur(letters, 3) - letters, 0, 1)[..., None]
        color[part] = (board * (1 - 0.35 * edge)) * (1 - letters[..., None]) + ink * (0.8 + 0.5 * mt.luminance(board)[..., None]) * letters[..., None]
        depth[part] = mt.luminance(board) * 0.10 - letters * (0.05 if is_light else 0.22)
        y, x = np.indices(tone.shape)
        for side in (0.045, 0.955):                                         # Schrauben
            away = np.hypot(x - side * width, y - height * 0.47) / 11
            head = np.clip((1.0 - away) * 6, 0, 1)
            slot = (np.abs((x - side * width) * 0.8 + (y - height * 0.47) * 0.6) < 1.6) * head
            metal = np.array([0.30, 0.29, 0.28]) * (1.1 - 0.5 * np.clip(away, 0, 1) - 0.6 * slot)[..., None]
            color[part] = color[part] * (1 - head[..., None]) + metal * head[..., None]
            depth[part] += head * 0.10 * (1 - 0.6 * slot)
    mt.save_surface("signs", np.clip(color, 0, 1), depth, 9.0, (0.95, 0.72))


if __name__ == "__main__":
    badges()
    pages()
    signs()
