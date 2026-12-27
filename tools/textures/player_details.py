# Gezeichnete Feinheiten für die Texturen der Spielfigur (benutzt von build_player_textures.py): Iris, Wimpern, Brauenhaare,
# Lippen und kachelbare Muster für Haut, Haare und Stoffe. Alles ist berechnet und darum in jeder Auflösung scharf.
#
# Höhen und Masse in Bildpunkten der jeweiligen Textur; normals() macht aus einer Höhe die Richtung der Oberfläche.

import math

import numpy as np

IRIS: float = 10.4                               # Halbmesser der Iris im Gesichterblatt
PUPIL: float = 3.7


def ramp(values, start, end):
    t = np.clip((values - start) / (end - start), 0, 1)
    return t * t * (3 - 2 * t)


def normals(height: np.ndarray, strength: float, wrap: bool = False) -> np.ndarray:
    """Normalen (OpenGL) aus einer Höhe in Bildpunkten. wrap: kachelbar."""
    if wrap:
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2
        dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / 2
    else:
        dy, dx = np.gradient(height)
    result = np.dstack([-dx * strength, dy * strength, np.ones_like(dx)])
    return (result / np.linalg.norm(result, axis=2, keepdims=True) * 0.5 + 0.5).astype(np.float32)


def noise(size: int, width_x: float, width_y: float, rng: np.random.Generator) -> np.ndarray:
    """Kachelbares weiches Rauschen (Mittel 0, Streuung 1); width: Korngrösse in Bildpunkten quer und längs."""
    fx, fy = np.fft.rfftfreq(size), np.fft.fftfreq(size)
    filter_ = np.exp(-2 * (math.pi ** 2) * ((fx[None, :] * width_x) ** 2 + (fy[:, None] * width_y) ** 2))
    result = np.fft.irfft2(np.fft.rfft2(rng.normal(0, 1, (size, size))) * filter_, s=(size, size))
    return ((result - result.mean()) / result.std()).astype(np.float32)


def enlarge(image: np.ndarray, zoom: int) -> np.ndarray:
    """Vergrössert weich (Catmull-Rom) statt mit sichtbaren Bildpunkten."""
    result = image
    for axis in (0, 1):
        moved = np.moveaxis(result, axis, 0)
        count = moved.shape[0]
        at = (np.arange(count * zoom) + 0.5) / zoom - 0.5
        first = np.floor(at).astype(int)
        t = (at - first).reshape(-1, *([1] * (moved.ndim - 1))).astype(np.float32)
        a, b, c, d = (moved[np.clip(first + k, 0, count - 1)] for k in (-1, 0, 1, 2))
        moved = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
        result = np.moveaxis(moved, 0, axis)
    return np.clip(result, 0, 1).astype(np.float32)


# ------------------------------------------------------------------------------------------ Gesicht

def _stroke(xs: np.ndarray, ys: np.ndarray, start: tuple, bend: tuple, end: tuple, thick: float) -> np.ndarray:
    """Ein Haar als gebogener, spitz zulaufender Strich (Deckung 0–1)."""
    reach = thick * 3 + 1
    low, high = np.minimum.reduce([start, bend, end]) - reach, np.maximum.reduce([start, bend, end]) + reach
    rows = np.flatnonzero((ys[:, 0] >= low[1]) & (ys[:, 0] <= high[1]))
    middle = xs[len(xs) // 2]
    columns = np.flatnonzero((middle >= low[0] - 3) & (middle <= high[0] + 3))
    cover = np.zeros(xs.shape, dtype=np.float32)
    if len(rows) == 0 or len(columns) == 0:
        return cover
    window = (slice(rows[0], rows[-1] + 1), slice(columns[0], columns[-1] + 1))
    px, py = xs[window], ys[window]
    best = np.zeros(px.shape, dtype=np.float32)
    points = [np.array(start) * (1 - t) ** 2 + 2 * np.array(bend) * t * (1 - t) + np.array(end) * t * t for t in np.linspace(0, 1, 7)]
    for i, (a, b) in enumerate(zip(points, points[1:])):
        along = b - a
        t = np.clip(((px - a[0]) * along[0] + (py - a[1]) * along[1]) / max(float(along @ along), 1e-6), 0, 1)
        distance = np.hypot(px - a[0] - t * along[0], py - a[1] - t * along[1])
        radius = thick * (1 - 0.85 * (i + t) / 6)
        best = np.maximum(best, 1 - ramp(distance, radius * 0.6, radius * 0.6 + 0.35))
    cover[window] = best
    return cover


def _smooth_lid(at: np.ndarray, edge: np.ndarray, wanted: np.ndarray) -> np.ndarray:
    """Weiche Kurve durch eine Lidkante; Ausreisser (Lichtpunkte, Wimpern) fallen weg."""
    keep = np.ones(len(at), dtype=bool)
    for _ in range(4):
        curve = np.polynomial.Polynomial.fit(at[keep], edge[keep], 4)
        miss = np.abs(edge - curve(at))
        keep = miss < max(1.8 * float(np.median(miss[keep])), 0.35)
    return curve(np.clip(wanted, -1, 1))


def _iris_color(rgb: np.ndarray, raw: np.ndarray, dx: np.ndarray, dy: np.ndarray) -> np.ndarray:
    distance = np.hypot(dx, dy)
    ring = (distance > PUPIL + 1.2) & (distance < IRIS - 2.0) & (raw > 0.9) & (dy > -4)
    return np.median(rgb[ring], axis=0) if ring.sum() > 50 else np.array([0.25, 0.15, 0.08])


def _even_brows(brow: np.ndarray, xs: np.ndarray, ys: np.ndarray) -> np.ndarray:
    """Beide Brauen als weicher Bogen nach der besser erkennbaren Seite; Haarsträhnen und Flecken aus dem Blatt fallen weg."""
    best = None
    row_x = xs[len(xs) // 2]
    for side in (-1, 1):
        columns = np.flatnonzero((row_x * side > 14) & (row_x * side < 74) & ((brow > 0.5).sum(axis=0) > 8))
        if len(columns) < 60:
            continue
        x = row_x[columns] * side
        strength = brow[:, columns] * (brow[:, columns] > 0.3)
        middle = (strength * ys[:, columns]).sum(axis=0) / strength.sum(axis=0)
        curve = np.polynomial.Polynomial.fit(x, middle, 3)
        miss = float(np.abs(middle - curve(x)).mean())
        step = abs(float(ys[1, 0] - ys[0, 0]))
        if best is None or miss < best[0]:
            best = (miss, curve, float(np.quantile(x, 0.03)), float(np.quantile(x, 0.97)), float(np.median((strength > 0.5).sum(axis=0))) * step)
    if best is None:
        return brow
    _, curve, inner, outer, tall = best
    x = np.abs(xs)
    s = np.clip((x - inner) / (outer - inner), 0, 1)
    half = tall / 2 * np.interp(s, [0, 0.12, 0.45, 0.8, 1], [0.42, 0.74, 0.86, 0.58, 0.16])
    inside = 1 - ramp(np.abs(ys - curve(np.clip(x, inner, outer))) / half, 0.62, 1.12)
    return (inside * ramp(x, inner - 2, inner + 9) * (1 - ramp(x, outer - 3, outer + 1.5))).astype(np.float32)


def sharpen_face(rgb: np.ndarray, marks: np.ndarray, xs: np.ndarray, ys: np.ndarray, eyes: list[tuple[float, float]], gain: float,
                 index: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Zeichnet Augen, Wimpern, Brauen und Lippen in voller Auflösung. xs, ys: Lage jedes Bildpunkts im Gesichterblatt
    (0, 0 = zwischen den Augen). Zurück: Farbe, Maske und Höhe."""
    rng = np.random.default_rng(100 + index)
    raw, brow, _ = (marks[..., i].copy() for i in range(3))
    high = np.zeros(raw.shape, dtype=np.float32)
    raw = ramp(raw, 0.30, 0.62)                                # scharfe Lidkante
    iris_mask = np.zeros_like(raw)
    dark = np.array([0.055, 0.038, 0.032])
    lashes, outline = np.zeros_like(raw), np.zeros_like(raw)
    bases = [_iris_color(rgb, raw, xs - mx, ys - my) for mx, my in eyes]
    base = np.mean(bases, axis=0)
    for side, (mx, my) in zip((-1, 1), eyes):
        dx, dy = xs - mx, ys - my
        distance, turn = np.hypot(dx, dy), np.arctan2(dy, dx)
        found = (raw > 0.5) & (np.abs(dx) < 30) & (np.abs(dy) < 17)
        columns = np.flatnonzero(found.sum(axis=0) > 6)
        if len(columns) < 40:
            continue
        row_x = xs[len(xs) // 2]
        tops = np.array([ys[:, k][found[:, k]].min() for k in columns])
        bottoms = np.array([ys[:, k][found[:, k]].max() for k in columns])
        near, far = np.quantile(row_x[columns], 0.015) - 0.8, np.quantile(row_x[columns], 0.985) + 0.8
        middle, half_wide = (near + far) / 2, (far - near) / 2
        tops, bottoms = (_smooth_lid((row_x[columns] - middle) / half_wide, edge, (row_x - middle) / half_wide) for edge in (tops, bottoms))
        relaxed = np.clip(1 - ((row_x - middle) / half_wide) ** 2, 0, 1)
        tops, bottoms = tops + 2.2 * relaxed, bottoms - 0.7 * relaxed    # entspannter Blick statt aufgerissener Augen
        meet = (tops + bottoms) / 2                            # an den Winkeln laufen die Lider zusammen
        reach = (row_x - middle) / half_wide
        close = np.sqrt(np.clip(1 - np.abs(reach) ** 5, 0, 1))
        tops, bottoms = meet + (tops - meet) * close, meet + (bottoms - meet) * close
        eye = ramp(ys - tops[None, :], -0.35, 0.35) * (1 - ramp(ys - bottoms[None, :], -0.35, 0.35)) * (np.abs(reach) < 1)[None, :]
        # Gemalte Reste ausserhalb der Lidkante verschwinden unter Haut.
        rest = np.clip(raw * (np.abs(dx) < 36) * (np.abs(dy) < 21) * 1.5, 0, 1) * (1 - eye)
        rgb = rgb * (1 - rest[..., None]) + np.array([0.80, 0.64, 0.56]) / gain * rest[..., None]
        outline = np.maximum(outline, eye)
        # Gemalter Lidschatten: rund um das Auge zur gewöhnlichen Haut hin beruhigen, etwas Schatten bleibt.
        around = np.exp(-((dx / 34) ** 4 + ((dy + 3) / 20) ** 4)) * (1 - eye) * (1 - ramp(brow, 0.05, 0.3))
        grey = rgb.mean(axis=2, keepdims=True)
        calm = np.array([0.93, 0.83, 0.77]) / gain * np.clip(0.62 + 0.38 * grey / (0.843 / gain), 0.55, 1.05)
        rgb = rgb * (1 - 0.75 * around[..., None]) + calm * 0.75 * around[..., None]
        ball = np.sqrt(np.clip(1 - reach ** 2 * 0.9, 0.0, 1))[None, :]
        under_lid = ramp(ys - tops[None, :], -0.5, 6.5)
        white = np.array([0.86, 0.83, 0.81])[None, None, :] * (0.62 + 0.38 * ball * (0.45 + 0.55 * under_lid))[..., None]
        vein = np.sin(ys * 1.9 + 3 * np.sin(xs * 0.35) + side) * np.sin(ys * 0.8 + xs * 0.22)
        white = white * (1 - np.array([0.0, 0.055, 0.05]) * (ramp(vein, 0.80, 0.98) * ramp(np.abs(reach)[None, :], 0.45, 0.95))[..., None])
        corner = np.exp(-((row_x[None, :] - (near if side > 0 else far)) / 3.2) ** 2)[..., None]
        white = white * (1 - corner) + np.array([0.70, 0.40, 0.36]) * corner
        # Iris: Farbe aus dem Blatt, dazu Fasern, heller Kranz, dunkler Rand
        fibres = sum(np.sin(turn * k + rng.uniform(0, 6) + 0.5 * np.sin(distance * 0.7 + k)) * a for k, a in ((23, 0.5), (41, 0.35), (67, 0.3)))
        t = np.clip((distance - PUPIL) / (IRIS - PUPIL), 0, 1)
        tone = 1.0 + 0.24 * fibres * (0.35 + 0.65 * t) + 0.30 * np.exp(-((t - 0.24 - 0.05 * np.sin(turn * 9)) / 0.13) ** 2)
        tone = tone * (1 - 0.72 * ramp(t, 0.76, 1.0)) * (0.72 + 0.62 * ramp(dy - dx * 0.25, -8, 10))          # unten fällt Licht hindurch
        iris = base[None, None, :] * 0.80 * tone[..., None]
        pupil = 1 - ramp(distance, PUPIL - 0.5, PUPIL + 0.6)
        iris = iris * (1 - pupil[..., None]) + np.array([0.012, 0.010, 0.012]) * pupil[..., None]
        in_iris = 1 - ramp(distance, IRIS - 0.7, IRIS + 0.7)
        look = white * (1 - in_iris[..., None]) + iris * in_iris[..., None]
        look = look * (0.42 + 0.58 * ramp(ys - tops[None, :], -0.5, 4.2))[..., None]                            # Schatten des Lids
        glint = 1 - ramp(np.hypot(dx + 3.6, dy + 4.0), 1.9, 2.7)
        soft = (1 - ramp(np.hypot(dx - 4.0, dy - 4.6), 0.6, 2.8)) * 0.32
        shine = np.maximum(glint, soft)[..., None] * ramp(ys - tops[None, :], 0.8, 1.8)[..., None]
        look = look * (1 - shine) + 0.97 * shine
        rgb = rgb * (1 - eye[..., None]) + look * eye[..., None]
        iris_mask = np.maximum(iris_mask, in_iris * (1 - pupil) * (1 - shine[..., 0]) * eye)
        # Lidrand und Wimpern
        inner, outer = (near, far) if side > 0 else (far, near)
        within = np.exp(-(reach / 0.97) ** 12)[None, :]
        weight = np.interp((row_x - inner) / (outer - inner), [0, 0.5, 1], [0.50, 0.80, 0.85])[None, :]
        line = np.exp(-((ys - tops[None, :] + 0.6) / (1.25 * weight)) ** 2) * within
        lashes = np.maximum(lashes, line * 0.62)
        wet = np.exp(-((ys - bottoms[None, :] - 0.4) / 0.8) ** 2) * within                                      # Wasserlinie
        tint = np.array([0.74, 0.55, 0.50]) / gain
        rgb = rgb * (1 - 0.45 * wet[..., None]) + tint * 0.45 * wet[..., None]
        for n in range(40):
            s = float(np.clip((n + rng.uniform(-0.3, 0.3)) / 39, 0, 1))
            x = inner + (outer - inner) * (0.06 + 0.94 * s)
            y = float(np.interp(x, row_x, tops)) - 0.4
            long, lean = (1.6 + 1.5 * s ** 1.2) * rng.uniform(0.8, 1.15), (outer - inner) / abs(outer - inner) * (-0.2 + 0.85 * s)
            lashes = np.maximum(lashes, 0.62 * _stroke(xs, ys, (x, y), (x + lean * long * 0.45, y - long * 0.25), (x + lean * long, y - long * 0.85), 0.42))
        for n in range(20):
            s = 0.28 + 0.70 * (n + rng.uniform(-0.3, 0.3)) / 19
            x = inner + (outer - inner) * s
            y = float(np.interp(x, row_x, bottoms)) + 0.7
            long, lean = 1.7 * rng.uniform(0.7, 1.2), (outer - inner) / abs(outer - inner) * (0.7 * s)
            lashes = np.maximum(lashes, 0.22 * _stroke(xs, ys, (x, y), (x + lean, y + long * 0.5), (x + lean * long * 0.8, y + long), 0.42))
        high += 1.6 * np.exp(-((ys - tops[None, :] + 1.5) / 1.6) ** 2) * within
    rgb = rgb * (1 - lashes[..., None]) + dark * lashes[..., None]
    raw = outline * (1 - lashes)                               # Wimpern zählen zur Haut, dort sind sie auch von weitem dunkel

    # Brauen: einzelne Haare, innen steil nach oben, aussen flach nach aussen
    brow, old = _even_brows(brow, xs, ys), brow
    core = ramp(brow, 0.22, 0.60)
    hairs = np.zeros_like(raw)
    for side in (-1, 1):
        half = (core > 0.5) & (xs * side > 0)
        if half.sum() < 200:
            continue
        place = np.flatnonzero(half.ravel())
        inner, outer = np.abs(xs[half]).min(), np.abs(xs[half]).max()
        for at in rng.choice(place, 340):
            x, y = float(xs.flat[at]), float(ys.flat[at])
            s = (abs(x) - inner) / (outer - inner)
            angle = math.radians(np.interp(s, [0, 0.25, 0.6, 1], [72, 38, 14, -14]) + rng.normal(0, 9))
            long = rng.uniform(4.5, 8.0) * np.interp(s, [0, 0.5, 1], [0.8, 1.0, 0.75])
            step = np.array([math.cos(angle) * side, -math.sin(angle)]) * long
            tip = (x + step[0] * 0.6, y + step[1] * 0.6 + 0.5)
            hairs = np.maximum(hairs, rng.uniform(0.6, 1.0) * _stroke(xs, ys, (x - step[0] * 0.4, y - step[1] * 0.4), (x + step[0] * 0.15, y + step[1] * 0.2), tip, 0.62))
    cover = np.maximum(core * 0.52, hairs * 0.9)
    skin = np.array([0.95, 0.90, 0.86]) / gain
    shade = (0.56 - 0.20 * hairs + 0.04 * np.sin(xs * 2.3 + ys))[..., None]
    # Dort, wo die gemalte Braue lag, kommt zuerst Haut darunter, dann die gezeichneten Haare.
    old = ramp(old, 0.02, 0.25)[..., None]
    rgb = rgb * (1 - old) + skin * old
    rgb = rgb * (1 - cover[..., None]) + shade * cover[..., None]
    high += 1.3 * hairs

    # Lippen: feine senkrechte Fältchen dort, wo die Haut deutlich röter ist
    mouth = ramp(ys, 68, 72) * (1 - ramp(ys, 94, 100)) * (1 - ramp(np.abs(xs), 27, 33))
    redness = rgb[..., 0] / np.maximum(rgb[..., 1], 0.02)
    usual = float(np.median(redness[(ys > 40) & (ys < 60) & (np.abs(xs) < 60)]))
    lips = mouth * ramp(redness / usual, 1.035, 1.12)
    lines = np.sin(xs * 2.7 + 1.1 * np.sin(ys * 0.45) + 0.8 * np.sin(xs * 0.7))
    rgb = rgb * (1 - lips * 0.05 * ramp(lines, 0.2, 1.0))[..., None] * (1 - lips[..., None] * np.array([0.0, 0.10, 0.08]))
    high += lips * 0.25 * lines
    marks = np.dstack([raw, cover * (1 - lashes), iris_mask])
    return rgb.astype(np.float32), marks.astype(np.float32), high.astype(np.float32)


# Falten einer Gesichtshälfte: Punkte (x, y) wie in player_shape.py, Breite, Tiefe
WRINKLES: list[tuple[list[tuple[float, float]], float, float]] = [
    ([(0, 45.5), (10, 44.5), (21, 46.5)], 0.75, 0.55), ([(0, 52.0), (9, 50.5), (19, 52.0), (26, 55.0)], 0.80, 0.80),
    ([(0, 58.0), (8, 56.8), (17, 57.5), (25, 60.5)], 0.75, 0.65), ([(3.6, 62.0), (4.4, 66.0), (3.8, 70.5)], 0.70, 0.75),
    ([(31, 76.5), (35, 74.5), (38.5, 71.5)], 0.55, 0.65), ([(31.5, 78.5), (36, 78.5), (40, 77.5)], 0.55, 0.75),
    ([(31, 80.5), (35, 82.5), (38.5, 85.5)], 0.55, 0.60), ([(10, 83.0), (15, 86.6), (21, 87.4), (28, 84.5)], 0.90, 0.80),
    ([(12, 87.5), (18, 90.6), (26, 89.5)], 0.80, 0.45), ([(10.8, 97.5), (14.5, 102.0), (17.6, 108.0), (18.6, 114.5), (17.6, 119.0)], 1.15, 1.30),
    ([(14.0, 115.0), (15.6, 119.5), (15.2, 125.0)], 0.90, 0.85), ([(25, 99.0), (27.5, 105.0), (27.0, 112.0)], 0.80, 0.40),
    ([(0, 120.8), (6, 121.0), (10, 123.0)], 0.90, 0.40)]


def wrinkles(xs: np.ndarray, ys: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Falten als Höhe (negativ, in Bildpunkten) und Schatten (0–1). Die zweite Gesichtshälfte weicht leicht ab."""
    rng = np.random.default_rng(21)
    high, dark = np.zeros(xs.shape, dtype=np.float32), np.zeros(xs.shape, dtype=np.float32)
    for side in (-1, 1):
        for points, wide, deep in WRINKLES:
            line = np.array(points, dtype=float)
            line[1:] += rng.uniform(-0.6, 0.6, line[1:].shape)
            line[:, 0] *= side
            lengths = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
            fine = np.linspace(0, lengths[-1], 14)
            line = np.stack([np.interp(fine, lengths, line[:, i]) for i in (0, 1)], axis=1)
            line[1:-1] = line[1:-1] * 0.5 + (line[:-2] + line[2:]) * 0.25
            nearest, along = np.full(xs.shape, 1e9), np.zeros(xs.shape)
            for i, (a, b) in enumerate(zip(line, line[1:])):
                step = b - a
                t = np.clip(((xs - a[0]) * step[0] + (ys - a[1]) * step[1]) / float(step @ step), 0, 1)
                distance = np.hypot(xs - a[0] - t * step[0], ys - a[1] - t * step[1])
                closer = distance < nearest
                nearest, along = np.where(closer, distance, nearest), np.where(closer, (i + t) / (len(line) - 1), along)
            begins = 1.0 if points[0][0] == 0 else ramp(along, 0.0, 0.18)          # Querfalten gehen über die Mitte
            fade = begins * (1 - ramp(along, 0.75, 1.0))
            high -= deep * fade * (np.exp(-(nearest / wide) ** 2) - 0.45 * np.exp(-((nearest - 2.4 * wide) / (1.4 * wide)) ** 2)) * 2.6
            dark = np.maximum(dark, deep * fade * np.exp(-(nearest / (wide * 1.1)) ** 2) * 0.75)
    return high.astype(np.float32), np.clip(dark, 0, 1).astype(np.float32)


# ------------------------------------------------------------------------------------------ Kacheln

def skin(size: int, seed: int) -> tuple[np.ndarray, np.ndarray]:
    """Haut: Poren in unregelmässigen Zellen mit feinen Linien dazwischen. Zurück: Farbe (Flecken, Poren, Glanz) und Höhe."""
    rng = np.random.default_rng(seed)
    grid = 74
    spots = (np.stack(np.meshgrid(np.arange(grid), np.arange(grid)), axis=-1) + rng.uniform(0.08, 0.92, (grid, grid, 2))) * size / grid
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
    cx, cy = (xs * grid / size).astype(int), (ys * grid / size).astype(int)
    first, second = np.full((size, size), 1e9, dtype=np.float32), np.full((size, size), 1e9, dtype=np.float32)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            spot = spots[(cy + oy) % grid, (cx + ox) % grid]
            dx, dy = np.abs(xs - spot[..., 0]), np.abs(ys - spot[..., 1])
            distance = np.hypot(np.minimum(dx, size - dx), np.minimum(dy, size - dy)).astype(np.float32)
            second = np.minimum(np.maximum(distance, first), second)
            first = np.minimum(first, distance)
    cell = size / grid
    lines = 1 - ramp((second - first) / cell, 0.0, 0.20)
    pores = 1 - ramp(first / cell, 0.07, 0.20)
    amount = ramp(noise(size, 40, 40, rng), -1.2, 0.8)
    high = -1.5 * pores * (0.4 + 0.6 * amount) - 0.75 * lines + 0.35 * noise(size, 1.6, 1.6, rng) + 0.6 * noise(size, 7, 7, rng)
    patches = np.clip(0.5 + 0.13 * noise(size, 55, 55, rng) + 0.07 * noise(size, 15, 15, rng) + 0.05 * noise(size, 4, 4, rng), 0, 1)
    dark = np.clip(0.75 * pores * amount + 0.28 * lines, 0, 1)
    shine = np.clip(0.5 + 0.16 * noise(size, 24, 24, rng) - 0.4 * pores, 0, 1)
    return np.dstack([patches, dark, shine]).astype(np.float32), high.astype(np.float32)


def hair(size: int, seed: int) -> tuple[np.ndarray, np.ndarray]:
    """Haare längs: Helligkeit (0–1) und Höhe. Feine Haare liegen in breiteren Strähnen und laufen leicht schräg."""
    rng = np.random.default_rng(seed)
    base = 0.60 * noise(size, 1.3, 90, rng) + 0.38 * noise(size, 3.0, 130, rng) + 0.30 * noise(size, 11, 200, rng)
    # Leichte Wellen, kachelbar: Jede Zeile ist um einen kleinen Bogen verschoben.
    turn = np.arange(size) / size * math.tau
    drift = np.round(7 * np.sin(turn) + 4 * np.sin(2 * turn + 1)).astype(int)
    base = np.stack([np.roll(row, shift) for row, shift in zip(base, drift)])
    glow = 0.05 * noise(size, 60, 60, rng)
    return np.clip(0.80 + base * 0.085 + glow, 0.40, 1.0).astype(np.float32), (base * 0.8).astype(np.float32)


def weave(size: int, count: int, seed: int) -> np.ndarray:
    """Köper: schräg versetzte Fäden. count: Fadenpaare pro Kachel und Richtung (Höhe in Bildpunkten)."""
    rng = np.random.default_rng(seed)
    ys, xs = np.mgrid[0:size, 0:size] / size * count * 2
    across, down = np.floor(xs).astype(int), np.floor(ys).astype(int)
    over = ((across + down) % 4) < 2                           # zwei über, zwei unter
    warp = np.sqrt(np.clip(1 - (2 * (xs % 1) - 1) ** 2, 0, 1)) * (0.75 + 0.25 * np.cos((ys % 1 - 0.5) * math.pi))
    weft = np.sqrt(np.clip(1 - (2 * (ys % 1) - 1) ** 2, 0, 1)) * (0.75 + 0.25 * np.cos((xs % 1 - 0.5) * math.pi))
    thread = np.where(over, 0.55 + 0.45 * warp, 0.25 + 0.45 * weft)
    return (thread * size / count * 0.16 + 0.28 * noise(size, 1.5, 1.5, rng) + 0.5 * noise(size, 20, 20, rng)).astype(np.float32)


def knit(size: int, count: int, seed: int) -> np.ndarray:
    """Glatt gestrickt: V-förmige Maschen in Reihen."""
    rng = np.random.default_rng(seed)
    ys, xs = np.mgrid[0:size, 0:size] / size * count
    u = np.abs((xs % 1) * 2 - 1)                                # 0 = Mitte der Masche, 1 = Rand
    leg = np.sqrt(np.clip(1 - ((u - 0.5) / 0.5) ** 2, 0, 1))
    along = (ys + u * 0.55) % 1
    loop = np.sqrt(np.clip(1 - (2 * along - 1) ** 2, 0, 1))
    fibres = np.sin((along + u * 0.4) * 34) * 0.05
    return ((leg * loop * 0.9 + fibres) * size / count * 0.17 + 0.5 * noise(size, 1.3, 1.3, rng)).astype(np.float32)
