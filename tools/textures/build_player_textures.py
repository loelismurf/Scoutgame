# Texturen der Spielfigur (Grafik-Auftrag 10, zweiter Teil) aus den Konzeptbildern in bilder/figuren.
#
#   player_faces.png       sechs Gesichter, abgewickelt um den Kopf. Haut ist als Verhältnis zur Hautfarbe gespeichert,
#   player_faces_mask.png  damit Godot jeden Hautton einfärben kann (Rot = Augen bleiben, Grün = Brauen in Haarfarbe).
#   player_faces_normal.png    Relief der Gesichter: Lidfalten, Wimpern, Brauenhaare, Lippenfältchen
#   player_skin_normal.png / player_skin_detail.png  Hautporen, kachelbar (Farbe: Rot = Flecken, Grün = Poren, Blau = Glanz)
#   player_weave_normal.png / player_knit_normal.png Gewebe und Maschen, kachelbar
#   player_clothes_kind.png    je Kleidungsstück: Rot = Gewebe, Grün = Maschen, Blau = Glanz
#   player_hair_normal.png     Relief der Haarsträhnen
#   player_age.png         Alter und Bart für die Dorfleute: Rot/Grün = Relief der Falten, Blau = Schatten, Deckkraft = Bartfläche
#   player_hair.png        helle Haarsträhnen, werden im Spiel in der Haarfarbe eingefärbt
#   player_faces_mask.png  Blau = Iris, damit das Spiel die Augenfarbe wechseln kann
#   player_clothes.png     alle Kleidungsstücke; wo welches liegt, steht in tools/blender/characters/player_cells.json
#   player_clothes_normal.png  Falten, Nähte und Gewebe als Relief, aus den Helligkeiten berechnet
#   player_uniform_mask.png    Pfadihemden: Rot = Stoff (färbbar), Grün = Besatz, Blau = Muster der Pios (UNIFORM_AREA)
#   assets/icons/looks/    Bilder der Gesichter, Frisuren und Kleider für das Fenster «Aussehen»
#
# Ausführen: "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_player_textures.py
# Nur einzelne Teile: am Ende « -- faces hair» anhängen (faces, age, hair, tiles, clothes, icons).

import json
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender" / "lib"))
import build_icons as bi  # noqa: E402
import build_model_textures as mt  # noqa: E402
import player_details as details  # noqa: E402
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
IRIS_RADIUS: float = 12.0                        # Halbmesser der Iris im Blatt
SHEET_EYE_X: float = 43.0                        # Abstand der Pupille von der Mitte im Blatt
HAIR_ICONS: dict[str, tuple[int, int, int, int]] = {
    "kurz": (18, 140, 192, 350), "gescheitelt": (215, 140, 395, 355), "locken": (410, 130, 600, 350), "wellen": (598, 145, 818, 370),
    "bob": (822, 155, 1010, 370), "pferdeschwanz": (0, 525, 222, 805), "tiefer_zopf": (218, 550, 418, 812),
    "seitenzopf": (425, 545, 618, 935), "zwei_zoepfe": (630, 545, 815, 912), "dutt": (838, 510, 1012, 760)}

ATLAS_SIZE: tuple[int, int] = ps.CLOTHES_ATLAS   # Breite, Höhe
SHRINK: float = 1.30                             # damit alles auf eine Textur passt
RELIEF: float = 5.0                              # Stärke der Falten und Nähte in player_clothes_normal.png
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


def ramp(values: np.ndarray, start: float | np.ndarray, end: float | np.ndarray) -> np.ndarray:
    t = np.clip((values - start) / (end - start), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------------------------------ Gesichter

def build_faces() -> None:
    sheet = mt.load(FIGURES / "char_faces_concept.png")[..., :3]
    width, height = ps.FACE_ATLAS
    flat = 1.0 / GAIN
    atlas = np.full((height, width, 3), flat, dtype=np.float32)
    mask = np.zeros((height, width, 3), dtype=np.float32)
    relief = np.zeros((height, width), dtype=np.float32)
    for index, (middle, eye, chin) in enumerate(FACES):
        rgb, marks, high = _face(sheet, middle, eye, chin, index)
        x, y = (index % 3) * ps.FACE_CELL[0], (index // 3) * ps.FACE_CELL[1]
        atlas[y:y + ps.FACE_CELL[1], x:x + ps.FACE_CELL[0]] = rgb
        mask[y:y + ps.FACE_CELL[1], x:x + ps.FACE_CELL[0]] = marks
        relief[y:y + ps.FACE_CELL[1], x:x + ps.FACE_CELL[0]] = high
    mt.save("player_faces", atlas)
    mt.save("player_faces_mask", mask)
    mt.save("player_faces_normal", details.normals(relief, 1.0), is_normal=True)


def _face(sheet: np.ndarray, middle: int, eye: int, chin: int, index: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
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
    side = ramp(np.abs(xs) - outline, -44, 0)[..., None]
    ratio = ratio * (1 - side) + np.array([0.95, 0.905, 0.865]) * side
    top = 1 - ramp(ys, -112, -80)
    ratio = ratio * (1 - top[..., None]) + np.array([0.95, 0.905, 0.865]) * top[..., None]

    stored = np.clip(ratio / GAIN, 0, 1)
    stored = stored * (1 - raw[..., None]) + part * raw[..., None]
    shade = np.clip(light / max(float(np.median(light[brow > 0.7])), 0.05), 0.5, 1.25)[..., None] * 0.5
    stored = stored * (1 - brow[..., None]) + shade * brow[..., None]
    marks = np.dstack([raw, brow, _iris(light, raw, xs, ys)]).astype(np.float32)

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
    flat_y = np.repeat(sheet_y[:, None], cell_w, axis=1)
    gx = np.clip(sheet_x + 110, 0, 218)
    gy = np.clip(flat_y + (eye - y0), 0, part.shape[0] - 1.01)
    front = np.repeat((np.abs(angles)[None, :] < 1.75), cell_h, axis=0)[..., None]
    plain = np.array([0.95, 0.905, 0.865]) / GAIN
    # Das Blatt ist gröber als die Textur: weich vergrössern, dann Augen, Wimpern, Brauenhaare und Lippen in voller Schärfe zeichnen.
    zoom = 4
    stored, marks = details.enlarge(stored.astype(np.float32), zoom), details.enlarge(marks, zoom)
    gx, gy = gx * zoom + (zoom - 1) / 2, gy * zoom + (zoom - 1) / 2
    rgb = np.where(front, mt.sample(stored, gx, gy), plain).astype(np.float32)
    found = (mt.sample(marks, gx, gy) * front).astype(np.float32)
    drawn = details.sharpen_face(rgb, found, sheet_x.astype(np.float32), flat_y.astype(np.float32), _eyes(light, xs, ys), GAIN, index)
    return _smaller_eyes(drawn, angles, rows, half, body_x)


def _smaller_eyes(drawn: tuple, angles: np.ndarray, rows: np.ndarray, half: np.ndarray, body_x: np.ndarray) -> tuple:
    """Zieht Augen und Lider zur Pupille hin zusammen, gleich wie die Gesichtsform (ps.eye_source)."""
    from_x, from_y = ps.eye_source(body_x, rows[:, None])
    turn = np.arcsin(np.clip(from_x / np.interp(from_y, rows, half), -1, 1))
    at_y = np.interp(from_y, rows, np.arange(len(rows)))
    at_x = np.interp(turn, angles, np.arange(len(angles)))
    still = (np.hypot(from_x - body_x, from_y - rows[:, None]) < 0.004) | (np.abs(angles)[None, :] > 1.4)
    at_x = np.where(still, np.arange(len(angles))[None, :], at_x)
    at_y = np.where(still, np.arange(len(rows))[:, None], at_y)
    rgb, marks, high = drawn
    return (mt.sample(rgb, at_x, at_y).astype(np.float32), mt.sample(marks, at_x, at_y).astype(np.float32),
            mt.sample(high[..., None], at_x, at_y)[..., 0].astype(np.float32))


def build_age() -> None:
    """Falten und Bartfläche, abgewickelt wie ein Gesicht. Wie stark sie wirken, sagt das Material (player_skin.gdshader)."""
    wide, tall = ps.FACE_CELL[0] // 2, ps.FACE_CELL[1] // 2
    angles = ps.face_angle((np.arange(wide) + 0.5) / wide)
    rows = ps.FACE_TOP + (np.arange(tall) + 0.5) / tall * (ps.CHIN_Y - ps.FACE_TOP)
    half = np.array([ps.head_size(y)[0] for y in rows])
    x, y = np.sin(angles)[None, :] * half[:, None], np.repeat(rows[:, None], wide, axis=1)
    front = np.abs(angles)[None, :] < 1.5
    high, dark = details.wrinkles(x, y)
    relief = details.normals(high * front, 1.0)
    beard = ps.beard_area(x, y) * front * (1 - ramp(np.abs(angles), 1.12, 1.48))[None, :]
    mt.save("player_age", np.dstack([relief[..., :2], dark * front, beard]).astype(np.float32), has_alpha=True)


def _eyes(light: np.ndarray, xs: np.ndarray, ys: np.ndarray) -> list[tuple[float, float]]:
    """Mitte der beiden Pupillen im Blatt."""
    result = []
    for side in (-1, 1):
        near = (np.abs(xs - side * SHEET_EYE_X) < 16) & (np.abs(ys - 1) < 12)
        dark = near & (light < np.quantile(light[near], 0.12))
        result.append((float(np.median(xs[dark])), float(np.median(ys[dark]))))
    return result


def _iris(light: np.ndarray, raw: np.ndarray, xs: np.ndarray, ys: np.ndarray) -> np.ndarray:
    """Runde Fläche um die Pupille beider Augen, ohne Glanzpunkt und Augenweiss."""
    result = np.zeros_like(raw)
    for middle_x, middle_y in _eyes(light, xs, ys):
        distance = np.hypot(xs - middle_x, ys - middle_y)
        result = np.maximum(result, 1 - ramp(distance, IRIS_RADIUS - 1.5, IRIS_RADIUS + 1.0))
    return result * np.clip(raw * 1.5, 0, 1) * (1 - ramp(light, 0.80, 0.95))


# ------------------------------------------------------------------------------------------ Haare

def build_hair() -> None:
    """Einzelne Haare entlang der Textur-Hochachse, kachelbar; hell, weil die Haarfarbe später daraufkommt."""
    pixels, high = details.hair(1024, 7)
    mt.save("player_hair", np.repeat(pixels[..., None], 3, axis=2))
    mt.save("player_hair_normal", details.normals(high, 1.0, wrap=True), is_normal=True)


def build_tiles() -> None:
    """Kachelbare Feinheiten: Hautporen, Gewebe und Maschen."""
    skin, high = details.skin(1024, 11)
    mt.save("player_skin_detail", skin)
    mt.save("player_skin_normal", details.normals(high, 1.0, wrap=True), is_normal=True)
    for name, high in (("weave", details.weave(512, 16, 5)), ("knit", details.knit(512, 8, 6))):
        mt.save(f"player_{name}_normal", details.normals(high, 1.0, wrap=True), is_normal=True)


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
    # Pfadihemden zuerst: Ihr Ausschnitt (ps.UNIFORM_AREA) bleibt so immer am selben Ort.
    pieces.sort(key=lambda piece: (piece[0] not in UNIFORM_SHIRTS, -piece[2].shape[0]))
    atlas = np.ones((ATLAS_SIZE[1], ATLAS_SIZE[0], 3), dtype=np.float32)
    x, y, row, gap = 40, 0, 0, 6                 # links oben bleibt ein weisses Feld für Eckenfarben
    cells: dict[str, dict] = {}
    for name, view, pixels, size, outline in pieces:
        high, wide = pixels.shape[:2]
        if x + wide + gap > ATLAS_SIZE[0]:
            x, y, row = 0, y + row, 0
        if y + high + gap > ATLAS_SIZE[1]:
            raise SystemExit(f"Textur voll bei {name}")
        padded = np.pad(pixels, ((0, gap), (0, gap), (0, 0)), mode="edge")
        atlas[y:y + high + gap, x:x + wide + gap] = padded
        cells.setdefault(name, {})[view] = {"cell": [x, y, wide, high], "size": size, "outline": outline}
        x, row = x + wide + gap, max(row, high + gap)
    print(f"   Kleider-Textur bis Zeile {y + row} von {ATLAS_SIZE[1]} belegt")
    mt.save("player_clothes", atlas)
    mt.save("player_clothes_normal", _relief(atlas, cells), is_normal=True)
    mt.save("player_uniform_mask", _uniform_mask(atlas, cells))
    mt.save("player_clothes_kind", _kinds(atlas, cells))
    CELLS.write_text(json.dumps(cells, separators=(",", ":")), encoding="utf-8", newline="\n")


# Stoffart je Kleidungsstück: Gewebe, Maschen, Glanz (0–1). Alles andere ist gewobener Stoff ohne Glanz.
KINDS: dict[str, tuple[float, float, float]] = {
    "tshirt": (0.55, 0.0, 0.05), "tshirt_lager": (0.55, 0.0, 0.05), "pulli_strick": (0.0, 1.0, 0.0), "wollmuetze": (0.0, 1.0, 0.0),
    "stirnband": (0.0, 0.7, 0.0), "faserpelz": (0.0, 0.35, 0.0), "regenjacke": (0.15, 0.0, 0.75), "windjacke": (0.3, 0.0, 0.45),
    "gilet": (0.35, 0.0, 0.30), "wanderschuhe": (0.15, 0.0, 0.30), "turnschuhe": (0.5, 0.0, 0.25), "gummistiefel": (0.0, 0.0, 0.85),
    "sandalen": (0.0, 0.0, 0.30), "regenhut": (0.15, 0.0, 0.6), "pfadihut_breit": (0.35, 0.0, 0.0), "uhr": (0.0, 0.0, 0.8),
    "armband_geflochten": (0.0, 0.0, 0.1), "trainerhose": (0.45, 0.0, 0.15)}
DEFAULT_KIND: tuple[float, float, float] = (1.0, 0.0, 0.0)
KIND_SHRINK: int = 8                             # so viel gröber als die Kleider-Textur


def _kinds(atlas: np.ndarray, cells: dict[str, dict]) -> np.ndarray:
    result = np.zeros((atlas.shape[0] // KIND_SHRINK, atlas.shape[1] // KIND_SHRINK, 3), dtype=np.float32)
    for name, views_of in cells.items():
        for info in views_of.values():
            x, y, wide, high = (value / KIND_SHRINK for value in info["cell"])
            result[int(y):math.ceil(y + high), int(x):math.ceil(x + wide)] = KINDS.get(name, DEFAULT_KIND)
    return result


def _relief(atlas: np.ndarray, cells: dict[str, dict]) -> np.ndarray:
    """Normalen je Bildausschnitt: feines Gewebe und Nähte schwach, grosse Falten stärker."""
    normal = np.zeros_like(atlas)
    normal[..., 2] = 1.0
    for views_of in cells.values():
        for info in views_of.values():
            x, y, wide, high = info["cell"]
            light = mt.luminance(atlas[y:y + high, x:x + wide])
            height = light * 0.25 + mt.blur(light, 1) * 0.7 + mt.blur(light, 3) * 1.0 + mt.blur(light, 8) * 1.6
            dy, dx = np.gradient(height)
            part = np.dstack([-dx * RELIEF, dy * RELIEF, np.ones_like(dx)])
            normal[y:y + high, x:x + wide] = part / np.linalg.norm(part, axis=2, keepdims=True)
    return normal * 0.5 + 0.5


# Stellen der Pfadihemden als Anteil des Bildausschnitts: Schulternaht (x ab Mitte), Ärmelbund (y, Mitte x) und Lage der Streifen.
UNIFORM_SHIRTS: dict[str, dict] = {
    "pfadihemd_kurz": {"sleeve": ((0.31, 0.17), (0.35, 0.30), (0.395, 0.425)), "stripes": (0.60, 0.72), "cuff": 0.87},
    "pfadihemd_lang": {"sleeve": ((0.32, 0.17), (0.40, 0.55), (0.43, 0.965)), "stripes": (0.27, 0.33), "cuff": 0.905}}


def _uniform_mask(atlas: np.ndarray, cells: dict[str, dict]) -> np.ndarray:
    """Färbbare Flächen der beiden Pfadihemden im Ausschnitt ps.UNIFORM_AREA der Kleider-Textur."""
    left, top, area_wide, area_high = ps.UNIFORM_AREA
    mask = np.zeros((area_high, area_wide, 3), dtype=np.float32)
    mask[..., 0] = 1.0
    for name, marks in UNIFORM_SHIRTS.items():
        for view, info in cells[name].items():
            x, y, wide, high = info["cell"]
            if x < left or y < top or x + wide > left + area_wide or y + high > top + area_high:
                raise SystemExit(f"{name} liegt ausserhalb von UNIFORM_AREA: {info['cell']}")
            rgb = atlas[y:y + high, x:x + wide]
            tone = rgb / np.maximum(rgb.sum(axis=2, keepdims=True), 0.05)
            cloth = np.median(tone.reshape(-1, 3), axis=0)
            button = np.clip((mt.blur(tone[..., 0], 1) - cloth[0] - 0.06) / 0.05, 0, 1)      # Knöpfe sind röter als der Stoff
            v, u = np.mgrid[0:high, 0:wide].astype(np.float32)
            u, v = np.abs(u / wide - 0.5), v / high
            # Nur an den bekannten Stellen: Knopfleiste, Brusttaschen und hinten am Bund (sonst zählen dunkle Falten mit).
            button *= ((u < 0.03) & (v > 0.18)) | ((u < 0.20) & (np.abs(v - 0.345) < 0.03)) | ((view == "b") & (u > 0.40) & (v > 0.89))
            soft = 1.5 / high
            line = np.array(marks["sleeve"])
            start, end = line[0] * info["size"], line[-1] * info["size"]
            along = (end - start) / np.linalg.norm(end - start)
            reach = ((u * info["size"][0] - start[0]) * along[0] + (v * info["size"][1] - start[1]) * along[1]) / np.linalg.norm(end - start)
            edge = np.interp(v[:, 0], [0.12, 0.17, 0.42, 1.0], [0.33, 0.335, 0.272, 0.30])[:, None]
            sleeve = ramp(u, edge, edge + 0.01) * ramp(v, 0.12, 0.14)
            trim = sleeve * ramp(reach, marks["cuff"] - 0.01, marks["cuff"] + 0.01)          # Bund
            trim = np.maximum(trim, (1 - sleeve) * ramp(v, 0.955, 0.955 + soft))                 # Saum
            if view == "f":
                trim = np.maximum(trim, _box(u, v, (0.062, 0.258), (0.300, 0.374), soft))         # Klappen der Brusttaschen
            a, b = marks["stripes"]
            thick = (b - a) * 0.62
            stripes = sleeve * sum(ramp(reach, s, s + 0.008) * (1 - ramp(reach, s + thick, s + thick + 0.008)) for s in (a, b))
            low = 0.235 if view == "f" else 0.265                                            # Passe über Schultern und Rücken
            yoke = 1 - ramp(v + (0.25 * u if view == "f" else 0), low + 0.03, low + 0.03 + soft)
            yoke *= 1 - sleeve
            place = (slice(y - top, y - top + high), slice(x - left, x - left + wide))
            mask[place] = np.dstack([1 - button, trim, np.maximum(stripes, yoke)])
    return mask


def _box(u: np.ndarray, v: np.ndarray, across: tuple[float, float], down: tuple[float, float], soft: float) -> np.ndarray:
    return ramp(u, across[0], across[0] + soft) * (1 - ramp(u, across[1], across[1] + soft)) \
        * ramp(v, down[0], down[0] + soft) * (1 - ramp(v, down[1], down[1] + soft))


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


STEPS = {"faces": build_faces, "age": build_age, "hair": build_hair, "tiles": build_tiles, "clothes": build_clothes, "icons": build_icons}

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for step in wanted or STEPS:
        STEPS[step]()
