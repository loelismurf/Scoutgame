# Gerechnete Bilder für Gegenstände (E-120): Haut und Flossen der Fische, Decke und Holz der Gitarre, Platte des Kompasses.
# Wird von build_item_pictures.py benutzt; Masse und Umrisse stehen in tools/blender/lib/item_plans.py.
# Jede Funktion gibt ein Feld (size × size × 4) zurück, gerechnet in doppelter Auflösung und danach gemittelt.

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender" / "lib"))
import item_plans as plans  # noqa: E402

FINE: int = 2


def rgb(red: float, green: float, blue: float) -> np.ndarray:
    return np.array([red, green, blue], np.float32) / 255


def step(low: float, high: float, value: np.ndarray) -> np.ndarray:
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def grid(width: int, height: int) -> tuple[np.ndarray, np.ndarray]:
    return np.meshgrid((np.arange(width, dtype=np.float32) + 0.5) / width, (np.arange(height, dtype=np.float32) + 0.5) / height)


def noise(u: np.ndarray, v: np.ndarray, nu: float, nv: float, seed: int, octaves: int = 3) -> np.ndarray:
    """Weiches Rauschen von −1 bis 1 mit nu × nv Flecken."""
    total, fade, size = np.zeros_like(u), 1.0, 0.0
    for k in range(octaves):
        x, y = np.abs(u) * nu * 2 ** k, np.abs(v) * nv * 2 ** k
        table = np.random.default_rng(seed * 17 + k).uniform(-1, 1, (int(y.max()) + 3, int(x.max()) + 3)).astype(np.float32)
        ix, iy = x.astype(int), y.astype(int)
        fx, fy = step(0, 1, x - ix), step(0, 1, y - iy)
        total += fade * ((table[iy, ix] * (1 - fx) + table[iy, ix + 1] * fx) * (1 - fy) + (table[iy + 1, ix] * (1 - fx) + table[iy + 1, ix + 1] * fx) * fy)
        size += fade
        fade *= 0.55
    return total / size


def ramp(stops: list[tuple[float, np.ndarray]], value: np.ndarray) -> np.ndarray:
    places = [place for place, _ in stops]
    return np.stack([np.interp(value, places, [color[i] for _, color in stops]) for i in range(3)], axis=-1).astype(np.float32)


def over(picture: np.ndarray, color: np.ndarray, share: np.ndarray) -> np.ndarray:
    return picture + (color - picture) * np.clip(share, 0, 1)[..., None]


def smaller(picture: np.ndarray) -> np.ndarray:
    height, width = picture.shape[0] // FINE, picture.shape[1] // FINE
    return picture.reshape(height, FINE, width, FINE, -1).mean(axis=(1, 3))


# ------------------------------------------------------------------------------------------ Fische

SKIN: dict[str, list[tuple[float, np.ndarray]]] = {
    "fish_trout": [(0.0, rgb(66, 54, 28)), (0.22, rgb(112, 90, 42)), (0.45, rgb(164, 132, 66)), (0.68, rgb(202, 172, 102)), (0.86, rgb(226, 208, 158)), (1.0, rgb(236, 228, 204))],
    "fish_char": [(0.0, rgb(44, 58, 56)), (0.25, rgb(72, 86, 76)), (0.50, rgb(122, 116, 88)), (0.66, rgb(190, 122, 72)), (0.82, rgb(214, 98, 48)), (1.0, rgb(222, 122, 76))],
    "fish_whitefish": [(0.0, rgb(60, 78, 84)), (0.20, rgb(104, 124, 130)), (0.38, rgb(168, 182, 186)), (0.60, rgb(212, 218, 218)), (0.85, rgb(236, 238, 234)), (1.0, rgb(242, 242, 236))],
    "fish_perch": [(0.0, rgb(48, 56, 28)), (0.25, rgb(88, 98, 44)), (0.50, rgb(142, 144, 72)), (0.72, rgb(196, 188, 128)), (0.88, rgb(230, 224, 196)), (1.0, rgb(238, 234, 218))],
    "fish_pike": [(0.0, rgb(44, 54, 28)), (0.28, rgb(80, 92, 44)), (0.55, rgb(120, 126, 64)), (0.76, rgb(176, 172, 112)), (0.90, rgb(226, 220, 190)), (1.0, rgb(238, 234, 218))],
}
# Farbe der Flossen: Rücken, Schwanz, Paare, After, kleine Rückenflosse
FINS: dict[str, tuple[np.ndarray, ...]] = {
    "fish_trout": (rgb(142, 112, 58), rgb(138, 104, 54), rgb(196, 148, 74), rgb(188, 140, 72), rgb(172, 96, 50)),
    "fish_char": (rgb(84, 90, 76), rgb(120, 82, 58), rgb(206, 92, 48), rgb(202, 90, 50), rgb(110, 92, 74)),
    "fish_whitefish": (rgb(118, 130, 134), rgb(112, 124, 128), rgb(172, 180, 180), rgb(172, 180, 180), rgb(140, 150, 152)),
    "fish_perch": (rgb(130, 128, 98), rgb(204, 88, 40), rgb(216, 92, 40), rgb(212, 84, 38), rgb(146, 142, 84)),
    "fish_pike": (rgb(134, 112, 56), rgb(138, 108, 54), rgb(174, 138, 78), rgb(150, 112, 60), rgb(134, 112, 56)),
}


def spots(x: np.ndarray, y: np.ndarray, tall: np.ndarray, gap: float, size: tuple[float, float], seed: int, stretch: float = 1.0) -> tuple[np.ndarray, np.ndarray]:
    """Unregelmässige Flecken in Metern: Abstand zum nächsten in Fleckengrössen (0 = Mitte, 1 = Rand) und ein Zufallswert je Fleck."""
    rng = np.random.default_rng(seed)
    best, value = np.full_like(x, 9.0), np.zeros_like(x)
    row = 0
    for cy in np.arange(gap / 2, float(tall.max()), gap * 0.86):
        row += 1
        for cx in np.arange(gap * (0.5 + 0.5 * (row % 2)), float(x.max()), gap * stretch):
            px, py, radius, chance = cx + rng.uniform(-0.3, 0.3) * gap, cy + rng.uniform(-0.3, 0.3) * gap, rng.uniform(*size), rng.random()
            box = (np.abs(x - px) < radius * 3 * stretch) & (np.abs(y - py) < radius * 3)
            if not box.any():
                continue
            away = np.hypot((x[box] - px) / stretch, y[box] - py) / radius
            nearer = away < best[box]
            best[box] = np.where(nearer, away, best[box])
            value[box] = np.where(nearer, chance, value[box])
    return best, value


def fish_skin(name: str, width: int, height: int) -> np.ndarray:
    fish = plans.FISH[name]
    s, t = grid(width, height)
    shape = np.array([fish.at(float(value)) for value in s[0]], np.float32)
    girth = (shape[:, 0] + shape[:, 1]) * 1.28 * fish.body_long            # Weg vom Rücken zum Bauch in Metern
    x, y = s * fish.body_long, t * girth[None, :]
    scaly = step(fish.gill - 0.01, fish.gill + 0.03, s + 0.05 * (t - 0.55) ** 2)
    skin = ramp(SKIN[name], np.clip(t + 0.05 * noise(s, t, 9, 5, 3), 0, 1))
    skin = (skin.mean(axis=-1, keepdims=True) * 0.24 + skin * 0.76) * 0.90          # nass und matt statt bunt
    skin *= (1 + 0.10 * noise(s, t, 34, 14, 5))[..., None]

    size = {"fish_perch": 0.0042, "fish_pike": 0.0048, "fish_whitefish": 0.0044}.get(name, 0.0030)        # Schuppen
    row = np.floor(y / (size * 0.62))
    across = (x / size + 0.5 * (row % 2)) % 1.0 - 0.5
    down = (y / (size * 0.62)) % 1.0 - 0.5
    rim = np.hypot(across + 0.25, down * 0.8)
    relief = step(0.62, 0.40, rim) * 0.5 + (across + 0.5) * 0.35
    skin *= (1 + (0.26 if name in ("fish_whitefish", "fish_perch") else 0.16) * (relief - 0.42) * scaly * step(1.0, 0.8, t))[..., None]

    if name == "fish_trout":
        away, chance = spots(x, y, y, 0.0125, (0.0017, 0.0030), 4)
        dark = (t < 0.60) * (chance > 0.18)
        skin = over(skin, rgb(214, 190, 128), step(1.9, 1.2, away) * dark * 0.45 * (t > 0.2))
        skin = over(skin, rgb(30, 22, 14), step(1.15, 0.8, away) * dark * 0.92)
        away, chance = spots(x, y, y, 0.0190, (0.0017, 0.0026), 11)
        red = (np.abs(t - 0.52) < 0.17) * (s > fish.gill + 0.03) * (chance > 0.35)
        skin = over(skin, rgb(226, 206, 160), step(2.0, 1.3, away) * red * 0.8)
        skin = over(skin, rgb(182, 44, 26), step(1.2, 0.8, away) * red)
    elif name == "fish_char":
        away, chance = spots(x, y, y, 0.0110, (0.0010, 0.0020), 6)
        pale = (t > 0.10) * (t < 0.74) * (s > fish.gill) * (chance > 0.25)
        skin = over(skin, np.where((t > 0.42)[..., None], rgb(228, 132, 96), rgb(196, 188, 150)), step(1.25, 0.7, away) * pale * 0.85)
    elif name == "fish_perch":
        for k, center in enumerate((0.31, 0.41, 0.51, 0.61, 0.71, 0.81, 0.91)):
            wide = (0.026 if k % 2 == 0 else 0.017) * (1.25 - t) + 0.007 * noise(s, t, 26, 9, 9 + k)
            skin = over(skin, rgb(30, 34, 20), step(1.25, 0.65, np.abs(s - center - 0.012 * np.sin(t * 5)) / np.maximum(wide, 0.002)) * step(0.80, 0.60, t) * 0.78)
    elif name == "fish_pike":
        away, chance = spots(x, y, y, 0.0135, (0.0022, 0.0036), 9, 1.7)
        skin = over(skin, rgb(206, 198, 130), step(1.25, 0.75, away) * (t > 0.10) * (t < 0.84) * (s > 0.16) * (chance > 0.12) * 0.85)
    line = 0.44 - 0.10 * np.exp(-((s - fish.gill) / 0.10) ** 2) * (name == "fish_perch")
    skin = over(skin, skin * 0.55, step(0.012, 0.004, np.abs(t - line)) * scaly * (np.sin(x / size * math.tau) > -0.2) * 0.8)

    edge = fish.gill - 0.055 * ((t - 0.55) / 0.45) ** 2                     # Kiemendeckel
    inside = (t > 0.20) & (t < 0.97)
    skin = over(skin, skin * 0.35, step(0.007, 0.001, np.abs(s - edge)) * inside * 0.95)
    skin = over(skin, np.minimum(skin * 1.22 + 0.03, 1), step(0.030, 0.010, np.abs(s - edge + 0.022)) * inside * 0.7)
    edge = fish.gill * 0.62 - 0.03 * ((t - 0.6) / 0.4) ** 2
    skin = over(skin, skin * 0.6, step(0.006, 0.001, np.abs(s - edge)) * (t > 0.36) * (t < 0.90) * 0.7)
    end, low = fish.mouth                                                   # Maulspalte
    lip = 0.50 + (low - 0.50) * np.clip(s / end, 0, 1) ** 0.8
    skin = over(skin, rgb(38, 22, 18), step(0.030, 0.008, np.abs(t - lip)) * step(end, end * 0.93, s) * 0.95)
    skin = over(skin, np.minimum(skin * 1.18, 1), step(0.045, 0.02, np.abs(t - lip - 0.055)) * step(end, end * 0.9, s) * 0.6)
    where, angle, radius = fish.eye
    skin = over(skin, skin * 0.45, step(1.35, 1.0, np.hypot((s - where) * fish.body_long, (t - angle) * girth[None, :]) / (radius * fish.body_long)) * 0.8)
    skin = over(skin, rgb(24, 18, 14), step(1.2, 0.7, np.hypot((s - where * 0.52) * fish.body_long, (t - angle + 0.02) * girth[None, :]) / 0.0011))
    return skin


def fish_fin(name: str, tile: str, width: int, height: int) -> np.ndarray:
    """Flosse mit Strahlen; unten der Ansatz, oben die Spitze, links vorne."""
    number = plans.FIN_TILES.index(tile)
    u, v = grid(width, height)
    up = 1 - v
    color = (FINS[name][number].mean() * 0.22 + FINS[name][number] * 0.78) * 0.88
    fork = {"fish_whitefish": 0.50, "fish_perch": 0.24, "fish_pike": 0.42, "fish_char": 0.24}.get(name, 0.10)
    if tile == "tail":
        middle = np.abs(u * 2 - 1)
        top = 0.97 - fork * (1 - middle) ** 1.2 - 0.30 * step(0.90, 1.0, middle)
    elif tile == "dorsal" and name == "fish_perch":
        spine = (u * 13) % 1.0
        top = 0.97 * np.sin(np.clip(0.30 + 0.72 * (1 - u) + 0.0, 0, 1) * math.pi / 2) ** 0.8 * step(0.0, 0.10, u + 0.05) - 0.16 * np.sin(spine * math.pi) ** 0.7
    else:
        top = 0.97 - 0.42 * np.clip((u - 0.25) / 0.75, 0, 1) ** 1.5 - 0.55 * np.clip((0.16 - u) / 0.16, 0, 1) ** 1.6
    rays = {"dorsal": 13, "tail": 24, "pair": 12, "anal": 11, "small": 9}[tile]
    split = step(0.45, 0.75, up / np.maximum(top, 0.05))
    phase = u * rays
    ray = np.abs(phase % 1.0 - 0.5) * 2
    ray = ray * (1 - split) + np.abs((phase * 2) % 1.0 - 0.5) * 2 * split
    shade = 0.70 + 0.42 * step(0.75, 0.25, ray) + 0.08 * noise(u, v, 6, 6, number + 2)
    picture = color[None, None] * shade[..., None] * (1.06 - 0.22 * up)[..., None]
    if name == "fish_trout" and tile in ("dorsal", "tail") or name == "fish_pike" and tile != "pair":
        away, chance = spots(u, v, v, 0.17, (0.045, 0.085), 5 + number)
        picture = over(picture, rgb(52, 36, 20), step(1.2, 0.7, away) * (chance > 0.2) * 0.8)
    if name == "fish_perch" and tile == "dorsal":
        picture = over(picture, rgb(24, 24, 22), step(1.1, 0.7, np.hypot((u - 0.88) / 0.12, (up - 0.34) / 0.20)) * 0.9)
    if name == "fish_char" and tile in ("pair", "anal"):
        picture = over(picture, rgb(244, 240, 228), step(0.09, 0.05, u))
    ragged = 0.018 * np.sin(phase * math.tau)
    return np.dstack([np.clip(picture, 0, 1), (up < top + ragged).astype(np.float32)])


def fish(name: str, size: int) -> np.ndarray:
    big = size * FINE
    picture = np.zeros((big, big, 4), np.float32)
    rows = int(big * plans.FIN_TOP)
    skin = fish_skin(name, big, int(big * plans.BODY_SHARE))
    picture[:rows, :, 3] = 1
    picture[:skin.shape[0], :, :3] = skin
    picture[skin.shape[0]:rows, :, :3] = skin[-1:]
    wide = big // len(plans.FIN_TILES)
    for k, tile in enumerate(plans.FIN_TILES):
        picture[rows:, k * wide:(k + 1) * wide] = fish_fin(name, tile, wide, big - rows)
    return smaller(picture)


# ------------------------------------------------------------------------------------------ Gitarre

def outline_distance(x: np.ndarray, z: np.ndarray, outline: list[tuple[float, float]]) -> np.ndarray:
    best = np.full_like(x, 9.0)
    for (ax, az), (bx, bz) in zip(outline, outline[1:] + outline[:1]):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / max(dx * dx + dz * dz, 1e-9), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - t * dx, z - az - t * dz))
    return best


def guitar_top(size: int) -> np.ndarray:
    """Decke aus Fichte mit Einlagen am Rand, Rosette und Schallloch."""
    big = size * FINE
    u, v = grid(big, big)
    left, low, right, high = plans.GUITAR_AREA
    x, z = left + u * (right - left), high - v * (high - low)
    book = np.abs(x)                                        # zwei gespiegelte Hälften
    warp = book + 0.0022 * noise(u, v, 2, 3, 2)
    lines = np.sin(warp * 1000 * (3.6 + 0.9 * noise(book / 0.18, v * 0, 5, 1, 7, 2))) * 0.5 + 0.5
    wood = ramp([(0, rgb(226, 178, 108)), (1, rgb(196, 138, 72))], lines ** 2.2 * 0.75 + 0.2 * noise(u, v, 60, 3, 9))
    wood *= (1 + 0.05 * noise(u, v, 5, 26, 12))[..., None]
    edge = outline_distance(x, z, plans.guitar_outline())
    wood *= (0.76 + 0.24 * step(0.0, 0.055, edge))[..., None]
    wood = over(wood, rgb(52, 32, 20), step(0.0062, 0.0056, edge))
    wood = over(wood, rgb(232, 218, 184), step(0.0052, 0.0046, edge))
    wood = over(wood, rgb(60, 36, 22), step(0.0026, 0.0020, edge))
    center, radius = plans.GUITAR_HOLE
    away = np.hypot(x, z - center)
    turn = np.arctan2(z - center, x)
    for inner, outer, color in ((0.0525, 0.0535, rgb(50, 30, 20)), (0.0535, 0.0590, rgb(222, 204, 160)), (0.0590, 0.0600, rgb(50, 30, 20)), (0.0635, 0.0645, rgb(60, 36, 22))):
        wood = over(wood, color, step(inner - 0.0004, inner, away) * step(outer + 0.0004, outer, away))
    pattern = (np.sin(turn * 60) * np.sin((away - 0.0562) * 2400) > 0) * step(0.0538, 0.0542, away) * step(0.0586, 0.0582, away)
    wood = over(wood, rgb(112, 50, 30), pattern * 0.9)
    inside = ramp([(0, rgb(74, 50, 32)), (1, rgb(16, 11, 8))], np.clip((z - center) / radius * 0.5 + 0.5 + 0.1 * noise(u, v, 20, 20, 3), 0, 1))
    label = (np.abs(x) < 0.026) & (np.abs(z - center + 0.018) < 0.016)
    inside = over(inside, rgb(168, 150, 112), label * 0.8)
    inside = over(inside, inside * 0.35, step(0.030, 0.048, away))
    wood = over(wood, inside, step(radius + 0.0004, radius - 0.0004, away))
    worn = step(0.05, 0.0, np.hypot((x - 0.052) * 1.1, (z - 0.285))) * step(-0.1, 0.5, noise(u, v, 30, 30, 21))
    wood = over(wood, rgb(214, 176, 122), worn * 0.35)
    return smaller(np.dstack([np.clip(wood, 0, 1), np.ones_like(u)]))


def dark_wood(size: int) -> np.ndarray:
    """Palisander für Zargen, Boden und Hals; Maserung senkrecht."""
    big = size * FINE
    u, v = grid(big, big)
    warp = u + 0.035 * noise(u, v, 2, 2, 31) + 0.006 * noise(u, v, 14, 3, 32)
    figure = 0.5 + 0.5 * np.sin(warp * 70 + 5 * noise(warp * 0.5 + 0.3, v, 3, 1.2, 33))
    wood = ramp([(0, rgb(64, 32, 20)), (0.5, rgb(104, 56, 32)), (1, rgb(138, 82, 48))], np.clip(figure * 0.75 + 0.25 * noise(u, v, 160, 4, 34, 2) + 0.1, 0, 1))
    wood = over(wood, rgb(30, 15, 10), step(0.52, 0.70, noise(u, v, 220, 12, 35, 2)) * 0.6)
    return smaller(np.dstack([np.clip(wood, 0, 1), np.ones_like(u)]))


# ------------------------------------------------------------------------------------------ Kompass

LETTERS: dict[str, list[tuple[float, float, float, float]]] = {       # Striche (x0, y0, x1, y1) in einem Feld von 1 × 1, y nach oben
    "N": [(0.1, 0, 0.1, 1), (0.1, 1, 0.9, 0), (0.9, 0, 0.9, 1)], "E": [(0.15, 0, 0.15, 1), (0.15, 1, 0.85, 1), (0.15, 0.5, 0.75, 0.5), (0.15, 0, 0.85, 0)],
    "W": [(0.0, 1, 0.25, 0), (0.25, 0, 0.5, 0.75), (0.5, 0.75, 0.75, 0), (0.75, 0, 1, 1)],
    "S": [(0.9, 0.85, 0.6, 1), (0.6, 1, 0.3, 1), (0.3, 1, 0.1, 0.8), (0.1, 0.8, 0.2, 0.58), (0.2, 0.58, 0.8, 0.42), (0.8, 0.42, 0.9, 0.2), (0.9, 0.2, 0.7, 0), (0.7, 0, 0.35, 0), (0.35, 0, 0.1, 0.15)]}


def compass(size: int) -> np.ndarray:
    big = size * FINE
    u, v = grid(big, big)
    wide, long, center, radius = plans.COMPASS
    x, y = (u - 0.5) * wide * 1000, (1 - v) * long * 1000               # Millimeter, y vom hinteren Rand nach vorne
    center, radius = center * 1000, radius * 1000

    def stroke(ax: float, ay: float, bx: float, by: float, width: float, px: np.ndarray = x, py: np.ndarray = y) -> np.ndarray:
        dx, dy = bx - ax, by - ay
        t = np.clip(((px - ax) * dx + (py - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
        return step(width / 2 + 0.06, width / 2 - 0.06, np.hypot(px - ax - t * dx, py - ay - t * dy))

    black, red = rgb(28, 28, 30), rgb(186, 32, 26)
    plate = np.ones((big, big, 3), np.float32) * rgb(224, 230, 228)
    plate *= (0.97 + 0.03 * step(0, 6, np.minimum(np.minimum(x + wide * 500, wide * 500 - x), np.minimum(y, long * 1000 - y))))[..., None]
    for k in range(0, int(long * 1000) - 5):                            # Massstab an der linken und rechten Kante
        tick = 5.0 if k % 10 == 0 else 3.6 if k % 5 == 0 else 2.4
        for side in (-1, 1):
            edge = side * wide * 500
            plate = over(plate, black, stroke(edge, 3 + k, edge - side * tick, 3 + k, 0.24))
    plate = over(plate, red, stroke(0, center + radius + 3, 0, long * 1000 - 3, 0.7))
    tip = long * 1000 - 2
    plate = over(plate, red, ((y > tip - 9) & (np.abs(x) < (tip - y) * 0.42)).astype(np.float32))
    ring = np.abs(np.hypot(x - 10.5, y - 84) - 8.5)                        # Lupe
    plate = over(plate, rgb(170, 182, 182), step(0.7, 0.3, ring))
    plate = over(plate, np.minimum(plate * 1.05, 1), step(8.5, 8.0, np.hypot(x - 10.5, y - 84)))

    dx, dy = x, y - center
    away, turn = np.hypot(dx, dy), np.degrees(np.arctan2(dx, dy)) % 360
    dial = np.ones((big, big, 3), np.float32) * rgb(238, 238, 230)
    for every, start, width in ((2, 20.8, 0.20), (10, 19.4, 0.30), (30, 18.4, 0.42)):
        off = np.abs((turn + every / 2) % every - every / 2) * math.pi / 180 * away
        dial = over(dial, black, step(width / 2 + 0.06, width / 2 - 0.06, off) * (away > start) * (away < 22.6))
    for k in range(-3, 4):                                              # Nord-Süd-Linien und Pfeil in der Dose
        dial = over(dial, red, stroke(k * 3.4, -9.5, k * 3.4, 9.5, 0.22, dx, dy) * (away < 11))
    for side in (-1, 1):
        dial = over(dial, red, stroke(side * 1.7, -9, side * 1.7, 7.5, 0.34, dx, dy) + stroke(side * 3.2, 7.0, 0, 11.2, 0.34, dx, dy))
    for letter, angle in (("N", 0), ("E", 90), ("S", 180), ("W", 270)):
        a = math.radians(angle)
        across, up = dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a)
        for x0, y0, x1, y1 in LETTERS[letter]:
            dial = over(dial, red if letter == "N" else black, stroke((x0 - 0.5) * 3.4, 13.2 + y0 * 4.2, (x1 - 0.5) * 3.4, 13.2 + y1 * 4.2, 0.62, across, up))
    plate = over(plate, dial, step(radius + 0.1, radius - 0.1, away))
    return smaller(np.dstack([np.clip(plate * 0.90, 0, 1), np.ones_like(u)]))
