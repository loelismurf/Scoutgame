# Freundschaftsknoten für das Halstuch (Spielfigur und Leute im Dorf). Nur numpy, damit ihn beide Baukästen nutzen können.
#
# Jedes Ende des Tuchs läuft wie ein Z: vorne durch, hinten zurück, vorne nochmals durch. Vorne sind die vier Teile
# verflochten (jedes geht einmal drüber und einmal drunter), hinten liegt ein Kreuz. Derselbe Knoten steht mit seinen
# Kreuzungen in tools/data/make_knot_data.py (Knotentafel).
#
# Masse in Bildpixeln um die Knotenmitte: x nach rechts, y nach unten, z nach vorn.

import math

import numpy as np

HALF: float = 5.6                # halber Abstand der beiden Teile eines Tuchendes
OVER, UNDER, BEHIND = 7.6, 2.6, -6.0
WIDE, THICK = 5.4, 2.9           # halbe Breite und halbe Dicke des gefalteten Tuchs
BEGIN: float = 25.0             # so weit neben der Mitte geht die Rolle um den Kragen in den Knoten über
END: tuple[float, float] = (12.0, 13.0)          # hier beginnt der Zipfel (rechts, links gespiegelt)


def _turned(u: float, v: float, z: float) -> tuple[float, float, float]:
    """Der Knoten hängt auf der Spitze: um 45° gedreht, die langen Teile kommen von oben."""
    return (v - u) * math.sqrt(0.5), (u + v) * math.sqrt(0.5), z


def _paths(roll: np.ndarray) -> list[np.ndarray]:
    a, turn = HALF, HALF + 6.6
    left = [_turned(a, -a, UNDER), _turned(a, 0, 5.4), _turned(a, a, OVER), _turned(a - 1, turn, 1.0), _turned(2, a, BEHIND),
            _turned(-2, -a, BEHIND), _turned(1 - a, -turn, 1.0), _turned(-a, -a, OVER), _turned(-a, 0, 5.4), _turned(-a, a, UNDER)]
    right = [_turned(-a, -a, UNDER), _turned(0, -a, 5.4), _turned(a, -a, OVER), _turned(turn, 1 - a, 1.0), _turned(a, -2, BEHIND - 2),
             _turned(-a, 2, BEHIND - 2), _turned(-turn, a - 1, 1.0), _turned(-a, a, OVER), _turned(0, a, 5.4), _turned(a, a, UNDER)]
    result = []
    for middle, side in ((left, -1), (right, 1)):       # side: von dieser Seite kommt das Tuch, auf der anderen hängt der Zipfel
        near = roll[(roll[:, 0] * side > 0) & (roll[:, 2] > roll[:, 2].max() - 30)]      # nur vorn, nicht im Nacken
        begin = near[np.argmin(np.abs(np.abs(near[:, 0]) - BEGIN))]     # mitten in der Rolle um den Kragen
        start = [tuple(begin), tuple(begin * 0.45 + np.array([side * 14.0, -8.0, 1.0]) * 0.55)]
        result.append(np.array(start + middle + [(-side * END[0], END[1] - 3.5, 1.0), (-side * END[0], END[1] + 3.0, 0.0)]))
    return result


def _smooth(points: np.ndarray, steps: int) -> np.ndarray:
    """Weiche Kurve durch alle Punkte (Catmull-Rom)."""
    padded = np.concatenate([[2 * points[0] - points[1]], points, [2 * points[-1] - points[-2]]])
    curve = []
    for p0, p1, p2, p3 in zip(padded, padded[1:], padded[2:], padded[3:]):
        for t in np.linspace(0, 1, steps, endpoint=False):
            curve.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ** 2 + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    return np.array(curve + [points[-1]])


def strands(roll: np.ndarray, steps: int, sides: int, folds: float = 0.0) -> list[tuple[np.ndarray, np.ndarray]]:
    """Beide Tuchenden als Netz (Reihen × sides + 1 × xyz) mit Helligkeit je Ecke; roll: Mittellinie der Rolle um
    den Kragen (ab Knotenmitte); folds: Tiefe der Längsfalten."""
    result = []
    for path in _paths(roll):
        line = _smooth(path, steps)
        along = np.gradient(line, axis=0)
        along /= np.linalg.norm(along, axis=1, keepdims=True)
        out = line * np.array([1.0, 1.0, 1.6]) + np.array([0.0, 0.0, 1.5])     # vom Knoten weg zeigt die flache Seite
        place = np.arange(len(line)) / steps                                   # Nummer des Wegpunkts
        level = np.interp(place, [3.0, 4.0, 9.0, 10.0], [1, 0, 0, 1])[:, None]  # vor und nach dem Knoten liegt das Tuch flach
        out = out / np.linalg.norm(out, axis=1, keepdims=True) * (1 - level) + np.array([0.0, 0.0, 1.0]) * level
        out -= along * (out * along).sum(axis=1, keepdims=True)
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        across = np.cross(along, out)
        angles = np.linspace(0, math.tau, sides + 1)
        c, s = np.cos(angles), np.sin(angles)
        flat = np.sign(s) * np.abs(s) ** 0.8 * THICK + folds * np.sin(c * 8.0) * (1 - np.abs(c) ** 4) * (s > 0)
        slim = np.interp(place, [0, 1.6], [0.72, 1.0])[:, None, None]            # am Anfang so dünn wie die Rolle
        rows = line[:, None] + across[:, None] * (c * WIDE)[None, :, None] * slim + out[:, None] * flat[None, :, None]
        shade = np.interp(rows[..., 2], [-4, 3, 8, 10], [0.45, 0.62, 0.92, 1.0])   # dunkler in den Ritzen
        ends = np.clip((np.linalg.norm(line[:, :2], axis=1) - 14.0) / 5.0, 0, 1)[:, None]
        shade = shade * (1 - ends) + ends
        result.append((rows, shade))
    return result
