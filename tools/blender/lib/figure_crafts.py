# Bewegungen für Hof und Handwerk (läuft IN Blender): melken, scheren, schneiden, rechen, misten, striegeln.
# Gleicher Aufbau wie figure_actions.py: Funktion t (0–1) → BodyPose, unten in ACTIONS eingetragen.
# Der Griff sitzt immer bei t = 0.5 (FigureMoves.IMPACTS im Spiel).
#
# Wo das Tier steht und wo die Figur arbeitet, legen die Szenen scenes/world/common/gather_*.tscn fest (Knoten «WorkPlace»).

import math

from body_pose import SIDES, BodyPose
from mathutils import Vector

STOOL_HIPS = 0.42                       # Hüfthöhe auf dem Melkschemel (tools/blender/gathering/make_gather_farm.py)
PALM = 0.085                            # vom Handgelenk zur Handfläche (HandItem.GRIP_DISTANCE im Spiel)
POLE = 1.38                             # so weit unter der rechten Hand liegt der Kopf von Rechen, Besen und Gabel


def smooth(value: float) -> float:
    value = min(max(value, 0.0), 1.0)
    return value * value * (3 - 2 * value)


def wave_of(t: float, times: float = 1, shift: float = 0) -> float:
    return math.sin((t * times + shift) * math.tau)


def between(a: tuple, b: tuple, share: float) -> tuple:
    return tuple(p + (q - p) * share for p, q in zip(a, b))


def there_and_back(t: float, until: float) -> float:
    """0 → 1 bis «until», danach wieder zurück."""
    return smooth(t / until) if t < until else 1 - smooth((t - until) / (1 - until))


def plant(p: BodyPose, wide: float = 0.0, step: float = 0.0) -> None:
    for side, sign in SIDES.items():
        ankle = p.skeleton.ankle[side]
        p.foot(side, (ankle.x + sign * wide, ankle.y - sign * step, ankle.z))


def milk(p: BodyPose, t: float) -> None:
    """Auf dem Schemel, der Eimer steht zwischen den Füssen: Die Hände drücken abwechselnd von oben nach unten."""
    p.hips(0, 0, STOOL_HIPS - p.skeleton.hip_height)
    p.lean(33 + 1.5 * wave_of(t, 2))
    p.turn("Head", 14, 0, 12)
    for side, sign in SIDES.items():
        p.foot(side, (0.25 * sign, 0.36, p.skeleton.ankle[side].z), 0, (0.9 * sign, 0.6, 0.9))
        pull = 0.5 + 0.5 * wave_of(t, 1, 0.25 * sign)
        p.hand(side, (0.065 * sign, 0.52 - 0.02 * pull, 0.56 - 0.09 * pull), (0.9 * sign, -0.5, -0.1), (-8 - 14 * pull, 0, 0))


def shear(p: BodyPose, t: float) -> None:
    """Gebückt neben dem Schaf: Die linke Hand hält es am Rücken, die rechte führt die Maschine in langen Zügen durch die Wolle."""
    pull = there_and_back(t, 0.66)
    away = 0.0 if t < 0.66 else math.sin((t - 0.66) / 0.34 * math.pi)       # auf dem Rückweg abheben
    p.hips(0.02 - 0.03 * pull, -0.12, -0.26)
    p.lean(40, -8 + 14 * pull)
    p.turn("Head", 14, 0, -6 + 8 * pull)
    plant(p, 0.10, 0.05)
    p.hand("Right", (0.27 - 0.36 * pull, 0.33 - 0.09 * away, 0.50 + 0.14 * pull + 0.05 * away), (0.8, -0.7, 0.35))
    p.aim("Right", (-0.80, 0.52, 0.12), (0.45, 0.85, 0.1))
    p.hand("Left", (-0.24 + 0.02 * pull, 0.42, 0.72), (-0.8, -0.6, 0.3), (12, 0, 0))


def cut(p: BodyPose, t: float) -> None:
    """Geduckt schneiden: Die linke Hand hält die Halme zusammen, die rechte zieht die Klinge zu sich."""
    pull = smooth((t - 0.22) / 0.34) if t < 0.62 else 1 - smooth((t - 0.62) / 0.38)
    p.hips(0, -0.10, -0.34)
    p.lean(42 - 3 * pull, 6 - 10 * pull)
    p.turn("Head", 18)
    plant(p, 0.04, 0.05)
    p.hand("Left", (-0.09 - 0.03 * pull, 0.42, 0.36 + 0.03 * pull), (-0.8, -0.6, 0.3), (-14, 0, 0))
    p.hand("Right", (0.25 - 0.19 * pull, 0.35 - 0.06 * pull, 0.24 + 0.02 * pull), (0.8, -0.6, 0.35))
    p.aim("Right", (-0.45 + 0.25 * pull, 0.88, -0.10), (-0.9, -0.45, 0))


def _pole(p: BodyPose, upper: tuple, head: tuple, edge: tuple) -> None:
    """Beide Hände am langen Stiel; upper: rechte Hand, head: wohin der Kopf des Werkzeugs zeigt."""
    along = tuple(b - a for a, b in zip(upper, head))
    length = math.sqrt(sum(value * value for value in along))
    along = tuple(value / length for value in along)
    p.hand("Right", upper, (0.8, -0.7, 0.2))
    p.aim("Right", along, edge)
    # Der Stiel geht durch die Handflächen, hand() setzt aber die Handgelenke: für die linke Hand entsprechend zurückrechnen.
    stick = Vector(upper) + _towards_palm(p, "Right") * PALM + Vector(along) * 0.40
    wrist = stick
    for _ in range(4):
        p.hand("Left", tuple(wrist), (-0.8, -0.6, -0.4), (-10, 0, 0))
        wrist = stick - _towards_palm(p, "Left") * PALM


def _towards_palm(p: BodyPose, side: str) -> Vector:
    """Richtung vom Handgelenk zur Handfläche."""
    turn = p.total(side + "Hand") @ p.skeleton.turned[side + "Hand"].inverted()
    return (turn @ p.skeleton.forearm[side]).normalized()


def sweep(p: BodyPose, t: float) -> None:
    """Rechen und wischen: weit vorne ansetzen, über den Boden zu sich ziehen, anheben, wieder vor."""
    pull = there_and_back(t, 0.60)
    lift = 0.0 if t < 0.60 else math.sin((t - 0.60) / 0.40 * math.pi)
    p.hips(0, 0.02 - 0.08 * pull, -0.06)
    p.lean(20 - 8 * pull, -6 + 6 * pull)
    p.turn("Head", 8)
    plant(p, 0.05, 0.12)
    upper = (0.13, 0.26 - 0.16 * pull, 1.05 + 0.04 * lift)
    head = (-0.05, upper[1] + 0.90 - 0.06 * pull, 0.02 + 0.13 * lift)
    _pole(p, upper, head, (0, -0.75, -0.65))


def fork(p: BodyPose, t: float) -> None:
    """Misten: die Gabel flach hineinstossen, anheben und zur Seite abwerfen."""
    push = smooth(t / 0.30) * (1 - smooth((t - 0.42) / 0.20))
    lift = smooth((t - 0.34) / 0.22) * (1 - smooth((t - 0.78) / 0.22))
    aside = smooth((t - 0.50) / 0.18) * (1 - smooth((t - 0.80) / 0.20))
    p.hips(0, -0.04 + 0.08 * push, -0.10 - 0.06 * push)
    p.turn("Hips", 0, 0, 8 * aside)
    p.lean(26 + 8 * push - 12 * lift, 22 * aside)
    p.turn("Head", 8)
    plant(p, 0.08, 0.13)
    upper = (0.16 + 0.04 * aside, 0.12 + 0.12 * push, 0.92 - 0.02 * push + 0.02 * lift)
    head = (-0.06 - 0.62 * aside, upper[1] + 1.02 - 0.12 * aside, 0.05 + 0.46 * lift)
    _pole(p, upper, head, (0, -0.55, 0.85))


def brush(p: BodyPose, t: float) -> None:
    """Striegeln: Die linke Hand liegt am Hals, die rechte bürstet in langen Strichen von vorn nach hinten."""
    stroke = there_and_back(t, 0.62)
    away = 0.0 if t < 0.62 else math.sin((t - 0.62) / 0.38 * math.pi)
    p.hips(-0.02 + 0.05 * stroke, 0, -0.04)
    p.lean(10, 8 - 14 * stroke)
    p.turn("Head", 2, 0, 8 - 14 * stroke)
    plant(p, 0.07, 0.04)
    p.hand("Right", (-0.02 + 0.34 * stroke, 0.42 - 0.09 * away, 1.16 - 0.10 * stroke), (0.8, -0.8, -0.3))
    p.aim("Right", (-0.25, 0.25, 0.94), (0, 1, 0))
    p.hand("Left", (-0.26, 0.40, 1.20), (-0.8, -0.6, -0.4), (38, 0, 0))


# Name → (Sekunden, Bewegung, Bildabstand)
ACTIONS = {
    "milk-loop": (0.9, milk, 3), "shear-loop": (1.0, shear, 3), "cut-loop": (0.9, cut, 3), "sweep-loop": (1.2, sweep, 3), "fork-loop": (1.5, fork, 3),
    "brush-loop": (1.2, brush, 3),
}
