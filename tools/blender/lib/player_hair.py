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


def over_head(x: float, front: float, back: float, count: int, lift: float) -> list[np.ndarray]:
    """Weg von der Stirn über den Kopf bis in den Nacken. x: −1 bis 1 = so weit neben der Mitte; front, back: Wege wie bei scalp."""
    beside, result = 0.80 * x, []
    middle = math.sqrt(1 - beside * beside)
    angle = math.degrees(math.atan2(-middle, beside)) % 360     # hier trifft der Weg hinten die breiteste Stelle
    for t in np.linspace(0, 1, count):
        way = -front + (front + back) * t
        if way <= 1:
            turn = max(way, -1) * math.pi / 2
            size = np.array([ps.SKULL[0], ps.SKULL[1], ps.SKULL[2] if way < 0 else ps.SKULL[3]])
            result.append(on_head(MIDDLE + size * (beside, -math.cos(turn) * middle, -math.sin(turn) * middle), lift))
        else:
            result.append(ps.scalp(270 + (angle - 270) * (1 - 0.35 * (way - 1)), way, lift))
    return result


def front_line(x: float) -> float:
    """Haaransatz an der Stirn für den Weg x von over_head."""
    return min(hairline(math.degrees(math.atan2(math.sqrt(1 - 0.64 * x * x), 0.80 * x))) * 0.97, 1.0)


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

    def __init__(self, piece: Piece, seed: int) -> None:
        self.piece, self.rng = piece, random.Random(seed)
        self.finer, self.most_steps = 2, 20                   # Nebensträhnen je Strähne und höchstens so viele Stufen (Budget)
        self.paths: list[tuple[np.ndarray, float, float, float]] = []      # Pfad, Breite, Dicke, Helligkeit: darauf liegen später einzelne Haare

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
             least: int = 4, finer: int | None = None, fray: float | None = None,
             around: np.ndarray | None = None) -> None:
        """Eine Strähne. path: Punkte vom Ansatz zur Spitze; least: mindestens so viele Stufen.
        finer: Die Strähne besteht aus einem schmaleren Kern und so vielen dünnen Nebensträhnen, die leicht auseinanderlaufen.
        around: Mitte, von der die Strähne weg zeigt (Dutt); sonst die Achse des Kopfs."""
        # Stumpfe Enden (Zöpfe, zum Haargummi gezogen) fransen kaum aus, spitze ganz.
        finer = self.finer if finer is None else finer
        fray = float(np.clip(1.15 - tip * 1.6, 0.25, 1)) if fray is None else fray
        is_closed = tip >= 0.5                                 # Zöpfe sieht man von allen Seiten; flache Strähnen brauchen keine Unterseite
        path = sculpt.spline(path, len(path) * 3) if len(path) > 2 else np.array(path, dtype=float)
        if finer > 0:
            self.paths.append((path, width, thick, shade))
        if finer > 0:
            along = path[-1] - path[0]
            out = path.mean(axis=0) - (np.array([0, max(float(path[:, 1].mean()), ps.EQUATOR_Y), 0]) if around is None else around)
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
                self.lock(strand, width * self.rng.uniform(0.30, 0.48), thick * 0.50, tip * 0.25, shade * self.rng.uniform(0.88, 1.10), min(root, 0.75), least, 0, fray, around)
            width, thick, tip = width * 0.80, thick * 0.70, tip * 0.25
        length = float(np.linalg.norm(np.diff(path, axis=0), axis=1).sum())
        steps = int(np.clip(round(length / (7.5 if finer > 0 else 10.0)), least, self.most_steps))       # kurze Strähnen brauchen wenig Stufen (Budget)
        t = np.linspace(0, 1, steps)
        old = np.linspace(0, 1, len(path))
        path = np.stack([np.interp(t, old, path[:, c]) for c in range(3)], axis=1)
        for _ in range(1):
            path[1:-1] = path[1:-1] * 0.5 + (path[:-2] + path[2:]) * 0.25
        along = np.gradient(path, axis=0)
        along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-6)
        out = path - (np.stack([np.zeros(steps), np.maximum(path[:, 1], ps.EQUATOR_Y), np.zeros(steps)], axis=1) if around is None else around)
        out -= along * (out * along).sum(axis=1, keepdims=True)
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
        side = np.cross(along, out)
        size = np.interp(t, [0, 0.2, 0.55, 0.85, 1.0], [root, 1.0, 0.95, 0.55, tip * 0.6])
        profile = [(1.0, -0.1), (0.42, 0.95), (-0.42, 0.95), (-1.0, -0.1), (1.0, -0.1)]
        light = [0.78, 1.04, 1.04, 0.78, 0.78]
        middle = [0.0, 1.0, 1.0, 0.0, 0.0]
        if not is_closed:
            profile, light, middle = profile[:4], light[:4], middle[:4]
        if finer == 0:                                         # dünne Strähnen: zwei Flächen genügen, die Unterseite sieht niemand
            profile, light = [(1.0, -0.1), (0.0, 0.95), (-1.0, -0.1)], [0.80, 1.06, 0.80]
            middle = [0.0, 1.0, 0.0]
        start, tone = self.rng.random(), shade * self.rng.uniform(0.90, 1.06)
        reach = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        points, uvs, shades = [], [], []
        for i in range(steps):
            points.append([path[i] + side[i] * a * width * size[i] * 0.5 + out[i] * b * thick * size[i] for a, b in profile])
            uvs.append([(start + k / 4 * width / 45, -reach[i] / 110) for k in range(len(profile))])
            shades.append([(value * tone * (0.80 + 0.20 * min(t[i] * 3, 1)), t[i] * fray, 1 - (1 - inner) * fray) for value, inner in zip(light, middle)])
        self.piece.grid(np.array(points), np.array(uvs), np.clip(np.array(shades), 0, 1), caps=(False, finer > 0 and is_closed), flip=True)

    def fuzz(self, path: list, width: float, thick: float, shade: float = 1.0) -> None:
        """Nur einzelne Haare (human_strands.along_locks), ohne Netz darunter: für geschorenes Haar auf der Haube."""
        self.paths.append((np.array(path, dtype=float), width, thick, shade))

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

    def plait(self, path: list, radius: float) -> None:
        """Dünner, eng geflochtener Zopf aus drei verschlungenen Strängen."""
        path = sculpt.spline(np.array(path, dtype=float), max(len(path) * 5, 40))
        for strand in range(3):
            points = []
            for i, p in enumerate(path):
                a = i * 0.62 + strand * math.tau / 3
                out = p - np.array([0, max(p[1], ps.EQUATOR_Y), 0]) if p[1] < 140 else np.array([0, 0, p[2]])
                out = out / max(np.linalg.norm(out), 1e-6)
                along = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
                side = np.cross(along, out)
                side /= max(np.linalg.norm(side), 1e-6)
                thin = radius * (1 - 0.35 * i / len(path))
                points.append(p + side * math.sin(a) * thin * 0.62 + out * math.sin(2 * a) * thin * 0.32)
            self.tube(points, radius * 0.56)

    def rope(self, path: list, radius: float) -> None:
        """Dicker, verfilzter Strang."""
        path = sculpt.spline(np.array(path, dtype=float), len(path) * 2)
        self.tube(path, radius, rough=0.14)

    def tube(self, path: list, radius: float, rough: float = 0.0) -> None:
        """Runder Schlauch mit Haarstruktur, geschlossen bis zur Spitze."""
        path = np.array(path, dtype=float)
        along = np.gradient(path, axis=0)
        along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-6)
        up = np.cross(along, np.array([0.31, 0.17, 0.93]))
        up /= np.maximum(np.linalg.norm(up, axis=1, keepdims=True), 1e-6)
        side = np.cross(along, up)
        t = np.linspace(0, 1, len(path))
        size = radius * np.interp(t, [0, 0.1, 0.8, 1.0], [0.8, 1.0, 0.88, 0.40])
        size = size * (1 + rough * np.array([self.rng.uniform(-1, 1) for _ in path]))
        turns = np.linspace(0, math.tau, 7)
        rows = np.array([[p + (u * math.cos(a) + v * math.sin(a)) * r for a in turns] for p, u, v, r in zip(path, up, side, size)])
        reach = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        uvs = np.array([[(k / 6 * 0.5 + d / 60, -d / 90) for k in range(7)] for d in reach])
        shades = np.array([[(0.78 + 0.26 * (0.5 + 0.5 * math.cos(a)), 0.15, 1.0) for a in turns] for _ in path])
        self.piece.grid(rows, uvs, np.clip(shades * [self.rng.uniform(0.92, 1.05), 1, 1], 0, 1), caps=(True, True))

    def wreath(self, way: float, radius: float) -> None:
        """Geflochtener Kranz rund um den Kopf."""
        count = 38
        for n in range(count):
            for lean in (-1, 1):
                a = 360 * (n + (lean + 1) * 0.25) / count
                self.lock([ps.scalp(a - 4, way + lean * 0.12, radius * 0.5), ps.scalp(a + 3, way + lean * 0.07, radius * 1.05),
                           ps.scalp(a + 10, way - lean * 0.07, radius * 0.75)], radius * 1.2, radius * 0.6, tip=0.5, root=0.7, finer=3)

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


def hang(s: Strands, end: np.ndarray, low: float, lift: float = 9.0, wave: float = 0.0, coil: float = 0.0, loose: float = 11.0,
         start: float = 0.0) -> list:
    """Haare, die ab «end» frei bis zur Zeile «low» fallen: erst neben dem Kopf, dann vor oder hinter der Schulter auf dem Kleid.
    wave: weiter Schwung, coil: enge Locken (Pixel), loose: so weit stehen sie vom Kopf ab,
    start: so weit sind sie am Anfang schon weg."""
    kit = s.piece.kit
    out = end * np.array([1.0, 0, 1.0]) / max(np.hypot(end[0], end[2]), 1)
    turn, spin = s.rng.uniform(0, 6), s.rng.choice((-1, 1))
    ahead = end[2] > -4 and abs(end[0]) < 60 and end[2] > 0
    low = low + s.rng.uniform(-7, 7)
    rows = []
    count = max(int((low - end[1]) / 11), 5)
    for t in np.linspace(0.08, 1, count):
        y = end[1] + (low - end[1]) * t
        free = end * np.array([1.0, 0, 1.0]) + out * (start + (loose - start) * math.sin(min(t * 2.2, 1) * math.pi / 2))
        on = float(np.clip((y - 136) / 26, 0, 1))
        if on > 0:
            ring = kit.torso(max(y, float(kit.torso_ys[0])))
            x = float(np.clip(free[0], -47, 47)) * (1 - 0.10 * on)
            half = ring[0:15] if ahead else ring[14:29]
            order = np.argsort(half[:, 0])
            z = float(np.interp(x, half[order, 0], half[order, 2])) + (lift if ahead else -lift)
            z = max(z, free[2] * 0.8) if ahead else min(z, free[2] * 0.8)
            free = free * (1 - on) + np.array([x, 0, z]) * on
        swing = wave * math.sin(t * 7 + turn) + coil * math.sin(t * (low - end[1]) / 8.5 * spin + turn)
        deep = coil * math.cos(t * (low - end[1]) / 8.5 * spin + turn)
        side = np.array([-out[2], 0, out[0]])
        if on > 0.5:
            side = np.array([1.0, 0, 0])
        rows.append(free + side * swing + out * abs(deep) * 0.8 + (0, y, 0))
    return rows


MIDDLE_PART = ((90, 0.95), (90, 0.62), (90, 0.25), (270, 0.20), (270, 0.62))
SIDE_PART = ((112, 0.90), (118, 0.60), (125, 0.35), (200, 0.12), (262, 0.55))


def long_hair(s: Strands, low: float, part: tuple = MIDDLE_PART, wave: float = 0.0, coil: float = 0.0, width: float = 14, loose: float = 11.0,
              front: bool = True, cap: float = 4.0) -> None:
    """Offenes Haar vom Scheitel bis zur Zeile «low», in drei Lagen übereinander."""
    s.cap(cap)
    s.most_steps = 20 if coil > 0 else 14                     # lange, glatte Strähnen brauchen wenig Stufen
    line = [ps.scalp(a, w) for a, w in part]
    for level, (count, way, lifts) in enumerate(((34, 1.10, (4, 7, 5)), (30, 1.02, (5, 11, 9)), (24, 1.02, (6, 14, 12)))):
        turns = np.linspace(142, 398, count) + (level % 2) * 4
        s.parted(line, [(a, way) for a in turns], lifts, width, 5, lambda a, end: hang(s, end, low - 6 * (2 - level), 7 + 2.5 * level, wave, coil, max(loose, lifts[2]), lifts[2]), tip=0.15)
    if front:                                                 # Strähnen, die das Gesicht rahmen
        s.parted(line, [(a, 0.92) for a in (42, 36, 30, 24, 18, 138, 144, 150, 156, 162)], (5, 11, 8), width * 0.85, 4.5,
                 lambda a, end: hang(s, end, min(low, 176), 8, wave, coil, max(loose, 8), 8), tip=0.12)


def waves(s: Strands) -> None:
    long_hair(s, 206, SIDE_PART, wave=5.0)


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


# ------------------------------------------------------------------------------------------ zwanzig weitere Frisuren

def _stubble(s: Strands, cap: float, long: float, count: int, low: float = 0.0) -> None:
    """Kurz geschorene Haare. cap: so dick ist die Haube darunter; long: Länge; low: erst ab diesem Weg vom Scheitel (die Mitte bleibt frei für längeres Haar)."""
    for n in range(count):
        angle = n * 137.5
        line = hairline(angle)
        way = low + (line * 0.97 - low) * math.sqrt((n + 0.5) / count)
        path = []
        for step, rise in ((0.0, 0.2), (0.07, 0.6), (0.14, 1.0)):      # knapp über der Haube: Läge es darin, schauten nur Schnipsel heraus
            turn, end = angle + s.rng.uniform(-3, 3) * step / 0.07, way + step
            path.append(ps.scalp(turn, end, cap * (1 - 0.8 * min(end / hairline(turn), 1) ** 4) + 1.5 + long * 0.35 * rise))
        s.fuzz(path, 2.8, 0.4, 0.86)                         # schmal: Breite Büschel sehen aus wie Schuppen


def buzz_cut(s: Strands) -> None:
    s.cap(2.6, 0.80)
    _stubble(s, 2.6, 3.0, 900)


def undercut(s: Strands) -> None:
    s.cap(2.4, 0.80)
    _stubble(s, 2.4, 2.5, 560, 0.80)
    for level in range(3):                                    # oben lang, vom Seitenscheitel hinüber gelegt
        for n in range(20):
            t = n / 19 + s.rng.uniform(-0.03, 0.03)
            start = ps.scalp(132 + 96 * t, 0.66 - 0.17 * level)
            end = ps.scalp(66 - 118 * t, 0.86 - 0.05 * level)
            s.drape(start, end, (3, 9 + 3 * level + s.rng.uniform(-1.5, 2.5), 7 - level), 14, 5.5, tip=0.12)


def mohawk(s: Strands) -> None:
    s.cap(2.2, 0.80)
    _stubble(s, 2.2, 2.2, 700)
    for n in range(120):                                      # Kamm von der Stirn bis in den Nacken
        t = (n + 0.5) / 120
        way = -0.86 + 2.35 * t
        angle, far = (90, -way) if way < 0 else (270, way)
        side = s.rng.uniform(-1, 1)
        base = ps.scalp(angle, max(far, 0.02), 2) + (side * 9, 0, 0)
        high = 30 * math.sin(min(t * 1.5 + 0.35, 1.0) * math.pi / 2) * (1 - 0.45 * t)
        top = ps.scalp(angle, max(far, 0.02), 2 + high) + (side * 4, 0, 5 * (0.5 - t))
        s.lock([base, (base + top) / 2 + (side * 2, 0, 0), top], 9, 4.5, root=0.9, tip=0.06, finer=3)


def quiff(s: Strands) -> None:
    s.cap(3.0, 0.82)
    _stubble(s, 3.0, 4.0, 560, 0.72)
    for level in range(4):                                    # Reihen hintereinander, jede etwas flacher; aussen niedriger als in der Mitte
        for n in range(17 - level):
            x = (n / (16 - level) * 2 - 1) + s.rng.uniform(-0.05, 0.05)
            high = (19 - 3.5 * level) * (1 - 0.80 * abs(x) ** 1.6) + s.rng.uniform(-3.5, 3.0)
            start = over_head(x * 0.72, 0.86 - 0.19 * level, 0, 2, 2)[0]
            rise = over_head(x * 0.70 + 0.04, 0.80 - 0.19 * level, 0, 2, high * 0.62)[0]
            top = over_head(x * 0.62 + 0.10, 0.52 - 0.19 * level, 0, 2, high)[0] + (0, -1, 0)
            back = over_head(x * 0.56 + 0.14, 0.20 - 0.19 * level, 0.6, 2, high * 0.62)[0]
            s.lock([start, rise, top, back, over_head(x * 0.60, 0, 0.35, 2, 5)[1]], 13, 5.5, tip=0.10)


def slicked_back(s: Strands) -> None:
    s.cap(3.0, 0.75)
    for level in range(2):
        for n in range(34):
            x = n / 33 * 2 - 1
            s.drape(ps.scalp(90 - x * 88, hairline(90 - x * 88) * (0.96 - 0.22 * level)), ps.scalp(270 + x * 66, 1.95 - 0.16 * abs(x) * level), (2.5, 8 + 3 * level, 4), 13, 4.5, tip=0.25)


def curtains(s: Strands) -> None:
    s.cap(4.0)
    s.nape(40)
    line = [ps.scalp(a, w) for a, w in MIDDLE_PART]
    for level, lift in enumerate((8, 12)):
        s.parted(line, [(a, 1.18 if 60 < (a % 360) < 120 else 1.30) for a in np.linspace(140, 400, 34 - 6 * level)], (4, lift, 6), 15, 5.5, tip=0.2)
        s.parted(line, [(a, 1.02 + 0.10 * level) for a in (34, 42, 49, 131, 138, 146)], (6, 14, 9), 14, 5.5, tip=0.15)


def bowl_cut(s: Strands) -> None:
    s.cap(4.0)
    s.nape(44)
    for level, lift in enumerate((8, 12)):
        for n in range(44 - 8 * level):
            a = 360 * n / (44 - 8 * level) + level * 3
            front = max(math.sin(math.radians(a)), 0)
            s.drape(ps.scalp(a, 0.05), ps.scalp(a, 1.32 - 0.40 * front - 0.03 * level), (6, lift, 8), 15, 5.5, tip=0.55)


def shoulder_length(s: Strands) -> None:
    long_hair(s, 154, SIDE_PART, wave=1.5)


def long_straight(s: Strands) -> None:
    long_hair(s, 246, MIDDLE_PART, wave=0.8, width=13, loose=8)


def long_curls(s: Strands) -> None:
    long_hair(s, 196, SIDE_PART, coil=5.0, width=11, loose=17, cap=6.0)


def half_up(s: Strands) -> None:
    long_hair(s, 208, MIDDLE_PART, wave=3.0, front=False)
    tie = ps.scalp(270, 0.92, 10)
    for n in range(30):
        x = n / 29 * 2 - 1
        a = 90 - x * 104
        s.drape(ps.scalp(a, min(hairline(a), 1.0) * 0.97), tie, (3, 13, 14), 13, 5, tip=0.6, root=0.25)
    knot = ps.scalp(270, 0.92, 17)
    s.ring(knot, 8, 3.5, (0, 0.1, -1))
    s.tail([knot, knot + (0, 5, -13), knot + (0, 32, -17), knot + (0, 74, -13), knot + (0, 112, -11)], 14, 11, 2.5)


def pigtails(s: Strands) -> None:
    s.cap(4.0)
    part = [ps.scalp(90, 0.95), ps.scalp(90, 0.4), ps.scalp(270, 0.4), ps.scalp(270, 1.2), ps.scalp(270, 2.0)]
    for side in (-1, 1):
        tie = ps.scalp(90 - side * 106, 0.98, 9)
        for t in np.linspace(0, 1, 20):
            start = np.array([np.interp(t * 4, np.arange(5), np.array(part)[:, c]) for c in range(3)])
            s.drape(start, tie, (3, 9, 9), 14, 5, tip=0.6, root=0.4)
        for a in np.linspace(90 - side * 52, 90 - side * 84, 6):
            s.drape(ps.scalp(a, hairline(a) * 0.97), tie, (2, 7, 9), 12, 4.5, tip=0.6, root=0.25)
        s.ring(tie, 8, 3.5, (side, 0.1, 0))
        s.tail([tie, tie + (side * 14, 0, -1), tie + (side * 23, 22, -2), tie + (side * 23, 56, 0), tie + (side * 17, 88, 2)], 15, 12, 3.0)


def _bun(s: Strands, middle: np.ndarray, up: np.ndarray, size: float) -> None:
    up = up / np.linalg.norm(up)
    a_axis = np.cross(up, (0.2, 0.3, 1.0))
    a_axis /= np.linalg.norm(a_axis)
    b_axis = np.cross(up, a_axis)
    for level, (high, wide) in enumerate(((-0.40, 0.92), (0.15, 1.0), (0.62, 0.74), (0.95, 0.34))):
        for n in range(6):
            start = n / 6 * math.tau + level * 0.6
            s.lock([middle + up * size * (high + 0.16 * math.sin(t * math.pi)) + (a_axis * math.cos(start + t * 1.9) + b_axis * math.sin(start + t * 1.9)) * wide * size
                    for t in np.linspace(0, 1, 8)], size * 0.78, size * 0.40, tip=0.5, root=0.6, around=middle)


def space_buns(s: Strands) -> None:
    s.cap(4.0)
    part = [ps.scalp(90, 0.95), ps.scalp(90, 0.4), ps.scalp(270, 0.4), ps.scalp(270, 1.2), ps.scalp(270, 2.0)]
    for side in (-1, 1):
        tie = ps.scalp(90 - side * 100, 0.52, 6)
        for t in np.linspace(0, 1, 16):
            start = np.array([np.interp(t * 4, np.arange(5), np.array(part)[:, c]) for c in range(3)])
            s.drape(start, tie, (3, 8, 7), 14, 5, tip=0.6, root=0.4)
        for a in np.linspace(90 - side * 48, 90 - side * 172, 16):
            s.drape(ps.scalp(a, hairline(a) * 0.97), tie, (2, 7, 7), 13, 4.5, tip=0.6, root=0.25)
        _bun(s, ps.scalp(90 - side * 100, 0.52, 15), ps.scalp(90 - side * 100, 0.52) - MIDDLE, 15)


def low_bun(s: Strands) -> None:
    tie = ps.scalp(270, 1.75, 6)
    s.cap(3.5, fringe=False)
    for n in range(30):                                       # von der Stirn über den Kopf, dazu die Seiten und der Nacken
        x = n / 29 * 2 - 1
        path = over_head(x, front_line(x), 1.25, 9, 5.5)
        path[0] = over_head(x, front_line(x), 1.25, 2, 0.5)[0]     # der Ansatz steckt in der Haube
        s.lock(path + [tie], 14, 5, tip=0.5, root=0.3)
    for a in np.linspace(182, 358, 24):
        s.drape(ps.scalp(a, hairline(a) * 0.97), tie, (2, 6, 7), 14, 5, tip=0.5, root=0.25)
    _bun(s, ps.scalp(270, 1.75, 15), np.array([0.0, 0.15, -1.0]), 18)
    _loose_front(s)


def top_knot(s: Strands) -> None:
    s.cap(2.4, 0.80)
    _stubble(s, 2.4, 2.4, 520, 0.92)
    tie = ps.scalp(270, 0.45)
    for n in range(40):
        a = 360 * n / 40
        s.drape(ps.scalp(a, min(hairline(a) * 0.97, 0.90)), tie, (3, 9, 8), 14, 5, tip=0.6, root=0.3)
    _bun(s, ps.scalp(270, 0.45, 16), ps.scalp(270, 0.45) - MIDDLE, 14)


def french_braid(s: Strands) -> None:
    kit = s.piece.kit
    s.cap(4.0)
    spine = [ps.scalp(270, w, 8) for w in (0.05, 0.45, 0.85, 1.25, 1.65, 2.05)]
    for side in (-1, 1):
        for n in range(22):                                   # von der Seite her eingeflochten
            t = n / 21
            a = 90 - side * (6 + 160 * t)
            goal = np.array([np.interp(t * 5, np.arange(6), np.array(spine)[:, c]) for c in range(3)])
            s.drape(ps.scalp(a, hairline(a) * 0.97), goal, (2, 8, 7), 14, 5, tip=0.6, root=0.25)
    back = []
    for y in np.linspace(158, 262, 7):
        ring = kit.torso(float(y), 9)
        back.append(ring[21] * np.array([0.0, 1, 1]))
    s.braid(spine + back, 12.5)


def braid_crown(s: Strands) -> None:
    s.cap(4.0)
    part = [ps.scalp(90, 0.95), ps.scalp(90, 0.4), ps.scalp(270, 0.4), ps.scalp(270, 1.0), ps.scalp(270, 1.6)]
    for level in range(2):
        for n in range(40):                                   # vom Scheitel und vom Nacken zum Kranz
            a = 360 * n / 40 + level * 4
            if level == 0:
                back = float(np.clip((1 - math.sin(math.radians(a))) / 2, 0, 1))
                start = np.array([np.interp(back * 2.4, np.arange(5), np.array(part)[:, c]) for c in range(3)])
            else:
                start = ps.scalp(a, hairline(a) * 0.98)
            s.drape(start, ps.scalp(a, 0.70), (3, 8, 5), 14, 5, tip=0.6, root=0.3)
    s.wreath(0.70, 10.0)


def cornrows(s: Strands) -> None:
    s.cap(1.6, 0.55)
    for n in range(9):
        x = n / 8 * 2 - 1
        path = over_head(x, front_line(x), 1.95, 16, 3.0)
        path[0] = over_head(x, front_line(x), 1.95, 2, -1.5)[0]
        tail = hang(s, path[-1], 176, 7, loose=4)
        s.plait(path + tail, 5.4)


def dreadlocks(s: Strands) -> None:
    s.cap(4.0, 0.62)
    line = [ps.scalp(a, w) for a, w in SIDE_PART]
    for level, lift in enumerate((8, 13)):
        for n in range(30 - 6 * level):
            a = 142 + 256 * n / (29 - 6 * level)
            end = ps.scalp(a, 1.02)
            back = float(np.clip((55 - end[2]) / 110, 0, 1))
            start = np.array([np.interp(back, np.linspace(0, 1, len(line)), np.array(line)[:, c]) for c in range(3)])
            path = [on_head(start + (end - start) * t, 3 + lift * math.sin(t * math.pi / 2)) for t in np.linspace(0, 1, 6)]
            s.rope(path + hang(s, end + (0, 2, 0), 184 + s.rng.uniform(-14, 10), 8 + level * 3, wave=2.0, loose=lift + 4, start=lift + 3), 4.4)


STYLES: dict[str, Callable[[Strands], None]] = {
    "wuschel": tousled, "kurz": short_spikes, "gescheitelt": side_swept, "locken": curls, "wellen": waves, "bob": bob,
    "pferdeschwanz": high_ponytail, "tiefer_zopf": low_ponytail, "seitenzopf": side_braid, "zwei_zoepfe": two_braids, "dutt": bun,
    "stoppeln": buzz_cut, "undercut": undercut, "iro": mohawk, "tolle": quiff, "nach_hinten": slicked_back, "mittelscheitel": curtains,
    "pilzkopf": bowl_cut, "schulterlang": shoulder_length, "lang_glatt": long_straight, "lange_locken": long_curls, "afro": curls,
    "krause": curls, "halboffen": half_up, "zwei_schwaenze": pigtails, "zwei_duttli": space_buns, "tiefer_dutt": low_bun,
    "hochknoten": top_knot, "bauernzopf": french_braid, "zopfkrone": braid_crown, "cornrows": cornrows, "dreadlocks": dreadlocks}


def hair(kit: PlayerKit) -> list[Piece]:
    pieces = []
    for number, (name, style) in enumerate(STYLES.items()):
        piece = Piece(kit, "Hair_" + name, HAIR, 75.0).zone(kit.head_zone())
        strands = Strands(piece, number + 3)
        style(strands)
        piece.hair_paths = strands.paths
        pieces.append(piece)
    return pieces
