# Malt die Blätter mit drei Ansichten für Schwein und Katze (documentation/grafik/bilder/tiere/animal_*_concept.png).
# Für die übrigen Tiere gibt es gemalte Konzeptbilder; diese zwei entstehen aus ihren Massen (tools/blender/lib/farm_shapes.py).
# Die Struktur des Fells stammt aus den eigenen Bildern von Kuh und Fuchs, damit alle Tiere gleich gemalt aussehen.
#
# Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/paint_farm_animals.py
#
# Danach die Modelle bauen: ANIMALS=animal_pig,animal_cat python tools/blender/build_models.py animals --import

import math
import sys
from pathlib import Path

import bpy
import numpy as np

ROOT: Path = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools" / "blender" / "lib"), str(ROOT / "tools" / "textures")]
import build_model_textures as mt  # noqa: E402
import farm_shapes as shapes  # noqa: E402

PICTURES: Path = ROOT / "documentation" / "grafik" / "bilder" / "tiere"
WIDTH, HEIGHT = shapes.SHEET
FRONT_X, BACK_X = shapes.CENTERS
WHITE = (252, 252, 252)
Color = tuple[float, float, float]


def smooth(rows: list[tuple]) -> np.ndarray:
    """Weiche Kurve durch die Querschnitte (Catmull-Rom), wie animal_body.refine."""
    data = np.array(rows, dtype=float)
    ends = np.vstack([2 * data[0] - data[1], data, 2 * data[-1] - data[-2]])
    result = []
    for i in range(len(data) - 1):
        a, b, c, d = ends[i:i + 4]
        for t in np.linspace(0, 1, 16, endpoint=False):
            result.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(result + [data[-1]])


def blur(values: np.ndarray, radius: float) -> np.ndarray:
    """Weichzeichnen: zweimal ein gleitender Mittelwert, waagrecht und senkrecht."""
    size = int(radius) * 2 + 1
    for _ in range(2):
        for axis in (0, 1):
            pad = [(0, 0)] * values.ndim
            pad[axis] = (size // 2 + 1, size // 2)
            total = np.cumsum(np.pad(values.astype(np.float64), pad, mode="edge"), axis=axis)
            high, low = [slice(None)] * values.ndim, [slice(None)] * values.ndim
            high[axis], low[axis] = slice(size, None), slice(None, -size)
            values = ((total[tuple(high)] - total[tuple(low)]) / size).astype(np.float32)
    return values


def save(path: Path, pixels: np.ndarray) -> None:
    image = bpy.data.images.new(path.stem, WIDTH, HEIGHT)
    solid = np.dstack([pixels, np.ones((HEIGHT, WIDTH), dtype=np.float32)])
    image.pixels.foreach_set(np.clip(solid[::-1], 0, 1).astype(np.float32).ravel())
    image.filepath_raw, image.file_format = str(path), "PNG"
    image.save()
    bpy.data.images.remove(image)


class Mask:
    """Schwarz-Weiss-Fläche: Ellipsen und Vielecke füllen."""

    def __init__(self) -> None:
        self.pixels = np.zeros((HEIGHT, WIDTH), dtype=np.float32)

    def _grid(self, x0: float, y0: float, x1: float, y1: float) -> tuple[slice, slice, np.ndarray, np.ndarray]:
        rows = slice(max(int(y0) - 1, 0), min(int(y1) + 2, HEIGHT))
        columns = slice(max(int(x0) - 1, 0), min(int(x1) + 2, WIDTH))
        y, x = np.mgrid[rows, columns]
        return rows, columns, x, y

    def ellipse(self, x: float, y: float, rx: float, ry: float) -> None:
        rows, columns, gx, gy = self._grid(x - rx, y - ry, x + rx, y + ry)
        self.pixels[rows, columns] = np.maximum(self.pixels[rows, columns], ((gx - x) / rx) ** 2 + ((gy - y) / ry) ** 2 <= 1.0)

    def polygon(self, points: list[tuple[float, float]]) -> None:
        xs, ys = [p[0] for p in points], [p[1] for p in points]
        rows, columns, gx, gy = self._grid(min(xs), min(ys), max(xs), max(ys))
        inside = np.zeros(gx.shape, dtype=bool)
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            if ay != by:
                inside ^= ((ay > gy) != (by > gy)) & (gx < (bx - ax) * (gy - ay) / (by - ay) + ax)
        self.pixels[rows, columns] = np.maximum(self.pixels[rows, columns], inside)


def fur(name: str, box: tuple[int, int, int, int]) -> np.ndarray:
    """Hell-Dunkel der gemalten Haare aus einem Konzeptbild, gespiegelt über das ganze Blatt gelegt."""
    x0, y0, x1, y1 = box
    patch = mt.load(PICTURES / f"{name}_concept.png")[y0:y1, x0:x1, :3].mean(axis=2)
    detail = patch / np.maximum(blur(patch, 7), 0.05)
    tile = np.hstack([detail, detail[:, ::-1]])
    tile = np.vstack([tile, tile[::-1]])
    return np.tile(tile, (HEIGHT // tile.shape[0] + 1, WIDTH // tile.shape[1] + 1))[:HEIGHT, :WIDTH]


class Sheet:
    def __init__(self) -> None:
        self.color = np.zeros((HEIGHT, WIDTH, 3), dtype=np.float32)
        self.mask = np.zeros((HEIGHT, WIDTH), dtype=np.float32)
        self.soft = np.ones((HEIGHT, WIDTH), dtype=np.float32)      # 1 = Fell, 0 = glatt (Huf, Schnauze)

    def part(self, draw_shape, color: Color, edge: float = 6.0, is_fur: bool = True, inside: bool = False) -> None:
        """Malt eine Form. edge: so weich geht sie in das über, was schon da ist. inside: nur, wo schon etwas ist."""
        mask = Mask()
        draw_shape(mask)
        shape = mask.pixels
        if inside:
            shape = shape * (self.mask > 0.5)
        weight = np.where(self.mask > 0.5, blur(shape, edge) if edge else shape, shape)
        if inside:
            weight = (blur(shape, edge) if edge else shape) * (self.mask > 0.5)
        self.color = self.color * (1 - weight[..., None]) + np.array(color, dtype=np.float32) / 255 * weight[..., None]
        self.soft = self.soft * (1 - weight) + float(is_fur) * weight
        self.mask = np.maximum(self.mask, shape)

    def tint(self, weight: np.ndarray, color: Color) -> None:
        weight = np.clip(weight, 0, 1)[..., None]
        self.color = self.color * (1 - weight) + np.array(color, dtype=np.float32) / 255 * weight

    def finish(self, name: str, hair: np.ndarray, strength: float, details) -> None:
        solid = self.mask > 0.5
        inner = np.clip(blur(self.mask, 22) * 2 - 1, 0, 1)
        lit = np.clip(blur(self.mask, 30) - np.roll(blur(self.mask, 30), -26, axis=0), -1, 1)       # Licht von oben, Schatten unten
        light = 0.70 + 0.32 * inner ** 0.6 - 0.35 * np.clip(lit, 0, 1) + 0.10 * np.clip(-lit, 0, 1)
        detail = 1 + (hair - 1) * strength * self.soft
        rng = np.random.default_rng(4)
        cloudy = blur(rng.random((HEIGHT, WIDTH)).astype(np.float32), 26)
        cloudy = 1 + (cloudy - cloudy.mean()) / cloudy.std() * 0.028
        result = np.clip(self.color * (light * detail * cloudy)[..., None], 0, 1)
        result = np.where(solid[..., None], result, np.array(WHITE) / 255)
        details(Pen(result))
        save(PICTURES / f"{name}_concept.png", result)
        print(f"{name}_concept.png")


class Pen:
    """Zeichnet Einzelheiten mit weichen Rändern ins fertige Bild."""

    def __init__(self, picture: np.ndarray) -> None:
        self.picture = picture

    def _cover(self, box: tuple[float, float, float, float], amount, color: Color) -> None:
        rows, columns = slice(max(int(box[1]) - 2, 0), int(box[3]) + 3), slice(max(int(box[0]) - 2, 0), int(box[2]) + 3)
        y, x = np.mgrid[rows, columns]
        y, x = y[:self.picture[rows, columns].shape[0], :self.picture[rows, columns].shape[1]], x[:self.picture[rows, columns].shape[0], :self.picture[rows, columns].shape[1]]
        weight = np.clip(amount(x.astype(np.float32), y.astype(np.float32)), 0, 1)[..., None]
        self.picture[rows, columns] = self.picture[rows, columns] * (1 - weight) + np.array(color, dtype=np.float32) / 255 * weight

    def oval(self, x: float, y: float, rx: float, ry: float, color: Color) -> None:
        self._cover((x - rx, y - ry, x + rx, y + ry), lambda gx, gy: (1 - np.hypot((gx - x) / rx, (gy - y) / ry)) * min(rx, ry) + 0.5, color)

    def line(self, points: list[tuple[float, float]], width: float, color: Color) -> None:
        curve = smooth(points)

        def amount(gx: np.ndarray, gy: np.ndarray) -> np.ndarray:
            best = np.zeros(gx.shape, dtype=np.float32)
            for i, (x, y) in enumerate(curve):
                r = width * 0.5 * (0.35 + 0.65 * math.sin(math.pi * i / (len(curve) - 1)))
                best = np.maximum(best, r - np.hypot(gx - x, gy - y) + 0.5)
            return best
        self._cover((curve[:, 0].min() - width, curve[:, 1].min() - width, curve[:, 0].max() + width, curve[:, 1].max() + width), amount, color)

    def eye(self, x: float, y: float, rx: float, ry: float, look: float, iris: Color, lid: Color, slit: bool = False) -> None:
        """Auge wie in den gemalten Bildern: heller Augapfel, grosse Iris, Glanzpunkt, dunkler Lidrand und Braue."""
        ox = x + look
        self.oval(x, y, rx + 2.2, ry + 2.2, lid)
        self.oval(x, y, rx, ry, (250, 247, 240))
        r = min(rx, ry) * 0.86
        self.oval(ox, y + 0.5, r, r, tuple(v * 0.45 for v in iris))
        self.oval(ox, y + 0.5, r * 0.88, r * 0.88, iris)
        self.oval(ox, y + r * 0.3, r * 0.62, r * 0.45, tuple(min(v * 1.35, 255) for v in iris))
        self.oval(ox, y + 0.5, r * (0.26 if slit else 0.52), r * (0.72 if slit else 0.52), (18, 12, 10))
        self.oval(ox + r * 0.32, y - r * 0.36, r * 0.22, r * 0.22, (255, 255, 255))
        self.line([(x - rx - 3, y - ry * 0.25), (x - rx * 0.4, y - ry - 1.5), (x + rx * 0.4, y - ry - 1.5), (x + rx + 3, y - ry * 0.25)], 4.0, lid)


def side_shape(rows: list[tuple]):
    curve = smooth(rows)

    def draw_it(d: Mask) -> None:
        for i in range(len(curve) - 1):
            a, b = curve[i], curve[i + 1]
            d.polygon([(a[0], a[1]), (b[0], b[1]), (b[2], b[3]), (a[2], a[3])])
        for row in (curve[0], curve[-1]):
            if abs(row[2] - row[0]) > abs(row[3] - row[1]):         # waagrechter Schnitt (Fuss): unten flach
                continue
            r = math.hypot(row[2] - row[0], row[3] - row[1]) / 2
            x, y = (row[0] + row[2]) / 2, (row[1] + row[3]) / 2
            d.ellipse(x, y, r * 0.35, r * 0.9)
    return draw_it


def path_shape(rows: list[tuple], center: float | None = None, sign: int = 1):
    """Schlauch entlang von Punkten: center None = Seitenansicht, sonst Vorder- oder Rückansicht."""
    curve = smooth(rows)

    def draw_it(d: Mask) -> None:
        for s, y, l, r in curve:
            x = s if center is None else center + l * sign
            d.ellipse(x, y, r, r)
    return draw_it


def cross_shape(rows: list[tuple], center: float, at: float = 0.0):
    """Dieselben Querschnitte von vorn oder hinten gesehen."""
    curve = smooth(rows)

    def draw_it(d: Mask) -> None:
        for s0, y0, s1, y1, w in curve[:, :5]:
            y, r = (y0 + y1) / 2, max(abs(y1 - y0) / 2, 6)
            for sign in ((-1, 1) if at else (1,)):
                d.ellipse(center + at * sign, y, w, r)
    return draw_it


def ear_shape(rows: list[tuple], center: float, shrink: float = 1.0):
    curve = smooth(rows)

    def draw_it(d: Mask) -> None:
        for sign in (-1, 1):
            for i in range(len(curve) - 1):
                points = []
                for row, order in ((curve[i], (0, 1)), (curve[i + 1], (1, 0))):
                    ends = [(row[0], row[1]), (row[2], row[3])]
                    mx, my = (row[0] + row[2]) / 2, (row[1] + row[3]) / 2
                    points += [(center + sign * (mx + (ends[k][0] - mx) * shrink), my + (ends[k][1] - my) * shrink) for k in order]
                d.polygon(points)
    return draw_it


def below(y: float, rows: list[tuple]) -> list[tuple]:
    """Nur der untere Teil eines Beins (Huf, Socke)."""
    curve = smooth(rows)
    return [tuple(row) for row in curve if row[1] >= y]


def body(sheet: Sheet, animal: dict, coat: Color, legs: Color) -> None:
    """Grundform in allen drei Ansichten. Reihenfolge = was vorne liegt, kommt zuletzt."""
    front_at, front_leg = animal["front_leg"]
    hind_at, hind_leg = animal["hind_leg"]
    for shape in (hind_leg, front_leg):
        sheet.part(side_shape(shape), legs)
    for key in ("trunk", "neck", "head"):
        sheet.part(side_shape(animal[key]), coat, 10)
    for center, order in ((FRONT_X, (("hind_leg", hind_at), ("trunk", 0), ("front_leg", front_at), ("neck", 0), ("head", 0))),
                          (BACK_X, (("head", 0), ("neck", 0), ("front_leg", front_at), ("trunk", 0), ("hind_leg", hind_at)))):
        for key, at in order:
            rows = animal[key][1] if at else animal[key]
            sheet.part(cross_shape(rows, center, at), legs if at else coat, 8)


def hooves(sheet: Sheet, animal: dict, y: float, color: Color) -> None:
    for key in ("front_leg", "hind_leg"):
        at, rows = animal[key]
        low = below(y, rows)
        sheet.part(side_shape(low), color, 1.0, False, True)
        for center in (FRONT_X, BACK_X):
            sheet.part(cross_shape(low, center, at), color, 1.0, False, True)


def ellipse(x: float, y: float, rx: float, ry: float):
    return lambda d: d.ellipse(x, y, rx, ry)


def pig() -> None:
    animal, sheet = shapes.PIG, Sheet()
    pink, snout, blush = (236, 172, 158), (226, 138, 128), (240, 150, 142)
    sheet.part(path_shape(animal["tail_path"]), pink)
    body(sheet, animal, pink, (232, 166, 152))
    sheet.part(path_shape(animal["tail_path"], BACK_X), pink, 2)
    y = np.mgrid[0:HEIGHT, 0:WIDTH][0].astype(np.float32)
    sheet.tint(np.clip((y - 520) / 260, 0, 0.35), (214, 150, 132))
    sheet.part(ear_shape(animal["ears_front"], FRONT_X), pink, 2)
    sheet.part(ear_shape(animal["ears_front"], FRONT_X, 0.62), blush, 5)
    sheet.part(ear_shape(animal["ears_front"], BACK_X), pink, 2)
    sheet.part(ellipse(1264, 488, 14, 50), snout, 3, False, True)
    sheet.part(ellipse(FRONT_X, 487, 47, 48), snout, 3, False, True)
    for x in (1120, FRONT_X - 66, FRONT_X + 66):                        # Backen
        sheet.part(ellipse(x, 480, 26, 22), blush, 14, True, True)
    hooves(sheet, animal, 792, (106, 84, 74))
    sheet.tint(blur((np.random.default_rng(2).random((HEIGHT, WIDTH)) > 0.9985).astype(np.float32), 4) * 6 * (y > 640), (150, 112, 88))   # Erde an den Beinen

    def details(pen: Pen) -> None:
        lid, dark = (92, 50, 44), (120, 58, 54)
        ex, ey = animal["eye"][:2]
        pen.eye(ex, ey, 16, 18, 3, (122, 78, 44), lid)
        pen.line([(ex - 18, ey - 30), (ex, ey - 38), (ex + 18, ey - 29)], 5, (176, 104, 90))
        pen.line([(1240, 545), (1200, 552), (1160, 536), (1148, 520)], 5, dark)
        pen.oval(1262, 482, 4, 10, dark)
        for sign in (-1, 1):
            pen.eye(FRONT_X + sign * 58, 414, 16, 18, -sign * 2, (122, 78, 44), lid)
            pen.line([(FRONT_X + sign * 38, 380), (FRONT_X + sign * 56, 373), (FRONT_X + sign * 76, 384)], 5, (176, 104, 90))
            pen.oval(FRONT_X + sign * 17, 486, 8, 13, dark)
            pen.line([(FRONT_X + sign * 2, 548), (FRONT_X + sign * 26, 546), (FRONT_X + sign * 52, 530)], 5, dark)
        for center in (FRONT_X, BACK_X):
            for at in (-71, 71):
                pen.line([(center + at, 796), (center + at, 812), (center + at, 829)], 4, (62, 46, 42))
    sheet.finish("animal_pig", fur("animal_cow", (520, 360, 800, 520)), 0.45, details)


def horse() -> None:
    """Freiberger: kastanienbraun, dunkle Beine, schwarze Mähne, weisse Blesse."""
    animal, sheet = shapes.HORSE, Sheet()
    coat, legs, hair, white = (142, 80, 44), (120, 66, 38), (46, 32, 27), (238, 230, 220)
    body(sheet, animal, coat, legs)
    y = np.mgrid[0:HEIGHT, 0:WIDTH][0].astype(np.float32)
    sheet.tint(np.clip((y - 600) / 170, 0, 0.8), (54, 36, 29))
    sheet.tint(np.clip((y - 480) / 90, 0, 0.35) * np.clip((640 - y) / 60, 0, 1), (178, 116, 74))
    head_low = [tuple(row) for row in smooth(animal["head"])[52:]]
    sheet.part(side_shape(head_low), (88, 58, 48), 14, True, True)      # dunkles Maul
    sheet.part(ellipse(FRONT_X, 280, 40, 36), (88, 58, 48), 10, True, True)
    sheet.part(lambda d: d.polygon([(FRONT_X - 9, 92), (FRONT_X + 9, 92), (FRONT_X + 13, 200), (FRONT_X + 9, 262), (FRONT_X - 9, 262), (FRONT_X - 13, 200)]), white, 2, True, True)
    sheet.part(side_shape(animal["mane"]), hair, 3)
    for center in (FRONT_X, BACK_X):
        sheet.part(path_shape(animal["ears_path"], center), coat, 2)
        sheet.part(path_shape(animal["ears_path"], center, -1), coat, 2)
    for sign in (-1, 1):
        sheet.part(path_shape([(s, y_, l, r * 0.5) for s, y_, l, r in animal["ears_path"][:3]], FRONT_X, sign), (92, 58, 44), 2)
    sheet.part(path_shape(animal["ears_path"]), coat, 2)
    sheet.part(cross_shape(animal["mane"][3:], FRONT_X), hair, 3)
    sheet.part(cross_shape(animal["mane"], BACK_X), hair, 3)
    sheet.part(side_shape(animal["tail_side"]), hair, 3)
    sheet.part(cross_shape(animal["tail_side"], BACK_X), hair, 3)
    hooves(sheet, animal, 829, (62, 54, 50))

    def details(pen: Pen) -> None:
        lid = (34, 20, 16)
        ex, ey = animal["eye"][:2]
        pen.eye(ex, ey, 14, 12, 1, (74, 42, 24), lid)
        pen.line([(ex - 18, ey - 19), (ex, ey - 26), (ex + 17, ey - 18)], 5, (84, 44, 24))
        pen.oval(1262, 280, 6, 9, (34, 22, 20))
        pen.line([(1240, 308), (1222, 300), (1204, 284)], 4, (44, 28, 24))
        rng = np.random.default_rng(8)
        for key, count in (("mane", 90), ("tail_side", 70)):            # Strähnen
            curve = smooth(animal[key])
            for _ in range(count):
                i = int(rng.integers(2, len(curve) - 14))
                share = rng.random()
                points = [(row[0] + (row[2] - row[0]) * share, row[1] + (row[3] - row[1]) * share) for row in (curve[i], curve[i + 6], curve[i + 12])]
                pen.line(points, 2.5, (92, 66, 52) if rng.random() < 0.5 else (24, 16, 14))
        for sign in (-1, 1):
            pen.eye(FRONT_X + sign * 38, 140, 9, 12, -sign * 0.5, (74, 42, 24), lid)
            pen.oval(FRONT_X + sign * 17, 284, 6, 9, (30, 20, 18))
            pen.line([(FRONT_X + sign * 2, 306), (FRONT_X + sign * 14, 307), (FRONT_X + sign * 26, 300)], 3.5, (40, 26, 22))
    sheet.finish("animal_horse", fur("animal_cow", (520, 360, 800, 520)), 0.8, details)


def cat() -> None:
    """Hofkatze: grau getigert, weisse Brust und Pfoten."""
    animal, sheet = shapes.CAT, Sheet()
    coat, white, stripe = (150, 138, 124), (240, 234, 224), (82, 72, 64)
    sheet.part(path_shape(animal["tail_path"]), coat)
    body(sheet, animal, coat, coat)
    sheet.part(path_shape(animal["tail_path"], BACK_X), coat, 3)
    sheet.part(ear_shape(animal["ears_front"], FRONT_X), coat, 2)
    sheet.part(ear_shape(animal["ears_front"], BACK_X), coat, 2)
    y, x = (grid.astype(np.float32) for grid in np.mgrid[0:HEIGHT, 0:WIDTH])
    wobble = blur(np.random.default_rng(6).random((HEIGHT, WIDTH)).astype(np.float32), 18)
    wobble = (wobble - wobble.mean()) / wobble.std()
    bands = np.clip(np.sin(x / 9.5 + wobble * 1.6 + (y - 500) / 60) * 2.2 - 0.9, 0, 1)
    sheet.tint(bands * (x > 520) * np.clip((960 - x) / 90, 0, 1) * (y < 610) * np.clip((625 - y) / 60, 0, 1) * 0.75, stripe)
    rings = np.clip(np.sin(y / 9.0 + wobble) * 2.2 - 0.9, 0, 1)
    sheet.tint(rings * ((x < 520) & (x > 400) | (np.abs(x - BACK_X) < 170) | (np.abs(x - FRONT_X) > 30) & (x < 400) & (y > 500)) * 0.7, stripe)
    sheet.tint(rings * (x > 520) * (x < 960) * np.clip((y - 600) / 40, 0, 1) * 0.55, stripe)
    for center in (FRONT_X,):                                           # Stirnzeichnung und weisse Schnauze
        for dx in (-26, -9, 9, 26):
            sheet.part(ellipse(center + dx, 334, 4, 22), stripe, 2, True, True)
        sheet.part(ellipse(center, 455, 40, 42), white, 7, True, True)
        sheet.part(ellipse(center, 408, 11, 40), white, 6, True, True)
        sheet.part(ellipse(center, 575, 44, 78), white, 9, True, True)
        sheet.part(ear_shape(animal["ears_front"], center, 0.55), (214, 160, 146), 4)
    sheet.part(ellipse(1090, 462, 42, 34), white, 7, True, True)
    sheet.part(lambda d: d.polygon([(985, 505), (1010, 470), (985, 580), (935, 640), (905, 640)]), white, 9, True, True)
    sheet.part(ellipse(760, 660, 150, 26), white, 9, True, True)
    for key in ("front_leg", "hind_leg"):
        at, rows = animal[key]
        sheet.part(side_shape(below(775, rows)), white, 5, True, True)
        for center in (FRONT_X, BACK_X):
            sheet.part(cross_shape(below(775, rows), center, at), white, 5, True, True)

    def details(pen: Pen) -> None:
        lid, dark = (38, 30, 28), (96, 62, 56)
        ex, ey = animal["eye"][:2]
        pen.eye(ex, ey, 14, 17, 3, (150, 164, 62), lid, True)
        pen.line([(ex - 20, ey - 26), (ex - 2, ey - 33), (ex + 14, ey - 24)], 4, stripe)
        pen.oval(1108, 426, 6, 5, (206, 130, 122))
        pen.line([(1104, 446), (1088, 456), (1066, 446)], 3.5, dark)
        for k in range(3):
            pen.line([(1076, 436 + k * 7), (1050, 434 + k * 10), (1020, 430 + k * 14)], 1.8, (250, 248, 242))
        for sign in (-1, 1):
            pen.eye(FRONT_X + sign * 41, 388, 17, 17, -sign * 2, (150, 164, 62), lid, True)
            pen.line([(FRONT_X + sign * 2, 446), (FRONT_X + sign * 13, 454), (FRONT_X + sign * 27, 445)], 3.5, dark)
            for k in range(3):
                pen.line([(FRONT_X + sign * 24, 436 + k * 7), (FRONT_X + sign * 52, 434 + k * 10), (FRONT_X + sign * 82, 430 + k * 14)], 1.8, (250, 248, 242))
        pen.oval(FRONT_X, 428, 9, 6, (206, 130, 122))
        for center, height in ((FRONT_X, 838), (BACK_X, 838)):
            for at in (-40, 40):
                for dx in (-8, 8):
                    pen.line([(center + at + dx, height - 18), (center + at + dx, height - 9), (center + at + dx, height - 2)], 2.5, (170, 158, 146))
    sheet.finish("animal_cat", fur("animal_fox", (620, 420, 840, 535)), 0.8, details)


if __name__ == "__main__":
    for paint in (pig, cat):  # Pferd: seit E-099 aus tools/blender/horse/
        paint()
