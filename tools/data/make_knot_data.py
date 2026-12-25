# Zeichnet die 9 Knoten der Knotenkunde und schreibt data/knots/*.tres. Darf jederzeit erneut laufen:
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
PROPS = {"none": 0, "pole": 1, "two_poles": 2}
BLUE = (0.27, 0.56, 0.80)
RED = (0.85, 0.33, 0.16)
SCARF_RED = (0.78, 0.14, 0.18)
SCARF_YELLOW = (0.95, 0.76, 0.14)
TIGHTEN = -1  # Schritt ohne Seilende: festziehen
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


def rope(path, start, color=BLUE, width=4.2, tight=None):
    return {"path": path, "start": start, "color": color, "width": width, "tight": tight or []}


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

# --- Zimmermannsstich: um den Stamm, um das lange Seil, dann um sich selbst drehen.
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


# --- Kreuzbund: Mastwurf unten an der Senkrechten, drei Runden, zwei Würgeschläge, Mastwurf an der Querstange.
def kreuzbund():
    path = [(75 + (x - 75) * 0.85, 86.5 + (y - 49) * 0.4, z * 0.6 - 1) for x, y, z in MASTWURF[:-1]]
    path[0] = (-15, path[1][1], path[1][2])
    path.append((92, 80, 0.5))
    reaches = {"mastwurf": len(path) - 1}
    for turn in range(3):
        out = turn * 3.5
        right, left, top, bottom = 87 + out, 63 - out, 39 - out, 61 + out
        # Das Seil vom Mastwurf herauf liegt vor den unteren Windungen.
        path += [(right, bottom, 0.5 if turn == 0 else 0), (right, 57, 2), (right, 43, 2), (right, top + 1, 0)]
        reaches.setdefault("hinauf", len(path) - 1)
        path += [(84, top, -2), (66, top, -2), (left, top + 1, 0)]
        reaches.setdefault("hinten", len(path) - 1)
        path += [(left, 43, 2), (left, 57, 2), (left, bottom, 0), (66, bottom + 1, -2), (84, bottom + 1, -2)]
        reaches.setdefault("runde", len(path) - 1)
    path.append((95, 69, -1))
    reaches["runden"] = len(path) - 1
    for turn in range(2):
        out = turn * 3.2
        right, left, top, bottom = 98.5 + out, 51.5 - out, 28 - out, 72.5 + out
        path += [(right, bottom - 3, 0), (right, 50, 0), (right, top + 3, 0), (right - 4, top, 0), (75, top, 0),
                 (left + 4, top, 0), (left, top + 3, 0), (left, 50, 0), (left, bottom - 3, 0), (left + 4, bottom, 0),
                 (75, bottom, 0)]
    path.append((104, 76, 0))
    reaches["wuergen"] = len(path) - 1
    path += [(122 + (y - 49) * 0.45, 50 - (x - 75) * 0.75, z * 0.6 + 1) for x, y, z in MASTWURF[1:]]
    path[-1] = (path[-1][0], 14, path[-1][2])
    reaches["ende"] = len(path) - 1
    return path, reaches


KREUZBUND, KREUZ_AT = kreuzbund()

# Jeder Schritt: (Seil, Wegpunkt am Ende des Schritts, Text am Punkt, Anleitung).
KNOTS = [
    {"id": "samariterknoten", "name": "Samariterknoten", "xp": 20, "skills": ["handwerk", "erste_hilfe"],
     "use": "Zwei gleich dicke Seile verbinden, Dreieckstuch knüpfen.",
     "ropes": [rope(SAMARITER_BLUE, 2, BLUE, tight=pull(SAMARITER_BLUE, (75, 50), 0.5, 0.45, 76)),
               rope(SAMARITER_RED, 1, RED, tight=pull(SAMARITER_RED, (75, 50), 0.5, 0.45, 76))],
     "steps": [
         (0, 10, "blau nach rechts", "Leg das blaue Ende nach rechts. Die Spitze schaut nach oben."),
         (1, 5, "rot darüber und darunter", "Leg das rote Ende über das blaue und zieh es darunter durch."),
         (1, 10, "rot nach oben", "Hol das rote Ende vorne wieder herauf. Das ist ein halber Knoten."),
         (0, 16, "blau hinter rot", "Jetzt umgekehrt: Leg das blaue Ende nach links, hinter dem roten durch."),
         (1, 16, "durch die blaue Schlaufe", "Führ das rote Ende hinter dem blauen durch und vorne aus der blauen Schlaufe heraus."),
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
    {"id": "freundschaftsknoten", "name": "Freundschaftsknoten", "xp": 25, "skills": ["handwerk"],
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
         (TIGHTEN, 0, "festziehen", "Zieh langsam an allen vier Teilen. Vorne entsteht ein geflochtenes Viereck: der Freundschaftsknoten."),
     ]},
    {"id": "spierenstich", "name": "Spierenstich", "xp": 25, "skills": ["handwerk"],
     "use": "Zwei Seile verbinden, auch rutschige.",
     "ropes": [rope(SPIEREN_BLUE, 1, BLUE, 3.8, push_together(SPIEREN_BLUE)),
               rope(SPIEREN_RED, 2, RED, 3.8, turn_half(push_together(SPIEREN_BLUE)))],
     "steps": [
         (0, 4, "neben das rote Seil", "Leg das blaue Ende neben das rote Seil."),
         (0, 12, "um beide Seile", "Führ es vorne hinunter und hinten um beide Seile wieder herauf."),
         (0, 17, "durch die blaue Schlaufe", "Steck es von vorne durch die eigene Schlaufe. Das ist ein Überhandknoten um das rote Seil."),
         (1, 12, "rot um beide Seile", "Mach mit dem roten Ende dasselbe um das blaue Seil: vorne herum und hinten zurück."),
         (1, 17, "durch die rote Schlaufe", "Steck auch das rote Ende durch die eigene Schlaufe."),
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
    {"id": "zimmermannsstich", "name": "Zimmermannsstich", "xp": 30, "skills": ["handwerk", "baukunst"],
     "prop": "pole", "prop_width": 44,
     "use": "Baumstämme ziehen, Bünde lösen sich leicht wieder.",
     "ropes": [rope(ZIMMERMANN, 1, BLUE, 3.4, tighten_on_log(ZIMMERMANN))],
     "steps": [
         (0, 7, "um den Stamm", "Führ das Seil hinten um den Stamm und vorne zurück."),
         (0, 12, "über das lange Seil", "Leg das Ende über das lange Seil."),
         (0, 19, "darunter zurück", "Geh unter dem langen Seil zurück und dreh das Ende um sein eigenes Seil."),
         (0, 26, "weiter eindrehen", "Dreh noch zweimal weiter, immer dem Stamm entlang."),
         (TIGHTEN, 0, "anziehen", "Zieh am langen Seil. Der Stamm klemmt die Windungen fest."),
     ]},
    {"id": "palstek", "name": "Palstek", "xp": 35, "skills": ["handwerk", "erste_hilfe"],
     "tighten_point": (22, 82),
     "use": "Feste Schlaufe, die sich nicht zuzieht – Rettungsschlinge.",
     "ropes": [rope(PALSTEK, 1, BLUE, 4.0, pull(PALSTEK, (76, 50), 0.52, 0.55, 58))],
     "steps": [
         (0, 16, "kleines Auge", "Leg ein kleines Auge: Das Seil liegt über sich selbst. Das Auge ist der Teich, das lange Seil der Baum."),
         (0, 21, "grosse Schlaufe", "Leg die grosse Schlaufe, so gross, wie du sie brauchst."),
         (0, 26, "von unten durchs Auge", "Der Frosch kommt von unten aus dem Teich."),
         (0, 28, "um den Baum", "Er hüpft hinten um den Baum."),
         (0, 32, "zurück ins Auge", "Und er springt von oben zurück in den Teich."),
         (TIGHTEN, 0, "festziehen", "Zieh fest. Die grosse Schlaufe bleibt gleich gross."),
     ]},
    {"id": "kreuzbund", "name": "Kreuzbund", "xp": 40, "skills": ["handwerk", "baukunst"],
     "prop": "two_poles", "prop_width": 16,
     "use": "Zwei Stangen über Kreuz verbinden – für Lagerbauten.",
     "ropes": [rope(KREUZBUND, 1, BLUE, 2.5)],
     "steps": [
         (0, KREUZ_AT["mastwurf"], "Mastwurf", "Beginn mit einem Mastwurf an der senkrechten Stange, unter der Querstange."),
         (0, KREUZ_AT["hinauf"], "vorne hinauf", "Führ das Seil vorne über die Querstange hinauf."),
         (0, KREUZ_AT["hinten"], "hinten durch", "Geh oben hinter der senkrechten Stange durch."),
         (0, KREUZ_AT["runde"], "hinunter und zurück", "Vorne über die Querstange hinunter und unten hinter der senkrechten Stange zurück. Das ist eine Runde."),
         (0, KREUZ_AT["runden"], "noch zwei Runden", "Mach noch zwei Runden, Seil neben Seil, immer straff."),
         (0, KREUZ_AT["wuergen"], "würgen", "Jetzt zwei Würgeschläge: zwischen den Stangen um die Seile herum, kräftig anziehen."),
         (0, KREUZ_AT["ende"], "Mastwurf zum Schluss", "Schliess mit einem Mastwurf an der Querstange ab."),
     ]},
]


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


def write(index, knot):
    steps = knot["steps"]
    # Die Punkte mischen: Die richtige Reihenfolge steht nur in «order».
    shuffled = list(range(len(steps)))
    random.shuffle(shuffled)
    points, labels, order = [None] * len(steps), [None] * len(steps), []
    for number, board_index in enumerate(shuffled):
        rope_index, reach, label, _ = steps[number]
        points[board_index] = knot.get("tighten_point", TIGHTEN_POINT) if rope_index == TIGHTEN else knot["ropes"][rope_index]["path"][reach][:2]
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
            parts.append("tight_path = PackedVector3Array(%s)" % vectors(item["tight"]))
        parts.append("start_reach = %d" % item["start"])
        parts.append("color = Color(%s, 1)" % numbers(item["color"]))
        parts.append("width = %s\n" % item["width"])
    parts += [
        "[resource]", 'script = ExtResource("1_knot")', "id = " + text(knot["id"]),
        "display_name = " + text(knot["name"]), "order_index = %d" % (index + 1), "use_text = " + text(knot["use"]),
        "prop = %d" % PROPS[knot.get("prop", "none")], "prop_width = %.1f" % knot.get("prop_width", 22),
        'ropes = Array[ExtResource("2_rope")]([%s])' % ", ".join(
            'SubResource("rope_%d")' % number for number in range(len(knot["ropes"]))),
        "points = PackedVector2Array(%s)" % vectors(points),
        "point_labels = Array[String]([%s])" % ", ".join(labels),
        "order = PackedInt32Array(%s)" % numbers(order),
        "step_ropes = PackedInt32Array(%s)" % numbers(step[0] for step in steps),
        "step_reaches = PackedInt32Array(%s)" % numbers(step[1] for step in steps),
        "step_texts = Array[String]([%s])" % ", ".join(text(step[3]) for step in steps),
        "reward_xp = %s" % xp, "reward_skills = Array[String]([%s])" % skills, ""]
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(parts))


if __name__ == "__main__":
    random.seed(20)
    for knot_index, knot_item in enumerate(KNOTS):
        write(knot_index, knot_item)
    print("%d Knoten geschrieben" % len(KNOTS))
