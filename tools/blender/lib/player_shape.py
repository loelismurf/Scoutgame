# Kopfform der Spielfigur. Texturen (tools/textures/build_player_textures.py), Kopf, Frisuren und Hüte
# (tools/blender/lib/player_hair.py, player_clothes.py) rechnen alle damit, darum passen sie aufeinander.
#
# Masse in Bildpixeln des Blatts char_base_teen_a: x nach links/rechts, y nach unten ab Haaransatz-Oberkante,
# z nach vorn. Winkel: 90° = vorn, 270° = hinten, 0° und 180° = seitlich.

import math

import numpy as np

CROWN_Y, EQUATOR_Y, CHIN_Y = 12.0, 60.0, 136.0
SKULL = (44.0, 48.0, 54.0, 60.0)                 # halbe Breite, Höhe, Tiefe vorn, Tiefe hinten
EYE_Y, BROW_Y, NOSE_Y, MOUTH_Y = 78.0, 66.0, 97.0, 111.0
EYE_X = 19.0
# Unterhalb der breitesten Stelle: y, halbe Breite, Tiefe vorn, Tiefe hinten
LOWER = np.array([(60, 44, 54, 60), (70, 43.6, 53.5, 60), (78, 42.5, 52.5, 58), (90, 40.5, 53, 52), (102, 37, 53.5, 43),
                  (112, 32.5, 53, 34), (121, 26, 50.5, 26), (129, 18, 46, 18), (134, 11, 41, 12), (136, 5, 36, 8)], dtype=float)
FACE_CELL = (1360, 1024)                         # Pixel pro Gesicht in player_faces.png (3 Spalten, 2 Zeilen)
FACE_ATLAS = (4096, 2048)
FACE_TOP = 10.0
CLOTHES_ATLAS = (4096, 2048)                     # Grösse von player_clothes.png
UNIFORM_AREA = (0, 0, 1536, 448)                 # Ausschnitt mit den Pfadihemden: x, y, Breite, Höhe (player_uniform.gdshader)


def head_size(y: float) -> tuple[float, float, float]:
    """Halbe Breite, Tiefe vorn und Tiefe hinten des Kopfs in Zeile y."""
    if y < EQUATOR_Y:
        share = math.sqrt(max(1 - ((EQUATOR_Y - y) / SKULL[1]) ** 2, 0.0))
        return SKULL[0] * share, SKULL[2] * share, SKULL[3] * share
    return tuple(float(np.interp(y, LOWER[:, 0], LOWER[:, i])) for i in (1, 2, 3))


def scalp(angle: float, way: float, lift: float = 0.0) -> np.ndarray:
    """Punkt auf dem Kopf. way: 0 = Scheitel, 1 = breiteste Stelle, 2.5 = Kinnhöhe. lift: Abstand von der Haut."""
    a = math.radians(angle)
    if way <= 1:
        turn = way * math.pi / 2
        y = EQUATOR_Y - SKULL[1] * math.cos(turn)
        middle = EQUATOR_Y
    else:
        y = EQUATOR_Y + (way - 1) * 50.0
        middle = y
    half, front, back = head_size(min(y, 134.0))
    point = np.array([math.cos(a) * half, y, math.sin(a) * (front if math.sin(a) > 0 else back)])
    away = point - np.array([0.0, middle, 0.0])
    return point + away / max(np.linalg.norm(away), 1e-6) * lift


HEAD_SCALE: float = 0.92                         # Kopf im Verhältnis zum Konzeptbild: Dort ist er wie bei Zeichentrickfiguren zu gross
HEAD_PIVOT = np.array([0.0, 132.0, 0.0])         # Kiefergelenk: Hier bleibt der Kopf am Hals
EYE_SHRINK: float = 0.24                         # Augen im Konzeptbild sind rund ein Viertel zu gross


def head_fit(p: np.ndarray) -> np.ndarray:
    """Verkleinert Kopf, Haare und Hüte zum Hals hin. Weiter unten (lange Haare, Zöpfe) läuft es bis auf nichts aus."""
    fade = float(np.clip((178.0 - p[1]) / 46.0, 0, 1))
    fade = fade * fade * (3 - 2 * fade)
    return p + (HEAD_PIVOT - p) * (1 - HEAD_SCALE) * fade


def eye_source(x: np.ndarray, y) -> tuple[np.ndarray, np.ndarray]:
    """Welche Stelle des grossäugigen Gesichts liegt bei (x, y)? Rund um die Augen wird es zur Pupille hin zusammengezogen."""
    dx, dy = np.abs(x) - EYE_X, np.asarray(y, dtype=float) - EYE_Y - 0.2
    grow = 1 + EYE_SHRINK * np.exp(-(np.hypot(dx, dy) / 13.0) ** 4)
    return np.where(x < 0, -1.0, 1.0) * (EYE_X + dx * grow), EYE_Y + 0.2 + dy * grow


def face_angle(t: np.ndarray) -> np.ndarray:
    """Waagrechte Stelle in der Gesichtstextur (0–1) → Winkel ab vorn (−π bis π). Vorn liegt mehr Auflösung."""
    tau = 2 * t - 1
    return math.pi * (0.35 * tau + 0.65 * tau ** 3)


def beard_area(x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """Wo ein Bart wächst (0–1): Oberlippe, Kinn, Kiefer und Koteletten, ohne die Lippen."""
    ax, y = np.abs(x), np.asarray(y, dtype=float)
    top = np.interp(ax, [0, 9, 13, 18, 25, 32, 38, 44], [104.2, 104.4, 105.5, 110.5, 108.0, 99.0, 86.0, 76.0])
    lips = ((ax / 12.5) ** 2 + ((y - 113.4) / 4.4) ** 2) ** 0.5
    return np.clip((y - top) / 1.6, 0, 1) * np.clip((lips - 0.92) / 0.18, 0, 1)
