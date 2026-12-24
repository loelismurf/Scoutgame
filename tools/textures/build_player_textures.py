# Texturen der Spielfigur (Grafik-Auftrag 10, zweiter Teil) aus den Konzeptbildern in bilder/figuren.
#
#   player_faces.png       sechs Gesichter, abgewickelt um den Kopf. Haut ist als Verhältnis zur Hautfarbe gespeichert,
#   player_faces_mask.png  damit Godot jeden Hautton einfärben kann (Rot = Augen bleiben, Grün = Brauen in Haarfarbe).
#   player_hair.png        helle Haarsträhnen, werden im Spiel in der Haarfarbe eingefärbt
#   player_clothes.png     alle Kleidungsstücke; wo welches liegt, steht in tools/blender/characters/player_cells.json
#   assets/icons/looks/    Bilder der Gesichter, Frisuren und Kleider für das Fenster «Aussehen»
#
# Ausführen: "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_player_textures.py

import json
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender" / "lib"))
import build_icons as bi  # noqa: E402
import build_model_textures as mt  # noqa: E402
import player_shape as ps  # noqa: E402
from person_sheet import flood, runs  # noqa: E402

FIGURES: Path = mt.IMAGES / "figuren"
CLOTHES: Path = FIGURES / "kleidung"
ICONS: Path = mt.REPO_ROOT / "assets" / "icons" / "looks"
CELLS: Path = mt.REPO_ROOT / "tools" / "blender" / "characters" / "player_cells.json"

GAIN: float = 1.4                                # hellste Stelle der Haut im Verhältnis zur Hautfarbe (player_skin.gdshader)
# Gesichter im Blatt: Mitte x, Augenhöhe y, Kinn y
FACES: list[tuple[int, int, int]] = [(186, 237, 370), (518, 236, 371), (857, 237, 371), (187, 729, 866), (520, 731, 866),
                                     (864, 729, 868)]
SHEET_EYE_X: float = 43.0                        # Abstand der Pupille von der Mitte im Blatt
HAIR_ICONS: dict[str, tuple[int, int, int, int]] = {
    "kurz": (18, 140, 192, 350), "gescheitelt": (215, 140, 395, 355), "locken": (410, 130, 600, 350), "wellen": (598, 145, 818, 370),
    "bob": (822, 155, 1010, 370), "pferdeschwanz": (0, 525, 222, 805), "tiefer_zopf": (218, 550, 418, 812),
    "seitenzopf": (425, 545, 618, 935), "zwei_zoepfe": (630, 545, 815, 912), "dutt": (838, 510, 1012, 760)}

ATLAS_SIZE: int = 2048
SHRINK: float = 0.88                             # damit alles auf eine Textur passt
# Ansichten je Kleidungsstück (f = vorn, s = Seite, b = hinten) und Verkleinerung
PIECES: dict[str, tuple[str, float]] = {
    "pfadihemd_kurz": ("fb", 0.72), "pfadihemd_lang": ("fb", 0.72), "tshirt": ("fb", 0.62), "tshirt_lager": ("fb", 0.72),
    "pulli_strick": ("fb", 0.72), "faserpelz": ("fb", 0.72), "regenjacke": ("fb", 0.72), "windjacke": ("fb", 0.72),
    "gilet": ("fb", 0.72), "baeckerschuerze": ("f", 0.62), "wanderhose_lang": ("fb", 0.60), "wanderhose_kurz": ("fb", 0.60),
    "jeans": ("fb", 0.60), "trainerhose": ("fb", 0.60), "wanderrock": ("fb", 0.60), "latzhose": ("fb", 0.60),
    "wanderschuhe": ("s", 0.60), "turnschuhe": ("s", 0.60), "gummistiefel": ("s", 0.50), "sandalen": ("s", 0.50),
    "cap": ("fb", 0.60), "sonnenhut": ("fb", 0.60), "wollmuetze": ("fb", 0.60), "stirnband": ("f", 0.60),
    "pfadihut_breit": ("fb", 0.60), "regenhut": ("fb", 0.60),
    "rucksack_klein": ("fs", 0.55), "rucksack_mittel": ("fs", 0.55), "rucksack_gross": ("fs", 0.55),
    "uhr": ("f", 0.35), "armband_geflochten": ("f", 0.45)}


def ramp(values: np.ndarray, start: float, end: float) -> np.ndarray:
    t = np.clip((values - start) / (end - start), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------------------------------ Gesichter

def build_faces() -> None:
    sheet = mt.load(FIGURES / "char_faces_concept.png")[..., :3]
    width, height = ps.FACE_ATLAS
    flat = 1.0 / GAIN
    atlas = np.full((height, width, 3), flat, dtype=np.float32)
    mask = np.zeros((height, width, 3), dtype=np.float32)
    for index, (middle, eye, chin) in enumerate(FACES):
        rgb, marks = _face(sheet, middle, eye, chin)
        x, y = (index % 3) * ps.FACE_CELL[0], (index // 3) * ps.FACE_CELL[1]
        atlas[y:y + ps.FACE_CELL[1], x:x + ps.FACE_CELL[0]] = rgb
        mask[y:y + ps.FACE_CELL[1], x:x + ps.FACE_CELL[0]] = marks
    mt.save("player_faces", atlas)
    mt.save("player_faces_mask", mask)


def _face(sheet: np.ndarray, middle: int, eye: int, chin: int) -> tuple[np.ndarray, np.ndarray]:
    """Ein Gesicht: erst im Blatt in Haut-Verhältnisse umrechnen und Haare wegfüllen, dann um den Kopf legen."""
    x0, x1, y0, y1 = middle - 110, middle + 110, eye - 120, chin + 6
    part = sheet[y0:y1, x0:x1].copy()
    ys, xs = np.mgrid[y0 - eye:y1 - eye, -110:110].astype(np.float32)
    cheeks = (np.abs(ys - 45) < 14) & (np.abs(np.abs(xs) - 45) < 12)
    skin = np.median(part[cheeks], axis=0)
    light = mt.luminance(part) / mt.luminance(skin)
    soft = np.dstack([mt.blur(part[..., i], 1) for i in range(3)])
    chroma = np.abs(soft / np.maximum(soft.sum(axis=2, keepdims=True), 0.05) - skin / skin.sum()).max(axis=2)

    # Brauen: dunkel und in ihrem Streifen über den Augen
    brow_area = ramp(np.abs(xs), 12, 17) * (1 - ramp(np.abs(xs), 66, 71)) * ramp(ys, -46, -42) * (1 - ramp(ys, -22, -17))
    brow = brow_area * np.clip((0.80 - light) / 0.22, 0, 1)
    # Augen: Augenweiss und Iris behalten ihre Farbe
    oval = ((np.abs(xs) - SHEET_EYE_X) / 31.0) ** 2 + ((ys - 1) / 17.0) ** 2
    raw = (1 - ramp(oval, 0.66, 0.92)) * np.clip((chroma - 0.035) / 0.03, 0, 1)

    # Haut: innerhalb des Gesichts; Haarsträhnen auf der Stirn und an den Schläfen werden überbrückt.
    outline = np.interp(ys[:, 0], [-120, -70, -20, 20, 55, 90, 115, 128, 134], [30, 62, 76, 78, 72, 56, 36, 20, 2])[:, None]
    face = np.abs(xs) < outline - 3
    hair = ((light < np.where(ys < -48, 0.93, 0.84)) | (chroma > 0.06)) & (brow_area < 0.5) & ((ys < -44) | ((np.abs(xs) > 62) & (ys < 70)))
    known = face & ~mt.grow(hair, 7)
    ratio = part / skin
    edge_y = ys > chin - eye - 5
    ratio = mt.fill(ratio, known & ~edge_y & ~(ys < -100))
    # Überbrückte Stirn: Farbe der freien Stirn nehmen, sonst zieht das Füllen dunkle Flecken aus Brauen und Haaren.
    open_forehead = known & (ys < -48) & (light > 0.93)
    forehead = np.median(ratio[open_forehead], axis=0) if open_forehead.sum() > 200 else np.array([1.0, 1.0, 1.0])
    covered = mt.blur((~known).astype(np.float32), 5) * (1 - ramp(ys, -50, -40))
    covered = np.maximum(covered, np.clip((0.93 - mt.luminance(ratio)) / 0.08, 0, 1) * (1 - ramp(ys, -44, -38)) * (1 - brow))[..., None]
    ratio = ratio * (1 - covered) + forehead * covered
    # Zum Rand hin in glatte Haut übergehen, damit der Hinterkopf keine Streifen bekommt.
    side = ramp(np.abs(xs) - outline, -16, 2)[..., None]
    ratio = ratio * (1 - side) + np.array([0.95, 0.92, 0.90]) * side
    top = 1 - ramp(ys, -112, -80)
    ratio = ratio * (1 - top[..., None]) + np.array([0.95, 0.92, 0.90]) * top[..., None]

    stored = np.clip(ratio / GAIN, 0, 1)
    stored = stored * (1 - raw[..., None]) + part * raw[..., None]
    shade = np.clip(light / max(float(np.median(light[brow > 0.7])), 0.05), 0.5, 1.25)[..., None] * 0.5
    stored = stored * (1 - brow[..., None]) + shade * brow[..., None]
    marks = np.dstack([raw, brow, np.zeros_like(raw)]).astype(np.float32)

    # Um den Kopf legen: jeder Bildpunkt der Abwicklung schaut von vorn ins Blatt.
    cell_w, cell_h = ps.FACE_CELL
    angles = ps.face_angle((np.arange(cell_w) + 0.5) / cell_w)
    rows = ps.FACE_TOP + (np.arange(cell_h) + 0.5) / cell_h * (ps.CHIN_Y - ps.FACE_TOP)
    half = np.array([ps.head_size(y)[0] for y in rows])
    body_x = np.sin(angles)[None, :] * half[:, None]
    body_x = np.where(np.abs(angles)[None, :] > math.pi / 2, np.sign(angles)[None, :] * (2 * half[:, None] - np.abs(body_x)), body_x)
    sheet_x = body_x * SHEET_EYE_X / ps.EYE_X
    sheet_y = np.where(rows < ps.EYE_Y, (rows - ps.EYE_Y) / (ps.EYE_Y - ps.BROW_Y) * 29.0,
                       (rows - ps.EYE_Y) / (ps.CHIN_Y - 2 - ps.EYE_Y) * (chin - eye))
    gx = np.clip(sheet_x + 110, 0, 218)
    gy = np.clip(np.repeat(sheet_y[:, None], cell_w, axis=1) + (eye - y0), 0, part.shape[0] - 1.01)
    front = np.repeat((np.abs(angles)[None, :] < 1.75), cell_h, axis=0)[..., None]
    plain = np.array([0.95, 0.92, 0.90]) / GAIN
    rgb = np.where(front, mt.sample(stored.astype(np.float32), gx, gy), plain)
    return rgb.astype(np.float32), (mt.sample(marks, gx, gy) * front).astype(np.float32)


# ------------------------------------------------------------------------------------------ Haare

def build_hair() -> None:
    """Feine Strähnen entlang der Textur-Hochachse, kachelbar; hell, weil die Haarfarbe später daraufkommt."""
    rng = np.random.default_rng(7)
    size = 256
    result = np.zeros((size, size), dtype=np.float32)
    drift = np.cumsum(rng.normal(0, 1, (size,)))
    drift = (drift - np.linspace(drift[0], drift[-1], size)) * 0.12
    for width, share in ((2, 0.35), (5, 0.35), (13, 0.30)):
        noise = rng.normal(0, 1, size)
        for _ in range(2):
            noise = sum(np.roll(noise, k) for k in range(-width, width + 1)) / (2 * width + 1)
        noise = (noise - noise.mean()) / noise.std()
        for y in range(size):
            result[y] += share * np.interp((np.arange(size) + drift[y]) % size, np.arange(size), noise)
    pixels = np.clip(0.80 + result * 0.13, 0.42, 1.0)[..., None]
    mt.save("player_hair", np.repeat(pixels, 3, axis=2))


# ------------------------------------------------------------------------------------------ Kleidung

def views(rgb: np.ndarray) -> tuple[np.ndarray, list[tuple[int, int, int, int]]]:
    """Maske aller Motive und die drei Ansichten (x0, y0, x1, y1) von links nach rechts."""
    similar = (1 - rgb).max(axis=2) < 0.07
    border = np.zeros_like(similar)
    border[0], border[-1], border[:, 0], border[:, -1] = True, True, True, True
    figure = ~flood(border, similar)
    columns = sorted(sorted(runs(figure.sum(axis=0) > 1, 14), key=lambda run: run[0] - run[1])[:3])
    boxes = []
    for a, b in columns:
        rows = np.flatnonzero(figure[:, a:b].any(axis=1))
        boxes.append((int(a), int(rows[0]), int(b), int(rows[-1] + 1)))
    return figure, boxes


def build_clothes() -> None:
    """Schneidet alle Ansichten aus, zieht die Farben über den Rand hinaus und legt sie auf eine Textur."""
    pieces = []
    for name, (wanted, scale) in PIECES.items():
        scale *= SHRINK
        rgb = mt.load(CLOTHES / f"{name}_concept.png")[..., :3]
        figure, boxes = views(rgb)
        for view in wanted:
            x0, y0, x1, y1 = boxes["fsb".index(view)]
            crop, inside = rgb[y0:y1, x0:x1], figure[y0:y1, x0:x1]
            paper = mt.grow(crop.min(axis=2) > 0.955, 2)
            crop = mt.fill(crop, ~mt.grow(~inside, 3) & ~paper)
            wide, high = round((x1 - x0) * scale), round((y1 - y0) * scale)
            small = mt.resize(mt.resize(crop, wide * 2, high * 2), wide, high) if scale < 0.5 else mt.resize(crop, wide, high)
            outline = _outline(inside)
            pieces.append((name, view, small.astype(np.float32), [x1 - x0, y1 - y0], outline))
    pieces.sort(key=lambda piece: -piece[2].shape[0])
    atlas = np.ones((ATLAS_SIZE, ATLAS_SIZE, 3), dtype=np.float32)
    x, y, row, gap = 40, 0, 0, 6                 # links oben bleibt ein weisses Feld für Eckenfarben
    cells: dict[str, dict] = {}
    for name, view, pixels, size, outline in pieces:
        high, wide = pixels.shape[:2]
        if x + wide + gap > ATLAS_SIZE:
            x, y, row = 0, y + row, 0
        if y + high + gap > ATLAS_SIZE:
            raise SystemExit(f"Textur voll bei {name}")
        padded = np.pad(pixels, ((0, gap), (0, gap), (0, 0)), mode="edge")
        atlas[y:y + high + gap, x:x + wide + gap] = padded
        cells.setdefault(name, {})[view] = {"cell": [x, y, wide, high], "size": size, "outline": outline}
        x, row = x + wide + gap, max(row, high + gap)
    print(f"   Kleider-Textur bis Zeile {y + row} von {ATLAS_SIZE} belegt")
    mt.save("player_clothes", atlas)
    CELLS.write_text(json.dumps(cells, separators=(",", ":")), encoding="utf-8", newline="\n")


def _outline(inside: np.ndarray) -> list[list[float]]:
    """Linker und rechter Rand in 40 gleichmässig verteilten Zeilen, als Anteil der Breite."""
    result = []
    for t in np.linspace(0.005, 0.995, 40):
        columns = np.flatnonzero(inside[int(t * (inside.shape[0] - 1))])
        result.append([round(float(columns[0]) / inside.shape[1], 3), round(float(columns[-1] + 1) / inside.shape[1], 3)])
    return result


# ------------------------------------------------------------------------------------------ Bilder für die Auswahl

def build_icons() -> None:
    faces = mt.load(FIGURES / "char_faces_concept.png")[..., :3]
    for index, (middle, eye, chin) in enumerate(FACES):
        crop = faces[max(eye - 185, 0):chin + 30, max(middle - 165, 0):middle + 165]
        bi.write_png(ICONS / f"face_{index + 1}.png", bi.fit(bi.cut_white(crop, "")))
    crop = faces[45:380, 370:660]
    bi.write_png(ICONS / "hair_wuschel.png", bi.fit(bi.cut_white(crop, "")))
    hair = mt.load(FIGURES / "char_hair_concept.png")[..., :3]
    for name, (x0, y0, x1, y1) in HAIR_ICONS.items():
        bi.write_png(ICONS / f"hair_{name}.png", bi.fit(bi.cut_white(hair[y0:y1, x0:x1], "")))
    for path in sorted(CLOTHES.glob("*_concept.png")):
        name = path.stem.removesuffix("_concept")
        if name == "krawatte":                    # zeigt eine blaue Bürokrawatte statt des Halstuchs
            continue
        rgb = mt.load(path)[..., :3]
        x0, y0, x1, y1 = views(rgb)[1][1 if name in ("wanderschuhe", "turnschuhe", "gummistiefel", "sandalen", "cap") else 0]
        picture = bi.cut_white(rgb[max(y0 - 8, 0):y1 + 8, max(x0 - 5, 0):x1 + 5], name)
        bi.write_png(ICONS / f"{name}.png", bi.fit(picture))


if __name__ == "__main__":
    build_faces()
    build_hair()
    build_clothes()
    build_icons()
