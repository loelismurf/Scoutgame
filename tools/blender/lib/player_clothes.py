# Kleider der Spielfigur (läuft IN Blender). Jedes Stück ist eine Hülle um den Körper aus player_kit.py. Seine Textur
# kommt direkt aus dem Konzeptbild: die vordere Hälfte zeigt die Ansicht von vorn, die hintere die von hinten.
#
# Masse in den Tabellen: Anteile des Bildausschnitts (x ab Mitte, y von oben) bzw. Bildpixel des Körpers.

import math
from dataclasses import dataclass

import model_shapes as ms
import numpy as np
import person_gear as gear
import player_shape as ps
from house_shapes import paint
from player_kit import CELLS, CLOTHES, WHITE_CELL, WRIST_FREE, Piece, PlayerKit, Zone, cell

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
    "tshirt": Top(neck=0.08, armpit=0.43, half=(0.285, 0.31), ease=1.0, collar="crew", collar_at=(0.05, 0.09), **SHORT),
    "tshirt_lager": Top(neck=0.08, armpit=0.43, half=(0.285, 0.31), ease=1.0, collar="crew", collar_at=(0.05, 0.09), **SHORT),
    "pulli_strick": Top(neck=0.09, half=(0.285, 0.29), ease=6.0, hem=414, collar="crew", collar_at=(0.04, 0.11), cuff=15),
    "faserpelz": Top(neck=0.17, armpit=0.46, half=(0.27, 0.27), ease=7.0, hem=424, collar="stand", collar_at=(0.03, 0.15), cuff=16),
    "regenjacke": Top(neck=0.235, armpit=0.50, half=(0.265, 0.29), sleeve=((0.31, 0.32), (0.39, 0.62), (0.425, 0.92)),
                      ease=8.0, hem=436, collar="hood", collar_at=(0.13, 0.22), cuff=17),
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
          color: ms.Color | np.ndarray = ms.WHITE, caps: tuple[bool, bool] = (False, False), split: bool = True) -> None:
    """Hülle in zwei Hälften: vorn aus der Ansicht f, hinten aus b. Ohne Namen: einfarbig."""
    half = (points.shape[1] - 1) // 2
    for part, view, x in ((slice(0, half + 1), "f", x_front), (slice(half, None), "b", x_back)):
        if not name:
            uvs = np.full((*points[:, part].shape[:2], 2), WHITE_CELL)
        else:
            uvs = cell(name, view if view in CELLS[name] else "f", x[:, part], np.repeat(y[:, None], half + 1, axis=1))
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


def _shirt(kit: PlayerKit, piece: Piece, name: str, top: Top, color: ms.Color = ms.WHITE) -> None:
    neck_y, armpit_y = float(kit.torso_ys[0]), float(kit.sheet.armpit)
    ys = np.concatenate([np.linspace(neck_y, armpit_y, 12), np.linspace(armpit_y + 10, top.hem, 12)])
    rings = []
    for y in ys:
        fade = np.clip((y - neck_y) / 30, 0.15, 1)
        ring = kit.torso(y, top.ease * fade)
        # Ausser beim engen Bund fällt der Stoff leicht nach aussen.
        ring[:, [0, 2]] *= 1 + 0.035 * np.clip((y - 340) / (top.hem - 340), 0, 1)
        rings.append(ring)
    points = np.array(rings)
    across, _ = _across(28)
    wide = np.abs(points[:, 0, 0])
    at_armpit = float(np.interp(armpit_y, ys, wide))
    share = np.where(ys <= armpit_y, top.half[0] * wide / at_armpit,
                     top.half[0] + (top.half[1] - top.half[0]) * np.clip((ys - armpit_y) / (top.hem - armpit_y), 0, 1))
    v = np.interp(ys, [neck_y, armpit_y, top.hem], [top.neck, top.armpit, 0.985])
    x = 0.5 + share[:, None] * across[None, :] * 0.97
    piece.zone(kit.torso_zone())
    _wrap(name, x, x, v, piece, points, color)
    inner = points[-1:].repeat(2, axis=0)                # Saum nach innen umgelegt
    inner[1, :, [0, 2]] *= 0.88
    inner[1, :, 1] -= 9
    piece.grid(inner, np.full((2, 29, 2), WHITE_CELL), INSIDE)
    _collar(kit, piece, name, top, color)
    if top.sleeve is not None:
        for side in (-1, 1):
            _sleeve(kit, piece, name, top, side, color)


def _sleeve(kit: PlayerKit, piece: Piece, name: str, top: Top, side: int, color: ms.Color) -> None:
    end = WRIST_FREE if top.long else 0.43
    s = np.concatenate([[-0.09, -0.075, -0.045, 0.0], np.linspace(0.07, end, 12 if top.long else 6)])
    extra = top.ease * 0.7
    if top.long:
        radius = np.interp(s, [0, 0.25, 0.5, 0.86, end], [21 + extra, 20 + extra, 17.5 + extra, 15.5 + extra, top.cuff])
    else:
        radius = np.interp(s, [0, end], [21 + extra, 23 + extra])
    radius[:3] = radius[3] * np.array([0.35, 0.72, 0.93])
    points = np.array([kit.arm_ring(side, a, r) for a, r in zip(s, radius)])
    piece.zone(kit.arm_zone(side, 1.16))
    across, _ = _across(14)
    if name:
        size = CELLS[name]["f"]["size"]
        t = np.clip(s / end, 0, 1)
        marks = np.array(top.sleeve)
        length = np.array([0, 0.5, 1.0])
        middle_x, middle_y = np.interp(t, length, marks[:, 0]), np.interp(t, length, marks[:, 1])
        middle_y = middle_y - np.clip(-s, 0, 1) * 0.6
        half = np.interp(t, [0, 1], top.sleeve_half)
        lean = np.gradient(middle_x * size[0]) / np.maximum(np.gradient(middle_y * size[1]), 1e-3)
        lean = np.where(s <= 0, lean[5], lean)
        tilt = np.arctan(lean)
        halves = {}
        for view, where in (("f", side), ("b", -side)):       # von hinten gesehen liegt der Arm auf der anderen Seite
            x = 0.5 + where * middle_x[:, None] + half[:, None] * across[None, :] * np.cos(tilt)[:, None]
            y = middle_y[:, None] - where * half[:, None] * across[None, :] * np.sin(tilt)[:, None] * size[0] / size[1]
            halves[view] = cell(name, view, x, y)
        piece.grid(points[:, :8], halves["f"][:, :8], color)
        piece.grid(points[:, 7:], halves["b"][:, 7:], color)
    else:
        piece.grid(points, np.full((len(s), 15, 2), WHITE_CELL), color)
    inner = np.array([points[-1], kit.arm_ring(side, end - 0.05, radius[-1] * 0.80)])
    piece.grid(inner, np.full((2, 15, 2), WHITE_CELL), INSIDE)


def _collar(kit: PlayerKit, piece: Piece, name: str, top: Top, color: ms.Color) -> None:
    neck_y = float(kit.torso_ys[0])
    base = kit.torso(neck_y, top.ease * 0.15)
    half, deep = float(np.abs(base[:, 0]).max()), float(np.abs(base[:, 2]).max())
    angles = np.linspace(0, math.tau, 29)
    front = np.clip(np.sin(angles), 0, 1)

    def ring(y: float, grow: float, dip: float = 0.0) -> np.ndarray:
        shape = kit.ring(y, 0, half + grow, deep * 0.92 + grow, deep + grow, 28)
        shape[:, 1] += dip * front ** 2.5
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
            rows[i][:, 1] += 9 * np.exp(-((angles - math.pi / 2) / 0.42) ** 2) - 16 * np.exp(-((angles - math.pi / 2) / 0.12) ** 2)
    points = np.array(rows)
    v = np.interp(np.arange(len(rows)), [0, len(rows) - 1], [top.collar_at[1], top.collar_at[0]])
    across, _ = _across(28)
    x = np.repeat((0.5 + 0.12 * across)[None, :], len(rows), axis=0)
    shade = np.ones((len(rows), 29, 3)) * np.array(color)
    shade[-2:] *= 0.45
    piece.zone(kit.torso_zone(kit.head_weights if top.collar == "stand" else None))
    if name and top.collar == "shirt":                        # Stoff vom Hemdrücken, dort ist er glatt
        uvs = cell(name, "b", 0.5 + 0.16 * across[None, :], np.repeat((v * 0.6 + 0.10)[:, None], 29, axis=1))
        piece.grid(points[::-1], uvs[::-1], shade[::-1], flip=True)
    else:
        _wrap(name, x, x, v, piece, points[::-1][::-1], shade)
    if top.collar == "hood":
        _hood(kit, piece, name, neck_y)


def _hood(kit: PlayerKit, piece: Piece, name: str, neck_y: float) -> None:
    """Heruntergeklappte Kapuze: ein weicher Wulst um den Nacken, hinten dick, vorn schmal."""
    rows, uvs = [], []
    for k in range(25):
        a = math.radians(-232 + k / 24 * 284)                 # vorn offen
        back = max(-math.sin(a), 0.0) ** 1.2
        middle = kit.surface(neck_y + 14 + 14 * back, a, 9 + 9 * back)
        away = np.array([math.cos(a), 0, math.sin(a)])
        thick, tall = 6 + 13 * back, 9 + 21 * back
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


BOTTOMS: dict[str, Bottom] = {
    "wanderhose_lang": Bottom(),
    "jeans": Bottom(crotch=0.265, inner=(0.004, 0.105), outer=(0.485, 0.455), legs=((479, 42), (566, 35), (620, 31), (700, 29), (777, 28))),
    "trainerhose": Bottom(crotch=0.30, inner=(0.004, 0.11), outer=(0.485, 0.46), end=774,
                          legs=((479, 42), (566, 36), (620, 32), (700, 28), (748, 29), (760, 24), (774, 23))),
    "wanderhose_kurz": Bottom(crotch=0.52, inner=(0.004, 0.05), outer=(0.48, 0.485), end=575, legs=((479, 42), (575, 41))),
    "latzhose": Bottom(waist=0.295, crotch=0.485, inner=(0.004, 0.105), outer=(0.485, 0.47),
                       legs=((479, 43), (566, 38), (620, 34), (700, 31), (777, 29))),
}
WAIST_Y: float = 396.0


def bottoms(kit: PlayerKit) -> list[Piece]:
    pieces = []
    for name, spec in BOTTOMS.items():
        piece = Piece(kit, name, CLOTHES)
        _hips(kit, piece, name, spec)
        for side in (-1, 1):
            _trouser_leg(kit, piece, name, spec, side)
        if name == "latzhose":
            _bib(kit, piece)
        pieces.append(piece)
    skirt = Piece(kit, "wanderrock", CLOTHES).zone(_skirt_zone(kit, 585))
    ys = np.concatenate([[WAIST_Y], np.linspace(410, 590, 13)])
    points = np.array([kit.torso(y, -2) if y < 412 else _skirt_ring(kit, y, 0, 0.50) for y in ys])
    across, _ = _across(28)
    v = np.interp(ys, [WAIST_Y, 590], [0.012, 0.985])
    x = 0.5 + np.interp(v, [0, 1], [0.335, 0.485])[:, None] * across[None, :]
    _wrap("wanderrock", x, x, v, skirt, points, caps=(True, False))
    inner = np.array([points[-1], points[-1] * np.array([0.93, 1, 0.93]) - np.array([0, 40, 0])])
    skirt.grid(inner, np.full((2, 29, 2), WHITE_CELL), INSIDE, caps=(False, True))
    pieces.append(skirt)
    return pieces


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


def _hips(kit: PlayerKit, piece: Piece, name: str, spec: Bottom) -> None:
    split = float(kit.sheet.split)
    ys = np.linspace(WAIST_Y, split + 5, 9)
    wide = [9.0, 9.0, 3.0] if name == "latzhose" else [-2.5, -2.5, 0.0]      # die Latzhose sitzt über dem Hemd
    points = np.array([kit.torso(y, float(np.interp(y, [WAIST_Y, 422, 462], wide))) for y in ys])
    across, _ = _across(28)
    v = np.interp(ys, [WAIST_Y, split], [spec.waist, spec.crotch])
    waist_half = 0.30 if name != "latzhose" else 0.40
    x = 0.5 + np.interp(v, [spec.waist, spec.crotch], [waist_half if spec.end > 600 else 0.40, spec.outer[0]])[:, None] * across[None, :]
    piece.zone(kit.torso_zone())
    _wrap(name, x, x, v, piece, points, caps=(True, True))


def _trouser_leg(kit: PlayerKit, piece: Piece, name: str, spec: Bottom, side: int) -> None:
    split = float(kit.sheet.split)
    ys = np.concatenate([[split - 34, split - 12], np.linspace(split + 6, spec.end, 9 if spec.end < 600 else 18)])
    marks = np.array(spec.legs)
    half = np.interp(ys, marks[:, 0], marks[:, 1]) - np.interp(ys, [split - 34, split + 6], [9, 0])
    deep = np.interp(ys, [445, 485, 566, 620, 700, 777], [38, 47, 42, 34, 31, 28]) + np.interp(ys, [566, 700], [0, 1.0]) * (half - 27).clip(0) * 0.6
    points = np.array([kit.leg_ring(side, y, h, d) for y, h, d in zip(ys, half, deep)])
    v = np.interp(ys, [split, spec.end], [spec.crotch, 0.985])
    t = np.clip((ys - split) / (spec.end - split), 0, 1)
    if spec.end > 600:                                       # im Bild weitet sich der Zwischenraum bis zum Knie
        inner = np.interp(t, [0, 0.45, 1], [spec.inner[0], spec.inner[1] * 0.75, spec.inner[1]])
    else:
        inner = np.interp(t, [0, 1], spec.inner)
    outer = np.interp(t, [0, 1], spec.outer)
    inner, outer = inner + 0.012, outer - 0.008
    across, _ = _across(16)
    middle, wide = (inner + outer) / 2, (outer - inner) / 2
    x_front = 0.5 + side * middle[:, None] + wide[:, None] * across[None, :]
    x_back = 0.5 - side * middle[:, None] + wide[:, None] * across[None, :]
    piece.zone(kit.leg_zone(side))
    _wrap(name, x_front, x_back, v, piece, points)
    inner_ring = np.array([points[-1], kit.leg_ring(side, spec.end - 14, half[-1] * 0.84, deep[-1] * 0.84)])
    piece.grid(inner_ring, np.full((2, 17, 2), WHITE_CELL), INSIDE)


def _skirt_ring(kit: PlayerKit, y: float, ease: float, flare: float) -> np.ndarray:
    """Ring eines Rocks: unterhalb der Hüfte (Zeile 410) wird er gleichmässig weiter."""
    ring = kit.torso(410, ease)
    ring[:, [0, 2]] *= 1 + flare * (max(y - 410, 0) / 180) ** 0.8
    ring[:, 1] = y
    return ring


def _skirt_zone(kit: PlayerKit, end: float) -> Zone:
    def weights(point) -> dict[str, float]:
        y = kit.pixel_y(point)
        hang = 0.90 * float(np.clip((y - kit.hip_y) / (end - kit.hip_y), 0, 1))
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
            uvs = cell(name, "s", middle + (x - middle) * 0.95, np.repeat(np.clip(t, 0.012, 0.985)[:, None], 19, axis=1))
            piece.grid(points, uvs, caps=(False, True))
            inner = np.array([points[0], points[0] * np.array([1, 1, 1])])
            inner[1] = points[0].mean(axis=0) + (points[0] - points[0].mean(axis=0)) * 0.8
            inner[1, :, 1] += 10
            piece.grid(inner, np.full((2, 19, 2), WHITE_CELL), INSIDE, caps=(False, True), flip=True)
        pieces.append(piece)
    pieces.append(_sandals(kit))
    return pieces


def _sandals(kit: PlayerKit) -> Piece:
    piece = Piece(kit, "sandalen", CLOTHES)
    kit.name = CLOTHES
    olive, sole = paint(0.36, 0.42, 0.22), paint(0.24, 0.24, 0.23)
    for side in (-1, 1):
        piece.zone(kit.leg_zone(side, 1.05))
        rows = [(817, -53, 74, 28), (818, -55, 77, 30), (826, -55, 78, 30.5), (831, -53, 76, 29)]
        rings = np.array([kit.sole_ring(side, *row) for row in rows])
        piece.grid(rings, np.full((4, 19, 2), WHITE_CELL), sole, caps=(True, True))
        part = ms.Part()
        feet = kit.foot_rings(side)
        for z, lean, lift in ((46, 0, 1.0), (12, -12, 1.0), (-22, -10, 1.0)):
            path = []
            for a in np.linspace(0, math.pi, 11):
                slot = z + lean * math.sin(a)
                rows_there = [ring for ring in feet if ring[:, 2].max() > slot > ring[:, 2].min()]
                top = min(float(ring[0, 1]) for ring in rows_there) - 1.5
                wide = max(float(np.abs(ring[:, 0] - side * 70)[np.abs(ring[:, 2] - slot) < 14].max(initial=10)) for ring in rows_there)
                middle = float(np.mean([ring[:, 0].mean() for ring in rows_there]))
                path.append((middle + math.cos(a) * min(wide, 27), 820 - (820 - top) * math.sin(a) ** 0.6, slot))
            kit.tube(part, path, [4.0] * 11, olive, 6)
        heel = [(side * (66 + 19 * math.cos(a)), 786, -28 + 23 * math.sin(a)) for a in np.linspace(math.pi, math.tau, 9)]
        kit.tube(part, heel, [3.6] * 9, olive, 6)
        piece.absorb(part)
    return piece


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
            row.append(start + (0, 3 + 9 * t ** 1.4 + 7 * math.cos(a) ** 2 * t, out))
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
    """Halstuch wie in person_gear.py, der Lederring als eigenes Netz: Das Tuch färbt die Abteilung (NeckerchiefPainter)."""
    kit.extra_lift = 5.0
    cloth, ring = Piece(kit, "Neckerchief", material).zone(kit.torso_zone()), Piece(kit, "NeckerchiefRing", CLOTHES).zone(kit.torso_zone())
    part, _ = gear.neckerchief(ms.WHITE)(kit)[0]
    kit.extra_lift = 0.0
    for face in part.faces:
        target = ring if part.colors[face[0]] == gear.LEATHER else cloth
        target.part.face([part.points[i] for i in face], [WHITE_CELL if target is ring else (0, 0)] * len(face), target.material,
                         [part.colors[i] for i in face])
    return [cloth, ring]


def accessories(kit: PlayerKit) -> list[Piece]:
    kit.name = CLOTHES
    binoculars = Piece(kit, "fernglas", CLOTHES).zone(kit.torso_zone())
    kit.extra_lift = 4.0
    binoculars.absorb(gear.binoculars(300)(kit)[0][0])
    kit.extra_lift = 0.0
    return [_glasses(kit, "brille", paint(0.26, 0.15, 0.10), False), _glasses(kit, "sonnenbrille", paint(0.10, 0.10, 0.11), True),
            _watch(kit), _bracelet(kit), binoculars]


def _glasses(kit: PlayerKit, name: str, color: ms.Color, dark: bool) -> Piece:
    piece = Piece(kit, name, CLOTHES).zone(kit.head_zone())
    part = ms.Part()
    front, eye = 55.0, ps.EYE_Y + 1
    for side in (-1, 1):
        rim = []
        for k in range(21):
            a = k / 20 * math.tau
            c, s = math.cos(a), math.sin(a)
            x = side * 18.5 + math.copysign(abs(c) ** 0.6, c) * 13.0
            rim.append((x, eye - math.copysign(abs(s) ** 0.6, s) * 9.5, front - 0.011 * x * x))
        kit.tube(part, rim, [1.35] * 21, color, 6)
        if dark:
            middle = (side * 18.5, eye, front - 3.5)
            for k in range(20):
                part.face([kit.point(*p) for p in (middle, rim[k], rim[k + 1])], [WHITE_CELL] * 3, CLOTHES, (0.012, 0.013, 0.016))
        kit.tube(part, [(side * 32, eye - 3, front - 11), (side * 42, eye - 3, 26), (side * 45.5, eye - 2, -2), (side * 45, eye + 8, -14)],
                 [1.35] * 4, color, 6)
    kit.tube(part, [(-5.5, eye - 2, front), (0, eye - 4, front + 2.5), (5.5, eye - 2, front)], [1.35] * 3, color, 6)
    piece.absorb(part)
    return piece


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
