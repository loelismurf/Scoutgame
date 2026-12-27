# Frisuren der Spielfigur (läuft IN Blender) nach dem Blatt char_hair_concept: eine dünne Haube auf der Kopfhaut und
# darüber einzelne Strähnen. Eine Strähne ist ein flacher, spitz zulaufender Schlauch entlang eines Pfads.
# Alles ist hell gefärbt; die Haarfarbe kommt im Spiel dazu (player_hair.gdshader). Eckenfarbe: Helligkeit, Weg zur Spitze, Abstand
# vom Rand – daraus macht der Shader feine, auslaufende Spitzen.
#
# Neue Frisur: Funktion schreiben, die Strähnen in ein Piece legt, und in STYLES eintragen.

import math
import random
from collections.abc import Callable

import numpy as np
import player_sculpt as sculpt
import player_shape as ps
from player_kit import HAIR, Piece, PlayerKit

MIDDLE = np.array([0.0, ps.EQUATOR_Y, 0.0])
# Haaransatz: Winkel ab vorn → wie weit das Haar hinunterreicht (Wege wie in player_shape.scalp)
HAIRLINE = ([0, 25, 45, 56, 65, 72, 78, 84, 90, 97, 106, 118, 130, 145, 162, 180],
            [0.60, 0.63, 0.74, 0.86, 1.02, 1.28, 1.42, 1.44, 1.22, 1.13, 1.28, 1.62, 1.92, 2.10, 2.16, 2.18])


def hairline(angle: float) -> float:
    return float(np.interp(abs((angle - 90 + 180) % 360 - 180), *HAIRLINE))


def on_head(point: np.ndarray, lift: float) -> np.ndarray:
    """Schiebt einen Punkt senkrecht auf die Kopfhaut und hebt ihn um «lift» ab."""
    half, front, back = ps.head_size(min(point[1], 130.0))
    if point[1] < ps.EQUATOR_Y:
        away = point - MIDDLE
        size = np.array([ps.SKULL[0], ps.SKULL[1], ps.SKULL[2] if away[2] > 0 else ps.SKULL[3]])
        surface = MIDDLE + away / max(np.linalg.norm(away / size), 1e-6)
    else:
        away = np.array([point[0], 0.0, point[2]])
        size = np.array([half, 1.0, front if away[2] > 0 else back])
        surface = np.array([0, point[1], 0]) + away / max(np.linalg.norm(away / size), 1e-6)
    return surface + away / max(np.linalg.norm(away), 1e-6) * lift


def under_hat(point: np.ndarray) -> np.ndarray:
    """Blend Shape: Was der Hut bedeckt, liegt flach auf dem Kopf."""
    line = 66 if point[2] > 0 else 78
    flat = float(np.clip((line + 14 - point[1]) / 14, 0, 1))
    if flat == 0:
        return point
    target = on_head(point, 2.0)
    return point * (1 - flat) + target * flat if np.linalg.norm(point - target) > 1.0 else point


class Strands:
    """Legt Strähnen in ein Netz."""

    def __init__(self, piece: Piece, seed: int, finest: int = 4) -> None:
        """finest: höchstens so viele dünne Nebensträhnen je Strähne (weniger = weniger Dreiecke)."""
        self.piece, self.rng, self.finest = piece, random.Random(seed), finest

    def cap(self, lift: float = 3.0, shade: float = 0.72, line: Callable[[float], float] = hairline, fringe: bool = True) -> None:
        """Dünne Haube auf der Kopfhaut. fringe: feine Härchen am Haaransatz, damit der Rand nicht wie abgeschnitten wirkt."""
        angles = np.linspace(0, 360, 57)
        rows = np.linspace(0, 1, 13)
        points = np.array([[ps.scalp(a, max(t, 0.02) * line(a), lift * (1 - 0.8 * t ** 4)) for a in angles] for t in rows])
        uvs = np.stack(np.broadcast_arrays(angles[None, :] / 360 * 5, -rows[:, None] * 0.8), axis=-1)
        self.piece.grid(points, uvs, np.broadcast_to(np.array([shade, 0.0, 1.0]), (13, 57, 3)), caps=(True, False))
        for n in range(110 if fringe else 0):
            a = n / 110 * 360 + self.rng.uniform(-1.5, 1.5)
            end = line(a)
            turn = a + self.rng.uniform(-3, 3)
            self.lock([ps.scalp(a, end * 0.86, lift * 0.7), ps.scalp(turn, end * 0.95, lift * 0.6), ps.scalp(turn, end * self.rng.uniform(1.01, 1.05) + 0.02, 0.5)],
                      5.5, 1.3, 0.05, shade * 1.15, 1.0, 3, 0)

    def lock(self, path: list, width: float, thick: float, tip: float = 0.12, shade: float = 1.0, root: float = 0.55,
             least: int = 4, finer: int = 4, fray: float | None = None) -> None:
        """Eine Strähne. path: Punkte vom Ansatz zur Spitze; least: mindestens so viele Stufen.
        finer: Die Strähne besteht aus einem schmaleren Kern und so vielen dünnen Nebensträhnen, die leicht auseinanderlaufen."""
        finer = min(finer, self.finest)
        # Stumpfe Enden (Zöpfe, zum Haargummi gezogen) fransen kaum aus, spitze ganz.
        fray = float(np.clip(1.15 - tip * 1.6, 0.25, 1)) if fray is None else fray
        path = sculpt.spline(path, len(path) * 3) if len(path) > 2 else np.array(path, dtype=float)
        if finer > 0:
            along = path[-1] - path[0]
            out = path.mean(axis=0) - np.array([0, max(float(path[:, 1].mean()), ps.EQUATOR_Y), 0])
            side = np.cross(along, out)
            side /= max(np.linalg.norm(side), 1e-6)
            out /= max(np.linalg.norm(out), 1e-6)
            t = np.linspace(0, 1, len(path))[:, None]
            for n in range(finer):
                place = ((n + 0.5) / finer * 2 - 1) * 0.58 + self.rng.uniform(-0.08, 0.08)
                spread = place * width * (0.75 + 0.45 * t ** 1.5) + self.rng.uniform(-0.10, 0.10) * width * t ** 2
                high = self.rng.uniform(0.15, 0.75) * thick * (0.4 + 0.6 * np.sin(np.clip(t * 1.2, 0, 1) * math.pi)) + self.rng.uniform(-0.1, 0.5) * thick * t ** 2
                reach = self.rng.uniform(0.86, 1.05)
                strand = path[0] + (path - path[0]) * reach + side * spread + out * high
                self.lock(strand, width * self.rng.uniform(0.30, 0.48), thick * 0.50, tip * 0.25, shade * self.rng.uniform(0.88, 1.10), min(root, 0.75), least, 0, fray)
            width, thick, tip = width * 0.80, thick * 0.70, tip * 0.25
        length = float(np.linalg.norm(np.diff(path, axis=0), axis=1).sum())
        steps = int(np.clip(round(length / (6.0 if finer > 0 else 8.0)), least, 26))       # kurze Strähnen brauchen wenig Stufen (Budget)
        t = np.linspace(0, 1, steps)
        old = np.linspace(0, 1, len(path))
        path = np.stack([np.interp(t, old, path[:, c]) for c in range(3)], axis=1)
        for _ in range(1):
            path[1:-1] = path[1:-1] * 0.5 + (path[:-2] + path[2:]) * 0.25
        along = np.gradient(path, axis=0)
        along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-6)
        out = path - np.stack([np.zeros(steps), np.maximum(path[:, 1], ps.EQUATOR_Y), np.zeros(steps)], axis=1)
        out -= along * (out * along).sum(axis=1, keepdims=True)
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
        side = np.cross(along, out)
        size = np.interp(t, [0, 0.2, 0.55, 0.85, 1.0], [root, 1.0, 0.95, 0.55, tip * 0.6])
        profile = [(1.0, -0.1), (0.42, 0.95), (-0.42, 0.95), (-1.0, -0.1), (1.0, -0.1)]
        light = [0.78, 1.04, 1.04, 0.78, 0.78]
        if finer == 0:                                         # dünne Strähnen: zwei Flächen genügen, die Unterseite sieht niemand
            profile, light = [(1.0, -0.1), (0.0, 0.95), (-1.0, -0.1)], [0.80, 1.06, 0.80]
        middle = [0.0, 1.0, 1.0, 0.0, 0.0] if finer > 0 else [0.0, 1.0, 0.0]
        start, tone = self.rng.random(), shade * self.rng.uniform(0.90, 1.06)
        reach = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        points, uvs, shades = [], [], []
        for i in range(steps):
            points.append([path[i] + side[i] * a * width * size[i] * 0.5 + out[i] * b * thick * size[i] for a, b in profile])
            uvs.append([(start + k / 4 * width / 45, -reach[i] / 110) for k in range(len(profile))])
            shades.append([(value * tone * (0.80 + 0.20 * min(t[i] * 3, 1)), t[i] * fray, 1 - (1 - inner) * fray) for value, inner in zip(light, middle)])
        self.piece.grid(np.array(points), np.array(uvs), np.clip(np.array(shades), 0, 1), caps=(finer > 0, finer > 0), flip=True)

    def nape(self, count: int, width: float = 13, thick: float = 4) -> None:
        """Kurze Strähnen am Hinterkopf bis zum Haaransatz im Nacken und um die Ohren."""
        for n in range(count):
            angle = 270 + (n / (count - 1) * 2 - 1) * 82 + self.rng.uniform(-3, 3)
            start = 0.85 + (n * 0.618 % 1) * max(hairline(angle) - 1.15, 0.05)
            self.drape(ps.scalp(angle, start), ps.scalp(angle + self.rng.uniform(-7, 7), min(start + 0.55, hairline(angle) * 1.01)), (4, 7, 2.0), width, thick, tip=0.1)

    def drape(self, start: np.ndarray, end: np.ndarray, lifts: tuple[float, float, float], width: float, thick: float,
              fall: list | None = None, **options) -> None:
        """Strähne über den Kopf von start nach end; lifts: Abstand am Anfang, in der Mitte, am Ende. fall: freie Punkte danach."""
        path = [on_head(start + (end - start) * t, float(np.interp(t, [0, 0.5, 1], lifts))) for t in np.linspace(0, 1, 8)]
        self.lock(path + [np.array(p, dtype=float) for p in fall or []], width, thick, **options)

    def tail(self, path: list, radius: float, count: int, wave: float = 0.0) -> None:
        """Bündel loser Strähnen entlang eines Pfads."""
        path = np.array(path, dtype=float)
        for n in range(count):
            a = n / count * math.tau + self.rng.uniform(-0.2, 0.2)
            reach = radius * (0.35 if n % 3 == 0 else 0.75)
            points = []
            for i, p in enumerate(path):
                t = i / (len(path) - 1)
                spread = math.sin(min(t * 1.25 + 0.12, 1.0) * math.pi) * reach
                sway = wave * math.sin(t * 9 + a)
                points.append(p + (math.cos(a) * spread + sway, self.rng.uniform(-2, 2), math.sin(a) * spread))
            self.lock(points, radius * 1.15, radius * 0.55)

    def braid(self, path: list, radius: float) -> None:
        """Geflochtener Zopf: Strähnen, die abwechselnd von links und rechts zur Mitte laufen, unten ein Quast."""
        path = np.array(path, dtype=float)
        length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])

        def at(s: float) -> np.ndarray:
            return np.array([np.interp(s, length, path[:, c]) for c in range(3)])
        step, end = radius * 0.78, length[-1] - radius * 2.4
        for n in range(int(end / step)):
            s, lean = n * step, 1 if n % 2 else -1
            size = radius * (1 - 0.25 * s / end)
            for depth in (1, -1):
                self.lock([at(s) + (lean * size * 0.95, -size * 0.5, 0), at(s + step * 0.6) + (lean * size * 0.75, 0, depth * size * 0.75),
                           at(s + step * 1.5) + (-lean * size * 0.35, 0, depth * size * 0.55)], size * 1.25, size * 0.62, tip=0.5, root=0.7)
        tie = at(end)
        self.ring(tie, radius * 0.62, 4.0)
        self.tail([tie, at(end + radius), at(length[-1]), at(length[-1]) + (0, radius * 0.8, 0)], radius * 0.62, 6)

    def ring(self, middle: np.ndarray, radius: float, tall: float, tilt: tuple[float, float, float] = (0, 1, 0)) -> None:
        """Haargummi, dunkel."""
        up = np.array(tilt, dtype=float)
        up /= np.linalg.norm(up)
        a_axis = np.cross(up, (0.0, 0.3, 1.0))
        a_axis /= np.linalg.norm(a_axis)
        b_axis = np.cross(up, a_axis)
        rows = [[middle + up * h + (a_axis * math.cos(a) + b_axis * math.sin(a)) * radius * r for a in np.linspace(0, math.tau, 13)]
                for h, r in ((-tall, 0.8), (-tall * 0.8, 1.05), (tall * 0.8, 1.05), (tall, 0.8))]
        self.piece.grid(np.array(rows), np.zeros((4, 13, 2)), np.broadcast_to(np.array([0.18, 0.0, 1.0]), (4, 13, 3)))
        self.piece.grid(np.array(rows), np.zeros((4, 13, 2)), np.broadcast_to(np.array([0.18, 0.0, 1.0]), (4, 13, 3)), flip=True)

    def parted(self, part: list[np.ndarray], tips: list[tuple[float, float]], lifts: tuple[float, float, float], width: float,
               thick: float, fall: Callable | None = None, **options) -> None:
        """Strähnen von einem Scheitel (Punktliste von vorn nach hinten) zu den Zielen tips (Winkel, Weg)."""
        line = np.array(part)
        for angle, way in tips:
            end = ps.scalp(angle, way)
            back = float(np.clip((55 - end[2]) / 110, 0, 1)) + self.rng.uniform(-0.05, 0.05)
            start = np.array([np.interp(back, np.linspace(0, 1, len(line)), line[:, c]) for c in range(3)])
            self.drape(start, end, lifts, width * self.rng.uniform(0.85, 1.15), thick, fall(angle, end) if fall else None, **options)


# ------------------------------------------------------------------------------------------ Frisuren

def short_spikes(s: Strands) -> None:
    s.cap(5.0, 0.80)
    s.nape(46, 9, 3)
    for n in range(230):
        angle, way = n * 137.5, 0.08 + 0.92 * math.sqrt((n + 0.5) / 230)
        line = hairline(angle)
        way = way * min(line * 0.98, 1.25)
        long = 13.5 * (1.15 - 0.55 * min(way, 1))
        base = ps.scalp(angle, way, 2)
        tip = ps.scalp(angle + s.rng.uniform(-9, 9), max(way - 0.05, 0.02), 2 + long) + (0, -2, 4 if way < 0.6 else 0)
        s.lock([base, (base + tip) / 2 + (0, 0.5, 0), tip], 8, 4, root=0.95, tip=0.05, finer=3)


def side_swept(s: Strands) -> None:
    s.cap(4.0)
    s.nape(36)
    part = [ps.scalp(128, 0.62), ps.scalp(140, 0.42), ps.scalp(185, 0.30), ps.scalp(250, 0.45)]
    s.parted(part, [(a, hairline(a) * 0.97) for a in np.linspace(125, 360 + 118, 34)], (4, 9, 3.5), 15, 5)
    s.parted(part, [(a, 0.80) for a in np.linspace(168, 360 + 70, 22)], (5, 13, 7), 17, 6)
    for n in range(9):                                        # Tolle vorn
        a = 118 - n * 9
        s.drape(ps.scalp(130, 0.5), ps.scalp(a, 0.62 + 0.012 * n), (6, 16, 9 + n % 3), 16, 7)


def tousled(s: Strands) -> None:
    s.cap(4.5)
    s.nape(44)
    for n in range(95):
        angle, way = n * 137.5, 0.10 + 0.72 * math.sqrt((n + 0.5) / 95)
        line = hairline(angle)
        turn = s.rng.choice((-1, 1)) * s.rng.uniform(12, 34)
        reach = min(way + s.rng.uniform(0.28, 0.45), line * 1.02)
        s.drape(ps.scalp(angle, way * min(line, 1.2)), ps.scalp(angle + turn, reach), (4, 12, s.rng.uniform(4, 12)), 19, 7, tip=0.28)
    for n in range(10):                                       # Fransen in der Stirn
        a = 48 + n * 9.5
        s.drape(ps.scalp(a + 14, 0.32), ps.scalp(a, 0.72 + 0.07 * (n % 3)), (8, 12, 4), 16, 6, tip=0.25)


def curls(s: Strands) -> None:
    s.cap(7.0, 0.66)
    count = 135
    for n in range(count):
        angle, way = n * 137.5, 0.05 + 1.5 * (n + 0.5) / count
        if way > hairline(angle) * 0.99:
            way = hairline(angle) * s.rng.uniform(0.75, 0.98)
        middle = ps.scalp(angle, way, s.rng.uniform(6, 13))
        away = middle - np.array([0, max(middle[1], 60), 0])
        away /= np.linalg.norm(away)
        a_axis = np.cross(away, (0.3, 1.0, 0.1))
        a_axis /= np.linalg.norm(a_axis)
        b_axis = np.cross(away, a_axis)
        size, spin, start = s.rng.uniform(6.0, 8.5), s.rng.choice((-1, 1)), s.rng.uniform(0, math.tau)
        path = [middle + (a_axis * math.cos(start + spin * a) + b_axis * math.sin(start + spin * a)) * size * (1 - a / 14)
                + away * a * 0.9 for a in np.linspace(0, 5.2, 8)]
        s.lock(path, 11, 6, tip=1.6, least=8, finer=2)


def waves(s: Strands) -> None:
    s.cap(4.0)
    part = [ps.scalp(112, 0.60), ps.scalp(125, 0.35), ps.scalp(200, 0.12), ps.scalp(262, 0.55)]

    def fall(angle: float, end: np.ndarray) -> list:
        out = end / max(np.hypot(end[0], end[2]), 1) * np.array([1, 0, 1])
        turn, rows = s.rng.uniform(0, 6), []
        low = 146 + s.rng.uniform(-9, 9)
        for t in np.linspace(0.15, 1, 8):
            y = end[1] + (low - end[1]) * t
            swing = 5.5 * math.sin(t * 8 + turn)
            rows.append(np.array([out[0], 0, out[2]]) * (13 + 7 * math.sin(t * math.pi) + swing * 0.5)
                        + (end[0] * (1 - 0.05 * t) + out[2] * swing, y, end[2] * (1 - 0.1 * t) - out[0] * swing))
        return rows
    ring = [(a, 1.02) for a in np.linspace(152, 388, 30)]
    s.parted(part, ring, (4, 11, 9), 17, 6, fall, tip=0.2)
    s.parted(part, [(a, 1.02) for a in np.linspace(160, 380, 20)], (6, 15, 13), 18, 6, fall, tip=0.2)
    s.parted(part, [(a, 0.90) for a in (60, 46, 34, 22, 140, 150)], (6, 14, 9), 16, 6, fall, tip=0.15)


def bob(s: Strands) -> None:
    s.cap(4.0)
    part = [ps.scalp(90, 0.30), ps.scalp(90, 0.12), ps.scalp(270, 0.12), ps.scalp(270, 0.45)]

    def fall(angle: float, end: np.ndarray) -> list:
        out = end / max(np.hypot(end[0], end[2]), 1)
        return [np.array([end[0], end[1] + (141 - end[1]) * t, end[2]]) + np.array([out[0], 0, out[2]]) * (11 + 4 * math.sin(t * 2.4) - 5 * t ** 3)
                for t in np.linspace(0.15, 1, 7)]
    s.parted(part, [(a, 1.02) for a in np.linspace(143, 397, 40)], (4, 8, 9), 16, 5, fall, tip=0.55)
    s.parted(part, [(a, 1.02) for a in np.linspace(150, 390, 26)], (5, 11, 12), 17, 5, fall, tip=0.5)
    for n in range(15):                                       # Pony
        a = 40 + n * 7.1
        s.drape(ps.scalp(a, 0.12), ps.scalp(a, 0.98 - 0.03 * (n % 2)), (6, 12, 6), 15, 5, tip=0.5)


def _pulled(s: Strands, tie: np.ndarray, count: int = 44, line: float = 0.97) -> None:
    """Alle Haare straff zum Haargummi."""
    s.cap(3.5, fringe=False)
    for n in range(count):
        a = 360 * n / count
        s.drape(ps.scalp(a, hairline(a) * line), tie, (2.0, 7.5, 8), 15, 5, tip=0.6, root=0.25)


def _loose_front(s: Strands) -> None:
    for side in (0, 180):
        a = 90 + (54 if side else -54)
        end = ps.scalp(a, 1.0)
        out = 1 if end[0] > 0 else -1
        s.drape(ps.scalp(a, 0.72), end, (3, 6, 6), 5, 2.5, [end + (out * 7, 16, 1), end + (out * 9, 38, -2), end + (out * 6, 56, 0)])


def high_ponytail(s: Strands) -> None:
    tie = ps.scalp(270, 0.52)
    _pulled(s, tie)
    knot = ps.scalp(270, 0.52, 11)
    s.ring(knot, 10, 4, (0, -0.6, -0.8))
    s.tail([knot, knot + (0, -13, -14), knot + (0, -8, -34), knot + (0, 22, -48), knot + (0, 62, -48), knot + (0, 100, -40), knot + (0, 128, -44)],
           19, 13, 3.0)
    _loose_front(s)


def low_ponytail(s: Strands) -> None:
    tie = ps.scalp(270, 2.0)
    _pulled(s, tie)
    knot = ps.scalp(270, 2.0, 9)
    s.ring(knot, 9, 4, (0, 0.5, -0.8))
    s.tail([knot, knot + (0, 8, -13), knot + (0, 28, -20), knot + (0, 56, -20), knot + (0, 84, -14)], 15, 11, 1.5)
    _loose_front(s)


def _braid_path(kit: PlayerKit, x: float, low: float) -> list:
    side = 1 if x > 0 else -1
    points = [np.array([side * 43.0, 108, -8]), np.array([side * 47.0, 128, 2]), np.array([side * 48.0, 148, 12])]
    for y in np.linspace(172, low, 6):
        ring = kit.torso(float(y), 8)
        k = 7 - side * 7 * (0.62 if y < 190 else 0.44)
        points.append(np.array([np.interp(k, np.arange(29), ring[:, c]) for c in range(3)]) + (0, 0, 9))
    return points


def side_braid(s: Strands) -> None:
    s.cap(4.0)
    part = [ps.scalp(60, 0.60), ps.scalp(45, 0.38), ps.scalp(330, 0.30), ps.scalp(285, 0.50)]
    tie = np.array([-41.0, 112, -8])
    for n in range(26):                                       # alles hinüber zum Zopf
        a = 58 - n * 8.5
        start = ps.scalp(a, hairline(a) * 0.96)
        if a < -25:
            s.drape(start, tie, (2, 8, 8), 15, 5, tip=0.6, root=0.2)
            continue
        # Von der rechten Schläfe führt der Weg hinten herum, nicht über das Gesicht.
        path = [start, ps.scalp(a - 50, 0.95), ps.scalp(300, 1.25), ps.scalp(250, 1.6), ps.scalp(215, 1.85)]
        way = sculpt.spline(path, 14)
        s.lock([on_head(p, lift) for p, lift in zip(way, np.linspace(2, 8, 14))] + [tie], 15, 5, tip=0.6, root=0.2)
    s.parted(part, [(a, 1.0) for a in np.linspace(127, 215, 14)], (5, 13, 8), 17, 6,
             lambda a, end: [end * np.array([1.05, 1, 1.0]) + (-4, 22, -6), tie + (0, 2, 4)], tip=0.5)
    s.braid(_braid_path(s.piece.kit, -1, 262), 12.5)


def two_braids(s: Strands) -> None:
    s.cap(4.0)
    part = [ps.scalp(90, 0.60), ps.scalp(90, 0.25), ps.scalp(270, 0.25), ps.scalp(270, 0.9), ps.scalp(270, 1.8)]
    for side in (-1, 1):
        tie = np.array([side * 41.0, 110, -8])
        for t in np.linspace(0, 1, 15):
            start = np.array([np.interp(t * 4, np.arange(5), np.array(part)[:, c]) for c in range(3)])
            waypoint = ps.scalp(90 - side * (52 + 100 * t), 0.72 + 0.7 * t)
            path = [on_head(start, 4)] + [on_head(start + (waypoint - start) * u, 8) for u in (0.35, 0.7, 1.0)] \
                + [on_head(waypoint + (tie - waypoint) * u, 7) for u in (0.4, 0.75, 1.0)]
            s.lock(path, 15, 5.5, tip=0.6)
        s.braid(_braid_path(s.piece.kit, side, 238), 10.5)


def bun(s: Strands) -> None:
    tie = ps.scalp(270, 0.38)
    _pulled(s, tie)
    middle = ps.scalp(270, 0.38, 20)
    up = (middle - MIDDLE) / np.linalg.norm(middle - MIDDLE)
    a_axis = np.array([1.0, 0, 0])
    b_axis = np.cross(up, a_axis)
    for level, (high, wide) in enumerate(((-7, 17), (3, 18), (12, 13), (18, 6))):
        for n in range(5):
            start = n / 5 * math.tau + level * 0.6
            path = [middle + up * (high + 3 * math.sin(t * math.pi)) + (a_axis * math.cos(start + t * 2.1) + b_axis * math.sin(start + t * 2.1)) * wide
                    for t in np.linspace(0, 1, 8)]
            s.lock(path, 14, 7.5, tip=0.5, root=0.6)
    _loose_front(s)


STYLES: dict[str, Callable[[Strands], None]] = {
    "wuschel": tousled, "kurz": short_spikes, "gescheitelt": side_swept, "locken": curls, "wellen": waves, "bob": bob,
    "pferdeschwanz": high_ponytail, "tiefer_zopf": low_ponytail, "seitenzopf": side_braid, "zwei_zoepfe": two_braids, "dutt": bun}


def hair(kit: PlayerKit) -> list[Piece]:
    pieces = []
    for number, (name, style) in enumerate(STYLES.items()):
        piece = Piece(kit, "Hair_" + name, HAIR, 75.0).zone(kit.head_zone())
        style(Strands(piece, number + 3))
        pieces.append(piece)
    return pieces
