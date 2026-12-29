# Zeichnet die 15 Knoten und 5 Bünde der Knotenkunde und schreibt data/knots/*.tres. Darf jederzeit erneut laufen:
#
#   python tools/data/make_knot_data.py
#
# Hier stehen die Wege der Seile, die Schritte und ihre Texte. XP und Fähigkeiten gehören in die .tres-Dateien
# (reward_xp, reward_skills); das Skript übernimmt sie von dort.
#
# Ein Weg ist eine Liste von Punkten (x, y, Höhe) auf dem Brett: 150 breit, 100 hoch, y nach unten. Wo sich zwei
# Seile kreuzen, liegt das mit der grösseren Höhe vorne. Eine Stange hat die Höhe 0 (Kreuzbund: senkrechte -1,
# Querstange +1); ein Seil mit kleinerer Höhe läuft hinter ihr durch.
# Nach einer Änderung prüft tests/unit/test_knot_shapes.gd jede Kreuzung.
import math
import os
import random
import re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
PROPS = {"none": 0, "pole": 1, "two_poles": 2, "parallel": 3, "crossed": 4, "three": 5, "rail": 6, "trunk": 7}
BLUE = (0.27, 0.56, 0.80)
RED = (0.85, 0.33, 0.16)
STEEL = (0.62, 0.66, 0.70)
SCARF_RED = (0.78, 0.14, 0.18)
SCARF_YELLOW = (0.95, 0.76, 0.14)
TIGHTEN = -1  # Schritt ohne Seilende: zusammenziehen
TIGHTEN_POINT = (75, 91)


def mirror_x(path):
    return [(150 - x, y, -z) for x, y, z in path]


def turn_half(path):
    """Halbe Drehung auf dem Brett: vorne bleibt vorne."""
    return [(150 - x, 100 - y, z) for x, y, z in path]


def pull(path, center, scale_x, scale_y, radius):
    """Festziehen: nahe bei «center» zusammenziehen, weiter weg immer weniger. Kreuzungen bleiben gleich."""
    result = []
    for x, y, z in path:
        dx, dy = x - center[0], y - center[1]
        t = min(math.hypot(dx, dy) / radius, 1.0)
        keep = t * t * (3 - 2 * t)
        result.append((center[0] + dx * (scale_x + (1 - scale_x) * keep),
                       center[1] + dy * (scale_y + (1 - scale_y) * keep), z))
    return result


def rope(path, start, color=BLUE, width=4.2, tight=None, metal=False):
    """tight: ein Weg oder eine Liste von Wegen, einer pro Stufe des Zusammenziehens."""
    stages = [] if not tight else tight if isinstance(tight[0], list) else [tight]
    assert all(len(stage) == len(path) for stage in stages)
    return {"path": path, "start": start, "color": color, "width": width, "tight": stages, "metal": metal}


def clove(center, scale, mirrored=False, path=None):
    """Mastwurf an einer senkrechten Stange. center = (Mitte der Stange, Höhe), scale = (quer, hoch).
    Er beginnt links und endet rechts; mirrored = umgekehrt."""
    side = -1 if mirrored else 1
    return [(center[0] + (x - 75) * scale[0] * side, center[1] + (y - 49) * scale[1], z) for x, y, z in path or MASTWURF]


# --- Samariterknoten: zwei Schlaufen, die ineinandergreifen. Beide Teile desselben Seils liegen auf derselben Seite.
SAMARITER_BLUE = [(-15, 90, 0), (25, 70, 0), (49, 60.5, -1), (62, 60, 0), (75, 66, 1), (88, 73, 0), (98, 70, 0),
                  (101, 60.5, -1), (102, 50, 0), (101, 39.5, -1), (98, 30, 0), (88, 27, 0), (75, 34, 1), (62, 40, 0),
                  (49, 39.5, -1), (25, 30, 0), (12, 24, 0)]
SAMARITER_RED = mirror_x(SAMARITER_BLUE)

# --- Achterknoten: vier Kreuzungen, immer abwechselnd drüber und drunter.
ACHTER = [(-15, 50, 0), (32, 50, 1), (50, 54, 0), (66, 61, -1), (82, 72, 0), (99, 74, 0), (113, 65, 0.5), (118, 50, 1),
          (113, 35, 0.5), (98, 27, 0), (82, 40, -1), (66, 61, 1), (50, 74, 0), (37, 67, -0.5), (32, 50, -1),
          (37, 33, -0.5), (50, 26, 0), (66, 31, 0.5), (82, 40, 1), (99, 47, 0), (118, 50, -1), (138, 50, 0)]

# --- Mastwurf: zwei Runden in derselben Richtung, beide Enden unter dem schrägen Seil.
MASTWURF = [(-15, 58, 1), (50, 57.5, 1), (69, 56.5, 1), (86, 57.5, 1), (93, 64, 0), (85, 71, -1), (65, 72.5, -1),
            (57, 69, 0), (62, 63.5, 1.5), (70, 56, 2), (80, 44, 2), (88, 35, 1.5), (93, 29, 0), (85, 25, -1),
            (65, 27, -1), (57, 35, 0), (64, 42, 1), (80, 44, 1), (100, 44, 1), (130, 44, 1)]

# --- Freundschaftsknoten (Halstuch): Jedes Ende läuft wie ein Z – vorne, hinten zurück, vorne. Vorne sind die vier Teile
# verflochten, hinten liegt ein Kreuz. Gezeichnet wie getragen: die langen Teile oben, die Zipfel unten.
def hang(path):
    """Um 45° drehen: aus «von unten nach oben» und «von links nach rechts» wird «von oben nach schräg unten»."""
    return [(75 + (y - x) * 0.7071, 47 + (x + y) * 0.7071, z) for x, y, z in path]


def scarf(a, turn, end):
    red = [(a, -80, 0), (a, -34, 0), (a, -a, -0.5), (a, 0, 0.3), (a, a, 1), (a - 1, turn - 3, 0), (a * 0.55, turn, -1),
           (2.5, a, -2), (-2.5, -a, -2), (-a * 0.55, -turn, -1), (1 - a, 3 - turn, 0), (-a, -a, 1), (-a, 0, 0.3),
           (-a, a, -0.5), (-a, end, 0)]
    yellow = [(-80, -a, 0), (-34, -a, 0), (-a, -a, -0.5), (0, -a, 0.3), (a, -a, 1), (turn - 3, 1 - a, 0),
              (turn, -a * 0.55, -1.5), (a, -2.5, -3), (-a, 2.5, -3), (-turn, a * 0.55, -1.5), (3 - turn, a - 1, 0),
              (-a, a, 1), (0, a, 0.3), (a, a, -0.5), (end, a, 0)]
    return hang(red), hang(yellow)


SCARF_LOOSE, SCARF_TIGHT = scarf(12.5, 27, 45), scarf(6.3, 14.5, 38)

# --- Spierenstich: Jedes Ende macht einen Überhandknoten um das andere Seil.
SPIEREN_BLUE = [(-15, 44, 0), (75, 44, 0), (88, 44, 0), (106, 44, 0), (117, 46, 0.5), (122, 56, 1), (115, 66, 0.5),
                (104, 69, 0), (93, 66, -0.5), (88, 56, -1), (88, 44, -1), (91, 34, 0), (99, 31, 0.5), (105, 36, 1),
                (106, 44, 1), (106, 56, 1), (104, 69, -1), (103, 84, 0)]
SPIEREN_RED = turn_half(SPIEREN_BLUE)


def push_together(path):
    """Der blaue Knoten rutscht nach links zum roten und wird dabei enger."""
    return [(x if i < 1 else 60 if i == 1 else 91 + (x - 105) * 0.65, 50 + (y - 50) * 0.8, z)
            for i, (x, y, z) in enumerate(path)]


# --- Weberknoten: dünnes Seil (blau) in der Bucht des dicken (rot).
WEBER_RED = [(165, 64, 0), (118, 64, 0), (86, 64, 0), (70, 63.5, 0), (54, 60, 0), (45, 50, 0), (54, 40, 0),
             (70, 36.5, 0), (86, 36, 0), (118, 36, 0)]
WEBER_BLUE = [(-15, 50, 0), (30, 50, 0), (45, 50, -1), (59, 49.5, 0.5), (70, 45, 2), (80, 36, 1.5), (89, 25, 0),
              (99, 24, 0), (106, 36, -1), (107, 50, -1), (106, 64, -1), (98, 76, 0), (87, 74, 0.5), (79, 63.5, 1),
              (70, 45, 1), (65, 37, 1), (58, 18, 0.5)]

# --- Maurerknoten (auch Zimmermannsstich, die Kennung im Spiel blieb): um den Stamm, um das lange Seil, dann um sich selbst drehen.
ZIMMERMANN = [(165, 49, 0), (114, 49, 0), (103, 49, 0), (95, 47, -1), (55, 47, -1), (46, 54, 0), (54, 61, 1),
              (75, 62, 1), (92, 62, 1), (104, 62, 1), (112, 57, 1.5), (115, 49, 1.5), (111, 40, 0.5), (105, 41, -0.5), (103, 49, -1),
              (101, 55, 1.7), (98, 62, 2), (94, 66.5, 1.5), (90, 62, 0.1), (86, 57.5, 1.2), (82, 62, 2),
              (78, 66.5, 1.5), (74, 62, 0.1), (70, 57.5, 1.2), (66, 62, 2), (62, 69, 1.5), (59, 76, 1.5)]


def tighten_on_log(path):
    """Die Schlaufe um das lange Seil wird klein, das Seil liegt satt am Stamm (Rand bei x = 53 und 97)."""
    def pull_x(x):
        if x < 53:
            return 53 - (53 - x) * 0.6
        return x if x < 97 else 97 + (x - 97) * 0.55 if x < 116 else 107.5 + (x - 116) * 1.23
    return [(pull_x(x), 56 + (y - 56) * 0.75, z) for x, y, z in path]


# --- Palstek: ein kleines Auge; das Ende kommt von unten herauf, geht hinten um das lange Seil und wieder hinunter.
PALSTEK = [(-15, 50, 0), (30, 50, 0), (45, 50, 1), (59, 50.5, -0.5), (70, 55, -2), (80, 64, -1.5), (89, 75, 0),
           (99, 76, 0), (106, 64, 1), (107, 50, 1), (106, 36, 1), (98, 24, 0), (87, 26, -0.5), (79, 36.5, -1),
           (70, 55, -1), (65, 63, -1), (59, 78, -0.5), (65, 91, 0), (85, 94, 0), (122, 90, 0), (141, 68, 0),
           (136, 44, 0), (122, 36, 0), (106, 36, 0), (86, 36, 0), (70, 36.5, 0), (54, 40, 0), (45, 50, 0),
           (54, 60, 0), (70, 63.5, 0), (86, 64, 0), (106, 64, 0), (126, 64, 0)]


# --- Bausteine -----------------------------------------------------------------------------------------------------------

def half_hitches(origin, turn, size):
    """Zwei gegengleiche halbe Schläge um ein gerades Seilstück («abbrezeln»). «origin» liegt auf diesem Stück beim
    Pfosten; die Schläge wandern davon weg. turn = (sx, sy): Richtung weg vom Pfosten und Seite, von der das Ende kommt
    (je 1 oder -1). Der erste Schlag geht zuerst über das Seil, der zweite zuerst dahinter durch."""
    first = [(2, 14, 0), (15, 0, 1.4), (17, -11, 0.5), (11, -14, 0), (5, 0, -1.4), (6, 9.5, 1.2), (11, 18, 0.6)]
    mirror = 40  # doppelter Abstand der Spiegelachse zwischen den Schlägen
    second = [(mirror - du, dv, z) for du, dv, z in reversed(first)]
    second[-1] = (mirror + 5, 19, -0.6)  # das lose Ende schaut unter der Schlaufe hervor
    return [(origin[0] + du * size * turn[0], origin[1] + dv * size * turn[1], z) for du, dv, z in first + second]


def spread(value, middle, inner, outer, end, factor, near):
    """Zusammenziehen in einer Richtung: bis «inner» mit «near», bis «outer» mit «factor», danach zurück zur Kante «end»."""
    distance = abs(value - middle)
    side = 1 if value > middle else -1
    if distance <= inner:
        moved = distance * near
    elif distance <= outer:
        moved = inner * near + (distance - inner) * factor
    elif distance <= end:
        start = inner * near + (outer - inner) * factor
        moved = start + (distance - outer) * (end - start) / (end - outer)
    else:
        moved = distance
    return middle + side * moved


def squeeze(path, inner=12, outer=27, end=48, factor=0.55, axes="xy", near=0.94):
    return [(spread(x, 75, inner, outer, end, factor, near) if "x" in axes else x,
             spread(y, 50, inner, outer, end, factor, near) if "y" in axes else y, z) for x, y, z in path]


# --- Flaschenknoten (Päckli-, Zauberknoten): ein Auge, durch das man eine Bucht zieht. Zieht man sie heraus, ist er weg.
FLASCHE = [(-15, 62, 0), (28, 62, 0), (50, 62, 0), (72, 62, 0.4), (93, 61, 0.4), (105, 50, 0), (102, 34, 0), (88, 28, 0), (70, 28, 0),
           (52, 34, 0), (48, 48, 0.6), (52, 63, 1.4), (62, 77, 0), (72, 76, -0.6), (74, 61, -1), (75, 44, 0.2),
           (75, 28, 1.2), (74, 13, 0.8), (80, 5.5, 0.6), (87, 13, 0.8), (88, 29, 1.2), (88, 44, 0.2), (88, 61, -1),
           (92, 76, -0.4), (108, 81, 0), (140, 81, 0)]

# --- Fuhrmann: wie der Flaschenknoten, aber das Auge ist mehrmals verdreht. Er hält mehr und löst sich trotzdem leicht.
FUHRMANN = [(-15, 90, 0), (48, 90, 0), (66, 84, 0.6), (75, 76, 1), (82, 69, 0), (75, 62, -1), (68, 55, 0), (75, 48, 1), (90, 39, 0),
            (94, 25, 0), (84, 13, 0), (66, 13, 0), (56, 25, 0), (60, 39, 0), (75, 48, -1), (82, 55, 0), (75, 62, 1),
            (68, 69, 0), (75, 76, -1), (86, 85, 0), (102, 84, 0), (112, 66, 0), (112, 40, 0), (106, 32, 0), (94, 29.5, -1),
            (75, 29, 0), (56, 28.5, 1), (38, 27, 0.5), (31, 22.5, 0), (38, 18, 0.5), (58, 18.5, 1), (75, 19, 0),
            (93, 19, -1), (112, 18, 0), (124, 28, 0), (125, 60, 0), (130, 78, 0), (142, 86, 0)]

# --- Brezel (Schifferknoten): einmal um den Ast, dann zwei gegengleiche halbe Schläge um das lange Seil.
BREZEL = [(165, 38, 0), (128, 38, 0), (94, 38, 0), (75, 38, 1), (62, 45, 0), (75, 52, -1)] + half_hitches((88, 38), (1, 1), 1.0)


def brezel_tight(path):
    def pull_x(x):
        return x if x <= 84 else 84 + (x - 84) * 0.55 if x <= 134 else 111.5 + (x - 134) * 1.73
    return [(pull_x(x), 40 + (y - 40) * 0.62, z) for x, y, z in path]


# --- Doppelter Achter: ein Achter, eine Schlaufe, und das Ende fährt dem ganzen Achter nochmals nach.
def beside(path, distance):
    """Dieselbe Linie, um «distance» zur Seite verschoben."""
    result = []
    for i, (x, y, z) in enumerate(path):
        before, after = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        dx, dy = after[0] - before[0], after[1] - before[1]
        length = math.hypot(dx, dy) or 1
        result.append((x - dy / length * distance, y + dx / length * distance, z))
    return result


TRUNK, TRUNK_WIDTH = (116, 50), 30


def around_trunk(distance):
    """Neun Punkte eng um den Stamm, von unten links rechts herum nach oben links. distance = Seil bis Stammmitte."""
    return [(TRUNK[0] + distance * math.cos(math.radians(angle)), TRUNK[1] + distance * math.sin(math.radians(angle)), 0)
            for angle in (126, 98, 68, 34, 0, -34, -68, -98, -126)]


def doppel_achter(middle, scale, gap, around=None):
    """Der Achter links, rechts die grosse Schlaufe um den Stamm. gap = halber Abstand der beiden Seile."""
    small = [(-15 if x < 0 else middle + (x - 75) * scale[0], 50 + (y - 50) * scale[1], z * 1.2) for x, y, z in ACHTER[:-1]]
    right = middle + 43 * scale[0]
    around = around or [(96, 64, 0), (107, 74, 0), (121, 75, 0), (135, 67, 0), (141, 50, 0), (135, 33, 0), (121, 25, 0), (107, 26, 0), (96, 36, 0)]
    beside_knot = right + (92 - right) * 0.55
    loop = [(beside_knot, 50 + gap + 1.5, 0)] + around + [(beside_knot, 50 - gap - 1.5, 0)]
    back = list(reversed(beside(small, -gap)))[:-2]
    return beside(small, gap) + loop + back + [(max(middle - 43 * scale[0] - 12, 6), 50 - gap, 0)]


DOPPEL_ACHTER = doppel_achter(47, (0.68, 1.0), 2.1)
# Festgezogen: Der Achter rutscht zum Stamm, und die Schlaufe liegt rundum an (halber Stamm + halbes Seil).
DOPPEL_ACHTER_TIGHT = doppel_achter(71, (0.40, 0.52), 1.6, around_trunk(TRUNK_WIDTH / 2 + 1.7))

# --- Anker: Die Schlaufe liegt um die Stange, beide Enden gehen unter dem Querstück durch.
ANKER = [(67, 112, 0), (67, 86, 0), (67, 70, -0.2), (67, 58, 0.6), (67, 42, 1), (65, 27, 0), (60, 42, -1), (54, 58, 0), (55, 68, 0.8),
         (67, 71, 1.4), (83, 71, 1.4), (95, 68, 0.8), (96, 58, 0), (90, 42, -1), (85, 27, 0), (83, 42, 1), (83, 58, 0.6),
         (83, 70, -0.2), (83, 94, 0)]


def anker_tight(path):
    return [(75 + (x - 75) * 0.8, y if y < 45 or y > 90 else 45 + (y - 45) * 0.62 if y <= 72 else 61.7 + (y - 72) * 1.57, z) for x, y, z in path]


# --- Prusik: wie der Anker, aber jede Seite geht zweimal um das dicke Hauptseil.
HAUPTSEIL = [(x, 40, 0) for x in range(-15, 166, 15)]
PRUSIK_HEIGHTS = [0, 0, -0.2, 0.6, 1, 0, -1, 0, 1, 0, -1, 0, 0.8, 1.4]


def prusik(beside_middle, down):
    """beside_middle = Abstand von der Mitte, down = Höhe auf dem Brett, je für einen Punkt der linken Hälfte."""
    half = [(75 - x, y, z) for x, y, z in zip(beside_middle, down, PRUSIK_HEIGHTS)]
    path = half + [(150 - x, y, z) for x, y, z in reversed(half[1:])]
    path[-1] = (path[-1][0], 94, 0)
    return path


PRUSIK = prusik([5, 5, 5, 5, 5, 7, 10.5, 13, 15.5, 18, 22.5, 27, 25, 5], [112, 88, 73, 58, 40, 25, 40, 55, 40, 25, 40, 58, 71, 74])
# Festgezogen: Windung an Windung, und das Querstück sitzt direkt am Hauptseil.
PRUSIK_TIGHT = prusik([1.7, 1.7, 1.7, 1.7, 1.7, 2.6, 3.4, 4.2, 5.1, 6.0, 6.9, 8.6, 7.6, 1.7], [112, 78, 51.6, 47.5, 40, 32.6, 40, 47, 40, 32.6, 40, 47.5, 51.2, 51.8])

# --- Spanner mit Befestigung: Flaschenknoten im Seil, um den Pfosten, durch einen Karabiner in der Schlaufe zurück, spannen und
# über beide Seile abbrezeln.
SPANNER_POLE = 130
SPANNER_EYE = [(-15, 26, 0), (4, 26, 0), (14, 26, 0), (24, 26, 0.4), (34, 26, 0.4), (41, 32, 0), (39, 41, 0), (32, 44, 0), (22, 44, 0),
               (13, 41, 0), (11, 34, 0.6), (13, 25.5, 1.4), (18, 17, 0), (23.5, 17, -0.6), (25, 26, -1), (24, 35, 0.2), (23, 44, 1.2)]


def both_ropes_brezel(start, low, high, size):
    """Zwei gegengleiche halbe Schläge um zwei Seile zusammen (oben bei high, unten bei low), von links nach rechts."""
    def spot(du, side, extra, z):
        return (start + du * size, (low + extra) if side > 0 else (high - extra), z)
    first = [spot(3, 1, 6.5, 0), spot(13, 1, 0, 1.4), spot(16, -1, 0, 1.4), spot(16, -1, 4.5, 0.4), spot(11, -1, 6, 0), spot(6, -1, 0, -1.4), spot(5, 1, 0, -1.4),
             spot(6.8, 1, 4.1, 2.0), spot(13, 1, 9, 0.6)]
    mirror = 2 * start + 40 * size
    second = [(mirror - x, y, z) for x, y, z in reversed(first)]
    second[-1] = (mirror - start + 4 * size, low + 9.5, -0.6)  # das lose Ende schaut unter der Schlaufe hervor
    return first + second


def spanner(stage):
    """stage 0 = locker, 1 = gespannt, 2 = auch die Brezel sitzt."""
    if stage == 0:
        eye = SPANNER_EYE
        bight = [(22.5, 53, 0.2), (24, 62, 0.2), (30, 66, 0.2), (36, 62, 0.2), (36, 54, 0.3), (33, 44, 1.2), (32.5, 35, 0.2), (32, 26, -1), (35, 17, -0.4)]
        around = [(47, 13, 0), (90, 14, 0), (118, 16, 0.4), (130, 18, 1), (142, 32, 0), (130, 52, -1), (112, 62, 0), (84, 70, 0)]
        ring, half = (32, 73), (5.5, 11)
        through = [(52, 74, 0), (38, 75, 1.2), (34, 76, 0), (31, 77.5, 0), (27.4, 79.5, -1.2), (23, 85, 0), (28, 92, 0), (50, 92, 0)]
        low, high = 71, 14
    else:
        eye = [(x if x < 0 else 17 + (x - 26) * 0.5, 38 + (y - 30) * 0.5, z) for x, y, z in SPANNER_EYE]
        bight = [(16.5, 49.5, 0.2), (20, 54.5, 0.2), (27, 56, 0.2), (31, 52.5, 0.2), (27, 48.5, 0.3), (21.5, 45, 1.2), (20.5, 40.5, 0.2), (20.3, 36, -1), (22.5, 32.5, -0.4)]
        around = [(33, 35, 0), (90, 40, 0), (118, 42, 0.4), (130, 43, 1), (139.5, 47, 0), (130, 51.5, -1), (112, 52, 0), (84, 53, 0)]
        ring, half = (36, 54.5), (9.5, 5)
        through = [(56, 53.5, 0), (46, 53.5, 1.2), (40.5, 53, 0), (38.5, 55, 0), (43.5, 57.5, -1.2), (47, 59, 0), (51, 60.5, 0), (57, 62.5, 0)]
        low, high = 53.2, 38.5
    brezel = both_ropes_brezel(60, low, high, 0.95) if stage < 2 else both_ropes_brezel(52, low - 0.2, high - 0.8, 0.5)
    if stage == 2:
        around = [(x, y + (1.5 if x < 60 else 0), z) for x, y, z in around]
        through[-2:] = [(49, 59, 0), (51.5, 59.5, 0)]
        brezel = [(x, y if low >= y >= high else low + (y - low) * 0.6 if y > low else high - (high - y) * 0.6, z) for x, y, z in brezel]
    path = eye + bight + around + through + brezel
    reaches = {"auge": 12, "bucht": len(eye) + 7, "pfosten": len(eye + bight + around) - 1, "karabiner": len(eye + bight + around) + 5,
               "zurueck": len(eye + bight + around + through) - 1, "ende": len(path) - 1}
    # Der Karabiner: ein Ring, der die Schlaufe und das zurückkommende Seil verbindet. Er liegt abwechselnd vorne und hinten.
    turns = [(-90, 0), (-82, 0), (-45, -1.4), (0, 0), (45, 0), (90, 0), (135, 0), (180, 0), (225, 1.4), (261, 0), (269, 0)]
    if stage > 0:  # gespannt liegt er waagrecht: links die Schlaufe, rechts das Seil
        turns = [(180, 0), (188, 0), (232, -1.4), (290, 0), (325, 0), (360, 0), (395, 0), (430, 0), (488, 1.4), (531, 1.3), (539, 1.2)]
    carabiner = [(ring[0] + half[0] * math.cos(math.radians(turn)), ring[1] + half[1] * math.sin(math.radians(turn)), z) for turn, z in turns]
    return path, reaches, carabiner


SPANNER, SPANNER_AT, KARABINER = spanner(0)
SPANNER_STAGES = [spanner(1)[0], spanner(2)[0]]
KARABINER_STAGES = [spanner(1)[2], spanner(2)[2]]


# --- Bünde ---------------------------------------------------------------------------------------------------------------
# Stangen über Kreuz: senkrecht Höhe -1, quer Höhe +1. Vorne über beide heisst z = 2, hinten durch z = -2.
# stage: 0 = locker, 1 = der Bund ist zusammengezogen, 2 = auch die Brezel sitzt.
# Zusammengezogen liegt alles an: Stangen reichen 8 von der Mitte weg, das Seil ist 2,3 dick, also liegt es bei 9,2 am Holz an.
def begin_on_upright(tight_at=None):
    """Mastwurf unten an der senkrechten Stange. tight_at = Höhe auf dem Brett, wenn er eng am Bund sitzt."""
    wide, high, y_middle = (0.52, 0.24, tight_at) if tight_at else (0.85, 0.4, 86.5)
    path = [(75 + (x - 75) * wide, y_middle + (y - 49) * high, z * 0.6 - 1) for x, y, z in MASTWURF[:-1]]
    path[0] = (-15, path[1][1], path[1][2])
    return path + [(87.5, y_middle - 4.5, 0.5) if tight_at else (92, 80, 0.5)]


def frapping(turns, reach=23.5, gap=3.2):
    """Würgeschläge: zwischen den Stangen im Kreis um die Seile herum. reach = Abstand von der Mitte, gap = zum nächsten."""
    path = []
    for turn in range(turns):
        out, lift = reach + turn * gap, turn * 0.9  # jeder Schlag liegt etwas über dem davor
        right, left, top, bottom = 75 + out, 75 - out, 50 - out, 50 + out
        path += [(right - 0.6, bottom - 4, 0)] + [(x, y, lift) for x, y in [(right, 50), (right - 0.6, top + 4), (right - 4, top + 0.6), (75, top),
                                           (left + 4, top + 0.6), (left + 0.6, top + 4), (left, 50), (left + 0.6, bottom - 4), (left + 4, bottom - 0.6)]] + [(75, bottom, lift * 2)]
    return path


def end_on_crossbar(tight, aside=0):
    """Brezel: um die Querstange, dann zwei gegengleiche halbe Schläge um das eigene Seil. tight = fest an Bund und Stange,
    aside = so viel näher beim Bund."""
    if tight:
        return [(x - aside, y, z) for x, y, z in
                [(101, 67, 2.4), (108, 67.5, 0.6), (117.5, 66.5, 0.6), (120.8, 60, 1.4), (121, 50, 2), (120.2, 41.5, 1.2), (118.6, 39.8, 0.6), (117.3, 42, 0), (117.2, 50, 0), (117, 59, 0)]
                + half_hitches((117, 67.6), (-1, -1), 0.3)]
    return [(104, 82, 2.0), (124, 83, 0), (138, 78, 0.6), (142, 64, 1.4), (142, 50, 2), (139, 36, 1.2), (135, 34, 0.6), (131, 40, 0), (130, 50, 0), (130, 60, 0)] \
        + half_hitches((131, 83), (-1, -1), 0.55)


def kreisbund(stage=0):
    tight = stage > 0
    path = begin_on_upright(82 if tight else None)
    reaches = {"mastwurf": len(path) - 1}
    for turn in range(4):
        out = 10 + turn * 2.35 if tight else 11.5 + turn * 2.9
        right, left, top, bottom = 75 + out, 75 - out, 50.5 - out, 49.5 + out
        # Das Seil vom Mastwurf herauf liegt vor den unteren Windungen.
        path += [(right, bottom, 0.5 if turn == 0 else 0), (right, 58, 2), (right, 42, 2), (right, top + 1, 0)]
        reaches.setdefault("hinauf", len(path) - 1)
        path += [(84, top, -2 - turn * 0.5), (66, top, -2 - turn * 0.5), (left, top + 1, 0)]
        reaches.setdefault("hinten", len(path) - 1)
        path += [(left, 42, 2), (left, 58, 2), (left, bottom, 0)]
        reaches.setdefault("hinunter", len(path) - 1)
        path += [(66, bottom + 1, -2 - turn * 0.5), (84, bottom + 1, -2 - turn * 0.5)]
        reaches.setdefault("runde", len(path) - 1)
    path.append((92.5, 67.5, -1) if tight else (95.5, 71, -1))
    reaches["runden"] = len(path) - 1
    path += frapping(2, 19.4, 2.35) if tight else frapping(2)
    reaches["wuergen"] = len(path) - 1
    path += end_on_crossbar(stage == 2, 5)
    reaches["ende"] = len(path) - 1
    return path, reaches


def kreuzbund(stage=0):
    """Übers Kreuz: vorne schräg hinauf, oben hinten durch, vorne schräg nach unten, unten hinten durch."""
    tight = stage > 0
    path = begin_on_upright(77 if tight else None)
    reaches = {"mastwurf": len(path) - 1}
    height = 1.8
    for turn in range(3):
        # aside = Seil neben Seil auf der Schräge, wide und high = Ecke des Kreuzes, back = hinten durch (Abstände von der Mitte).
        aside = (turn - 1) * (1.7 if tight else 2.6)
        wide, high, back = (10.3, 10.6, 12 + turn * 0.6) if tight else (13.5, 14, 17 + turn * 2.6)
        near, far = aside * 0.5, aside * 1.5  # aussen am Kreuz liegen die Seile mehr übereinander als nebeneinander
        behind = 8.8 if tight else 10
        path += [(75 + wide + near, 50 + high - far, height), (75 + aside, 50 - aside, height), (75 - wide + near, 50 - high - far, height)]
        reaches.setdefault("hinauf", len(path) - 1)
        path += [(75 - behind, 50 - back, -2 - turn), (75 + behind, 50 - back, -2 - turn)]
        reaches.setdefault("hinten", len(path) - 1)
        height += 0.5
        path += [(75 + wide + near, 50 - high + far, height), (75 + aside, 50 + aside, height), (75 - wide + near, 50 + high + far, height)]
        reaches.setdefault("hinunter", len(path) - 1)
        height += 0.5
        path += [(75 - behind, 50 + back, -2.5 - turn), (75 + behind, 50 + back, -2.5 - turn)]
        reaches.setdefault("runde", len(path) - 1)
    path.append((88.5, 63.5, -0.6) if tight else (95.5, 72, -0.6))
    reaches["runden"] = len(path) - 1
    path += frapping(2, 14.2, 2.35) if tight else frapping(2)
    reaches["wuergen"] = len(path) - 1
    path += end_on_crossbar(stage == 2, 11)
    reaches["ende"] = len(path) - 1
    return path, reaches


# Stangen nebeneinander (Höhe 0): vorne z = 2, hinten z = -2, Würgeschläge noch weiter vorne und hinten (3,5).
def beside_end(pole, y, tight):
    """Brezel an der rechten Stange, oben über den Windungen. pole = (linker, rechter Rand), y = Höhe."""
    left, right = pole
    if tight:
        return [(right + 6, y + 8.5, 0), (right + 12, y + 8, 0), (right + 16, y + 4, 0), (right + 13, y + 0.3, 0), (right + 3, y, 0.5), ((left + right) / 2, y - 0.4, 2),
                (left - 1.2, y - 2.6, 0), ((left + right) / 2, y - 4.6, -2), (right + 1.5, y - 4.6, 0.6)] + half_hitches((right + 1.5, y), (1, -1), 0.26)
    return [(right + 14, y + 25, 0), (min(right + 40, 135), y + 23, 0), (min(right + 51, 145), y + 13, 0), (min(right + 42, 136), y, 0), (right + 10, y, 0.5),
            ((left + right) / 2, y, 2), (left - 3.5, y - 5, 0), ((left + right) / 2, y - 9, -2), (right + 3, y - 9, 0)] \
        + half_hitches((right + 4, y), (1, -1), 0.6)


PARALLEL_GAP = 23  # wie KnotData.PARALLEL_GAP; die Stangen sind 15 dick, dazwischen hat das Seil Platz


def parallelbund(stage):
    """stage 0 = Windungen locker, 1 = ganz zusammengezogen, 2 = auch die Brezel sitzt."""
    pitch, first = (5.0, 77) if stage == 0 else (2.5, 71)
    left = 75 - PARALLEL_GAP / 2  # Mitte der linken Stange; der Mastwurf hat rechts von ihr Platz, ohne die andere zu berühren
    path = clove((left, 87), (0.53, 0.4), path=MASTWURF[:-1]) if stage == 0 else clove((left, 78.5), (0.51, 0.26), path=MASTWURF[:-1])
    path[0] = (-15, path[1][1], path[1][2])
    path.append((86, first + 3 if stage == 0 else first + 1.6, 2))
    reaches = {"mastwurf": len(path) - 1}
    reach = PARALLEL_GAP / 2 + (11.5 if stage == 0 else 9.4)
    y = first
    for turn in range(7):
        rise = pitch / 5.6
        path += [(75 + reach, y, 0), (75 + reach - 4, y - 0.8 * rise, -1.3), (75, y - 1.6 * rise, -2), (75 - reach + 4, y - 2.2 * rise, -1.3), (75 - reach, y - 2.8 * rise, 0),
                 (75 - reach + 4, y - 3.4 * rise, 1.3), (75, y - 4 * rise, 2), (75 + reach - 4, y - 4.8 * rise, 1.3)]
        reaches.setdefault("runde", len(path) - 2)
        y -= pitch
    path += [(75 + reach, y, 0), (84, y - (4 if stage == 0 else 2.2), -2)]
    reaches["runden"] = len(path) - 1
    bottom = first + (5 if stage == 0 else 0.6)
    for turn in range(2):
        x = 72.6 + turn * 3.8 if stage == 0 else 73.2 + turn * 2.45
        path += [(x, y - 7 if stage == 0 else y - 4, 1.5), (x, y + (6 if stage == 0 else 2), 3.5), (x, (y + bottom) / 2, 3.5), (x, bottom, 3.5),
                 (x + 1, bottom + (4 if stage == 0 else 3.2), 0), (x + 1.2, bottom, -3.5), (x + 1.2, (y + bottom) / 2, -3.5), (x + 1.2, y + (6 if stage == 0 else 2), -3.5)]
    reaches["wuergen"] = len(path) - 1
    path += [(86, y - (5 if stage == 0 else 4), -3)]
    right_pole = (75 + PARALLEL_GAP / 2 - 7.5, 75 + PARALLEL_GAP / 2 + 7.5)
    path += beside_end(right_pole, 17 if stage == 0 else y - 12, stage == 2) if stage != 1 else beside_end(right_pole, y - 25, False)
    reaches["ende"] = len(path) - 1
    return path, reaches


# Zwei Stangen in schiefem Winkel: Die Mitte des Seils liegt links neben dem Kreuz. Nach oben und nach unten macht jede Hälfte dasselbe:
# ein ganzer Mastwurf um beide Stangen, dann Windungen nach aussen.
def schiefer_bund(stage):
    """stage 0 = locker, 1 = Bund zusammengezogen, 2 = auch der Samariter sitzt."""
    tight = stage > 0

    def edge(y):
        return 6.5 + abs(y - 50) * 0.33

    middle, tall, pitch = (36.5, 0.36, 4.6) if not tight else (39.5, 0.25, 2.4)
    around = edge(middle) + (2 if not tight else 1)
    # Die vordere Stange hat die Höhe 1: Was vorne liegt, muss darüber, was hinten liegt, unter -1.
    hitch = [(x, hy, z + 1 if z > 0 else z * 1.8) for x, hy, z in clove((75, middle), (around / 18, tall), path=MASTWURF[1:-1])]
    half = [(75 - around - 4, 49.98, 0), (75 - around - 4, 47, 0)]  # oben und unten berühren sich nicht ganz, sonst gälte es als Kreuzung
    half += hitch[1:-1]
    reaches = [len(half) - 1]
    y = middle - 24 * tall - (3.6 if not tight else 2.2)
    half.append((75 + around + (3.5 if not tight else 2.4), middle - 6, 0))
    for _ in range(3):
        side = edge(y) + (2 if not tight else 1)
        inside = side - 2.6
        half += [(75 + side, y + pitch * 0.2, 0), (75 + inside, y + pitch * 0.05, -1.6), (75, y - pitch * 0.12, -2), (75 - inside, y - pitch * 0.28, -1.6), (75 - side, y - pitch * 0.4, 0),
                 (75 - inside, y - pitch * 0.48, 1.8), (75, y - pitch * 0.62, 2), (75 + inside, y - pitch * 0.75, 1.8)]
        y -= pitch
    half.append((75 + edge(y) + 2.5, y, 0))
    reaches.append(len(half) - 1)
    upper, lower = list(half), [(x, 100 - py, z) for x, py, z in half]
    upper_at, lower_at = list(reaches), list(reaches)
    top, bottom = y, 100 - y
    # Zusammenziehen: das obere Ende geht zweimal hinten hinunter und vorne hinauf, durch die Lücken zwischen den Stangen.
    for turn in range(2):
        x = 73 + turn * 3.4 if not tight else 73.2 + turn * 2.3
        near = 6 if not tight else 3
        upper += [(x, top - near / 2, -3.5), (x, 38, -3.5), (x, 62, -3.5), (x, bottom + near / 2, -3.4), (x + 1.2, bottom + near, 0), (x + 1.2, bottom + 1, 3.6),
                  (x + 1.2, 62, 4.2), (x + 1.2, 38, 4.2), (x + 1.2, top - 1, 3.6), (x + 1.4, top - near, 0)]
    upper_at.append(len(upper) - 1)

    # Rechts daneben treffen sich beide Enden zu einem Samariter (liegend, klein).
    def lying(points):
        if stage < 2:
            return [(126 - (py - 45) * 0.72, 50 + (px - 75) * 0.5, z) for px, py, z in points]
        return [(113 - (py - 45) * 0.62, 50 + (px - 75) * 0.42, z) for px, py, z in pull(points, (75, 50), 0.42, 0.42, 80)]
    red, blue = lying(SAMARITER_BLUE[2:]), lying(SAMARITER_RED[2:])
    if stage < 2:
        upper += [(94, top - 1, 0), (104, 34, 0)] + red
        lower += [(98, 76, 0), (106, 66, 0)] + blue
    else:
        upper += [(92, top + 2, 0), (101, 38, 0)] + red
        lower += [(97, 70, 0), (102, 62, 0)] + blue
    return upper, upper_at, lower, lower_at


# Dreibein: Stangen bei x = 45–57, 69–81 und 93–105. Das Seil läuft abwechselnd vorne und hinten durch.
WEAVE_X = [41, 51, 63, 75, 87, 99, 109]


def dreibeinbund(stage):
    """stage 0 = locker, 1 = links zusammengezogen, 2 = ganz zusammengezogen, 3 = auch der Mastwurf am Schluss sitzt."""
    lines, loose, tight, center = 6, 6.4, 2.45, 58

    def line_y(line, x):
        """Höhe der Linie. Nach dem ersten Zusammenziehen liegen die Seile links schon beieinander, rechts noch nicht."""
        part = 0 if stage == 0 else 1 if stage > 1 else min(max((87 - x) / 24, 0), 1)
        return center + ((lines - 1) / 2 - line) * (loose + (tight - loose) * part)

    start = line_y(0, 51)
    path = clove((51, start + (13 if stage == 0 else 9)), (0.52, 0.36 if stage == 0 else 0.26), path=MASTWURF[:-1])
    path[0] = (-15, path[1][1], path[1][2])
    path.append((62, start + (3 if stage == 0 else 2), 0))
    reaches = {"mastwurf": len(path) - 1}
    for line in range(lines):
        to_right = line % 2 == 0
        # Hin: hinter der mittleren, vor der dritten. Zurück genau umgekehrt.
        for index in range(3, 6) if to_right else range(5, 0, -1):
            x = WEAVE_X[index]
            pole = {1: -2, 3: 2, 5: -2}.get(index, 0)  # auf dem Rückweg
            path.append((x, line_y(line, x), -pole if to_right else pole))
        if to_right:
            path.append((WEAVE_X[6] - (0 if stage < 2 else 2), (line_y(line, 109) + line_y(line + 1, 109)) / 2, 0))
            reaches.setdefault("hin", len(path) - 1)
        else:
            reaches.setdefault("runde", len(path) - 1)
            following = line_y(line + 1, 51)
            path += [(WEAVE_X[0] + (0 if stage == 0 else 2), (line_y(line, 41) + following) / 2, 0), (51, following, 2)]
            if line < lines - 1:
                path.append((63, line_y(line + 1, 63), 0))
    reaches["runden"] = len(path) - 1

    def frap(middle, squeezed):
        top, bottom = line_y(lines, middle), line_y(-1, middle)
        near = 3 if not squeezed else 1
        turns = []
        for turn in range(2):
            x = middle - 2.6 + turn * 3.8 if not squeezed else middle - 2 + turn * 2.4
            turns += [(x, top - near, 1.5), (x, top + 4, 3.5), (x, bottom - 4, 3.5), (x + 0.8, bottom + near, 0), (x + 1.2, bottom - 4, -3.5), (x + 1.2, top + 4, -3.5)]
        return turns, top - near

    left, top_left = frap(63, stage >= 1)
    path += left
    reaches["links"] = len(path) - 1
    right, top_right = frap(87, stage >= 2)
    path += [(68, top_left - 2, -3), (75, min(top_left, top_right) - 2.5, -3), (81, top_right - 2, -2.5)] + right
    reaches["rechts"] = len(path) - 1
    # Mastwurf an der mittleren Stange, direkt über dem Geflecht: Er kommt von rechts und endet links.
    if stage < 3:
        end = clove((75, line_y(lines, 75) - 20), (0.56, 0.42), True, MASTWURF[1:])
        path += [(88.5, top_right - 4, -1)] + end
    else:
        end = clove((75, line_y(lines, 75) - 8.5), (0.46, 0.25), True, MASTWURF[1:])
        path += [(87, top_right - 1.5, -1)] + end
    path[-1] = (60.5, path[-2][1] - 0.5, 1)
    reaches["ende"] = len(path) - 1
    return path, reaches


KREIS, KREIS_AT = kreisbund()
KREIS_STAGES = [kreisbund(stage)[0] for stage in (1, 2)]
KREUZ, KREUZ_AT = kreuzbund()
KREUZ_STAGES = [kreuzbund(stage)[0] for stage in (1, 2)]
PARALLEL, PARALLEL_AT = parallelbund(0)
PARALLEL_STAGES = [parallelbund(stage)[0] for stage in (1, 2)]
SCHIEF_OBEN, SCHIEF_OBEN_AT, SCHIEF_UNTEN, SCHIEF_UNTEN_AT = schiefer_bund(0)
SCHIEF_OBEN_STAGES = [schiefer_bund(stage)[0] for stage in (1, 2)]
SCHIEF_UNTEN_STAGES = [schiefer_bund(stage)[2] for stage in (1, 2)]
DREIBEIN, DREIBEIN_AT = dreibeinbund(0)
DREIBEIN_STAGES = [dreibeinbund(stage)[0] for stage in (1, 2, 3)]

# Jeder Schritt: (Seil, Wegpunkt am Ende des Schritts, Text am Punkt, Anleitung) und wenn nötig ein Wörterbuch:
#   "tighten": True   danach zieht sich der Knoten zusammen, eine Stufe weiter (bei TIGHTEN immer)
#   "shown": n        der Punkt erscheint erst nach n Schritten (bei TIGHTEN erst, wenn er an der Reihe ist)
#   "with_last": True darf auch vor dem Schritt davor kommen (Schritte desselben Seils bleiben in ihrer Reihenfolge)
KNOTS = [
    {"id": "samariterknoten", "name": "Samariterknoten", "xp": 20, "skills": ["handwerk", "erste_hilfe"],
     "use": "Flacher Knoten für Verbände und Dreieckstücher. Nie zum Verbinden von Seilen, an denen jemand hängt.",
     "ropes": [rope(SAMARITER_BLUE, 2, BLUE, tight=pull(SAMARITER_BLUE, (75, 50), 0.5, 0.45, 76)),
               rope(SAMARITER_RED, 1, RED, tight=pull(SAMARITER_RED, (75, 50), 0.5, 0.45, 76))],
     "steps": [
         (0, 10, "blau nach rechts", "Leg das blaue Ende nach rechts. Die Spitze schaut nach oben."),
         (1, 5, "rot darüber und darunter", "Leg das rote Ende über das blaue und zieh es darunter durch."),
         (1, 10, "rot nach oben", "Hol das rote Ende vorne wieder herauf. Das ist ein halber Knoten."),
         (0, 16, "blau hinter rot", "Jetzt umgekehrt: Leg das blaue Ende nach links, hinter dem roten durch."),
         (1, 16, "durch die blaue Schlaufe", "Führ das rote Ende hinter dem blauen durch und vorne aus der blauen Schlaufe heraus.", {"with_last": True}),
         (TIGHTEN, 0, "festziehen", "Zieh an allen Enden gleichzeitig. Beide Teile jedes Seils liegen flach nebeneinander."),
     ]},
    {"id": "achterknoten", "name": "Achterknoten", "xp": 20, "skills": ["handwerk"],
     "use": "Stopper am Seilende, damit nichts durchrutscht.",
     "ropes": [rope(ACHTER, 2, tight=pull(ACHTER, (75, 50), 0.42, 0.45, 78))],
     "steps": [
         (0, 9, "Schlaufe legen", "Leg eine Schlaufe."),
         (0, 12, "über das lange Seil", "Führ das Ende über das lange Seil."),
         (0, 16, "hinten herum", "Geh hinter dem langen Seil durch, wieder nach oben."),
         (0, 21, "durch die Schlaufe", "Steck das Ende von vorne durch die erste Schlaufe. Eine Acht entsteht."),
         (TIGHTEN, 0, "festziehen", "Zieh an beiden Seiten fest."),
     ]},
    {"id": "mastwurf", "name": "Mastwurf", "xp": 25, "skills": ["handwerk", "baukunst"], "prop": "pole",
     "use": "Seil an einem Pfahl oder Baum befestigen, Bünde beginnen.",
     "ropes": [rope(MASTWURF, 1, tight=pull(MASTWURF, (75, 49), 1.0, 0.6, 70))],
     "steps": [
         (0, 7, "um den Pfahl", "Führ das Seil vorne über den Pfahl und hinten herum zurück."),
         (0, 12, "schräg darüber", "Kreuze vorne schräg nach oben über das eigene Seil."),
         (0, 15, "nochmals hinten herum", "Geh in derselben Richtung nochmals hinten um den Pfahl."),
         (0, 19, "unter dem schrägen Seil", "Steck das Ende vorne unter dem schrägen Seil durch."),
         (TIGHTEN, 0, "festziehen", "Zieh an beiden Enden. Das schräge Seil klemmt sie am Pfahl fest."),
     ]},
    {"id": "freundschaftsknoten", "name": "Foulardknoten / Pfadiknopf", "xp": 25, "skills": ["handwerk"],
     "tighten_point": (130, 88),
     "use": "Die Pfadikrawatte binden, ganz ohne Ring.",
     "ropes": [rope(SCARF_LOOSE[0], 1, SCARF_RED, 6.0, SCARF_TIGHT[0]),
               rope(SCARF_LOOSE[1], 1, SCARF_YELLOW, 6.0, SCARF_TIGHT[1])],
     "steps": [
         (0, 6, "Bogen", "Leg das rote Ende nach unten und mach einen Bogen nach hinten."),
         (0, 9, "hinten hinauf", "Führ das rote Ende hinten wieder hinauf."),
         (0, 14, "vorne hinunter", "Hol es nach vorne und leg es neben das erste Stück. Das rote Ende liegt jetzt wie ein Z."),
         (1, 6, "darunter, dann darüber", "Führ das gelbe Ende unter dem ersten roten Teil durch und über den zweiten."),
         (1, 9, "hinten um alles herum", "Geh mit dem gelben Ende hinten um alles herum zurück."),
         (1, 14, "darüber, dann darunter", "Leg es vorne über den ersten roten Teil und steck es unter dem zweiten durch."),
         (TIGHTEN, 0, "festziehen", "Zieh langsam an allen vier Teilen. Vorne entsteht ein geflochtenes Viereck: der Foulardknoten, auch Pfadiknopf oder Freundschaftsknoten genannt."),
     ]},
    {"id": "spierenstich", "name": "Spierenstich / Fischer", "xp": 25, "skills": ["handwerk"],
     "use": "Zwei Seile verbinden, auch rutschige.",
     "ropes": [rope(SPIEREN_BLUE, 1, BLUE, 3.8, push_together(SPIEREN_BLUE)),
               rope(SPIEREN_RED, 1, RED, 3.8, turn_half(push_together(SPIEREN_BLUE)))],
     "steps": [
         (0, 4, "neben das rote Seil", "Leg das blaue Ende neben das rote Seil."),
         (0, 12, "blau um beide Seile", "Führ das blaue Ende vorne hinunter und hinten um beide Seile wieder herauf.", {"with_last": True}),
         (0, 17, "durch die blaue Schlaufe", "Steck das blaue Ende von vorne durch die eigene Schlaufe. Das ist ein Überhandknoten um das rote Seil.", {"with_last": True}),
         (1, 4, "neben das blaue Seil", "Leg das rote Ende neben das blaue Seil.", {"with_last": True}),
         (1, 12, "rot um beide Seile", "Führ das rote Ende vorne hinauf und hinten um beide Seile wieder herunter.", {"with_last": True}),
         (1, 17, "durch die rote Schlaufe", "Steck auch das rote Ende von vorne durch die eigene Schlaufe.", {"with_last": True}),
         (TIGHTEN, 0, "zusammenziehen", "Zieh an den langen Seilen, bis die beiden Knoten zusammenrutschen."),
     ]},
    {"id": "weberknoten", "name": "Weberknoten", "xp": 25, "skills": ["handwerk"],
     "use": "Ungleich dicke Seile oder Schnüre verbinden.",
     "ropes": [rope(WEBER_BLUE, 1, BLUE, 3.6, pull(WEBER_BLUE, (76, 50), 0.5, 0.52, 72)),
               rope(WEBER_RED, 1, RED, 6.0, pull(WEBER_RED, (76, 50), 0.5, 0.52, 72))],
     "steps": [
         (1, 9, "Bucht im dicken Seil", "Leg mit dem dicken Seil eine Bucht."),
         (0, 7, "von unten durch", "Führ das dünne Ende von unten durch die Bucht herauf."),
         (0, 11, "hinten herum", "Geh hinten um beide Teile der Bucht herum."),
         (0, 16, "unter sich selbst", "Steck das Ende vorne unter dem eigenen Seil durch, nicht durch die Bucht."),
         (TIGHTEN, 0, "festziehen", "Zieh an den langen Seilen fest."),
     ]},
    {"id": "zimmermannsstich", "name": "Maurer", "xp": 30, "skills": ["handwerk", "baukunst"],
     "prop": "pole", "prop_width": 44,
     "use": "Seil an einem dicken Stamm befestigen. Schnell gemacht und schnell gelöst, hält aber nur bei gleichmässigem Zug.",
     "ropes": [rope(ZIMMERMANN, 1, BLUE, 3.4, tighten_on_log(ZIMMERMANN))],
     "steps": [
         (0, 7, "um den Stamm", "Führ das Seil hinten um den Stamm und vorne zurück."),
         (0, 12, "über das lange Seil", "Leg das Ende über das lange Seil."),
         (0, 19, "darunter zurück", "Geh unter dem langen Seil zurück und dreh das Ende um sein eigenes Seil."),
         (0, 26, "weiter eindrehen", "Dreh weiter, immer dem Stamm entlang. In echt machst du mindestens sieben Windungen."),
         (TIGHTEN, 0, "anziehen", "Zieh am langen Seil. Der Stamm klemmt die Windungen fest."),
     ]},
    {"id": "palstek", "name": "Palstek / Rettungsschlinge", "xp": 35, "skills": ["handwerk", "erste_hilfe"],
     "tighten_point": (22, 82),
     "use": "Feste Schlaufe, die sich nicht zuzieht – Rettungsschlinge.",
     "ropes": [rope(PALSTEK, 1, BLUE, 4.0, pull(PALSTEK, (76, 50), 0.52, 0.55, 58))],
     "steps": [
         (0, 16, "kleines Auge", "Leg ein kleines Auge: Das Seil liegt über sich selbst."),
         (0, 21, "grosse Schlaufe", "Leg die grosse Schlaufe, so gross, wie du sie brauchst."),
         (0, 26, "von unten durchs Auge", "Steck das Ende von unten durch das kleine Auge herauf."),
         (0, 28, "hinter dem langen Seil durch", "Geh mit dem Ende hinter dem langen Seil durch. Es muss kein Baum da sein: Gemeint ist das Seil selbst."),
         (0, 32, "zurück ins Auge", "Steck das Ende von oben zurück durch das kleine Auge, neben das erste Stück."),
         (TIGHTEN, 0, "festziehen", "Zieh fest. Die grosse Schlaufe bleibt gleich gross. Merkspruch: Der Frosch kommt aus dem Teich, hüpft um den Baum und springt zurück in den Teich."),
     ]},
    {"id": "flaschenknoten", "name": "Päckli / Zauber / Flasche", "xp": 20, "skills": ["handwerk"],
     "use": "Päckli und Zeitungsbündel schnüren, Strickleitern knüpfen. Er steckt auch im Spanner.",
     "ropes": [rope(FLASCHE, 1, BLUE, 4.0, pull(FLASCHE, (78, 50), 0.62, 0.6, 62))],
     "steps": [
         (0, 9, "Auge legen", "Leg mit dem Seil ein Auge."),
         (0, 12, "über das Seil", "Führ das Seil vorne über den Anfang hinunter."),
         (0, 18, "Bucht durchs Auge", "Zieh eine Bucht hinter dem Seil hinauf, von hinten durch das Auge."),
         (0, 25, "Rest liegen lassen", "Der Rest des Seils bleibt unten. Oben schaut jetzt eine Schlaufe heraus."),
         (TIGHTEN, 0, "festziehen", "Zieh an der Schlaufe und an beiden Seilen. Ziehst du die Schlaufe heraus, ist der Knoten weg wie gezaubert."),
     ]},
    {"id": "brezelknoten", "name": "Brezel / Schiffer", "xp": 25, "skills": ["handwerk", "baukunst"], "prop": "pole", "prop_width": 14,
     "use": "Seilende an einem Ring, einem Ast oder einer Öse festmachen, Bünde abschliessen.",
     "ropes": [rope(BREZEL, 1, BLUE, 4.0, brezel_tight(BREZEL))],
     "steps": [
         (0, 5, "um den Ast", "Führ das Ende vorne über den Ast und hinten zurück."),
         (0, 8, "über das lange Seil", "Leg das Ende über das lange Seil."),
         (0, 12, "hinten zurück, durch die Schlaufe", "Geh hinter dem langen Seil zurück und durch die Schlaufe nach vorne: ein halber Schlag."),
         (0, 16, "gegengleich: hinten durch", "Der zweite Schlag ist gegengleich: Geh daneben zuerst hinter dem langen Seil durch …"),
         (0, 19, "darüber und durch die Schlaufe", "… dann vorne darüber zurück und durch die Schlaufe."),
         (TIGHTEN, 0, "festziehen", "Zieh fest und schieb beide Schläge zum Ast. Für mehr Halt brezelst du weiter."),
     ]},
    {"id": "doppelter_achter", "name": "Doppelter Achter", "xp": 30, "skills": ["handwerk"],
     "prop": "trunk", "prop_width": TRUNK_WIDTH, "prop_center": TRUNK, "tighten_point": (56, 88),
     "use": "Feste Schlaufe um einen Stamm oder eine Stange, die sich leicht wieder lösen lässt. Verbindet auch zwei Seile.",
     "ropes": [rope(DOPPEL_ACHTER, 1, BLUE, 3.0, DOPPEL_ACHTER_TIGHT)],
     "steps": [
         (0, 9, "Schlaufe legen", "Leg eine Schlaufe."),
         (0, 20, "Achter fertig", "Hinten herum und von vorne durch die Schlaufe: ein lockerer Achterknoten."),
         (0, 27, "um den Stamm", "Leg die grosse Schlaufe um den Stamm und komm zum Achter zurück."),
         (0, 41, "dem Seil nach", "Fahr mit dem Ende genau dem Seil nach, zurück in den Achter."),
         (0, len(DOPPEL_ACHTER) - 1, "bis zum Anfang", "Bleib immer auf derselben Seite, bis das Ende neben dem langen Seil liegt."),
         (TIGHTEN, 0, "festziehen", "Zieh an allen vier Teilen. Die Schlaufe legt sich eng um den Stamm, und überall liegen zwei Seile sauber nebeneinander."),
     ]},
    {"id": "fuhrmannsknoten", "name": "Fuhrmann", "xp": 30, "skills": ["handwerk"],
     "use": "Seile spannen und Lasten festzurren.",
     "ropes": [rope(FUHRMANN, 1, BLUE, 3.6, pull(FUHRMANN, (75, 46), 0.75, 0.75, 60))],
     "steps": [
         (0, 7, "aufwärts drehen", "Führ das Seil aufwärts. Es dreht sich gleich mehrmals mit sich selbst."),
         (0, 13, "Auge legen", "Leg oben ein Auge."),
         (0, 19, "mehrmals verdrehen", "Verdreh das Auge: Beide Teile winden sich umeinander nach unten."),
         (0, 28, "Bucht durchs Auge", "Zieh eine Bucht vom losen Teil hinten herein und vorne durch das Auge hinaus."),
         (0, 37, "Rest nach unten", "Der Rest hängt lose. Überleg dir vorher, mit welchem Ende du spannen willst."),
         (TIGHTEN, 0, "festziehen", "Zieh an der Schlaufe. Die Drehungen klemmen, und trotzdem löst er sich leicht."),
     ]},
    {"id": "ankerknoten", "name": "Anker", "xp": 25, "skills": ["handwerk"], "prop": "rail", "prop_width": 18, "tighten_point": (118, 84),
     "use": "Eine Schlaufe an einer Stange befestigen. Beide Enden müssen gleich stark ziehen.",
     "ropes": [rope(ANKER, 1, BLUE, 4.0, anker_tight(ANKER))],
     "steps": [
         (0, 5, "vorne hinauf", "Führ das Seil vorne über die Stange hinauf."),
         (0, 7, "hinten hinunter", "Hinten geht es wieder hinunter."),
         (0, 11, "vorne hinüber", "Leg es vorne quer über das erste Seil auf die andere Seite."),
         (0, 14, "hinten hinauf", "Jetzt hinter der Stange hinauf."),
         (0, 18, "vorne hinunter, unter dem Querstück", "Vorne hinunter und unter dem Querstück durch, neben das erste Seil."),
         (TIGHTEN, 0, "festziehen", "Zieh an beiden Enden gleich stark."),
     ]},
    {"id": "prusikknoten", "name": "Prusik", "xp": 35, "skills": ["handwerk"], "tighten_point": (118, 84),
     "use": "Dünnes Seil an einem dicken Hauptseil. Unter Zug hält er, ohne Zug lässt er sich schieben.",
     "ropes": [rope(PRUSIK, 1, BLUE, 3.0, PRUSIK_TIGHT), rope(HAUPTSEIL, len(HAUPTSEIL) - 1, RED, 11.0)],
     "steps": [
         (0, 7, "einmal herum", "Führ das dünne Seil vorne über das Hauptseil und hinten hinunter."),
         (0, 11, "zweites Mal herum", "Mach daneben noch eine Windung, wieder in derselben Richtung."),
         (0, 15, "vorne hinüber", "Leg es vorne quer auf die andere Seite."),
         (0, 19, "Windung von hinten", "Geh hinten hinauf und vorne hinunter: die erste Windung auf dieser Seite."),
         (0, 26, "zweite Windung, dann hinaus", "Noch eine Windung nach innen, dann unter dem Querstück durch."),
         (TIGHTEN, 0, "festziehen", "Leg die vier Windungen sauber nebeneinander und zieh an beiden Enden."),
     ]},
    {"id": "spannerknoten", "name": "Spanner mit Befestigung", "xp": 40, "skills": ["handwerk", "baukunst"], "prop": "pole", "prop_width": 14, "prop_x": SPANNER_POLE,
     "use": "Ladungen festbinden, Zeltschnüre und Seile an Bauten abspannen.",
     "ropes": [rope(SPANNER, 1, BLUE, 3.0, SPANNER_STAGES), rope(KARABINER, 0, STEEL, 2.4, KARABINER_STAGES, True)],
     "steps": [
         (0, SPANNER_AT["auge"], "Auge legen", "Beginn mit einem Flaschenknoten im Seil: Leg ein Auge."),
         (0, SPANNER_AT["bucht"], "Bucht durchs Auge", "Zieh eine Bucht durch das Auge. Das ist die Schlaufe für den Karabiner."),
         (0, SPANNER_AT["pfosten"], "um den Pfosten", "Führ das Ende um den Pfosten."),
         (1, len(KARABINER) - 1, "Karabiner einhängen", "Häng einen Karabiner in die Schlaufe vom Anfang. Er ist deine Umlenkrolle und schont das Seil."),
         (0, SPANNER_AT["karabiner"], "durch den Karabiner", "Steck das Ende durch den Karabiner, nicht durch die Schlaufe."),
         (0, SPANNER_AT["zurueck"], "zurückziehen und spannen", "Zieh das Ende zurück, bis alles straff ist. Der Karabiner hilft dir mit doppelter Kraft.", {"tighten": True}),
         (0, SPANNER_AT["ende"], "Brezel über beide Seile", "Halt den Zug und sichere mit einer Brezel um beide Seile, die zum Pfosten laufen.", {"shown": 6}),
         (TIGHTEN, 0, "Brezel festziehen", "Zieh die Brezel fest und schieb sie zum Karabiner."),
     ]},
    {"id": "kreisbund", "name": "Kreisbund / Gerüstbund", "xp": 40, "skills": ["handwerk", "baukunst"], "lashing": True, "prop": "two_poles", "prop_width": 16, "tighten_point": (118, 24),
     "use": "Zwei Stangen im rechten Winkel verbinden – für Tische, Türme und Tore.",
     "ropes": [rope(KREIS, 1, BLUE, 2.3, KREIS_STAGES)],
     "steps": [
         (0, KREIS_AT["mastwurf"], "Mastwurf", "Beginn mit einem Mastwurf an der senkrechten Stange, unter der Querstange."),
         (0, KREIS_AT["hinauf"], "vorne hinauf", "Führ das Seil vorne über die Querstange hinauf."),
         (0, KREIS_AT["hinten"], "oben hinten durch", "Geh oben hinter der senkrechten Stange durch."),
         (0, KREIS_AT["hinunter"], "vorne nach unten", "Vorne über die Querstange nach unten."),
         (0, KREIS_AT["runde"], "unten hinten durch", "Unten hinter der senkrechten Stange durch. Das ist eine Runde."),
         (0, KREIS_AT["runden"], "weitere Runden", "Weiter im Kreis, Seil neben Seil, immer straff. In echt mindestens fünf Runden.", {"shown": 5}),
         (0, KREIS_AT["wuergen"], "zusammenziehen", "Wickle zwischen den Stangen um die Seile herum und zieh kräftig an. Der Bund zieht sich zusammen.", {"tighten": True, "shown": 5}),
         (0, KREIS_AT["ende"], "Brezel zum Schluss", "Schliess mit einer Brezel an der Querstange ab.", {"shown": 6}),
         (TIGHTEN, 0, "Brezel festziehen", "Zieh die Brezel richtig fest, bis sie satt an Bund und Stange sitzt."),
     ]},
    {"id": "kreuzbund", "name": "Kreuzbund", "xp": 40, "skills": ["handwerk", "baukunst"], "lashing": True, "prop": "two_poles", "prop_width": 16, "tighten_point": (118, 24),
     "use": "Stangen verbinden, die sich in irgendeinem Winkel kreuzen – übers Kreuz statt im Kreis.",
     "ropes": [rope(KREUZ, 1, BLUE, 2.3, KREUZ_STAGES)],
     "steps": [
         (0, KREUZ_AT["mastwurf"], "Mastwurf", "Beginn mit einem Mastwurf an der senkrechten Stange, unter der Querstange."),
         (0, KREUZ_AT["hinauf"], "schräg hinauf", "Führ das Seil vorne schräg über das Kreuz hinauf."),
         (0, KREUZ_AT["hinten"], "oben hinten durch", "Geh oben hinter der senkrechten Stange durch."),
         (0, KREUZ_AT["hinunter"], "schräg nach unten", "Vorne schräg nach unten. Jetzt liegt ein Kreuz über den Stangen."),
         (0, KREUZ_AT["runde"], "unten hinten durch", "Unten hinter der senkrechten Stange durch. Das ist eine Runde."),
         (0, KREUZ_AT["runden"], "weitere Runden", "Weiter übers Kreuz, Seil neben Seil, immer straff.", {"shown": 5}),
         (0, KREUZ_AT["wuergen"], "zusammenziehen", "Wickle zwischen den Stangen um die Seile herum und zieh kräftig an. Der Bund zieht sich zusammen.", {"tighten": True, "shown": 5}),
         (0, KREUZ_AT["ende"], "Brezel zum Schluss", "Schliess mit einer Brezel an der Querstange ab.", {"shown": 6}),
         (TIGHTEN, 0, "Brezel festziehen", "Zieh die Brezel richtig fest, bis sie satt an Bund und Stange sitzt."),
     ]},
    {"id": "parallelbund", "name": "Parallelbund", "xp": 35, "skills": ["handwerk", "baukunst"], "lashing": True, "prop": "parallel", "prop_width": 15,
     "use": "Zwei Stangen nebeneinander verbinden, um sie zu verlängern oder zu verstärken. Immer zwei Bünde mit viel Abstand.",
     "ropes": [rope(PARALLEL, 1, BLUE, 2.5, PARALLEL_STAGES)], "tighten_point": (125, 80),
     "steps": [
         (0, PARALLEL_AT["mastwurf"], "Mastwurf", "Beginn mit einem Mastwurf an einer Stange."),
         (0, PARALLEL_AT["runde"], "um beide Stangen", "Wickle das Seil um beide Stangen."),
         (0, PARALLEL_AT["runden"], "Seil neben Seil", "Mach mehrere straffe Windungen nebeneinander."),
         (0, PARALLEL_AT["wuergen"], "zusammenziehen", "Wickle zwischen den Stangen um alle Windungen herum und zieh kräftig an, bis Seil an Seil liegt.", {"tighten": True}),
         (0, PARALLEL_AT["ende"], "Brezel zum Schluss", "Schliess mit einer Brezel an der anderen Stange ab.", {"shown": 4}),
         (TIGHTEN, 0, "Brezel festziehen", "Zieh die Brezel richtig fest, bis sie satt an der Stange sitzt."),
     ]},
    {"id": "schiefer_parallelbund", "name": "Schiefer Parallelbund", "xp": 40, "skills": ["handwerk", "baukunst"], "lashing": True, "prop": "crossed", "prop_width": 9,
     "use": "Zwei Stangen in einem beliebigen Winkel zusammenbinden.",
     "ropes": [rope(SCHIEF_OBEN, 1, BLUE, 2.0, SCHIEF_OBEN_STAGES), rope(SCHIEF_UNTEN, 1, BLUE, 2.0, SCHIEF_UNTEN_STAGES)], "tighten_point": (30, 50),
     "steps": [
         (0, SCHIEF_OBEN_AT[0], "Mastwurf oben", "Beginn in der Mitte des Seils. Mach mit der einen Hälfte einen ganzen Mastwurf um beide Stangen, oberhalb des Kreuzes."),
         (1, SCHIEF_UNTEN_AT[0], "Mastwurf unten", "Mach mit der anderen Hälfte dasselbe unterhalb des Kreuzes: nochmals ein ganzer Mastwurf.", {"with_last": True}),
         (0, SCHIEF_OBEN_AT[1], "nach oben hinaus", "Arbeite dich mit dem oberen Ende nach oben hinaus, um beide Stangen.", {"shown": 2}),
         (1, SCHIEF_UNTEN_AT[1], "nach unten hinaus", "Dasselbe mit dem unteren Ende nach unten.", {"shown": 2, "with_last": True}),
         (0, SCHIEF_OBEN_AT[2], "zwischen den Stangen herum", "Wickle zwischen den Stangen um den ganzen Bund. In echt dreimal.", {"shown": 4}),
         (TIGHTEN, 0, "zusammenziehen", "Zieh an beiden Enden kräftig an, bis Seil an Seil liegt."),
         (1, len(SCHIEF_UNTEN) - 1, "Samariter beginnen", "Hol das untere Ende daneben und leg es für den Samariter bereit.", {"shown": 6}),
         (0, len(SCHIEF_OBEN) - 1, "Samariter zum Schluss", "Schliess beide Enden mit einem Samariter.", {"shown": 6}),
         (TIGHTEN, 0, "Samariter festziehen", "Zieh den Samariter fest, bis er satt am Bund sitzt."),
     ]},
    {"id": "dreibeinbund", "name": "Dreibeinbund", "xp": 45, "skills": ["handwerk", "baukunst"], "lashing": True, "prop": "three", "prop_width": 12,
     "use": "Drei Stangen zu einem Dreibein verbinden: für Kochstellen, Lampen und Blachenzelte.",
     "ropes": [rope(DREIBEIN, 1, BLUE, 2.4, DREIBEIN_STAGES)], "tighten_point": (130, 40),
     "steps": [
         (0, DREIBEIN_AT["mastwurf"], "Mastwurf", "Leg drei Stangen nebeneinander. Beginn mit einem Mastwurf an der äusseren."),
         (0, DREIBEIN_AT["hin"], "hinten, dann vorne", "Flecht das Seil hinter der mittleren und vor der dritten Stange durch."),
         (0, DREIBEIN_AT["runde"], "versetzt zurück", "Zurück geht es umgekehrt: hinter der dritten, vor der mittleren, hinter der ersten."),
         (0, DREIBEIN_AT["runden"], "weiter flechten", "Mach mehrere Runden, nicht zu straff, sonst lässt es sich nicht mehr aufstellen."),
         (0, DREIBEIN_AT["links"], "links zusammenziehen", "Wickle in der ersten Lücke um das Geflecht und zieh an.", {"tighten": True, "shown": 3}),
         (0, DREIBEIN_AT["rechts"], "rechts zusammenziehen", "Dasselbe in der zweiten Lücke. Jetzt liegt Seil an Seil.", {"tighten": True, "shown": 3}),
         (0, DREIBEIN_AT["ende"], "Mastwurf in der Mitte", "Schliess mit einem Mastwurf an der mittleren Stange ab.", {"shown": 6}),
         (TIGHTEN, 0, "festziehen", "Zieh den Mastwurf fest. Stell die Beine auf und verdreh sie: Jetzt steht es."),
     ]},
]

# So stehen sie in der Knotenkunde: zuerst die Knoten, dann die Bünde.
ORDER = ["samariterknoten", "achterknoten", "flaschenknoten", "mastwurf", "brezelknoten", "freundschaftsknoten", "spierenstich",
         "weberknoten", "doppelter_achter", "ankerknoten", "prusikknoten", "fuhrmannsknoten", "zimmermannsstich", "palstek", "spannerknoten",
         "kreisbund", "kreuzbund", "parallelbund", "schiefer_parallelbund", "dreibeinbund"]
# Was man zuerst können muss. Alles andere ist frei wählbar.
NEEDS = {"doppelter_achter": ["achterknoten"], "prusikknoten": ["ankerknoten"], "fuhrmannsknoten": ["flaschenknoten"],
         "spannerknoten": ["flaschenknoten", "brezelknoten"], "kreisbund": ["mastwurf", "brezelknoten"],
         "kreuzbund": ["mastwurf", "brezelknoten"], "parallelbund": ["mastwurf", "brezelknoten"],
         "schiefer_parallelbund": ["mastwurf", "samariterknoten"], "dreibeinbund": ["parallelbund"]}
KNOTS.sort(key=lambda entry: ORDER.index(entry["id"]))


def text(value):
    return '"%s"' % value.replace("\\", "\\\\").replace('"', '\\"')


def numbers(values):
    return ", ".join("%g" % round(value, 2) for value in values)


def vectors(points):
    return numbers(value for point in points for value in point)


def keep_reward(path, knot):
    """XP und Fähigkeiten aus der bestehenden Datei übernehmen."""
    xp, skills = knot["xp"], ", ".join(text(skill) for skill in knot["skills"])
    if os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            old = handle.read()
        found_xp = re.search(r"^reward_xp = (\d+)", old, re.M)
        found_skills = re.search(r"^reward_skills = Array\[String\]\(\[(.*)\]\)", old, re.M)
        xp = found_xp.group(1) if found_xp else xp
        skills = found_skills.group(1) if found_skills else skills
    return xp, skills


def stages(steps):
    """Pro Schritt: wie fest der Knoten danach ist, zu welcher Gruppe er gehört und ab wann sein Punkt erscheint."""
    layouts, groups, shown, layout = [], [], [], 0
    for number, step in enumerate(steps):
        options = step[4] if len(step) > 4 else {}
        layout += 1 if step[0] == TIGHTEN or options.get("tighten") else 0
        layouts.append(layout)
        groups.append(groups[-1] if options.get("with_last") else number)
        shown.append(options.get("shown", number if step[0] == TIGHTEN else 0))
    return layouts, groups, shown


def write(index, knot):
    steps = knot["steps"]
    # Die Punkte mischen: Die richtige Reihenfolge steht nur in «order».
    shuffled = list(range(len(steps)))
    random.shuffle(shuffled)
    points, labels, order = [None] * len(steps), [None] * len(steps), []
    layouts, groups, shown = stages(steps)
    for number, board_index in enumerate(shuffled):
        rope_index, reach, label = steps[number][:3]
        # Der Punkt liegt dort, wo das Seilende hinkommt, wenn der Knoten so fest ist wie nach dem Schritt davor.
        before = layouts[number - 1] if number else 0
        points[board_index] = knot.get("tighten_point", TIGHTEN_POINT) if rope_index == TIGHTEN \
            else ([knot["ropes"][rope_index]["path"]] + knot["ropes"][rope_index]["tight"])[min(before, len(knot["ropes"][rope_index]["tight"]))][reach][:2]
        labels[board_index] = text(label)
        order.append(board_index)
    path = os.path.join(ROOT, "data", "knots", knot["id"] + ".tres")
    xp, skills = keep_reward(path, knot)
    parts = ['[gd_resource type="Resource" script_class="KnotData" format=3]\n',
             '[ext_resource type="Script" path="res://scripts/data_types/knot_data.gd" id="1_knot"]',
             '[ext_resource type="Script" path="res://scripts/data_types/knot_rope.gd" id="2_rope"]\n']
    for number, item in enumerate(knot["ropes"]):
        parts.append('[sub_resource type="Resource" id="rope_%d"]' % number)
        parts.append('script = ExtResource("2_rope")')
        parts.append("path = PackedVector3Array(%s)" % vectors(item["path"]))
        if item["tight"]:
            parts.append("tight_paths = Array[PackedVector3Array]([%s])" % ", ".join("PackedVector3Array(%s)" % vectors(stage) for stage in item["tight"]))
        parts.append("start_reach = %d" % item["start"])
        parts.append("color = Color(%s, 1)" % numbers(item["color"]))
        parts.append("width = %s" % item["width"])
        parts.append("is_metal = %s\n" % ("true" if item["metal"] else "false"))
    parts += [
        "[resource]", 'script = ExtResource("1_knot")', "id = " + text(knot["id"]),
        "display_name = " + text(knot["name"]), "order_index = %d" % (index + 1), "use_text = " + text(knot["use"]),
        "needs = Array[String]([%s])" % ", ".join(text(need) for need in NEEDS.get(knot["id"], [])),
        "prop = %d" % PROPS[knot.get("prop", "none")], "prop_width = %.1f" % knot.get("prop_width", 22),
        "prop_x = %.1f" % knot.get("prop_x", 75), "is_lashing = %s" % ("true" if knot.get("lashing") else "false"),
        "prop_center = Vector2(%s)" % numbers(knot.get("prop_center", (75, 50))),
        'ropes = Array[ExtResource("2_rope")]([%s])' % ", ".join(
            'SubResource("rope_%d")' % number for number in range(len(knot["ropes"]))),
        "points = PackedVector2Array(%s)" % vectors(points),
        "point_labels = Array[String]([%s])" % ", ".join(labels),
        "order = PackedInt32Array(%s)" % numbers(order),
        "step_ropes = PackedInt32Array(%s)" % numbers(step[0] for step in steps),
        "step_reaches = PackedInt32Array(%s)" % numbers(step[1] for step in steps),
        "step_layouts = PackedInt32Array(%s)" % numbers(layouts),
        "step_groups = PackedInt32Array(%s)" % numbers(groups),
        "step_shown_from = PackedInt32Array(%s)" % numbers(shown),
        "step_texts = Array[String]([%s])" % ", ".join(text(step[3]) for step in steps),
        "reward_xp = %s" % xp, "reward_skills = Array[String]([%s])" % skills, ""]
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(parts))


if __name__ == "__main__":
    for knot_index, knot_item in enumerate(KNOTS):
        random.seed(knot_item["id"])  # je Knoten: Wer einen ändert, mischt die Punkte der anderen nicht um
        write(knot_index, knot_item)
    print("%d Knoten geschrieben" % len(KNOTS))
