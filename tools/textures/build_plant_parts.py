# Einzelne Blätter, Blüten, Stängel und Früchte für die gewachsenen Pflanzen (E-119). Läuft IN Blender:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_plant_parts.py
#
# Alles ist gerechnet: Umriss mit Zähnen, Adern, Flecken, Relief. Ergebnis in assets/textures/models/:
#   plant_parts_atlas.png (Farbe mit Durchsicht) und plant_parts_atlas_normal.png, je 8 × 4 Felder.
# Welches Feld welchen Namen hat, steht in tools/blender/lib/atlas_cells.py (PLANT_PARTS). Die Pflanzen selbst baut
# tools/blender/vegetation/make_grown_plants.py aus diesen Teilen.

import sys
from collections.abc import Callable
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender" / "lib"))
import build_model_textures as mt  # noqa: E402
from atlas_cells import PLANT_PARTS, PLANT_PARTS_GRID  # noqa: E402

WIDE, HIGH = 256, 512                   # ein Feld
FINE: int = 2                           # so viel feiner wird gerechnet, danach gemittelt
W, H = WIDE * FINE, HIGH * FINE
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
UP = 1 - (Y + 0.5) / H                  # 0 = Ansatz unten, 1 = Spitze
SIDE = (X + 0.5) / W * 2 - 1            # −1 links … 1 rechts
Field = tuple[np.ndarray, np.ndarray, np.ndarray]        # Farbe, Deckung (0–1), Höhe


def noise(nx: float, ny: float, seed: int, octaves: int = 3) -> np.ndarray:
    """Weiches Rauschen −1 bis 1 mit nx × ny Flecken im Feld."""
    total, fade, size = np.zeros((H, W), np.float32), 1.0, 0.0
    for k in range(octaves):
        cx, cy = int(np.ceil(nx * 2 ** k)) + 2, int(np.ceil(ny * 2 ** k)) + 2
        table = np.random.default_rng(seed * 31 + k).uniform(-1, 1, (cy, cx)).astype(np.float32)
        x, y = X / W * nx * 2 ** k, Y / H * ny * 2 ** k
        ix, iy = x.astype(int), y.astype(int)
        fx, fy = x - ix, y - iy
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        total += fade * ((table[iy, ix] * (1 - fx) + table[iy, ix + 1] * fx) * (1 - fy)
                         + (table[iy + 1, ix] * (1 - fx) + table[iy + 1, ix + 1] * fx) * fy)
        size += fade
        fade *= 0.55
    return total / size


def smooth(low: float, high: float, value: np.ndarray) -> np.ndarray:
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def rgb(red: float, green: float, blue: float) -> np.ndarray:
    return np.array([red, green, blue], np.float32) / 255


def mix(a: np.ndarray, b: np.ndarray, share: np.ndarray) -> np.ndarray:
    return a + (b - a) * share[..., None]


def plain(color: np.ndarray) -> np.ndarray:
    return np.broadcast_to(color, (H, W, 3)).astype(np.float32)


# ---------------------------------------------------------------------------------------------- Blätter

def leaf(shape: list[tuple[float, float]], dark: np.ndarray, light: np.ndarray, vein: np.ndarray, seed: int, veins: float = 7.0, rise: float = 0.35,
         teeth: float = 0.0, depth: float = 0.0, edge: np.ndarray | None = None, bulge: float = 1.0) -> Field:
    """shape: halbe Breite (0–1) an Stellen von unten nach oben. veins: Seitenadern je Hälfte, rise: wie steil sie steigen.
    teeth/depth: Zähne am Rand, Spitze nach vorn. bulge: Wölbung zwischen den Adern."""
    at, size = zip(*shape)
    t = np.clip((UP - 0.015) / 0.97, 0, 1)
    lines = np.linspace(0, 1, 400)
    curve = np.interp(lines, at, size)
    for _ in range(900):                                      # Umriss ohne Ecken
        curve[1:-1] = (curve[:-2] + curve[1:-1] * 2 + curve[2:]) / 4
    wobble = noise(3, 5, seed + 5, 2)
    width = np.interp(t, lines, curve) * (1 + 0.05 * wobble)
    away = np.abs(SIDE)
    if teeth:
        phase = (t - away * rise * 0.5) * teeth + 0.35 * noise(2, 8, seed + 9, 1)
        width = width * (1 - depth + depth * (phase % 1.0) ** 0.8) * 1.04
    cover = np.clip((width - away) * W / 2 / 1.5 + 0.5, 0, 1) * ((UP > 0.015) & (UP < 0.985))
    # Adern: Mittelrippe, Seitenadern, feines Netz
    middle = np.exp(-(away / (0.034 * (1.15 - 0.8 * t))) ** 2)
    phase = (t - away * rise) * veins + 0.10 * wobble + 0.5 * (SIDE > 0) * 0.35
    gap = np.abs(phase % 1.0 - 0.5) * 2                       # 1 = auf der Ader
    share = away / np.maximum(width, 0.05)
    side = np.exp(-((1 - gap) / (0.085 * (1.25 - 0.8 * np.clip(share, 0, 1)))) ** 2) * (1 - 0.65 * smooth(0.6, 1.0, share))
    net = 1 - smooth(0.0, 0.16, np.abs(noise(16, 30, seed + 21, 2)))
    lines_all = np.maximum(middle, side * 0.75)
    height = bulge * 0.5 * np.sqrt(np.clip(1 - gap ** 2, 0, 1)) * (1 - middle) + 0.10 * noise(60, 120, seed + 3) - 0.35 * middle - 0.12 * net
    broad, fine = noise(3, 5, seed, 4), noise(40, 80, seed + 1, 2)
    color = mix(dark, light, np.clip(0.42 + 0.55 * broad + 0.22 * (height - 0.25), 0, 1))
    color = mix(color, vein, np.clip(lines_all * 0.62 + net * 0.10, 0, 1))
    color = color * (1 + 0.10 * fine)[..., None]
    if edge is not None:
        color = mix(color, edge, smooth(0.80, 1.0, share) * (0.35 + 0.35 * broad) + smooth(0.55, 0.75, noise(9, 16, seed + 14)) * 0.5)
    return color, cover, height


def feathery(seed: int) -> Field:
    """Schafgarbe: fein zerteiltes Blatt."""
    cover, height = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    rng = np.random.default_rng(seed)

    def stroke(x0: float, y0: float, x1: float, y1: float, thick: float) -> None:
        nonlocal cover
        dx, dy = (x1 - x0), (y1 - y0) * 2                     # ein Feld ist doppelt so hoch wie breit (SIDE: 2, UP: 1 → 4)
        px, py = SIDE - x0, (UP - y0) * 2
        t = np.clip((px * dx + py * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
        distance = np.hypot(px - t * dx, py - t * dy)
        cover = np.maximum(cover, np.clip((thick * (1.1 - 0.6 * t) - distance) * W / 3 + 0.5, 0, 1))

    stroke(0, 0.0, 0, 0.97, 0.035)
    for k in range(17):
        y = 0.10 + k / 17 * 0.85
        long = 0.72 * np.sin(np.pi * (0.12 + 0.80 * (y - 0.10) / 0.87)) + 0.05
        for sign in (-1, 1):
            tip = (sign * long * rng.uniform(0.85, 1.1), y + 0.055)
            stroke(0, y, *tip, 0.030)
            for m in range(1, 5):
                bx, by = tip[0] * m / 5, y + (tip[1] - y) * m / 5
                reach = 0.12 * (1.15 - m / 6)
                stroke(bx, by, bx + sign * reach * 0.7, by + reach * 0.45, 0.022)
                stroke(bx, by, bx + sign * reach * 0.7, by - reach * 0.22, 0.022)
    color = mix(rgb(52, 74, 38), rgb(92, 116, 62), 0.5 + 0.5 * noise(5, 9, seed))
    return color, cover, height + cover * 0.4


def round_leaf(seed: int) -> Field:
    """Geranie: fast runder, gekerbter Lappen mit dunklem Ring und Adern aus der Mitte des Ansatzes."""
    x, y = SIDE, (UP - 0.30) / 0.70 * 1.0
    r, a = np.hypot(x, y), np.arctan2(x, y)
    lobes = 0.80 + 0.10 * np.abs(np.cos(a * 3.5)) + 0.035 * np.cos(a * 26)
    notch = 1 - 0.75 * np.exp(-((np.pi - np.abs(a)) / 0.22) ** 2)
    limit = lobes * notch
    cover = np.clip((limit - r) * W / 3 + 0.5, 0, 1)
    rays = np.exp(-(np.abs(np.sin(a * 3.5 / 1.0)) / (0.05 / np.maximum(r, 0.08))) ** 2) * (r > 0.04)
    ring = np.exp(-((r - 0.42 - 0.05 * noise(4, 6, seed)) / 0.10) ** 2)
    color = mix(rgb(52, 92, 34), rgb(96, 138, 58), 0.5 + 0.5 * noise(4, 7, seed + 1))
    color = mix(color, rgb(48, 58, 26), ring * 0.55)
    color = mix(color, rgb(136, 162, 92), np.clip(rays, 0, 1) * 0.45)
    return color, cover, 0.3 * noise(8, 14, seed + 2) - 0.4 * rays + 0.4 * (1 - r)


def lily_pad(seed: int) -> Field:
    """Seerosenblatt: rund mit Schlitz bis zum Stielansatz in der Mitte."""
    x, y = SIDE, UP * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(x, -y)
    cover = np.clip((0.955 + 0.012 * np.sin(a * 5) - r) * W / 3 + 0.5, 0, 1) * np.clip((np.abs(a) - 0.17 * smooth(0.02, 0.9, r)) * r * W / 3 + 0.5, 0, 1)
    rays = np.exp(-(np.abs(np.sin(a * 9 + 0.4 * noise(4, 4, seed))) * np.maximum(r, 0.05) / 0.022) ** 2) * (1 - r * 0.8)
    color = mix(rgb(44, 78, 34), rgb(96, 124, 48), np.clip(0.45 + 0.5 * noise(4, 4, seed, 4), 0, 1))
    color = mix(color, rgb(134, 150, 84), rays * 0.5)
    color = mix(color, rgb(118, 74, 42), smooth(0.86, 0.98, r) * 0.55 + smooth(0.62, 0.8, noise(9, 9, seed + 7)) * 0.5)
    color = color * (1 + 0.08 * noise(50, 50, seed + 4))[..., None]
    return color, cover, 0.25 * noise(9, 9, seed + 2) - 0.25 * rays


def blade(low: np.ndarray, high: np.ndarray, tip: np.ndarray, seed: int, wide: float = 0.86) -> Field:
    """Gras- oder Schilfblatt: lang, längs gestreift, Spitze oft dürr."""
    width = wide * np.interp(UP, [0, 0.25, 0.5, 0.7, 0.82, 0.91, 0.97, 1.0], [0.70, 1.0, 0.97, 0.82, 0.62, 0.38, 0.15, 0.0])
    cover = np.clip((width - np.abs(SIDE)) * W / 3 + 0.5, 0, 1)
    stripes = noise(34, 1.2, seed, 2)
    middle = np.exp(-(SIDE / 0.07) ** 2)
    color = mix(low, high, np.clip(UP * 0.8 + 0.25 * noise(2, 6, seed + 1), 0, 1))
    color = mix(color, tip, smooth(0.70, 1.05, UP + 0.18 * noise(3, 9, seed + 2)))
    color = color * (1 + 0.13 * stripes)[..., None]
    color = mix(color, color * 1.35, middle * 0.6)
    return color, cover, 0.5 * stripes - 0.8 * middle


# ---------------------------------------------------------------------------------------------- Blüten

def disc(petals: int, wide: float, inner: np.ndarray, outer: np.ndarray, core: float, core_color: np.ndarray, seed: int, notch: float = 0.0,
         start: float = 0.0, layers: int = 1, blunt: float = 0.6, streaks: float = 0.045, reach: float = 0.95) -> Field:
    """Blüte von vorn. Das Feld wird auf ein Quadrat gelegt."""
    x, y = SIDE, UP * 2 - 1
    r = np.hypot(x, y)
    color, cover, height = plain(outer).copy(), np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    rng = np.random.default_rng(seed)
    grain = noise(24, 24, seed + 3, 2)
    for layer in range(layers):
        order = rng.permutation(petals)
        for k in order:
            angle = (k + 0.5 * layer / layers + rng.uniform(-0.12, 0.12) * (petals > 7)) / petals * 2 * np.pi
            long = reach * rng.uniform(0.90, 1.0) * (1 - 0.22 * layer)
            a, b = (x * np.sin(angle) + y * np.cos(angle)) / long, (x * np.cos(angle) - y * np.sin(angle)) / long
            t = np.clip((a - start) / (1 - start), 0, 1)
            half = wide * np.clip(np.sin(np.pi * np.clip(t, 0, 1) ** blunt), 0, 1) ** 0.62
            inside = (half - np.abs(b)) * (a > start) * (a < 1 - notch * np.exp(-(b / (wide * 0.35)) ** 2))
            here = np.clip(inside * W / 3 * long + 0.2, 0, 1) * (a > start) * (a < 1 - notch * np.exp(-(b / (wide * 0.35)) ** 2))
            tone = mix(inner, outer, smooth(0.05, 0.75, t)) * (rng.uniform(0.90, 1.04))
            lines = np.sin(b / wide * 14) * streaks
            fold = np.exp(-(b / (wide * 0.12)) ** 2)
            tone = tone * (1 + lines - 0.10 * fold + 0.05 * grain - 0.22 * smooth(0.55, 1.0, np.abs(b) / np.maximum(half, 0.02)))[..., None]
            shadow = np.clip((half * 1.35 + 0.03 - np.abs(b)) / 0.05, 0, 1) * (a > start) * (a < 1.03)
            color = color * (1 - 0.30 * shadow * (1 - here))[..., None]
            color = mix(color, tone, here)
            height = np.where(here > 0.5, 0.5 + layer * 0.3 + 0.4 * np.sqrt(np.clip(1 - (b / np.maximum(half, 0.02)) ** 2, 0, 1)) - 0.25 * fold, height)
            cover = np.maximum(cover, here)
    if core > 0:
        bumps = noise(46, 46, seed + 8, 1)
        dome = np.clip(1 - (r / core) ** 2, 0, 1)
        tone = core_color * (0.72 + 0.35 * np.sqrt(dome) + 0.28 * bumps)[..., None]
        here = np.clip((core - r) * W / 3 + 0.5, 0, 1)
        color, cover, height = mix(color, tone, here), np.maximum(cover, here), np.where(here > 0.5, 1.0 + dome * 1.2 + bumps * 0.7, height)
    return np.clip(color, 0, 1), cover, height


def with_stamens(flower: Field, count: int, long: float, thread: np.ndarray, tip: np.ndarray, seed: int) -> Field:
    """Staubfäden mit Beuteln in der Mitte."""
    color, cover, height = flower
    x, y = SIDE, UP * 2 - 1
    rng = np.random.default_rng(seed)
    for k in range(count):
        angle, reach = k / count * 2 * np.pi + rng.uniform(-0.2, 0.2), long * rng.uniform(0.7, 1.1)
        a, b = x * np.sin(angle) + y * np.cos(angle), x * np.cos(angle) - y * np.sin(angle)
        line = np.exp(-(b / 0.012) ** 2) * (a > 0) * (a < reach)
        dot = np.clip((0.034 - np.hypot(a - reach, b)) * 60, 0, 1)
        color = mix(mix(color, thread, line * 0.9), tip * rng.uniform(0.8, 1.1), dot)
        height = height + dot * 0.8 + line * 0.3
    return color, cover, height


def bell(low: np.ndarray, high: np.ndarray, seed: int, lobes: int = 5, cut: float = 0.24, dots: bool = False) -> Field:
    """Abgewickelte Glocke (quer = rundum, unten = Kelch, oben = Zipfel)."""
    around = (SIDE * 0.5 + 0.5) * lobes
    zipfel = np.abs((around % 1.0) - 0.5) * 2                 # 0 = Mitte des Zipfels
    limit = 0.985 - cut * zipfel ** 1.6
    cover = np.clip((limit - UP) * H / 3 + 0.5, 0, 1)
    ribs = np.exp(-(zipfel / 0.13) ** 2)
    color = mix(low, high, smooth(0.0, 0.8, UP + 0.12 * noise(6, 5, seed)))
    color = color * (1 - 0.20 * ribs + 0.08 * noise(50, 12, seed + 1) - 0.12 * np.exp(-((zipfel - 1) / 0.10) ** 2))[..., None]
    if dots:
        color = mix(color, rgb(120, 150, 70), smooth(0.45, 0.7, noise(26, 30, seed + 4, 1)) * smooth(0.5, 0.2, UP) * 0.6)
    return color, cover, 0.7 * ribs + 0.2 * noise(20, 8, seed + 2)


def blob_head(places: list[tuple[float, float, float]], paint: Callable[[np.ndarray, np.ndarray, int], tuple[np.ndarray, np.ndarray]], back: np.ndarray) -> Field:
    """Blütenstand aus vielen kleinen Blüten: Ort und Grösse, paint malt eine Blüte aus Abstand und Winkel."""
    x, y = SIDE, UP * 2 - 1
    color, cover, height = plain(back).copy(), np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    for number, (px, py, size) in enumerate(places):
        dx, dy = (x - px) / size, (y - py) / size
        r = np.hypot(dx, dy)
        if r.min() > 1.5:
            continue
        tone, limit = paint(r, np.arctan2(dx, dy) + number * 1.7, number)
        here = np.clip((limit - r) * size * W / 3 + 0.4, 0, 1)
        shadow = np.clip((1.25 - r) / 0.3, 0, 1)
        color = mix(color * (1 - 0.35 * shadow * (1 - here))[..., None], tone, here)
        cover = np.maximum(cover, here)
        height = np.where(here > 0.5, 0.6 + 0.6 * np.sqrt(np.clip(1 - r * r, 0, 1)), height)
    return np.clip(color, 0, 1), cover, height


def umbel(seed: int) -> Field:
    """Schafgarbe von oben: viele weisse Körbchen."""
    rng = np.random.default_rng(seed)
    places = []
    for k in range(130):
        r, a = 0.88 * np.sqrt((k + 0.5) / 130), k * 2.39996
        places.append((r * np.cos(a) + rng.uniform(-0.03, 0.03), r * np.sin(a) + rng.uniform(-0.03, 0.03), rng.uniform(0.075, 0.105)))

    def paint(r: np.ndarray, a: np.ndarray, number: int) -> tuple[np.ndarray, np.ndarray]:
        tone = np.where((r < 0.36)[..., None], rgb(196, 184, 128), rgb(226, 224, 212)) * (0.86 + 0.14 * np.cos(number * 3.1))
        return tone * (1 - 0.25 * smooth(0.35, 0.5, r) * smooth(0.65, 0.5, r))[..., None], 0.80 + 0.20 * np.abs(np.cos(a * 2.5))

    return blob_head(places, paint, rgb(96, 112, 70))


def flower_ball(seed: int, count: int, tones: tuple[np.ndarray, np.ndarray], size: float) -> Field:
    """Dolde aus fünfblättrigen Blüten (Geranie, Thymian)."""
    rng = np.random.default_rng(seed)
    order = sorted(range(count), key=lambda k: -k)            # aussen zuerst, die Mitte liegt oben
    places = [(0.62 * np.sqrt((k + 0.3) / count) * np.cos(k * 2.39996), 0.62 * np.sqrt((k + 0.3) / count) * np.sin(k * 2.39996), size * rng.uniform(0.85, 1.1)) for k in order]

    def paint(r: np.ndarray, a: np.ndarray, number: int) -> tuple[np.ndarray, np.ndarray]:
        petal = np.abs(np.cos(a * 2.5))
        tone = mix(tones[0], tones[1], smooth(0.1, 0.9, r)) * (0.82 + 0.22 * petal ** 0.5)[..., None] * (0.88 + 0.12 * np.cos(number * 2.3))
        tone = np.where((r < 0.10)[..., None], rgb(226, 214, 170), tone)
        return tone, 0.66 + 0.34 * petal ** 0.55

    return blob_head(places, paint, tones[0] * 0.5)


def petal(low: np.ndarray, high: np.ndarray, seed: int) -> Field:
    """Einzelnes Blütenblatt (Seerose)."""
    width = 0.92 * np.sin(np.pi * np.clip(UP, 0, 1) ** 0.82) ** 0.75
    cover = np.clip((width - np.abs(SIDE)) * W / 3 + 0.5, 0, 1) * (UP > 0.01)
    lines = np.sin(SIDE / np.maximum(width, 0.1) * 16) * 0.5
    color = mix(low, high, smooth(0.0, 0.55, UP)) * (1 + 0.035 * lines + 0.03 * noise(6, 10, seed))[..., None]
    return color, cover, 0.25 * lines


# ---------------------------------------------------------------------------------------------- Stängel, Früchte, Rispen

def stalk(dark: np.ndarray, light: np.ndarray, seed: int, spots: np.ndarray | None = None, ribs: float = 0.5) -> Field:
    """Stängel oder Zweig, füllt das ganze Feld (quer = rundum)."""
    long, fine = noise(14, 2, seed, 3), noise(40, 50, seed + 2, 2)
    color = mix(dark, light, np.clip(0.5 + 0.55 * long + 0.15 * fine, 0, 1))
    if spots is not None:
        color = mix(color, spots, smooth(0.35, 0.6, noise(10, 26, seed + 6, 2)) * 0.7)
    return color, np.ones((H, W), np.float32), ribs * long + 0.3 * fine


def drupes(seed: int) -> Field:
    """Brombeere: glänzend schwarze Kügelchen, füllt das ganze Feld."""
    gx, gy = (SIDE * 0.5 + 0.5) * 9, UP * 8
    row = np.floor(gy)
    fx, fy = (gx + 0.5 * (row % 2)) % 1 - 0.5, gy % 1 - 0.5
    ball = np.sqrt(np.clip(1 - (fx * fx + fy * fy) * 3.4, 0, 1))
    red = smooth(0.25, 0.6, noise(3, 3, seed, 1))
    color = mix(rgb(26, 14, 26), rgb(116, 26, 34), red * 0.7) * (0.35 + 0.95 * ball)[..., None]
    shine = np.exp(-(((fx + 0.12) ** 2 + (fy - 0.14) ** 2) / 0.008))
    return mix(color, rgb(196, 188, 202), shine * 0.55), np.ones((H, W), np.float32), ball * 2.4


def smooth_berry(seed: int) -> Field:
    """Glatte rote Beere mit hellem Glanz und dunklem Kelchrest oben."""
    color = mix(rgb(146, 18, 14), rgb(196, 38, 22), np.clip(0.5 + 0.6 * noise(4, 4, seed), 0, 1))
    shine = np.exp(-(((SIDE + 0.45) / 0.10) ** 2 + ((UP - 0.68) / 0.07) ** 2))
    color = mix(color, rgb(250, 214, 200), shine * 0.6)
    return mix(color, rgb(44, 30, 20), smooth(0.93, 0.98, UP)), np.ones((H, W), np.float32), 0.05 * noise(30, 30, seed + 1)


def cattail(seed: int) -> Field:
    """Rohrkolben: braune Samtwalze."""
    grain = noise(90, 180, seed, 1)
    color = mix(rgb(66, 40, 22), rgb(112, 72, 40), np.clip(0.45 + 0.35 * noise(5, 5, seed + 1) + 0.4 * grain, 0, 1))
    return color, np.ones((H, W), np.float32), grain * 0.9


def panicle(tones: tuple[np.ndarray, np.ndarray], seed: int, spread: float, count: int) -> Field:
    """Rispe: dünne Halme mit vielen schmalen Körnern."""
    rng = np.random.default_rng(seed)
    color, cover, height = plain(tones[0]).copy(), np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)

    def line(x0: float, y0: float, x1: float, y1: float, thick: float, tone: np.ndarray, is_grain: bool) -> None:
        nonlocal color, cover, height
        low_x, high_x = min(x0, x1) - 0.12, max(x0, x1) + 0.12
        low_y, high_y = min(y0, y1) - 0.05, max(y0, y1) + 0.05
        box = np.s_[max(int((1 - high_y) * H), 0):max(int((1 - low_y) * H), 1), max(int((low_x + 1) / 2 * W), 0):max(int((high_x + 1) / 2 * W), 1)]
        dx, dy = x1 - x0, (y1 - y0) * 4
        px, py = SIDE[box] - x0, (UP[box] - y0) * 4
        t = np.clip((px * dx + py * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
        wide = thick * (np.sin(np.pi * np.clip(t, 0.04, 0.96)) if is_grain else 1)
        here = np.clip((wide - np.hypot(px - t * dx, py - t * dy)) * W / 3 + 0.5, 0, 1)
        color[box] = color[box] * (1 - here[..., None]) + tone * (0.8 + 0.3 * t[..., None]) * here[..., None]
        cover[box] = np.maximum(cover[box], here)
        height[box] = np.maximum(height[box], here * (0.7 if is_grain else 0.3))

    line(0, 0, 0.04, 0.95, 0.024, tones[0], False)
    for k in range(count):
        y = 0.16 + 0.76 * k / count
        sign = 1 if k % 2 else -1
        long = spread * (1.05 - 0.75 * (y - 0.16) / 0.76) * rng.uniform(0.7, 1.1)
        tip = (0.04 * y + sign * long, y + 0.10 * rng.uniform(0.7, 1.2))
        line(0.04 * y, y, *tip, 0.012, tones[0], False)
        for m in range(1, 8):
            bx, by = 0.04 * y + (tip[0] - 0.04 * y) * m / 7, y + (tip[1] - y) * m / 7
            line(bx, by, bx + sign * rng.uniform(0.02, 0.10), by + rng.uniform(0.022, 0.042), 0.034, tones[1] * rng.uniform(0.8, 1.15), True)
    return color, cover, height


def litter(seed: int) -> Field:
    """Bodenmatte aus kleinen Blättern (Klee), dicht in der Mitte und locker am Rand."""
    rng = np.random.default_rng(seed)
    places = []
    for k in range(95):
        r, a = 0.86 * np.sqrt((k + 0.5) / 95), k * 2.39996
        places.append((r * np.cos(a) + rng.uniform(-0.05, 0.05), r * np.sin(a) + rng.uniform(-0.05, 0.05), rng.uniform(0.10, 0.17)))
    rng.shuffle(places)

    def paint(r: np.ndarray, a: np.ndarray, number: int) -> tuple[np.ndarray, np.ndarray]:
        part = np.abs(np.cos(a * 1.5))
        ring = np.exp(-((r - 0.45) / 0.10) ** 2)
        tone = mix(rgb(46, 78, 32), rgb(94, 128, 58), smooth(0.0, 1.0, r)) * (0.80 + 0.25 * np.cos(number * 1.9) * 0.5 + 0.1)
        return mix(tone, rgb(136, 156, 104), ring * 0.3) * (0.75 + 0.25 * part)[..., None], 0.42 + 0.58 * part ** 0.45

    return blob_head(places, paint, rgb(40, 58, 28))


GREEN, FRESH, PALE = rgb(48, 78, 30), rgb(98, 130, 54), rgb(150, 170, 104)
FIELDS: dict[str, Callable[[], Field]] = {
    "bramble": lambda: leaf([(0, 0.10), (0.12, 0.62), (0.34, 0.90), (0.6, 0.72), (0.85, 0.30), (1, 0.0)], rgb(42, 68, 30), rgb(88, 116, 50), rgb(142, 158, 96), 1,
                            8, 0.32, 17, 0.17, rgb(108, 66, 34), 1.3),
    "nettle": lambda: leaf([(0, 0.30), (0.08, 0.74), (0.25, 0.86), (0.55, 0.58), (0.85, 0.20), (1, 0.0)], rgb(38, 66, 28), rgb(74, 104, 42), rgb(112, 134, 74), 2,
                           7, 0.42, 13, 0.27, None, 1.5),
    "shrub": lambda: leaf([(0, 0.06), (0.15, 0.50), (0.45, 0.84), (0.7, 0.68), (0.92, 0.22), (1, 0.0)], GREEN, FRESH, PALE, 3, 7, 0.40, 26, 0.07, rgb(126, 104, 44)),
    "balsam": lambda: leaf([(0, 0.05), (0.2, 0.40), (0.45, 0.62), (0.75, 0.38), (1, 0.0)], rgb(44, 82, 34), rgb(86, 126, 54), rgb(160, 120, 92), 4, 11, 0.45, 30, 0.10),
    "alpenrose": lambda: leaf([(0, 0.08), (0.2, 0.46), (0.55, 0.66), (0.85, 0.46), (1, 0.0)], rgb(30, 54, 26), rgb(62, 90, 40), rgb(112, 128, 66), 5, 8, 0.3, 0, 0,
                              rgb(120, 70, 34), 0.7),
    "gentian_leaf": lambda: leaf([(0, 0.24), (0.3, 0.62), (0.6, 0.55), (0.88, 0.24), (1, 0.0)], rgb(46, 80, 36), rgb(92, 128, 58), rgb(132, 158, 92), 6, 3, 1.3, 0, 0, None, 0.6),
    "basal": lambda: leaf([(0, 0.12), (0.35, 0.22), (0.62, 0.70), (0.85, 0.66), (1, 0.0)], rgb(50, 80, 34), rgb(98, 128, 58), rgb(142, 164, 100), 7, 6, 0.4, 12, 0.12),
    "yarrow": lambda: feathery(8),
    "reed": lambda: blade(rgb(54, 80, 34), rgb(108, 132, 62), rgb(158, 144, 84), 9),
    "geranium_leaf": lambda: round_leaf(10),
    "lily_pad": lambda: lily_pad(11),
    "stem_green": lambda: stalk(rgb(66, 88, 40), rgb(116, 138, 70), 12),
    "stem_brown": lambda: stalk(rgb(66, 50, 38), rgb(122, 100, 78), 13, rgb(146, 138, 118), 0.9),
    "stem_red": lambda: stalk(rgb(92, 44, 38), rgb(98, 92, 52), 14),
    "cattail": lambda: cattail(15),
    "blade": lambda: blade(rgb(50, 76, 30), rgb(104, 134, 54), rgb(142, 138, 74), 16, 0.80),
    "daisy": lambda: disc(23, 0.092, rgb(204, 204, 196), rgb(234, 233, 228), 0.27, rgb(222, 164, 26), 17, 0.03, 0.10, 2, 0.75),
    "buttercup": lambda: with_stamens(disc(5, 0.44, rgb(196, 142, 8), rgb(238, 190, 20), 0.13, rgb(150, 156, 40), 18, 0.02, 0.0, 1, 0.8, 0.03), 26, 0.24,
                                      rgb(214, 168, 30), rgb(226, 178, 24), 18),
    "harebell": lambda: bell(rgb(96, 92, 168), rgb(128, 122, 206), 19),
    "gentian": lambda: bell(rgb(62, 82, 96), rgb(26, 42, 168), 20, 5, 0.20, True),
    "alpenrose_flower": lambda: with_stamens(disc(5, 0.36, rgb(168, 36, 74), rgb(214, 74, 112), 0.05, rgb(120, 30, 54), 21, 0.05), 9, 0.40, rgb(222, 140, 160), rgb(120, 70, 50), 21),
    "geranium": lambda: flower_ball(22, 24, (rgb(150, 14, 18), rgb(208, 34, 30)), 0.29),
    "balsam_flower": lambda: disc(5, 0.42, rgb(222, 150, 184), rgb(198, 92, 146), 0.10, rgb(230, 206, 160), 23, 0.10),
    "bramble_flower": lambda: with_stamens(disc(5, 0.33, rgb(226, 212, 212), rgb(236, 230, 230), 0.12, rgb(150, 158, 92), 24, 0.04), 30, 0.34,
                                           rgb(214, 216, 190), rgb(150, 130, 84), 24),
    "umbel": lambda: umbel(25),
    "lily_petal": lambda: petal(rgb(214, 214, 170), rgb(242, 240, 234), 26),
    "berry": lambda: smooth_berry(27),
    "blackberry": lambda: drupes(28),
    "panicle_reed": lambda: panicle((rgb(120, 100, 70), rgb(134, 104, 84)), 29, 0.60, 30),
    "panicle_grass": lambda: panicle((rgb(150, 146, 86), rgb(176, 158, 104)), 30, 0.42, 20),
    "thyme": lambda: flower_ball(31, 26, (rgb(120, 62, 120), rgb(178, 118, 176)), 0.22),
    "clover": lambda: litter(32),
}


def reduce(field: np.ndarray) -> np.ndarray:
    return field.reshape(HIGH, FINE, WIDE, FINE, -1).mean((1, 3))


def main() -> None:
    columns, rows = PLANT_PARTS_GRID
    atlas = np.zeros((rows * HIGH, columns * WIDE, 4), np.float32)
    normals = np.zeros((rows * HIGH, columns * WIDE, 3), np.float32)
    for name, (column, row, _span) in PLANT_PARTS.items():
        color, cover, height = FIELDS[name]()
        dy, dx = np.gradient(mt.blur(height.astype(np.float32), 1))
        up = np.dstack([-dx * 5.0, dy * 5.0, np.ones_like(dx)])
        up = reduce(up / np.linalg.norm(up, axis=2, keepdims=True))
        solid = reduce(cover[..., None])
        paint = reduce(color * cover[..., None]) / np.maximum(solid, 1e-3)
        average = (color * cover[..., None]).sum((0, 1)) / cover.sum()
        paint = np.where(solid > 0.05, paint, average)        # Ferne Stufen mischen den Rand: dort darf kein Schwarz sein
        place = np.s_[row * HIGH:(row + 1) * HIGH, column * WIDE:(column + 1) * WIDE]
        atlas[place] = np.dstack([np.clip(paint, 0, 1), solid])
        normals[place] = up / np.linalg.norm(up, axis=2, keepdims=True) * 0.5 + 0.5
    mt.save("plant_parts_atlas", atlas, has_alpha=True)
    mt.save("plant_parts_atlas_normal", normals, is_normal=True)


main()
