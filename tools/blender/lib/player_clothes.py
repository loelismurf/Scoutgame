# Kleider der Spielfigur (läuft IN Blender). Jedes Stück ist eine Hülle um den Körper aus player_kit.py. Seine Textur
# kommt direkt aus dem Konzeptbild: die vordere Hälfte zeigt die Ansicht von vorn, die hintere die von hinten.
#
# Masse in den Tabellen: Anteile des Bildausschnitts (x ab Mitte, y von oben) bzw. Bildpixel des Körpers.

import math
from dataclasses import dataclass

import model_shapes as ms
import numpy as np
import person_gear as gear
import player_sculpt as sculpt
import player_shape as ps
import scarf_knot
from house_shapes import paint
from player_kit import CELLS, CLOTHES, LENS, SCARF, EMBLEM, TRIM, WHITE_CELL, WRIST_FREE, Piece, PlayerKit, Zone, cell, denser

INSIDE: ms.Color = (0.16, 0.16, 0.16)
STRAP = paint(0.24, 0.25, 0.25)
Point = tuple[float, float]


@dataclass
class Top:
    """Oberteil. neck/armpit: Zeile von Halsansatz und Achsel; half: halbe Breite an Achsel und Saum."""
    neck: float = 0.09
    armpit: float = 0.42
    half: tuple[float, float] = (0.275, 0.305)
    sleeve: tuple[Point, Point, Point] | None = ((0.32, 0.17), (0.40, 0.55), (0.43, 0.965))  # Schulter, Ellbogen, Bund
    sleeve_half: tuple[float, float] = (0.080, 0.058)
    long: bool = True
    ease: float = 2.0
    hem: float = 418.0
    collar: str = "shirt"
    collar_at: tuple[float, float] = (0.03, 0.13)    # Zeilen des Kragens im Bild
    cuff: float = 14.0                               # Radius am Ärmelende


SHORT: dict = {"sleeve": ((0.31, 0.17), (0.35, 0.30), (0.395, 0.425)), "sleeve_half": (0.075, 0.095), "long": False}
TOPS: dict[str, Top] = {
    "pfadihemd_kurz": Top(neck=0.11, armpit=0.45, **SHORT),
    "pfadihemd_lang": Top(neck=0.11),
    "tshirt": Top(neck=0.08, armpit=0.43, half=(0.285, 0.31), ease=1.0, collar="crew", collar_at=(0.098, 0.121), **SHORT),
    "tshirt_lager": Top(neck=0.08, armpit=0.43, half=(0.285, 0.31), ease=1.0, collar="crew", collar_at=(0.098, 0.121), **SHORT),
    "pulli_strick": Top(neck=0.09, half=(0.285, 0.29), ease=6.0, hem=414, collar="crew", collar_at=(0.088, 0.128), cuff=15),
    "faserpelz": Top(neck=0.17, armpit=0.46, half=(0.27, 0.27), ease=7.0, hem=424, collar="stand", collar_at=(0.03, 0.15), cuff=16),
    "regenjacke": Top(neck=0.300, armpit=0.50, half=(0.265, 0.29), sleeve=((0.31, 0.32), (0.39, 0.62), (0.425, 0.92)),
                      ease=8.0, hem=436, collar="hood", collar_at=(0.13, 0.22), cuff=17),  # neck: unter den Kordelstoppern
    "windjacke": Top(neck=0.12, half=(0.28, 0.28), ease=7.0, hem=424, collar="stand", collar_at=(0.02, 0.11), cuff=15),
    "gilet": Top(neck=0.14, armpit=0.44, half=(0.42, 0.485), sleeve=None, ease=7.0, hem=424, collar="stand",
                 collar_at=(0.02, 0.12)),
}


def tops(kit: PlayerKit) -> list[Piece]:
    pieces = []
    for name, top in TOPS.items():
        piece = Piece(kit, name, CLOTHES)
        if name == "gilet":                          # unter dem Gilet ein T-Shirt
            _shirt(kit, piece, "tshirt_lager", TOPS["tshirt_lager"])
        _shirt(kit, piece, name, top)
        pieces.append(piece)
    apron = Piece(kit, "baeckerschuerze", CLOTHES)
    _shirt(kit, apron, "", Top(ease=1.0, collar="crew", **SHORT), paint(0.90, 0.88, 0.83))
    _apron(kit, apron)
    pieces.append(apron)
    return pieces


def _across(columns: int) -> tuple[np.ndarray, np.ndarray]:
    """Zu jeder Ecke eines Rings: Lage quer (1 = Bild rechts, −1 = links) und ob sie zur vorderen Hälfte gehört."""
    half = columns // 2
    k = np.arange(columns + 1)
    return 1 - 2 * np.where(k <= half, k, k - half) / half, k < half


def _wrap(name: str, x_front: np.ndarray, x_back: np.ndarray, y: np.ndarray, piece: Piece, points: np.ndarray,
          color: ms.Color | np.ndarray = ms.WHITE, caps: tuple[bool, bool] = (False, False), finer: bool = True) -> None:
    """Hülle in zwei Hälften: vorn aus der Ansicht f, hinten aus b. Ohne Namen: einfarbig.
    finer: verdoppelt Reihen und Spalten auf weichen Kurven, damit der Umriss rund wird."""
    if finer:
        if isinstance(color, np.ndarray):
            color = denser(denser(color, 0), 1)
        points = denser(denser(points, 0), 1, closed=True)
        x_front, x_back = (denser(denser(x[..., None], 0), 1)[..., 0] for x in (x_front, x_back))
        y = denser(denser(y[..., None], 0), 1)[..., 0] if y.ndim == 2 else denser(y[:, None], 0)[:, 0]
    half = (points.shape[1] - 1) // 2
    for part, view, x in ((slice(0, half + 1), "f", x_front), (slice(half, None), "b", x_back)):
        if not name:
            uvs = np.full((*points[:, part].shape[:2], 2), WHITE_CELL)
        else:
            uvs = cell(name, view if view in CELLS[name] else "f", x[:, part], y[:, part] if y.ndim == 2 else np.repeat(y[:, None], half + 1, axis=1))
        shade = color[:, part] if isinstance(color, np.ndarray) else color
        piece.grid(points[:, part], uvs, shade)
    if any(caps):
        flat = np.full((*points.shape[:2], 2), WHITE_CELL)
        ends = points if points.shape[0] == 2 else points[[0, -1]]
        for row, wanted in enumerate(caps):
            if wanted:
                order = range(points.shape[1] - 1)
                order = reversed(order) if row == 0 else order
                corners = [ends[row, k] for k in order]
                piece.part.face([piece.kit.point(*c) for c in corners], [tuple(flat[0, 0])] * len(corners), CLOTHES, INSIDE)


def _seen_from_front(points: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Lage quer (1 = Bild rechts, −1 = links) so, wie das Bild den Rumpf zeigt: von vorn gesehen, nicht abgewickelt.
    Ein kleiner Anteil Abwicklung verhindert, dass die Textur an den Seiten verschmiert. Zurück: für vorn und für hinten."""
    half = (points.shape[1] - 1) // 2
    turn = 1 - np.arange(points.shape[1]) / half * 2
    seen = points[:, :, 0] / np.abs(points[:, :, 0]).max(axis=1, keepdims=True)
    return seen * 0.8 + turn * 0.2, -seen * 0.8 + (turn + 2) * 0.2


# Ausschnitt: so viele Pixel liegt der Halsrand rundum tiefer, und so viele zusätzlich vorn. Sonst reicht der Stoff bis ans Kinn.
NECKLINES: dict[str, tuple[float, float]] = {"shirt": (3.0, 24.0), "crew": (6.0, 9.0), "stand": (0.0, 0.0), "hood": (0.0, 0.0)}


def _body_ring(kit: PlayerKit, y: float, ease: float) -> np.ndarray:
    """Ring um den Rumpf; in den obersten Reihen misst das Blatt vorn das Kinn mit, darum ist die Tiefe dort begrenzt."""
    ring = kit.torso(y, ease)
    ring[:, 2] = np.minimum(ring[:, 2], float(np.interp(y, [139, 150, 158, 170], [17.0, 16.5, 17.0, 99.0])) + ease)
    return ring


def _shirt(kit: PlayerKit, piece: Piece, name: str, top: Top, color: ms.Color = ms.WHITE) -> None:
    neck_y, armpit_y = float(kit.torso_ys[0]), float(kit.sheet.armpit)
    ys = np.concatenate([np.linspace(neck_y, armpit_y, 12), np.linspace(armpit_y + 10, top.hem, 12)])
    low, dip = NECKLINES[top.collar]
    front = np.clip(np.sin(np.linspace(0, math.tau, 29)), 0, 1)
    down = low + dip * front ** 3
    rings, heights = [], []
    for y in ys:
        lower = y + down * np.clip((195 - y) / (195 - neck_y), 0, 1)       # je Ecke, wegen des Ausschnitts
        ring = np.zeros((29, 3))
        for k in range(29):
            ring[k] = _body_ring(kit, lower[k], top.ease * float(np.clip((lower[k] - neck_y) / 30, 0.15, 1)))[k]
        # Ausser beim engen Bund fällt der Stoff leicht nach aussen.
        ring[:, [0, 2]] *= 1 + 0.035 * np.clip((y - 340) / (top.hem - 340), 0, 1)
        rings.append(ring)
        heights.append(lower)
    points = denser(denser(np.array(rings), 0), 1, closed=True)
    heights = denser(denser(np.array(heights)[..., None], 0), 1, closed=True)[..., 0]
    ys = np.interp(np.linspace(0, len(ys) - 1, len(points)), np.arange(len(ys)), ys)
    wide = np.abs(points[:, 0, 0])
    at_armpit = float(np.interp(armpit_y, ys, wide))
    share = np.where(ys <= armpit_y, top.half[0] * wide / at_armpit,
                     top.half[0] + (top.half[1] - top.half[0]) * np.clip((ys - armpit_y) / (top.hem - armpit_y), 0, 1))
    v = np.interp(ys, [neck_y, armpit_y, top.hem], [top.neck, top.armpit, 0.985])
    v_there = np.interp(heights, [neck_y, armpit_y, top.hem], [top.neck, top.armpit, 0.985])
    front, back = (0.5 + share[:, None] * seen * 0.97 for seen in _seen_from_front(points))
    piece.zone(kit.torso_zone())
    _wrap(name, front, back, v_there, piece, points, color, finer=False)
    if name in RELIEFS:
        _shirt_relief(piece, name, points, v, front)
    inner = points[-1:].repeat(2, axis=0)                # Saum nach innen umgelegt
    inner[1, :, [0, 2]] *= 0.88
    inner[1, :, 1] -= 9
    piece.grid(inner, np.full((*inner.shape[:2], 2), WHITE_CELL), INSIDE)
    _collar(kit, piece, name, top, color)
    if top.sleeve is not None:
        for side in (-1, 1):
            _sleeve(kit, piece, name, top, side, color)


# Aufgesetzte Teile der Pfadihemden, Stellen als Anteil des Bildausschnitts wie im Konzeptbild:
# Knopfleiste (x), Knöpfe (y), Taschenklappe und Tasche (x ab Mitte, y), Knopf der Tasche (x ab Mitte, y).
RELIEFS: dict[str, dict] = {
    "pfadihemd_kurz": {"buttons": (0.215, 0.345, 0.483, 0.622, 0.762, 0.902), "flap": (0.061, 0.257, 0.297, 0.374),
                       "pocket": (0.070, 0.246, 0.374, 0.503), "snap": (0.166, 0.347)},
    "pfadihemd_lang": {"buttons": (0.222, 0.350, 0.487, 0.623, 0.762, 0.900), "flap": (0.066, 0.258, 0.300, 0.377),
                       "pocket": (0.075, 0.240, 0.377, 0.499), "snap": (0.166, 0.350)}}
PLACKET: tuple[float, float] = (0.476, 0.543)
BUTTON_SIZE: float = 4.1
EMBLEM_SIZE: float = 14.0                        # halbe Kante des Zeichens am Ärmel


def _on_front(points: np.ndarray, v: np.ndarray, seen: np.ndarray, x: float, y: float, lift: float) -> np.ndarray:
    """Stelle (x, y) des Bildes auf der vorderen Hälfte der Hülle, «lift» Pixel davor."""
    row = float(np.interp(y, v, np.arange(len(v))))
    i = min(int(row), len(v) - 2)
    a = row - i
    half = (points.shape[1] - 1) // 2 + 1
    places = seen[i, :half] * (1 - a) + seen[i + 1, :half] * a   # von rechts nach links kleiner werdend
    column = float(np.interp(-x, -places, np.arange(half)))
    k = min(int(column), half - 2)
    b = column - k
    point = (points[i, k] * (1 - b) + points[i, k + 1] * b) * (1 - a) + (points[i + 1, k] * (1 - b) + points[i + 1, k + 1] * b) * a
    away = point * np.array([1.0, 0.0, 1.0])
    return point + away / max(np.linalg.norm(away), 1e-6) * lift


def _shirt_relief(piece: Piece, name: str, points: np.ndarray, v: np.ndarray, seen: np.ndarray) -> None:
    """Knopfleiste, Brusttaschen und Knöpfe stehen vom Stoff ab. Die Textur bleibt dieselbe wie darunter."""
    marks = RELIEFS[name]

    def patch(x0: float, x1: float, y0: float, y1: float, lift: float, columns: int, rows: int) -> None:
        xs, ys = np.linspace(x1, x0, columns + 1), np.linspace(y0, y1, rows + 1)
        xs, ys = np.concatenate([xs[:1], xs, xs[-1:]]), np.concatenate([ys[:1], ys, ys[-1:]])
        height = np.full((len(ys), len(xs)), lift)
        height[[0, -1]] = height[:, [0, -1]] = -0.6                 # Kante bis in den Stoff
        grid = np.array([[_on_front(points, v, seen, x, y, height[i, k]) for k, x in enumerate(xs)] for i, y in enumerate(ys)])
        piece.grid(grid, cell(name, "f", *np.meshgrid(xs, ys)))

    def button(x: float, y: float, lift: float) -> None:
        middle = _on_front(points, v, seen, x, y, lift)
        side = _on_front(points, v, seen, x - 0.01, y, lift) - middle
        side /= np.linalg.norm(side)
        out = np.cross(side, np.array([0.0, 1.0, 0.0]))
        out *= np.sign(out[2])
        turns = np.linspace(0, math.tau, 17)
        rings, looks = [], []
        for size, high in ((1.0, -0.8), (1.02, 0.7), (0.90, 1.5), (0.70, 1.35), (0.62, 0.95), (0.05, 0.9)):     # Rand, Mulde
            rings.append([middle - side * math.cos(a) * size * BUTTON_SIZE - np.array([0, math.sin(a) * size * BUTTON_SIZE, 0]) + out * high
                          for a in turns])
            looks.append([(x + math.cos(a) * size * 0.015, y - math.sin(a) * size * 0.0125) for a in turns])
        looks = np.array(looks)
        piece.grid(np.array(rings), cell(name, "f", looks[..., 0], looks[..., 1]))

    patch(PLACKET[0], PLACKET[1], 0.205, 0.975, 1.3, 2, 24)
    for side in (-1, 1):
        for part, lift, rows in (("pocket", 1.4, 5), ("flap", 2.8, 3)):
            near, far, top, bottom = marks[part]
            patch(*sorted((0.5 + side * near, 0.5 + side * far)), top, bottom, lift, 8, rows)
        button(0.5 + side * marks["snap"][0] + 0.004, marks["snap"][1], 2.8)
    for y in marks["buttons"]:
        button(0.507, y, 1.3)


def uniform_parts(kit: PlayerKit) -> list[Piece]:
    """Teile, die zu jedem Pfadihemd gehören und die Farben der Stufe tragen (data/looks/uniforms/):
    Schulterklappen und Namensstreifen, das runde Zeichen am Ärmel, die Schulterschnur der Pios."""
    top = TOPS["pfadihemd_lang"]
    trim = Piece(kit, "Uniform_Trim", TRIM).zone(kit.torso_zone())
    path = np.array([(35.0, 156.0), (43.0, 160.0), (51.0, 165.0), (58.5, 171.5), (65.0, 179.5)])
    lean = np.gradient(path, axis=0)
    away = np.stack([lean[:, 1], -lean[:, 0]], axis=1) / np.linalg.norm(lean, axis=1, keepdims=True)
    for side in (-1, 1):
        rings = []
        for (x, y), (nx, ny), half in zip(path, away, (5.0, 10.0, 10.5, 11.0, 11.0)):
            ring = []
            for z, lift in ((-half, -1.0), (-half, 1.8), (0, 3.2), (half, 1.8), (half, -1.0), (0, -1.0), (-half, -1.0)):
                sink = 0.022 * z * z
                ring.append((side * (x + nx * (lift + 0.8)), y + ny * (lift + 0.8) + sink, z - 4))
            rings.append(ring)
        trim.grid(np.array(rings), np.full((5, 7, 2), WHITE_CELL), caps=(True, True), flip=side < 0)
        x, y = path[1] + away[1] * 4.5
        dome = [[(side * (x + away[1, 0] * high + lean[1, 0] / 10 * math.cos(a) * size), y + away[1, 1] * high + lean[1, 1] / 10 * math.cos(a) * size,
                  math.sin(a) * size - 4) for a in np.linspace(0, math.tau, 9)] for size, high in ((3.4, -0.5), (3.4, 1.4), (0.2, 2.2))]
        trim.grid(np.array(dome), np.full((3, 9, 2), WHITE_CELL), (0.35, 0.25, 0.16), flip=side > 0)
    ys = np.array([0.256, 0.256, 0.270, 0.284, 0.284])
    xs = np.array([0.435, 0.435, 0.39, 0.345, 0.30, 0.255, 0.255])
    rows = np.linspace(float(kit.torso_ys[0]), float(kit.sheet.armpit), 12)
    body = denser(denser(np.array([kit.torso(y, top.ease * np.clip((y - rows[0]) / 30, 0.15, 1)) for y in rows]), 0), 1, closed=True)
    rows = body[:, 0, 1]
    v = np.interp(rows, [rows[0], rows[-1]], [top.neck, top.armpit])
    share = top.half[0] * np.abs(body[:, 0, 0]) / np.abs(body[-1, 0, 0])
    seen = 0.5 + share[:, None] * _seen_from_front(body)[0] * 0.97
    lift = np.full((5, 7), 1.6)
    lift[[0, -1]] = lift[:, [0, -1]] = -0.6
    trim.grid(np.array([[_on_front(body, v, seen, x, y, lift[i, k]) for k, x in enumerate(xs)] for i, y in enumerate(ys)]),
              np.full((5, 7, 2), WHITE_CELL))

    badge = Piece(kit, "Uniform_Emblem", EMBLEM).zone(kit.arm_zone(1, 1.16))      # linker Oberarm
    steps = np.linspace(-1, 1, 6)
    rows, looks = [], []
    for down in steps:                                       # Quadrat; die Form schneidet das Bild aus (Alpha Scissor)
        middle = kit.joints["LeftShoulder"] + kit.joints["LeftAlong"] * (0.165 * kit.length[1] + down * EMBLEM_SIZE)
        turns = 0.35 - steps * EMBLEM_SIZE / 25.0            # etwas nach vorn gedreht
        rows.append([(*(middle + kit.joints["LeftAcross"] * math.cos(a) * 25.4), math.sin(a) * 25.4) for a in turns])
        looks.append([(0.5 + x * 0.5, 0.5 - down * 0.5) for x in steps])
    badge.grid(np.array(rows), np.array(looks), flip=True)

    cord = Piece(kit, "Uniform_Cord", TRIM).zone(kit.torso_zone())
    kit.name = TRIM
    part = ms.Part()
    for ends in (((162, 46), (180, 47), (200, 50), (216, 56), (222, 64)), ((162, 40), (188, 41), (216, 44), (234, 51), (235, 59), (222, 64))):
        marks = np.array(ends, dtype=float)
        t = np.linspace(0, len(marks) - 1, 15)
        ys, turns = (np.interp(t, np.arange(len(marks)), marks[:, i]) for i in (0, 1))
        kit.tube(part, [kit.surface(y, math.radians(a), 7.5) for y, a in zip(ys, turns)], [2.1 + 0.4 * (i % 2) for i in range(15)], ms.WHITE, 6)
    end = kit.surface(222, math.radians(64), 7.5)
    kit.tube(part, [end - (0, 3, 0), end + (0, 3, 0)], [3.2, 3.2], ms.WHITE, 8)
    cord.absorb(part)
    return [trim, badge, cord]


def _sleeve(kit: PlayerKit, piece: Piece, name: str, top: Top, side: int, color: ms.Color) -> None:
    end = WRIST_FREE if top.long else 0.43
    s = np.concatenate([[-0.09, -0.084, -0.07, -0.05, -0.025, 0.0], np.linspace(0.05, end, 34 if top.long else 14)])
    extra = top.ease * 0.7
    if top.long:
        radius = np.interp(s, [0, 0.10, 0.25, 0.5, 0.86, end], [18.5 + extra, 20.5 + extra, 20 + extra, 17.5 + extra, 15.5 + extra, top.cuff])
    else:
        radius = np.interp(s, [0, 0.12, end], [18.5 + extra, 21 + extra, 23 + extra])
    radius[:5] = radius[5] * np.array([0.30, 0.55, 0.78, 0.92, 0.985])
    points = np.array([kit.arm_ring(side, a, r, 28) for a, r in zip(s, radius)])
    points = _creases(points, s, side, top.long)
    piece.zone(kit.arm_zone(side, 1.16))
    across, _ = _across(28)
    if name:
        size = CELLS[name]["f"]["size"]
        t = np.clip(s / end, 0, 1)
        marks = np.array(top.sleeve)
        length = np.array([0, 0.5, 1.0])
        middle_x, middle_y = np.interp(t, length, marks[:, 0]), np.interp(t, length, marks[:, 1])
        middle_y = middle_y - np.clip(-s, 0, 1) * 0.6
        half = np.interp(t, [0, 1], top.sleeve_half)
        lean = np.gradient(middle_x * size[0]) / np.maximum(np.gradient(middle_y * size[1]), 1e-3)
        lean = np.where(s <= 0, lean[7], lean)
        tilt = np.arctan(lean)
        halves = {}
        for view, where in (("f", side), ("b", -side)):       # von hinten gesehen liegt der Arm auf der anderen Seite
            x = 0.5 + where * middle_x[:, None] + half[:, None] * across[None, :] * np.cos(tilt)[:, None]
            y = middle_y[:, None] - where * half[:, None] * across[None, :] * np.sin(tilt)[:, None] * size[0] / size[1]
            halves[view] = cell(name, view, x, _below_shoulder(name, view, x, y))
        piece.grid(points[:, :15], halves["f"][:, :15], color)
        piece.grid(points[:, 14:], halves["b"][:, 14:], color)
    else:
        piece.grid(points, np.full((len(s), 29, 2), WHITE_CELL), color)
    inner = np.array([points[-1], kit.arm_ring(side, end - 0.05, radius[-1] * 0.80, 28)])
    piece.grid(inner, np.full((2, 29, 2), WHITE_CELL), INSIDE)


def _below_shoulder(name: str, view: str, x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """Schiebt die Zeilen des Ärmels so weit nach unten, dass sie oben nicht neben den Umriss des Kleids im Bild greifen."""
    outline = np.array(CELLS[name][view if view in CELLS[name] else "f"]["outline"])
    rows = np.linspace(0, 1, len(outline))
    used = rows < 0.5                                         # darunter wird der Umriss wieder schmaler
    wide = np.maximum.accumulate(np.minimum(0.5 - outline[used, 0], outline[used, 1] - 0.5)) + np.arange(used.sum()) * 1e-6
    first = np.interp(np.abs(x - 0.5) + 0.025, wide, rows[used])
    top, end = y.min(axis=0, keepdims=True), y.max(axis=0, keepdims=True)
    first = np.clip(first, top, top + (end - top) * 0.6)
    return first + (y - top) * (end - first) / (end - top)


def _creases(points: np.ndarray, s: np.ndarray, side: int, is_long: bool) -> np.ndarray:
    """Stofffalten am Ärmel: Stauchfalten in der Armbeuge und über dem Bund, Zugfalten unter der Achsel."""
    angles = np.linspace(0, math.tau, points.shape[1])
    front, inner = np.clip(np.sin(angles), 0, 1), np.clip(-np.cos(angles) * side, 0, 1)
    middle = points[:, :-1].mean(axis=1, keepdims=True)
    amount = np.zeros(points.shape[:2])
    for i, at in enumerate(s):
        wave = np.sin((at * 62 + 1.1 * np.sin(angles * 2 + 0.6)) * 1.0)
        if is_long:
            amount[i] += 1.15 * math.exp(-((at - 0.49) / 0.10) ** 2) * wave * (0.35 + 0.65 * front)
            amount[i] += 0.80 * math.exp(-((at - 0.82) / 0.08) ** 2) * np.sin(at * 88 + 1.4 * np.sin(angles + 1))
        amount[i] += 0.75 * math.exp(-((at - 0.13) / 0.10) ** 2) * np.sin(angles * 5 + at * 30) * (0.25 + 0.75 * inner)
    away = points - middle
    return points + away / np.maximum(np.linalg.norm(away, axis=2, keepdims=True), 1e-6) * amount[..., None]


def _collar(kit: PlayerKit, piece: Piece, name: str, top: Top, color: ms.Color) -> None:
    neck_y = float(kit.torso_ys[0])
    base = _body_ring(kit, neck_y, top.ease * 0.15)
    low, open_front = NECKLINES[top.collar]
    half, deep, ahead = float(np.abs(base[:, 0]).max()), float(-base[:, 2].min()), float(base[:, 2].max())
    angles = np.linspace(0, math.tau, 29)
    front = np.clip(np.sin(angles), 0, 1)

    def ring(y: float, grow: float, dip: float = 0.0) -> np.ndarray:
        y += low
        shape = kit.ring(y, 0, half + grow, (ahead if open_front else deep * 0.92) + grow, deep + grow, 28)
        shape[:, 1] += (dip + open_front * 0.86) * front ** 2.5
        return shape

    if top.collar == "crew":
        rows = [ring(neck_y + 6, 1), ring(neck_y - 1, 2.5, 2), ring(neck_y - 5, 1, 2), ring(neck_y - 4, -3, 2), ring(neck_y + 8, -6)]
    elif top.collar == "stand":
        rows = [ring(neck_y + 8, 3), ring(neck_y - 6, 2), ring(neck_y - 19, 0, 5), ring(neck_y - 22, -3, 5), ring(neck_y - 18, -6, 5),
                ring(neck_y + 6, -7)]
    elif top.collar == "hood":
        rows = [ring(neck_y + 10, 4), ring(neck_y - 6, 3), ring(neck_y - 15, 0, 6), ring(neck_y - 15, -4, 6), ring(neck_y + 6, -7)]
    else:
        rows = [ring(neck_y + 22, 9, 8), ring(neck_y + 18, 9.5, 8), ring(neck_y - 4, 3.5, 4), ring(neck_y - 8, 1.5, 4), ring(neck_y - 7, -1.5, 4),
                ring(neck_y + 8, -5)]
        for i in range(2):                                    # Kragenspitzen vorn
            rows[i][:, 1] += 9 * np.exp(-((angles - math.pi / 2) / 0.6) ** 2)
    points = np.array(rows)
    v = np.interp(np.arange(len(rows)), [0, len(rows) - 1], [top.collar_at[1], top.collar_at[0]])
    across, _ = _across(28)
    x = np.repeat((0.5 + 0.12 * across)[None, :], len(rows), axis=0)
    shade = np.ones((len(rows), 29, 3)) * np.array(color)
    shade[-2:] *= 0.45
    piece.zone(kit.torso_zone(kit.head_weights if top.collar == "stand" else None))
    if name and top.collar == "shirt":                        # Stoff vom Hemdrücken, dort ist er glatt
        uvs = cell(name, "b", 0.5 + 0.16 * across[None, :], np.repeat((v * 0.6 + 0.10)[:, None], 29, axis=1))
        # Vorn offen: Die beiden Kragenenden laufen als Spitzen auseinander, dazwischen sieht man den Hals.
        points, uvs, shade = (denser(denser(a, 0), 1, closed=a is points) for a in (points, uvs, shade))
        gap = 5                                               # Spalten links und rechts der Mitte, die fehlen
        middle = 14
        order = np.arange(middle + gap, middle + 56 - gap + 1) % 56
        rows = points[:, order].copy()
        for end, inward in ((0, 1), (-1, -1)):                # Spitze: Aussenseite am Ende tiefer und etwas nach vorn
            for k, amount in enumerate((1.0, 0.55, 0.2)):
                at = end + inward * k
                rows[:4, at, 1] += 9.0 * amount
                rows[:4, at, 2] += 2.0 * amount
        piece.grid(rows[::-1], uvs[:, order][::-1], shade[:, order][::-1])
        for end, turned in ((0, True), (-1, False)):          # Kante am Ende schliessen
            side = np.stack([rows[:5, end], rows[:4:-1][:5, end][:5] if len(rows) >= 10 else rows[-5:, end][::-1]], axis=1)
            look = np.repeat(uvs[:5, order[end]][:, None], 2, axis=1)
            piece.grid(side, look, tuple(np.array(color) * 0.8), flip=turned)
    elif name and top.collar == "crew":                      # rundum der gestrickte Bund aus der Mitte des Bildes, hin und her gespiegelt
        points, shade, v = denser(denser(points, 0), 1, closed=True), denser(denser(shade, 0), 1), denser(v[:, None], 0)[:, 0]
        x = 0.5 + 0.03 * (np.arange(points.shape[1]) % 2 * 2 - 1)
        piece.grid(points[::-1], cell(name, "f", x[None, :], np.repeat(v[::-1, None], len(x), axis=1)), shade[::-1])
    else:
        _wrap(name, x, x, v[::-1], piece, points[::-1], shade[::-1])
    if top.collar == "hood":
        _hood(kit, piece, name, neck_y)


def _hood(kit: PlayerKit, piece: Piece, name: str, neck_y: float) -> None:
    """Heruntergeklappte Kapuze: ein weicher Wulst um den Nacken, hinten dick, vorn schmal."""
    rows, uvs = [], []
    for k in range(25):
        a = math.radians(-222 + k / 24 * 264)                 # vorn offen
        end = 0.15 + 0.85 * min(k, 24 - k, 4) / 4             # die Enden laufen spitz unter den Kragen
        back = max(-math.sin(a), 0.0) ** 1.2
        middle = kit.surface(neck_y + 14 + 14 * back, a, 9 + 9 * back)
        away = np.array([math.cos(a), 0, math.sin(a)])
        thick, tall = (6 + 13 * back) * end, (9 + 21 * back) * end
        ring = [middle + away * math.cos(b) * thick + np.array([0, -math.sin(b) * tall, 0]) for b in np.linspace(0, math.tau, 13)]
        rows.append(ring)
        uvs.append([(0.5 + 0.30 * (k / 12 - 1), 0.14 + 0.09 * math.cos(b)) for b in np.linspace(0, math.tau, 13)])
    uvs = np.array(uvs)
    piece.grid(np.array(rows), cell(name, "b", uvs[..., 0], uvs[..., 1]), caps=(True, True), flip=True)


def _apron(kit: PlayerKit, piece: Piece) -> None:
    """Schürze: Latz vorn, darunter bis unter die Knie, Bänder um Hals und Rücken."""
    piece.zone(_skirt_zone(kit, 600))
    ys = np.concatenate([np.linspace(205, 330, 7), np.linspace(345, 640, 12)])
    v = np.interp(ys, [205, 340, 640], [0.165, 0.40, 0.985])
    share = np.interp(v, [0.165, 0.33, 0.45, 0.985], [0.25, 0.28, 0.36, 0.485])
    reach = np.radians(np.interp(ys, [205, 300, 345, 640], [42, 50, 80, 84]))
    points = []
    for y, turn in zip(ys, reach):
        ring = _skirt_ring(kit, y, 7.0, 0.30) if y > 400 else kit.torso(y, 7.0)
        k = np.linspace(7 - turn / math.tau * 28, 7 + turn / math.tau * 28, 15)
        points.append(np.stack([np.interp(k, np.arange(-14, 43), np.tile(ring[:-1, c], 3)[14:71]) for c in range(3)], axis=1))
    points = np.array(points)
    x = 0.5 + share[:, None] * np.linspace(1, -1, 15)[None, :]
    uvs = cell("baeckerschuerze", "f", x, np.repeat(v[:, None], 15, axis=1))
    piece.grid(points, uvs)
    piece.grid(points - np.array([0, 0, 1.5]), uvs, (0.6, 0.6, 0.6), flip=True)
    band = paint(0.80, 0.70, 0.54)
    piece.zone(kit.torso_zone())
    kit.piece, kit.name = piece, CLOTHES
    part = ms.Part()
    kit.tube(part, [kit.surface(y, math.radians(a), 7) for y, a in ((206, 128), (180, 135), (164, 175), (158, 225), (157, 270), (158, 315),
             (164, 5), (180, 45), (206, 52))], [3.2] * 9, band, 6)
    kit.tube(part, [kit.surface(352, math.radians(a), 6) for a in np.linspace(166, 374, 13)], [3.4] * 13, band, 6)
    for lean in (-1, 1):
        start = kit.surface(352, math.pi * 1.5, 9)
        kit.tube(part, [start, start + (lean * 14, -7, -3), start + (lean * 19, 3, -3), start + (lean * 2, 2, -1)], [2.6] * 4, band, 6)
        kit.tube(part, [start, start + (lean * 7, 24, -3), start + (lean * 11, 50, -2)], [2.8, 2.8, 2.2], band, 6)
    piece.absorb(part)


# ------------------------------------------------------------------------------------------ Hosen und Rock

@dataclass
class Bottom:
    """Hose. waist/crotch: Zeilen im Bild; inner/outer: Rand des Hosenbeins am Schritt und am Saum (ab Mitte)."""
    waist: float = 0.012
    crotch: float = 0.27
    inner: tuple[float, float] = (0.004, 0.11)
    outer: tuple[float, float] = (0.485, 0.43)
    end: float = 777.0
    legs: tuple[tuple[float, float], ...] = ((479, 42), (566, 35), (620, 31), (700, 28), (777, 25))   # halbe Breite in Zeile y
    picture: str = ""                                # Bildausschnitt eines anderen Stücks (leer = eigener)
    picture_end: float = 777.0                       # Zeile, bei der das Bild aufhört
    pockets: bool = False                            # aufgesetzte Taschen am Oberschenkel
    cord: bool = False                               # Kordel am Bund


LONG: dict = {"picture": "wanderhose_lang"}
DENIM: dict = {"picture": "jeans", "crotch": 0.265, "inner": (0.004, 0.105), "outer": (0.485, 0.455)}
SHORTS: dict = {"picture": "wanderhose_kurz", "crotch": 0.52, "inner": (0.004, 0.05), "outer": (0.48, 0.485), "picture_end": 575}
BOTTOMS: dict[str, Bottom] = {
    "wanderhose_lang": Bottom(),
    "jeans": Bottom(crotch=0.265, inner=(0.004, 0.105), outer=(0.485, 0.455), legs=((479, 42), (566, 35), (620, 31), (700, 29), (777, 28))),
    "trainerhose": Bottom(crotch=0.30, inner=(0.004, 0.11), outer=(0.485, 0.46), end=774,
                          legs=((479, 42), (566, 36), (620, 32), (700, 28), (748, 29), (760, 24), (774, 23))),
    "wanderhose_kurz": Bottom(crotch=0.52, inner=(0.004, 0.05), outer=(0.48, 0.485), end=575, picture_end=575, legs=((479, 42), (575, 41))),
    "latzhose": Bottom(waist=0.295, crotch=0.485, inner=(0.004, 0.105), outer=(0.485, 0.47),
                       legs=((479, 43), (566, 38), (620, 34), (700, 31), (777, 29))),
    # Umfärbbare Schnitte: Sie benutzen das Bild eines anderen Stücks, die Farbe kommt im Spiel dazu (GarmentData.dye).
    "cargohose": Bottom(**LONG, pockets=True, legs=((479, 44), (566, 40), (620, 37), (700, 34), (777, 31))),
    "chino": Bottom(**LONG, legs=((479, 41), (566, 32), (620, 28), (700, 24), (777, 21))),
    "leggings": Bottom(picture="trainerhose", crotch=0.30, outer=(0.485, 0.46), end=765,
                       legs=((479, 36), (566, 29), (620, 25), (700, 19), (765, 15))),
    "schlaghose": Bottom(**DENIM, legs=((479, 41), (566, 32), (620, 29), (700, 34), (777, 43))),
    "dreiviertelhose": Bottom(**LONG, end=690, legs=((479, 42), (566, 36), (620, 33), (690, 31))),
    "sportshorts": Bottom(**SHORTS, end=545, cord=True, legs=((479, 43), (545, 45))),
    "badeshorts": Bottom(**SHORTS, end=572, cord=True, legs=((479, 43), (572, 46))),
}
WAIST_Y: float = 396.0
CROTCH_CLEAR: float = 0.014                          # so weit bleibt der Schritt über der Lücke zwischen den Beinen der Vorlage (sonst heller Fleck)
CROTCH_ROWS: float = 58.0                            # über so viele Bildzeilen werden aus der Hüfte zwei runde Beine


def bottoms(kit: PlayerKit) -> list[Piece]:
    pieces = []
    for name, spec in BOTTOMS.items():
        piece = Piece(kit, name, CLOTHES)
        edge = _hips(kit, piece, name, spec)
        for side in (-1, 1):
            _trouser_leg(kit, piece, name, spec, side, edge)
        if name == "latzhose":
            _bib(kit, piece)
        if spec.cord:
            _cord(kit, piece)
        pieces.append(piece)
    return pieces + [_skirt(kit, name, spec) for name, spec in SKIRTS.items()]


def _hips(kit: PlayerKit, piece: Piece, name: str, spec: Bottom) -> np.ndarray:
    """Hose vom Bund bis zum Schritt. Ergibt die unterste Reihe: Dort gehen die Beine ohne Naht weiter."""
    split = float(kit.sheet.split)
    ys = np.linspace(WAIST_Y, split, 9)
    wide = [9.0, 9.0, 3.0] if name == "latzhose" else [-2.5, -2.5, 0.0]      # die Latzhose sitzt über dem Hemd
    points = np.array([kit.torso(y, float(np.interp(y, [WAIST_Y, 422, 462], wide))) for y in ys])
    points = denser(denser(points, 0), 1, closed=True)
    ys = points[:, 0, 1]
    across, _ = _across(points.shape[1] - 1)
    v = np.interp(ys, [WAIST_Y, split], [spec.waist, spec.crotch - CROTCH_CLEAR])
    waist_half = 0.40 if name == "latzhose" or spec.picture_end < 600 else 0.30
    x = 0.5 + np.interp(v, [spec.waist, spec.crotch], [waist_half, spec.outer[0]])[:, None] * across[None, :]
    piece.zone(kit.torso_zone())
    _wrap(spec.picture or name, x, x, v, piece, points, caps=(True, False), finer=False)
    return points[-1]


def _leg_below_crotch(kit: PlayerKit, side: int, split: float) -> Zone:
    """Wie leg_zone, aber am Schritt noch genau wie der Rumpf: Sonst passen Hüfte und Beine dort nicht aufeinander und es bleibt ein Loch."""
    leg, torso = kit.leg_zone(side), kit.torso_zone()

    def shift(p: np.ndarray) -> np.ndarray:
        t = float(np.clip((p[1] - split - 8) / (CROTCH_ROWS - 8), 0, 1))
        t = t * t * (3 - 2 * t)
        return torso.shift(p) * (1 - t) + leg.shift(p) * t
    return Zone(leg.weights, shift)


def _trouser_leg(kit: PlayerKit, piece: Piece, name: str, spec: Bottom, side: int, edge: np.ndarray) -> None:
    """Ein Hosenbein. Es beginnt genau an der Kante der Hüfte (edge) und einem Steg, der zwischen den Beinen von hinten nach vorn
    führt und beiden Beinen gehört. Darunter wird der Querschnitt nach und nach rund. So gibt es im Schritt keinen Saum."""
    split = float(kit.sheet.split)
    quarter = (len(edge) - 1) // 4                           # Ecke 0 = rechts im Bild, quarter = vorn, 3 · quarter = hinten
    order = [quarter - i for i in range(2 * quarter + 1)] if side > 0 else [quarter + i for i in range(2 * quarter + 1)]
    outside = edge[:-1][np.array(order) % (len(edge) - 1)]   # von vorn über die Aussenseite nach hinten
    inside = 12                                              # Abschnitte auf der Innenseite, von hinten nach vorn
    share = np.linspace(0, 1, inside + 1)[1:, None]
    bridge = outside[-1] + (outside[0] - outside[-1]) * share
    bridge[:, 1] += 7 * np.sin(share[:, 0] * math.pi)
    first = np.concatenate([outside, bridge])                # geschlossener Ring: Die letzte Ecke ist wieder die erste
    turn = np.radians(np.concatenate([np.linspace(90, -90, len(outside)), np.linspace(-90, -270, inside + 1)[1:]]))      # 0 = aussen
    low = np.linspace(split + CROTCH_ROWS, spec.end, max(int((spec.end - split - CROTCH_ROWS) / 7), 3))
    ys = np.concatenate([np.linspace(split, split + CROTCH_ROWS, 9)[:-1], low])
    marks = np.array(spec.legs)
    half = np.interp(ys, marks[:, 0], marks[:, 1])
    deep = np.interp(ys, [445, 485, 566, 620, 700, 777], [38, 47, 42, 34, 31, 28]) + np.interp(ys, [566, 700], [0, 1.0]) * (half - 27).clip(0) * 0.6
    if name == "leggings":
        deep = np.minimum(deep, half * 1.12)
    soft = np.clip((ys - split) / CROTCH_ROWS, 0, 1)
    soft = soft * soft * (3 - 2 * soft)

    def ring(y: float, wide: float, thick: float) -> np.ndarray:
        c, s, power = np.cos(turn), np.sin(turn), 2 / 2.15
        return np.stack([side * (kit.leg_center(y) + np.sign(c) * np.abs(c) ** power * wide), np.full_like(c, y),
                         kit.leg_depth(y) + np.sign(s) * np.abs(s) ** power * thick], axis=1)

    points = []
    for y, wide, thick, t in zip(ys, half, deep, soft):
        started = first + np.array([0.0, y - split, 0.0]) * np.where(first[:, 1:2] > split, 1 - t, 1.0)
        points.append(started * (1 - t) + ring(y, wide, thick) * t)
    points = np.array(points)
    if spec.end > 600 and name != "leggings":                # Stauchfalten in der Kniekehle und über dem Schuh
        behind = np.clip(-np.sin(turn), 0, 1)
        for i, y in enumerate(ys):
            fold = 1.1 * math.exp(-((y - 604) / 26) ** 2) * math.sin(y * 0.33) * (0.3 + 0.7 * behind)
            fold = fold + 1.2 * math.exp(-((y - 742) / 24) ** 2) * np.sin(y * 0.40 + 1.2 * np.sin(turn))
            points[i, :, 0] += side * np.cos(turn) * fold
            points[i, :, 2] += np.sin(turn) * fold

    # Bild: f läuft vorn wie hinten von der Innenseite (0) zur Aussenseite (1).
    v = np.interp(ys, [split, split + CROTCH_ROWS, spec.picture_end],
                  [spec.crotch - CROTCH_CLEAR, np.interp(split + CROTCH_ROWS, [split, spec.picture_end], [spec.crotch, 0.985]), 0.985])
    t = np.clip((ys - split) / (spec.picture_end - split), 0, 1)
    if spec.picture_end > 600:                               # im Bild weitet sich der Zwischenraum bis zum Knie
        near = np.interp(t, [0, 0.45, 1], [spec.inner[0], spec.inner[1] * 0.75, spec.inner[1]])
    else:
        near = np.interp(t, [0, 1], spec.inner)
    near, far = near + 0.012, np.interp(t, [0, 1], spec.outer) - 0.008 * soft
    middle = len(outside) // 2                               # Ecke ganz aussen
    below = len(outside) - 1 + inside // 2                   # Ecke ganz innen
    count = len(turn)
    at_split = np.concatenate([np.linspace(0, 1, middle + 1), np.linspace(1, 0, middle + 1)[1:], np.zeros(inside)])
    round_leg = np.abs(np.degrees(turn))                     # 0 = aussen, 180 = innen
    round_leg = 1 - np.minimum(round_leg, 360 - round_leg) / 180
    f = at_split[None, :] * (1 - soft[:, None]) + round_leg[None, :] * soft[:, None]
    away = near[:, None] + f * (far - near)[:, None]
    rows = np.repeat(v[:, None], count, axis=1)
    picture = spec.picture or name
    piece.zone(_leg_below_crotch(kit, side, split))
    looks = {"f": cell(picture, "f", 0.5 + side * away, rows),
             "b": cell(picture, "b" if "b" in CELLS[picture] else "f", 0.5 - side * away, rows)}
    for start, stop, view in ((0, middle, "f"), (middle, below, "b"), (below, count - 1, "f")):
        piece.grid(points[:, start:stop + 1], looks[view][:, start:stop + 1], flip=side > 0)
    inner_ring = np.array([points[-1], ring(spec.end - 14, half[-1] * 0.84, deep[-1] * 0.84)])
    piece.grid(inner_ring, np.full((2, count, 2), WHITE_CELL), INSIDE, flip=side > 0)
    if spec.pockets:
        _thigh_pocket(kit, piece, picture, spec, side)


def _thigh_pocket(kit: PlayerKit, piece: Piece, picture: str, spec: Bottom, side: int) -> None:
    """Aufgesetzte Tasche mit Klappe aussen am Oberschenkel."""
    marks = np.array(spec.legs)
    for top, bottom, reach, lift in ((552.0, 612.0, 40.0, 4.5), (546.0, 566.0, 43.0, 6.5)):
        ys = np.concatenate([[top], np.linspace(top, bottom, 6), [bottom]])
        turns = np.radians(np.concatenate([[reach], np.linspace(reach, -reach, 9), [-reach]]))
        rows = []
        for i, y in enumerate(ys):
            wide = float(np.interp(y, marks[:, 0], marks[:, 1]))
            deep = float(np.interp(y, [485, 566, 620, 700], [47, 42, 34, 31])) + max(wide - 27, 0) * 0.3
            row = []
            for k, a in enumerate(turns):
                out = -0.6 if i in (0, len(ys) - 1) or k in (0, len(turns) - 1) else lift
                row.append((side * (kit.leg_center(y) + math.cos(a) * (wide + out)), y, kit.leg_depth(y) + math.sin(a) * (deep + out)))
            rows.append(row)
        u = np.linspace(0.30, 0.42, len(turns))[None, :].repeat(len(ys), axis=0)
        look = np.linspace(0.62, 0.70, len(ys))[:, None].repeat(len(turns), axis=1)
        piece.grid(np.array(rows), cell(picture, "f", 0.5 + side * u, look), flip=side > 0)


def _cord(kit: PlayerKit, piece: Piece) -> None:
    """Kordel am Bund: zwei Enden, die vorn herunterhängen."""
    kit.name = CLOTHES
    piece.zone(kit.torso_zone())
    part = ms.Part()
    for lean in (-1, 1):
        path = [kit.surface(y, math.radians(90 - lean * a), 2.5) for y, a in ((421, 3), (432, 5), (446, 7), (460, 6))]
        kit.tube(part, path, [1.7, 1.7, 1.7, 2.2], paint(0.90, 0.90, 0.88), 6)
    piece.absorb(part)


@dataclass
class Skirt:
    """Rock. end: Zeile des Saums; flare: so viel weiter wird er; folds: Anzahl Falten; depth: Tiefe der Falten am Saum (Pixel)."""
    end: float = 590.0
    flare: float = 0.50
    folds: int = 11
    depth: float = 5.0
    sharp: float = 0.0                               # 0 = weiche Wellen, 1 = gebügelte Falten


SKIRTS: dict[str, Skirt] = {
    "wanderrock": Skirt(depth=6.5), "faltenrock": Skirt(end=560, flare=0.55, folds=20, depth=8.0, sharp=0.75),
    "jeansrock": Skirt(end=560, flare=0.36, folds=7, depth=2.2), "langer_rock": Skirt(end=705, flare=0.62, folds=13, depth=10.0)}


def _skirt(kit: PlayerKit, name: str, spec: Skirt) -> Piece:
    """Der Stoff liegt an der Hüfte an und fällt darunter in Falten. Die Bewegung kommt im Spiel dazu (add_sway in human.py)."""
    piece = Piece(kit, name, CLOTHES).zone(_skirt_zone(kit, spec.end))
    columns = 28 * 6
    turns = np.linspace(0, math.tau, columns + 1)
    ys = np.concatenate([[WAIST_Y], np.linspace(410, spec.end, max(int((spec.end - 410) / 9), 8))])
    wander = 0.35 * np.sin(turns * 3 + 1.0) + 0.25 * np.sin(turns * 5)      # Falten sind nie ganz gleichmässig
    wave = np.cos(turns * spec.folds + wander * (1 - spec.sharp))
    if spec.sharp > 0:
        saw = 2 * ((turns * spec.folds / math.tau) % 1.0) - 1                # gebügelt: eine Kante, dann flach
        wave = wave * (1 - spec.sharp) + saw * spec.sharp
    rows, shades = [], []
    for y in ys:
        coarse = kit.torso(y, -2) if y < 412 else _skirt_ring(kit, y, 0, spec.flare)
        ring = np.stack([np.interp(np.arange(columns + 1) / 6, np.arange(29), coarse[:, c]) for c in range(3)], axis=1)
        away = ring * np.array([1.0, 0.0, 1.0])
        away /= np.linalg.norm(away, axis=1, keepdims=True)
        fall = float(np.clip((y - 412) / (spec.end - 412), 0, 1))
        rows.append(ring + away * (wave * spec.depth * fall ** 0.8 + spec.depth * 0.5 * fall)[:, None])
        shades.append(1 - 0.16 * fall ** 0.6 * np.clip(-wave, 0, 1))         # in der Tiefe der Falte ist es dunkler
    points, shades = np.array(rows), np.array(shades)[..., None]
    across, _ = _across(columns)
    v = np.interp(ys, [WAIST_Y, spec.end], [0.012, 0.985])
    x = 0.5 + np.interp(v, [0, 1], [0.335, 0.485])[:, None] * across[None, :]
    _wrap("wanderrock", x, x, v, piece, points, shades, caps=(True, False), finer=False)
    half = columns // 2                              # Innenseite: derselbe Stoff von hinten, etwas dunkler
    lining = points[1:] - points[1:] * np.array([1, 0, 1]) * 0.012
    for part, view in ((slice(0, half + 1), "f"), (slice(half, None), "b")):
        look = cell("wanderrock", view if view in CELLS["wanderrock"] else "f", x[1:, part], np.repeat(v[1:, None], half + 1, axis=1))
        piece.grid(lining[:, part], look, (0.62, 0.62, 0.62), flip=True)
    return piece


def tuck_into_boots(kit: PlayerKit):
    """Blend Shape in_boots: Hosenbein unterhalb des Stiefelrands eng an das Bein ziehen."""
    def shift(p: np.ndarray) -> np.ndarray:
        amount = float(np.clip((p[1] - 648) / 24, 0, 1))
        if amount == 0:
            return p
        side = -1 if p[0] < 0 else 1
        x, z = side * kit.leg_center(p[1]), kit.leg_depth(p[1])
        close = 1 - 0.34 * amount
        return np.array([x + (p[0] - x) * close, min(p[1], 760), z + (p[2] - z) * close])
    return shift


def _skirt_ring(kit: PlayerKit, y: float, ease: float, flare: float) -> np.ndarray:
    """Ring eines Rocks: unterhalb der Hüfte (Zeile 410) wird er gleichmässig weiter."""
    ring = kit.torso(410, ease)
    ring[:, [0, 2]] *= 1 + flare * (max(y - 410, 0) / 180) ** 0.8
    ring[:, 1] = y
    return ring


def _skirt_zone(kit: PlayerKit, end: float) -> Zone:
    def weights(point) -> dict[str, float]:
        y = kit.pixel_y(point)
        # Schon oben kräftig an den Beinen, sonst stösst beim Gehen das Knie durch den Stoff.
        hang = 0.97 * float(np.clip((y - kit.hip_y) / (end - kit.hip_y), 0, 1)) ** 0.55
        base = kit.torso_weights(point)
        base = {bone: value * (1 - hang) for bone, value in base.items() if "Leg" not in bone}
        left = float(np.clip(0.5 - point.x / kit.scale / 90, 0, 1))
        total = sum(base.values())
        base = {bone: value / total * (1 - hang) for bone, value in base.items()}
        return {**base, "LeftUpperLeg": hang * left, "RightUpperLeg": hang * (1 - left)}
    return Zone(weights, kit.torso_zone().shift)


def _bib(kit: PlayerKit, piece: Piece) -> None:
    """Latz vorn und hinten, Träger über die Schultern."""
    piece.zone(kit.torso_zone())
    across = np.linspace(1, -1, 13)
    for view, middle, top_y, rows, half, spread in (("f", 7, 222, (0.115, 0.295), (0.28, 0.42), (3.3, 5.6)),
                                                    ("b", 21, 262, (0.13, 0.295), (0.13, 0.42), (1.7, 5.6))):
        ys = np.linspace(top_y, WAIST_Y + 8, 9)
        v = np.interp(ys, [top_y, WAIST_Y], rows)
        points = []
        for y in ys:
            ring = kit.torso(y, float(np.interp(y, [top_y, 380, WAIST_Y + 8], [11, 11, 10])))
            reach = float(np.interp(y, [top_y, WAIST_Y - 40, WAIST_Y], [spread[0], spread[1] * 0.8, spread[1]]))
            k = middle - across * reach if view == "f" else middle - across * reach
            points.append(np.stack([np.interp(k, np.arange(29), ring[:, c]) for c in range(3)], axis=1))
        points = np.array(points)
        x = 0.5 + np.interp(v, rows, half)[:, None] * across[None, :]
        uvs = cell("latzhose", view, x, np.repeat(v[:, None], 13, axis=1))
        piece.grid(points, uvs)
        away = points * np.array([1, 0, 1])
        inside = points - away / np.linalg.norm(away, axis=2, keepdims=True) * 2.5
        piece.grid(inside, uvs, (0.4, 0.4, 0.4), flip=True)
    part = ms.Part()
    kit.name = CLOTHES
    denim = paint(0.22, 0.33, 0.45)
    for side in (-1, 1):
        path = [(226, 90 - side * 34), (200, 90 - side * 40), (176, 90 - side * 52), (165, 90 - side * 84), (167, 90 - side * 112),
                (185, 90 - side * 138), (215, 90 - side * 152), (262, 90 - side * 162)]
        kit.tube(part, [kit.surface(y, math.radians(a), 11) for y, a in path], [4.6] * 8, denim, 6)
        button = kit.surface(230, math.radians(90 - side * 34), 14)
        kit.tube(part, [button, button + (0, 0, 3)], [4.2, 3.6], paint(0.72, 0.62, 0.42), 8)
    piece.absorb(part)


# ------------------------------------------------------------------------------------------ Schuhe

def shoes(kit: PlayerKit) -> list[Piece]:
    pieces = []
    for name, shaft in (("wanderschuhe", 22.0), ("turnschuhe", 21.0), ("gummistiefel", 31.0)):
        piece = Piece(kit, name, CLOTHES)
        info = CELLS[name]["s"]
        scale = 143.0 / info["size"][0]
        high = info["size"][1] * scale
        outline = np.array(info["outline"])
        t = np.concatenate([np.linspace(0, 1 - 80 / high, 6)[:-1] if high > 95 else [], np.linspace(max(1 - 80 / high, 0), 1, 16)])
        rows = np.linspace(0, 1, len(outline))
        left, right = np.interp(t, rows, outline[:, 0]), np.interp(t, rows, outline[:, 1])
        ys = kit.sheet.height - high * (1 - t) - 0.5
        half = np.interp(ys, [831 - high, 770, 795, 815, 831], [shaft, shaft, 25, 30, 31])
        for side in (-1, 1):
            piece.zone(kit.leg_zone(side, 1.06))
            points = []
            for y, a, b, h in zip(ys, left, right, half):
                ring = kit.sole_ring(side, y, -60 + a * 143, -60 + b * 143, h)
                if y < 768:                                   # Schaft folgt dem Bein
                    ring[:, 0] += side * (kit.leg_center(y) - 65)
                points.append(ring)
            points = np.array(points)
            x = np.clip((points[..., 2] + 60) / 143, 0, 1)
            middle = ((left + right) / 2)[:, None]
            # Vorn zeigt das Seitenbild nur eine Kante: Dort läuft die Textur ein Stück um die Schuhspitze, sonst gäbe es Schlieren.
            turn = np.abs(np.linspace(0, math.tau, 19) - math.pi / 2)
            tip = np.clip(1 - np.minimum(turn, math.tau - turn) / math.radians(70), 0, 1) ** 1.3
            x = x - np.where(t[:, None] > 0.45, 0.15, 0.05) * tip[None, :]
            v = np.repeat(np.clip(t, 0.012, 0.985)[:, None], 19, axis=1)
            points_fine = denser(denser(points, 0), 1, closed=True)
            uvs = cell(name, "s", denser(denser((middle + (x - middle) * 0.95)[..., None], 0), 1)[..., 0], denser(denser(v[..., None], 0), 1)[..., 0])
            piece.grid(points_fine, uvs, caps=(False, True))
            inner = np.array([points[0], points[0] * np.array([1, 1, 1])])
            inner[1] = points[0].mean(axis=0) + (points[0] - points[0].mean(axis=0)) * 0.8
            inner[1, :, 1] += 10
            piece.grid(inner, np.full((2, 19, 2), WHITE_CELL), INSIDE, caps=(False, True), flip=True)
        pieces.append(piece)
    pieces.append(_sandals(kit))
    return pieces


def _sandals(kit: PlayerKit) -> Piece:
    piece = Piece(kit, "sandalen", CLOTHES)
    olive, sole = paint(0.36, 0.42, 0.22), paint(0.24, 0.24, 0.23)
    for side in (-1, 1):
        piece.zone(kit.leg_zone(side, 1.05))
        rows = [(817, -53, 74, 28), (818, -55, 77, 30), (826, -55, 78, 30.5), (831, -53, 76, 29)]
        rings = np.array([kit.sole_ring(side, *row) for row in rows])
        piece.grid(rings, np.full((4, 19, 2), WHITE_CELL), sole, caps=(True, True))
        for z, lean, wide in ((45, 0, 6.5), (17, -14, 5.5), (-14, -6, 5.0)):       # Riemen liegen auf dem Fuss auf
            turns = np.linspace(-0.05, math.pi + 0.05, 41)
            slots = z + lean * np.sin(np.clip(turns, 0, math.pi))
            line = np.array([_on_foot(a, slot) for a, slot in zip(turns, slots)])
            strap, look = _strap(kit, side, line, np.array([0, 0, 1.0]), wide)
            piece.grid(strap, look, olive, flip=_points_inward(kit, strap))
        heel = []
        for a in np.linspace(math.pi * 0.98, math.pi * 2.02, 21):
            ray = np.array([0, 789, -24]) + np.arange(4, 40, 0.25)[:, None] * np.array([math.cos(a), 0, math.sin(a)])
            heel.append(ray[int(np.argmax(sculpt.foot_field(ray) > 0))])
        strap, look = _strap(kit, side, np.array(heel), np.array([0, 1.0, 0]), 5.0)
        piece.grid(strap, look, olive, flip=_points_inward(kit, strap))
    return piece


def _on_foot(turn: float, z: float) -> np.ndarray:
    """Oberfläche des Fusses im Schnitt bei z, vom Sohlenrand (0) über den Spann zum anderen Rand (π)."""
    ray = np.array([0, 820.0, z]) + np.arange(6, 70, 0.25)[:, None] * np.array([math.cos(turn), -math.sin(turn), 0])
    return ray[int(np.argmax(sculpt.foot_field(ray) > 0))]


def _strap(kit: PlayerKit, side: int, line: np.ndarray, across: np.ndarray, wide: float) -> tuple[np.ndarray, np.ndarray]:
    """Flacher Riemen mit gewölbter Oberseite entlang einer Linie auf dem Fuss."""
    for _ in range(1):
        line[1:-1] = line[1:-1] * 0.5 + (line[:-2] + line[2:]) * 0.25
    along = np.gradient(line, axis=0)
    out = np.cross(along, across)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    out *= np.sign((out * (line - line.mean(axis=0))).sum(axis=1).mean())
    rows = np.stack([line + across * wide * u + out * lift for u, lift in ((-1, -1.5), (-1, 1.8), (-0.8, 2.9), (0, 3.3), (0.8, 2.9), (1, 1.8), (1, -1.5))], axis=1)
    rows[..., 0] = side * (rows[..., 0] + np.interp(rows[..., 1], [760, 831], [65, 71]) + 5 * np.clip(rows[..., 2] / 80, 0, 1))
    return rows, np.full((*rows.shape[:2], 2), WHITE_CELL)


# ------------------------------------------------------------------------------------------ Hüte

def hats(kit: PlayerKit) -> list[Piece]:
    return [_cap(kit), _brim_hat(kit, "sonnenhut", 9, (0.02, 0.50), (0.56, 0.93), 23, 19, tall=-6),
            _brim_hat(kit, "regenhut", 9, (0.01, 0.31), (0.36, 0.50), 25, 21, tall=-3),
            _brim_hat(kit, "pfadihut_breit", 9, (0.01, 0.38), (0.395, 0.455), 44, -1, tall=17), _beanie(kit), _headband(kit)]


def _dome(kit: PlayerKit, piece: Piece, name: str, rows: np.ndarray, front: float, back: float, lift, v: tuple[float, float],
          half: float = 0.49, sides: int = 32) -> np.ndarray:
    """Kuppel auf dem Kopf vom Scheitel (0) bis front/back (Wege wie in player_shape.scalp)."""
    angles = np.linspace(0, math.tau, sides + 1)
    points = np.zeros((len(rows), sides + 1, 3))
    for i, t in enumerate(rows):
        for k, a in enumerate(angles):
            end = back + (front - back) * (0.5 + 0.5 * math.sin(a))
            points[i, k] = ps.scalp(math.degrees(a), max(t, 0.02) * end, lift(t, a))
    across, _ = _across(sides)
    ys = v[0] + (v[1] - v[0]) * rows
    wide = half * np.sqrt(np.clip(1 - (1 - rows) ** 2, 0.02, 1))
    x = 0.5 + wide[:, None] * across[None, :]
    _wrap(name, x, x, ys, piece, points)
    return points


def _cap(kit: PlayerKit) -> Piece:
    piece = Piece(kit, "cap", CLOTHES).zone(kit.head_zone())
    edge = _dome(kit, piece, "cap", np.linspace(0, 1, 11), 0.90, 1.22, lambda t, a: 7.0 + 2.5 * math.sin(t * math.pi), (0.03, 0.70))
    piece.grid(np.array([edge[-1], edge[-1] * np.array([0.94, 1, 0.94]) - (0, 5, 0)]), np.full((2, 33, 2), WHITE_CELL), INSIDE)
    angles = np.radians(np.linspace(14, 166, 17))
    points, uvs = [], []
    for t in np.linspace(0, 1, 7):
        row = []
        for a in angles:
            start = ps.scalp(math.degrees(a), 1.06 - 0.16 * (0.5 + 0.5 * math.sin(a)) - 0.02, 6.5)
            out = 40 * math.sin(a) ** 0.8 * t
            tucked = np.array([0, -9.0, -1.0]) if t == 0 else 0.0   # der Ansatz steckt in der Mütze
            row.append(start + (0, 3 + 9 * t ** 1.4 + 7 * math.cos(a) ** 2 * t, out) + tucked)
        points.append(row)
        uvs.append(np.stack([0.5 + 0.47 * np.cos(angles) * (0.94 + 0.06 * t), 0.735 + 0.20 * t + 0.03 * np.cos(angles) ** 2], axis=1))
    points, uvs = np.array(points), np.array(uvs)
    look = cell("cap", "f", uvs[..., 0], uvs[..., 1])
    piece.grid(points, look, flip=False)
    piece.grid(points + (0, 2.2, 0), look, (0.45, 0.45, 0.45), flip=True)
    return piece


def _brim_hat(kit: PlayerKit, name: str, lift: float, crown: tuple[float, float], brim: tuple[float, float], reach: float,
              drop: float, tall: float = 0.0) -> Piece:
    piece = Piece(kit, name, CLOTHES).zone(kit.head_zone())

    def height(t: float, a: float) -> float:
        dent = -9 * math.exp(-(t / 0.22) ** 2) if tall > 0 else 0.0
        return lift + tall * (1 - t) ** 0.7 + dent

    edge = _dome(kit, piece, name, np.linspace(0, 1, 11), 0.88, 1.08, height, crown)[-1]
    away = edge * np.array([1, 0, 1])
    away /= np.linalg.norm(away, axis=1, keepdims=True)
    curl = 7 * np.abs(away[:, 0]) ** 2 if tall > 0 else np.zeros(33)      # breite Krempe ist seitlich leicht hochgebogen
    rows = [edge + away * reach * t + np.stack([np.zeros(33), drop * t ** 0.8 - curl * t ** 2, np.zeros(33)], axis=1)
            for t in (0.0, 0.25, 0.5, 0.75, 1.0)]
    points = np.array(rows)
    across, _ = _across(32)
    v = np.linspace(brim[0], brim[1], 5)
    x = 0.5 + np.linspace(0.36, 0.48, 5)[:, None] * across[None, :]
    _wrap(name, x, x, v, piece, points)
    under = points + (0, 2.5, 0)
    piece.grid(under, cell(name, "b", x, np.repeat(v[:, None], 33, axis=1)), (0.5, 0.5, 0.5), flip=True)
    piece.grid(np.array([points[-1], under[-1]]), cell(name, "b", x[-1:].repeat(2, axis=0), np.full((2, 33), brim[1])))
    return piece


def _beanie(kit: PlayerKit) -> Piece:
    piece = Piece(kit, "wollmuetze", CLOTHES).zone(kit.head_zone())
    _dome(kit, piece, "wollmuetze", np.linspace(0, 1, 11), 0.84, 1.08, lambda t, a: 9.0 + 9 * (1 - t) ** 1.5, (0.01, 0.64))
    rows = []
    for t, lift in ((0.0, 8), (0.06, 12.5), (0.5, 13), (0.94, 12.5), (1.0, 9), (0.9, 5)):
        rows.append([ps.scalp(a, 0.72 + 0.21 * t + (0.24 + 0.05 * t) * (0.5 - 0.5 * math.sin(math.radians(a))), lift)
                     for a in np.linspace(0, 360, 33)])
    across, _ = _across(32)
    v = np.array([0.66, 0.68, 0.80, 0.94, 0.97, 0.97])
    x = 0.5 + 0.47 * across[None, :].repeat(6, axis=0)
    _wrap("wollmuetze", x, x, v, piece, np.array(rows))
    return piece


def _headband(kit: PlayerKit) -> Piece:
    piece = Piece(kit, "stirnband", CLOTHES).zone(kit.head_zone())
    rows = []
    for t, lift in ((0.0, 5), (0.05, 9), (0.5, 10), (0.95, 9), (1.0, 5)):
        rows.append([ps.scalp(a, 0.62 + 0.24 * t + (0.14 + 0.10 * t) * (0.5 - 0.5 * math.sin(math.radians(a))), lift)
                     for a in np.linspace(0, 360, 33)])
    across, _ = _across(32)
    x = 0.5 + 0.46 * across[None, :].repeat(5, axis=0)
    _wrap("stirnband", x, x, np.array([0.08, 0.12, 0.38, 0.62, 0.66]), piece, np.array(rows))
    return piece


# ------------------------------------------------------------------------------------------ Rucksäcke

def backpacks(kit: PlayerKit) -> list[Piece]:
    pieces = []
    kit.name = CLOTHES
    for name, top, high, wide, deep in (("rucksack_klein", 172, 165, 52, 44), ("rucksack_mittel", 165, 195, 59, 54),
                                        ("rucksack_gross", 128, 262, 62, 66)):
        zone = kit.torso_zone(lambda p: {"Chest": 1.0})

        def shift(p: np.ndarray) -> np.ndarray:              # bei kräftiger Statur rückt der Sack nur nach hinten
            return p + np.array([0, 0, -8.0])
        piece = Piece(kit, name, CLOTHES).zone(Zone(zone.weights, shift))
        near = -(float(np.abs(kit.torso(250)[21, 2])) + 9)
        t = np.array([0, 0.012, 0.04, 0.10, 0.2, 0.35, 0.5, 0.65, 0.8, 0.9, 0.96, 0.99, 1.0])
        size = np.interp(t, [0, 0.012, 0.04, 0.10, 0.2, 0.9, 0.96, 0.99, 1.0], [0.45, 0.66, 0.84, 0.95, 1, 1, 0.97, 0.90, 0.80])
        thick = np.interp(t, [0, 0.04, 0.12, 0.45, 0.6, 0.9, 1.0], [0.45, 0.72, 0.85, 0.92, 1.0, 1.0, 0.86])
        rings = np.array([kit.ring(top + high * a, 0, wide * s, 0.0001, deep * d, 28, 2.0, 3.2) + (0, 0, near)
                          for a, s, d in zip(t, size, thick)])
        rings[:, 1:14, 2] = near + 1.0
        outline = np.array(CELLS[name]["f"]["outline"])
        y = np.repeat(np.clip(t, 0.01, 0.99)[:, None], 29, axis=1)
        x = 0.5 - rings[..., 0] / wide * 0.46
        back, side_view = cell(name, "f", x, y), cell(name, "s", np.clip((rings[..., 2] - near) / deep + 1, 0, 1) * 0.55 + 0.04, y)
        piece.grid(rings[:, 0:15], np.full((13, 15, 2), WHITE_CELL), STRAP)
        for a, b, look in ((14, 17, side_view), (17, 25, back), (25, 28, side_view)):
            piece.grid(rings[:, a:b + 1], look[:, a:b + 1])
        piece.grid(rings[[0, 0]] * 1.0, back[[0, 0]], caps=(True, False))
        piece.grid(rings[[-1, -1]] * 1.0, back[[-1, -1]], caps=(False, True))
        piece.zone(zone)
        part = ms.Part()
        for side in (-1, 1):
            path = [(196, -50), (174, -40), (165, 0), (170, 38), (192, 56), (232, 56), (276, 36), (302, 6), (316, -34)]
            kit.tube(part, [kit.surface(y_, math.radians(90 - side * (90 - a)), 9) for y_, a in path], [5.0] * 9, STRAP, 6)
        kit.tube(part, [(-10, top + 4, near - 8), (-7, top - 10, near - 9), (7, top - 10, near - 9), (10, top + 4, near - 8)], [2.8] * 4, STRAP, 6)
        piece.absorb(part)
        pieces.append(piece)
    return pieces


# ------------------------------------------------------------------------------------------ Halstuch und Kleinigkeiten

def neckerchief(kit: PlayerKit, material: str) -> list[Piece]:
    """Gerolltes Halstuch mit Wickelfalten, Freundschaftsknoten (scarf_knot.py), zwei Zipfeln und Dreieck im Rücken.
    Das Tuch färbt die Abteilung (NeckerchiefPainter). Die UV zeigen auf das ausgebreitete, dreieckige Tuch (scripts/guilds/tie_pattern.gd):
    Die Rolle zeigt die Streifen der Kante als Spirale, die Zipfel sind die beiden Enden, das Dreieck im Rücken ist die Spitze."""

    def on_cloth(x: np.ndarray, y: np.ndarray) -> np.ndarray:
        """x: −1 bis 1 entlang der langen Kante, y: 0 bis 1 zur Spitze. Knapp innerhalb der Kante bleiben."""
        x, y = np.broadcast_arrays(np.asarray(x, dtype=float), np.asarray(y, dtype=float))
        if material != SCARF:                                    # Dorfleute: einfarbig
            return np.zeros((*x.shape, 2))
        return np.stack([(x + 1) / 2, 1 - np.clip(y, 0.004, 0.996)], axis=-1)

    cloth = Piece(kit, "Neckerchief", material).zone(kit.torso_zone())
    top, drop, count, sides = float(kit.torso_ys[0]) + 12, 34.0, 73, 14
    turns = math.pi / 2 + np.linspace(0, math.tau, count)
    front = np.maximum(np.sin(turns), 0) ** 2.5
    middle = np.array([kit.surface(top + drop * f, a, 9.0) for a, f in zip(turns, front)])
    along = np.gradient(middle, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    rows = []
    for k in range(count):
        out = middle[k] * np.array([1.0, 0.0, 1.0])
        out = out - along[k] * (out @ along[k])
        out /= np.linalg.norm(out)
        up = np.cross(along[k], out)
        radius, row = 7.2 - 2.4 * front[k], []
        for b in np.linspace(0, math.tau, sides + 1):
            twist = b * 3 + k / count * math.tau * 9               # Tuchlagen laufen schräg um die Rolle
            size = radius * (1 + 0.13 * abs(math.sin(twist / 2)) ** 0.6 - 0.07 + 0.03 * math.sin(k * 0.9 + b))
            row.append(middle[k] + (out * math.cos(b) + up * math.sin(b)) * size)
        rows.append(row)
    rows = np.array(rows)
    place, around = np.linspace(-0.70, 0.70, count)[:, None], np.linspace(0, 1, sides + 1)[None, :]
    lap = np.abs(((around + np.linspace(0, 7, count)[:, None]) % 1.0) * 2 - 1)      # 0 = Kante des Tuchs, 1 = eine Lage weiter innen
    cloth.grid(rows, on_cloth(place, 1 - np.abs(place) - lap * 0.42), flip=_points_inward(kit, rows))

    knot = kit.surface(top + drop + 6, math.pi / 2, 11.0)
    for end, (rows, shade) in zip((-1, 1), scarf_knot.strands(middle - knot, 6, 20, 0.45)):
        rows = rows + knot
        x = end * np.linspace(0.72, 0.84, rows.shape[0])[:, None]
        wide = np.abs(np.linspace(-1, 1, rows.shape[1]))[None, :]
        cloth.grid(rows, on_cloth(x, (1 - np.abs(x)) * (1 - wide)), shade, caps=(True, True), flip=_points_inward(kit, rows))
    for lean in (-1, 1):                                        # Zipfel: aussen Saum, dazwischen Längsfalten
        rows = []
        for down in np.linspace(0, 82, 16):
            y = knot[1] + scarf_knot.END[1] + down
            wide = float(np.interp(down, [0, 8, 24, 48, 64, 78, 82], [5.2, 7.0, 11.5, 14.0, 9.5, 2.2, 0.8]))
            deep = float(np.interp(down, [0, 12, 50, 82], [4.0, 3.6, 2.6, 0.9]))
            base = float(kit.surface(y, math.pi / 2, 7.5)[2])
            x0 = knot[0] + lean * (scarf_knot.END[0] + down * 0.12) + 0.8 * math.sin(down * 0.09 + lean)
            row = []
            for b in np.linspace(0, math.tau, 29):
                c, d = math.cos(b), math.sin(b)
                fold = 1.25 * math.sin(c * 7.5 + lean + down * 0.02) * float(np.interp(down, [0, 20, 82], [1.2, 1.0, 0.15])) * (1 - abs(c) ** 6)
                hem = 0.7 * math.exp(-((abs(c) - 0.86) / 0.07) ** 2) * float(np.interp(down, [15, 30], [0, 1]))
                row.append((x0 + c * wide, y + 1.5 * math.sin(c * 3), base + (d * (deep + hem) + fold if d >= 0 else d * 1.0)))
            rows.append(row)
        rows = np.array(rows)
        x = lean * np.linspace(0.84, 0.995, len(rows))[:, None]
        half = (1 + lean * np.cos(np.linspace(0, math.tau, rows.shape[1])))[None, :] / 2      # aussen die Kante mit den Streifen
        cloth.grid(rows, on_cloth(x, (1 - np.abs(x)) * half), caps=(True, True))

    for lift, inside in ((0.0, False), (-1.6, True)):            # Dreieck auf dem Rücken mit Faltenwurf
        rows = []
        for r in np.linspace(0, 5, 14):
            spread = 0.95 * (1 - r / 5) + 0.02
            row = []
            for u in np.linspace(-1, 1, 21):
                wave = 1.0 * math.sin(u * 8 + r * 1.5) * float(np.interp(r, [0, 1, 4, 5], [1.0, 0.8, 0.5, 0.1])) + 0.6 * math.exp(-((abs(u) - 0.93) / 0.05) ** 2)
                row.append(kit.surface(top + 2 + r * 17, math.pi * 1.5 + u * spread, 11.5 + lift + wave))
            rows.append(row)
        rows = np.array(rows)
        y = np.linspace(0.22, 1.0, len(rows))[:, None]
        cloth.grid(rows, on_cloth(-(1 - y) * np.linspace(-1, 1, rows.shape[1])[None, :], y), flip=inside)
    return [cloth]


def _points_inward(kit: PlayerKit, rows: np.ndarray) -> bool:
    """Ob die Flächen eines Schlauchs nach innen zeigen würden."""
    a, b, d = (np.array(kit.point(*rows[c])) for c in ((0, 0), (0, 1), (1, 0)))
    away = a - np.array(kit.point(*rows[0, :-1].mean(axis=0)))
    return float(np.cross(b - a, d - a) @ away) < 0


def accessories(kit: PlayerKit) -> list[Piece]:
    kit.name = CLOTHES
    binoculars = Piece(kit, "fernglas", CLOTHES).zone(kit.torso_zone())
    kit.extra_lift = 4.0
    binoculars.absorb(gear.binoculars(300)(kit)[0][0])
    kit.extra_lift = 0.0
    return [*(piece for name, spec in GLASSES.items() for piece in _glasses(kit, name, spec)), _watch(kit), _bracelet(kit), binoculars]


@dataclass
class Glasses:
    """Brille. half: halbe Breite und Höhe eines Glases; corner: 1 = rund, 0.3 = eckig; lift: äussere obere Ecke höher (Katzenauge);
    drop: unten aussen länger (Pilotenbrille); rim: Dicke des Rands."""
    color: ms.Color
    half: tuple[float, float] = (13.0, 9.5)
    corner: float = 0.6
    lift: float = 0.0
    drop: float = 0.0
    rim: float = 1.35
    middle: float = 18.5
    bridges: int = 1


GLASSES: dict[str, Glasses] = {
    "brille": Glasses(paint(0.26, 0.15, 0.10)), "sonnenbrille": Glasses(paint(0.10, 0.10, 0.11)),
    "brille_rund": Glasses(paint(0.62, 0.50, 0.26), (11.8, 11.8), 1.0, rim=0.95), "brille_eckig": Glasses(paint(0.07, 0.07, 0.08), (14.2, 9.6), 0.34, rim=1.75),
    "brille_pilot": Glasses(paint(0.70, 0.71, 0.73), (13.8, 11.0), 0.72, drop=3.6, rim=0.85, bridges=2),
    "brille_katzenauge": Glasses(paint(0.45, 0.10, 0.14), (13.6, 9.0), 0.62, lift=5.2, rim=1.55),
    "brille_sport": Glasses(paint(0.85, 0.32, 0.08), (17.0, 8.6), 0.55, lift=2.0, rim=1.2, middle=18.0)}


def _glasses(kit: PlayerKit, name: str, spec: Glasses) -> list[Piece]:
    """Gestell und Gläser als zwei Netze: Die Gläser sind durchsichtig und bekommen ihre Farbe im Spiel (player_lens.gdshader)."""
    frame, glass = Piece(kit, name, CLOTHES).zone(kit.head_zone()), Piece(kit, name + "_glas", LENS).zone(kit.head_zone())
    part, panes = ms.Part(), ms.Part()
    front, eye, (wide, high) = 55.0, ps.EYE_Y + 1, spec.half
    for side in (-1, 1):
        rim = []
        for k in range(33):
            a = k / 32 * math.tau
            c, s = math.cos(a), math.sin(a)                  # c > 0 = aussen, s > 0 = oben
            u, v = math.copysign(abs(c) ** spec.corner, c), math.copysign(abs(s) ** spec.corner, s)
            x = side * (spec.middle + u * wide)
            y = eye - v * high - spec.lift * max(u, 0) ** 2 * max(v + 0.3, 0) + spec.drop * max(-v, 0) * (0.65 + 0.35 * u)
            rim.append((x, y, front - 0.011 * x * x))
        kit.tube(part, rim, [spec.rim] * 33, spec.color, 6)
        middle = (side * spec.middle, eye + spec.drop * 0.3, front - 0.011 * spec.middle ** 2 + 1.6)      # leicht gewölbt
        for k in range(32):
            corners = [kit.point(*p) for p in (middle, rim[k], rim[k + 1])]
            looks = [(0.5, 0.5), *((0.5 + 0.5 * math.cos(j / 32 * math.tau), 0.5 + 0.5 * math.sin(j / 32 * math.tau)) for j in (k, k + 1))]
            if side < 0:
                corners, looks = corners[::-1], looks[::-1]
            panes.face(corners, looks, LENS, ms.WHITE)
        outer = spec.middle + wide + 0.5
        high_at = eye - 3 - spec.lift
        kit.tube(part, [(side * outer, high_at, front - 0.011 * outer ** 2), (side * 42, eye - 3 - spec.lift * 0.4, 26), (side * 45.5, eye - 2, -2),
                        (side * 45, eye + 8, -14)], [max(spec.rim, 1.1)] * 4, spec.color, 6)
    inner = spec.middle - wide
    for number in range(spec.bridges):
        y = eye - 2 - number * 5.5
        kit.tube(part, [(-inner, y, front), (0, y - 2, front + 2.5), (inner, y, front)], [spec.rim] * 3, spec.color, 6)
    frame.absorb(part)
    glass.absorb(panes)
    return [frame, glass]


# ------------------------------------------------------------------------------------------ Gürtel

def _lily() -> list[list[Point]]:
    """Umriss einer einfachen Lilie (−1 bis 1, y nach oben): eigene Zeichnung, kein Zeichen eines Verbands."""
    middle = [(0, 1.0), (0.15, 0.72), (0.24, 0.45), (0.20, 0.15), (0.10, -0.12), (-0.10, -0.12), (-0.20, 0.15), (-0.24, 0.45), (-0.15, 0.72)]
    leaf = [(0.16, -0.12), (0.28, 0.12), (0.40, 0.40), (0.58, 0.55), (0.78, 0.50), (0.86, 0.30), (0.78, 0.12), (0.66, 0.10), (0.66, 0.26), (0.56, 0.28),
            (0.46, 0.08), (0.40, -0.12)]
    band = [(-0.48, -0.18), (0.48, -0.18), (0.48, -0.32), (-0.48, -0.32)]
    foot = [(-0.12, -0.38), (0.12, -0.38), (0.10, -0.70), (0, -0.95), (-0.10, -0.70)]
    toe = [(0.18, -0.38), (0.34, -0.38), (0.52, -0.66), (0.40, -0.76), (0.26, -0.62)]
    return [middle, leaf, [(-x, y) for x, y in leaf][::-1], band, foot, toe, [(-x, y) for x, y in toe][::-1]]


def _clover() -> list[list[Point]]:
    """Dreiblättriges Kleeblatt mit herzförmigen Blättern und Stiel."""
    shapes = []
    for turn in (90, 210, 330):
        a = math.radians(turn)
        heart = [(0, 0), (0.16, 0.24), (0.34, 0.46), (0.36, 0.66), (0.24, 0.80), (0.08, 0.80), (0, 0.70), (-0.08, 0.80), (-0.24, 0.80), (-0.36, 0.66), (-0.34, 0.46), (-0.16, 0.24)]
        shapes.append([(y * math.cos(a) + x * math.sin(a), y * math.sin(a) - x * math.cos(a) + 0.12) for x, y in heart][::-1])
    return shapes + [[(-0.05, 0.05), (0.05, 0.05), (0.16, -0.50), (0.26, -0.86), (0.12, -0.90), (0.03, -0.55)]]


BELTS: dict[str, tuple[ms.Color, list[list[Point]]]] = {
    "guertel_lilie": (paint(0.36, 0.22, 0.13), _lily()), "guertel_kleeblatt": (paint(0.20, 0.13, 0.09), _clover())}
BELT_Y: float = 413.0                                # deckt den Saum des Hemds: So sieht es aus, als stecke es in der Hose


def belts(kit: PlayerKit) -> list[Piece]:
    pieces = []
    brass, dark = paint(0.78, 0.62, 0.30), paint(0.30, 0.22, 0.12)
    for name, (leather, emblem) in BELTS.items():
        piece = Piece(kit, name, CLOTHES).zone(kit.torso_zone())
        rows = []
        for y, lift in ((-7.6, 4.5), (-7.6, 7.2), (-6.2, 8.2), (6.2, 8.2), (7.6, 7.2), (7.6, 4.5)):
            rows.append(denser(kit.torso(BELT_Y, lift + 1.5)[None], 1, closed=True)[0] + np.array([0, y, 0]))
        rows = np.array(rows)
        piece.grid(rows, np.full((*rows.shape[:2], 2), WHITE_CELL), leather)
        front = float(kit.torso(BELT_Y, 10.5)[7, 2])

        def place(x: float, y: float, out: float) -> tuple[float, float, float]:
            return x, BELT_Y - y, front + out - 0.006 * x * x

        def plate(outline: list[Point], size: float, back: float, face: float, color: ms.Color) -> None:
            part = ms.Part()
            ring = [(x * size, y * size) for x, y in outline]
            part.face([kit.point(*place(x, y, face)) for x, y in reversed(ring)], [WHITE_CELL] * len(ring), CLOTHES, color)
            for (x0, y0), (x1, y1) in zip(ring, ring[1:] + ring[:1]):
                part.face([kit.point(*place(*p)) for p in ((x0, y0, face), (x1, y1, face), (x1, y1, back), (x0, y0, back))], [WHITE_CELL] * 4,
                          CLOTHES, tuple(c * 0.8 for c in color))
            piece.absorb(part)

        round_plate = [(math.cos(a), math.sin(a)) for a in np.linspace(0, math.tau, 28, endpoint=False)]
        plate(round_plate, 13.0, -2.0, 1.6, brass)
        plate(round_plate, 11.2, 1.2, 1.9, dark)
        for outline in emblem:
            plate(outline, 9.4, 1.6, 3.0, brass)
        pieces.append(piece)
    return pieces


def _band(kit: PlayerKit, piece: Piece, side: int, s: tuple[float, float], radius: float, uvs) -> None:
    rows = [(s[0], radius - 2.5), (s[0] + 0.004, radius), (s[1] - 0.004, radius), (s[1], radius - 2.5)]
    piece.zone(kit.arm_zone(side, 1.12))
    piece.grid(np.array([kit.arm_ring(side, a, r, 16) for a, r in rows]), uvs)


def _watch(kit: PlayerKit) -> Piece:
    """Armbanduhr am linken Handgelenk, Zifferblatt nach aussen."""
    piece = Piece(kit, "uhr", CLOTHES)
    t = np.linspace(0, 1, 17)[None, :].repeat(4, axis=0)
    _band(kit, piece, 1, (0.965, 1.015), 12.6, cell("uhr", "f", 0.5 + 0.12 * np.array([-1, -1, 1, 1])[:, None], 0.80 + 0.18 * np.abs(1 - 2 * t)))
    along, across = kit.joints["LeftAlong"], kit.joints["LeftAcross"]
    middle = kit.joints["LeftShoulder"] + along * kit.length[1] * 0.99
    rings, look = [], []
    for out, size, share in ((11, 9.5, 0.47), (15.5, 9.5, 0.47), (16.2, 8.4, 0.42), (16.2, 0.1, 0.0)):
        ring = []
        for k in range(17):
            a = k / 16 * math.tau
            flat = middle + across * out + along * math.sin(a) * size
            ring.append((flat[0], flat[1], math.cos(a) * size))
            look.append((0.5 - math.cos(a) * share, 0.5 + math.sin(a) * share * 310 / 689))
        rings.append(ring)
    look = np.array(look).reshape(4, 17, 2)
    piece.grid(np.array(rings), cell("uhr", "f", look[..., 0], look[..., 1]), flip=True)
    return piece


def _bracelet(kit: PlayerKit) -> Piece:
    """Geflochtenes Armband am rechten Handgelenk."""
    piece = Piece(kit, "armband_geflochten", CLOTHES)
    t = np.abs(1 - 2 * np.linspace(0, 1, 17))[None, :].repeat(4, axis=0)
    y = np.array([0.52, 0.56, 0.90, 0.94])[:, None].repeat(17, axis=1)
    _band(kit, piece, -1, (0.965, 1.010), 12.8, cell("armband_geflochten", "f", 0.28 + 0.44 * t, y))
    return piece
