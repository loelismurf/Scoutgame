# Zubehör für Figuren aus lib/person.py: Halstuch, Hüte, Brille, Fernglas (läuft IN Blender).
# Jede Funktion gibt eine Liste (Part, Gewichte) zurück; mehrere verbindet both(). Masse in Bildpixeln.

import math
from collections.abc import Callable

import model_shapes as ms
import numpy as np
import scarf_knot
from house_shapes import paint
from person import Person

Extra = Callable[[Person], list]
HEAD: Callable = lambda point: {"Head": 1.0}
CHEST: Callable = lambda point: {"Chest": 1.0}
LEATHER = paint(0.36, 0.22, 0.12)


def both(*extras: Extra) -> Extra:
    return lambda person: [entry for extra in extras for entry in extra(person)]


def _knot_strand(p: Person, part: ms.Part, rows: np.ndarray, shade: np.ndarray, color: ms.Color) -> None:
    for i in range(rows.shape[0] - 1):
        for k in range(rows.shape[1] - 1):
            cells = [(i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)]
            part.face([p.point(*rows[c]) for c in cells], [p.uv("white", 0.5, 0.5)] * 4, p.name,
                      [tuple(channel * shade[c] for channel in color) for c in cells])


def neckerchief(color: ms.Color, drop: float = 34.0) -> Extra:
    """Halstuch: Rolle um den Kragen, Freundschaftsknoten (scarf_knot.py), zwei Zipfel, Dreieck auf dem Rücken."""
    def build(p: Person) -> list:
        part = ms.Part()
        top = p.torso_rows[0][0] + 12
        path, radii = [], []
        for k in range(25):
            angle = math.pi / 2 + k / 24 * math.tau
            front = max(math.sin(angle), 0.0) ** 2.5
            path.append(p.surface(top + drop * front, angle, 4.0))
            radii.append(6.8 - 2.0 * front)
        p.tube(part, path, radii, color)
        knot = p.surface(top + drop + 6, math.pi / 2, 8.0)
        for rows, shade in scarf_knot.strands(np.array(path) - knot, 2, 6):
            _knot_strand(p, part, rows + knot, shade, color)
        for lean in (-1, 1):
            rings = []
            for down, wide, deep in ((0, 5, 4), (16, 10, 5), (40, 14, 5), (60, 10, 4), (78, 1, 1)):
                y = knot[1] + scarf_knot.END[1] + down
                front = p.surface(y, math.pi / 2, 6.0)[2]
                rings.append(p.ring(y, knot[0] + lean * (scarf_knot.END[0] + down * 0.12), wide, front + deep, -(front - deep), 10))
            p.loft(part, rings, color)
        rows = 5                                                    # Dreieck hinten, folgt dem Rücken
        for i in range(rows):
            for k in range(6):
                corners = []
                for r, c in ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)):
                    spread = 0.95 * (1 - r / rows) + 0.02
                    corners.append(p.point(*p.surface(top + 2 + r * 17, math.pi * 1.5 + (c / 6 * 2 - 1) * spread, 6.0)))
                part.face(corners, [p.uv("white", 0.5, 0.5)] * 4, p.name, color)
        return [(part, CHEST)]
    return build


def _around_head(p: Person, part: ms.Part, rows: list[tuple[float, float]], color: ms.Color, y: float, tilt: float = 5.0,
                 caps: tuple[bool, bool] = (False, False), change: Callable[[np.ndarray, float], np.ndarray] | None = None) -> None:
    """Ringe um den Kopf, von oben nach unten: (Höhe über Zeile y, Pixel weiter als der Schädel)."""
    rings = [p.head.skull_ring(y - up, grow, tilt) for up, grow in rows]
    if change is not None:
        rings = [change(ring, up) for ring, (up, _) in zip(rings, rows)]
    p.head.loft(part, rings, color, caps=caps)


def hat(color: ms.Color, band: ms.Color, brim: float = 26.0, tall: float = 50.0, y: float = 56.0) -> Extra:
    """Filzhut: brim = Breite der Krempe, tall = Höhe, y = Zeile der Krempe (Pixel der Spielfigur, Augen bei 78)."""
    def build(p: Person) -> list:
        part = ms.Part()

        def bend(ring: np.ndarray, up: float) -> np.ndarray:
            if up < 2:                                            # Krempe seitlich leicht hochgebogen
                ring[:, 1] -= 5.0 * np.clip((np.abs(ring[:, 0]) - 44) / 30, 0, 1) ** 1.5
            else:                                                 # Kniff in der Krone
                ring[:, 1] += 5.0 * np.exp(-(ring[:, 0] / 9.0) ** 2) * np.clip((up / tall - 0.85) / 0.1, 0, 1)
            return ring
        _around_head(p, part, [(tall * 0.97, -36), (tall, -24), (tall * 0.96, -13), (tall * 0.80, -5), (tall * 0.5, 1.5), (tall * 0.28, 4.0)],
                     color, y, caps=(True, False), change=bend)
        _around_head(p, part, [(tall * 0.29, 4.8), (tall * 0.04, 6.0)], band, y)
        _around_head(p, part, [(tall * 0.05, 5), (1.5, 5 + brim * 0.5), (0, 5 + brim), (-1.6, 5 + brim), (-0.8, 5 + brim * 0.5), (-1, -1)], color, y, change=bend)
        return [(part, HEAD)]
    return build


def _visor(p: Person, part: ms.Part, color: ms.Color, y: float, start: float, reach: float, drop: float, tilt: float) -> None:
    """Schirm vorn an einer Mütze: gewölbt, mit etwas Dicke."""
    angles = np.linspace(math.radians(24), math.radians(156), 15)
    base = p.head.skull_ring(y, start, tilt, 96)
    turn = np.linspace(0, math.tau, 97)
    inner = np.stack([np.interp(angles, turn, base[:, i]) for i in range(3)], axis=1)
    out = np.sin((angles - angles[0]) / (angles[-1] - angles[0]) * math.pi) ** 0.6
    top = []
    for t in np.linspace(0, 1, 5):
        row = inner.copy()
        row[:, 0] *= 1 + 0.05 * t * out
        row[:, 2] += reach * t * out
        row[:, 1] += drop * t ** 1.4 * out
        top.append(row)
    shell = top + [row + (0, 1.6, 0) for row in reversed(top)]
    for i in range(len(shell) - 1):
        for k in range(len(angles) - 1):
            cells = [shell[i][k], shell[i][k + 1], shell[i + 1][k + 1], shell[i + 1][k]]
            part.face([p.head.point(*c) for c in cells], [p.uv("white", 0.5, 0.5)] * 4, p.name, color)


def peaked_cap(color: ms.Color, band: ms.Color, visor: ms.Color, y: float = 58.0) -> Extra:
    """Dienstmütze: gerader Bund, breiter flacher Teller, Schirm und Kordel."""
    def build(p: Person) -> list:
        part = ms.Part()
        _around_head(p, part, [(49, -34), (50, -16), (49, 2), (46, 11), (42, 13), (36, 11), (26, 6), (17, 4.5)], color, y, 7.0, (True, False))
        _around_head(p, part, [(17.5, 5.2), (0, 5.2), (-0.5, 1)], band, y, 7.0)
        _around_head(p, part, [(18.5, 5.0), (18.2, 6.4), (16.8, 6.4), (16.5, 5.0)], paint(0.72, 0.56, 0.22), y, 7.0)
        _visor(p, part, visor, y, 4.5, 21, 10, 7.0)
        return [(part, HEAD)]
    return build


def flat_cap(color: ms.Color, y: float = 57.0) -> Extra:
    """Schiebermütze: niedrig, vorn über den kurzen Schirm gezogen."""
    def build(p: Person) -> list:
        part = ms.Part()

        def forward(ring: np.ndarray, up: float) -> np.ndarray:
            front = np.clip(ring[:, 2] / 50, 0, 1)
            ring[:, 2] += 7.0 * front * np.clip(up / 12, 0, 1)
            ring[:, 1] += 7.0 * front * np.clip((up - 8) / 30, 0, 1)
            return ring
        _around_head(p, part, [(50, -36), (49.5, -22), (46, -9), (38, 2), (26, 8), (14, 9), (5, 6.5), (0, 4.5), (-1, 0)], color, y, 8.0, (True, False), forward)
        _visor(p, part, color, y, 4.5, 15, 7, 8.0)
        return [(part, HEAD)]
    return build


def baker_cap(y: float = 57.0) -> Extra:
    """Weisse Bäckermütze: Bund und weicher, gebauschter Deckel."""
    def build(p: Person) -> list:
        part = ms.Part()

        def folds(ring: np.ndarray, up: float) -> np.ndarray:
            if 20 < up < 68:
                ring[:, [0, 2]] *= (1.0 + 0.04 * np.cos(np.linspace(0, math.tau * 8, len(ring))))[:, None]
            return ring
        _around_head(p, part, [(69, -34), (68, -16), (62, 2), (50, 9), (36, 7), (22, 2.5), (20, 5), (0, 5), (-1, 0)], paint(0.90, 0.88, 0.84), y, 5.0, (True, False), folds)
        return [(part, HEAD)]
    return build


def glasses(color: ms.Color, wide: float = 11.0, tall: float = 9.0, square: float = 0.8) -> Extra:
    """Brille vor den Augen mit Bügeln zu den Ohren. square: 1 = rund, 0.6 = eckig."""
    def build(p: Person) -> list:
        part = ms.Part()
        front, eye = 57.0, 79.0
        for side in (-1, 1):
            rim = []
            for k in range(17):
                a = k / 16 * math.tau
                x = side * 18.5 + math.copysign(abs(math.cos(a)) ** square, math.cos(a)) * wide
                rim.append((x, eye - math.copysign(abs(math.sin(a)) ** square, math.sin(a)) * tall, front - 0.011 * x * x))
            p.head.tube(part, rim, [0.95] * 17, color, 5)
            hinge = 18.5 + wide
            p.head.tube(part, [(side * hinge, eye - 2, front - 0.011 * hinge ** 2), (side * 42.5, eye - 3, 26), (side * 45, eye - 2, -2), (side * 44.5, eye + 7, -13)],
                        [0.95] * 4, color, 5)
        gap = 18.5 - wide
        p.head.tube(part, [(-gap, eye - 2, front), (0, eye - 3.5, front + 2), (gap, eye - 2, front)], [0.95] * 3, color, 5)
        return [(part, HEAD)]
    return build


def binoculars(y: float) -> Extra:
    """Fernglas an einem Riemen vor der Brust."""
    def build(p: Person) -> list:
        part = ms.Part()
        dark, green = paint(0.10, 0.10, 0.10), paint(0.22, 0.27, 0.17)
        front = p.surface(y, math.pi / 2, 0)[2]
        for side in (-1, 1):
            x = side * 13
            p.tube(part, [(x, y - 20, front + 14), (x, y - 8, front + 14), (x, y - 7, front + 14), (x, y + 18, front + 16),
                          (x, y + 24, front + 16)], [7, 7, 10, 12, 12], green, 12)
            p.tube(part, [(x, y + 23, front + 16), (x, y + 25, front + 16)], [13, 13], dark, 12)
            top = p.torso_rows[0][0] + 14
            strap = [p.surface(top + (y - 16 - top) * t, math.pi / 2 - side * (1.35 * (1 - t) + 0.16 * t), 4) for t in
                     (0.0, 0.25, 0.5, 0.75, 1.0)]
            p.tube(part, strap, [3.0] * 5, LEATHER, 6)
        p.tube(part, [(-13, y - 2, front + 14), (13, y - 2, front + 14)], [5, 5], dark, 8)
        return [(part, CHEST)]
    return build
