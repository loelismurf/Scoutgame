# Zubehör für Figuren aus lib/person.py: Halstuch, Hüte, Brille, Fernglas, Zopf (läuft IN Blender).
# Jede Funktion gibt eine Liste (Part, Gewichte) zurück; mehrere verbindet both(). Masse in Bildpixeln.

import math
from collections.abc import Callable

import figure as fg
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


def hat(color: ms.Color, band: ms.Color, brim: float, tall: float, y: float, half: float, center: float = -4.0,
        tilt: float = 5.0) -> Extra:
    """Filzhut: y = Höhe der Krempe (ab Scheitel des Bildes), half = halbe Weite, brim = Breite der Krempe."""
    def build(p: Person) -> list:
        part = ms.Part()

        def ring(up: float, wide: float, bend: float = 0.0) -> np.ndarray:
            shape = p.ring(y - up, 0, wide, wide * 1.12 + center, wide * 1.12 - center, 24)
            shape[:, 1] -= shape[:, 2] * math.tan(math.radians(tilt)) + bend * np.abs(shape[:, 0]) / wide
            return shape
        crown = [ring(tall, half * 0.40), ring(tall * 1.02, half * 0.62), ring(tall * 0.92, half * 0.80),
                 ring(tall * 0.5, half * 0.93), ring(tall * 0.30, half * 0.98)]
        p.loft(part, crown, color, caps=(True, False))
        p.loft(part, [ring(tall * 0.31, half * 1.0), ring(tall * 0.05, half * 1.03)], band, caps=(False, False))
        p.loft(part, [ring(tall * 0.05, half), ring(1.5, half + brim * 0.5, 3), ring(0, half + brim, 7),
                      ring(-3, half + brim, 7), ring(-2, half + brim * 0.5, 3), ring(-2, half * 0.8)], color, caps=(False, False))
        return [(part, HEAD)]
    return build


def baker_cap(y: float, half: float) -> Extra:
    """Weisse Bäckermütze: Bund und weicher, gebauschter Deckel."""
    def build(p: Person) -> list:
        part = ms.Part()
        white = paint(0.93, 0.91, 0.87)
        rows = [(88, 0.35), (86, 0.75), (76, 1.08), (58, 1.20), (38, 1.12), (24, 0.99), (22, 1.03), (0, 1.03), (-1, 0.9)]
        rings = []
        for up, wide in rows:
            shape = p.ring(y - up, 0, half * wide, half * wide * 1.15 - 6, half * wide * 1.15 + 6, 28)
            fold = 1.0 + (0.045 * np.cos(np.linspace(0, math.tau * 9, 29)) if 24 < up < 86 else 0.0)
            shape[:, 0] *= fold
            shape[:, 2] *= fold
            shape[:, 1] -= shape[:, 2] * 0.10
            rings.append(shape)
        p.loft(part, rings, white)
        return [(part, HEAD)]
    return build


def glasses(eye_y: float, eye_x: float, radius: float, color: ms.Color) -> Extra:
    """Runde Brille vor den Augen mit Bügeln zu den Ohren."""
    def build(p: Person) -> list:
        part = ms.Part()
        front = float(p.face_front[int(eye_y)]) + 7
        for side in (-1, 1):
            circle = [(side * eye_x + math.cos(k / 14 * math.tau) * radius, eye_y + math.sin(k / 14 * math.tau) * radius,
                       front - 5 * abs(math.cos(k / 14 * math.tau)) * (1 if side * math.cos(k / 14 * math.tau) > 0 else 0))
                      for k in range(15)]
            p.tube(part, circle, [1.3] * 15, color, 5)
            p.tube(part, [(side * (eye_x + radius), eye_y - 2, front - 5), (side * (p.face.half + 3), eye_y - 2, front - 30),
                          (side * (p.face.half + 5), p.face.ear[0] + 6, p.face.ear_depth + 8)], [1.3] * 3, color, 5)
        p.tube(part, [(-(eye_x - radius), eye_y, front), (0, eye_y - 4, front + 2), (eye_x - radius, eye_y, front)], [1.3] * 3,
               color, 5)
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


def hair_tail(stations: list[tuple[float, float, float, float]], waves: float = 0.0, soft: bool = True) -> Extra:
    """Zopf, Pferdeschwanz oder Dutt am Hinterkopf: Stationen (y, z, halbe Breite, halbe Tiefe). waves: Flechtmuster."""
    def build(p: Person) -> list:
        part = ms.Part()
        rings = []
        ys = np.array([s[0] for s in stations], dtype=float)
        count = max(int((ys[-1] - ys[0]) / 7), 8)
        for y in np.linspace(ys[0], ys[-1], count):
            z, wide, deep = (float(np.interp(y, ys, [s[i] for s in stations])) for i in (1, 2, 3))
            bulge = 1.0 + waves * abs(math.sin((y - ys[0]) / 13.0 * math.pi / 2)) if waves else 1.0
            shift = waves * 7 * math.sin((y - ys[0]) / 13.0 * math.pi) if waves else 0.0
            rings.append(p.ring(y, shift, wide * bulge, z + deep * bulge, -(z - deep * bulge), 14))
        p.loft(part, rings, (0.92, 0.92, 0.92), "hair")
        low = p.face.chin + 20

        def weights(point: ms.Vector) -> fg.Weights:
            if not soft:
                return {"Head": 1.0}
            share = fg.blend(p.pixel_y(point), low - 30, low + 60)
            return {"Head": 1 - share * 0.8, "Chest": share * 0.8}
        return [(part, weights)]
    return build
