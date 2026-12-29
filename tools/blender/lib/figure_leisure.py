# Bewegungen für Freizeit und Forstarbeit (läuft IN Blender): Baum fällen, Bäumchen abbrechen, Angeln, Bogenschiessen, Gitarre.
# Gleicher Aufbau wie figure_actions.py: Funktion t (0–1) → BodyPose, unten in ACTIONS eingetragen.
# Der Schlag beim Fällen trifft bei t = 0.62, wie bei «chop» (FigureMoves.IMPACTS im Spiel).

import math

from body_pose import SIDES, BodyPose


def smooth(value: float) -> float:
    value = min(max(value, 0.0), 1.0)
    return value * value * (3 - 2 * value)


def wave_of(t: float, times: float = 1, shift: float = 0) -> float:
    return math.sin((t * times + shift) * math.tau)


def hold(t: float, rise: float = 0.2, fall: float = 0.2) -> float:
    return smooth(t / rise) * smooth((1 - t) / fall)


def between(a: tuple, b: tuple, share: float) -> tuple:
    return tuple(p + (q - p) * share for p, q in zip(a, b))


def plant(p: BodyPose, wide: float = 0.0, step: float = 0.0) -> None:
    """Füsse am Boden. wide: breiter Stand, step: linker Fuss vor, rechter zurück (Meter)."""
    for side, sign in SIDES.items():
        ankle = p.skeleton.ankle[side]
        p.foot(side, (ankle.x + sign * wide, ankle.y - sign * step, ankle.z))


def fell(p: BodyPose, t: float) -> None:
    """Axt seitlich in den Stamm: weit ausholen, aus der Hüfte zuschlagen, die Klinge wieder lösen."""
    hit = smooth((t - 0.42) / 0.20) if t < 0.74 else 1 - smooth((t - 0.74) / 0.26)
    p.hips(0.03 - 0.06 * hit, -0.02, -0.07 - 0.03 * hit)
    p.turn("Hips", 0, 0, -16 + 30 * hit)
    p.lean(8 + 8 * hit, -34 + 50 * hit, 4 - 8 * hit)
    p.turn("Head", 2, 0, 42 - 62 * hit)
    plant(p, 0.08, 0.11)
    angle = math.radians(2 + 84 * hit)
    grip = (0.05 + 0.41 * math.cos(angle), 0.02 + 0.43 * math.sin(angle), 1.22 - 0.16 * hit)
    p.hand("Right", grip, (0.8, -0.7, -0.5), (-62, 68, 0))
    p.hand("Left", (grip[0] - 0.05 - 0.05 * hit, grip[1] + 0.05 - 0.13 * hit, grip[2] - 0.05), (-0.6, -0.4, -0.9), (-62, -50, 0))


def axe_ready(p: BodyPose, t: float) -> None:
    """Breitbeinig bereit, das Beil in beiden Händen vor dem Körper: So wartet man auf den richtigen Moment."""
    breath = wave_of(t)
    p.hips(0, -0.02, -0.06 + 0.004 * breath)
    p.lean(8 + breath, -8 + 1.5 * breath)
    p.turn("Head", 4, 0, 6)
    plant(p, 0.13, 0.06)
    grip = (0.12, 0.30, 1.08 + 0.01 * breath)
    p.hand("Right", grip, (0.9, -0.6, -0.4), (-12, 0, 0))
    p.hand("Left", (grip[0] - 0.13, grip[1] + 0.04, grip[2] - 0.05), (-0.8, -0.4, -0.6), (-12, 0, 0))


def break_tree(p: BodyPose, t: float) -> None:
    """Bäumchen von Hand abbrechen: weit oben fassen, sich mit dem ganzen Gewicht darauf werfen, unten federt es nach."""
    bend = smooth((t - 0.30) / 0.32) if t < 0.74 else 1 - smooth((t - 0.74) / 0.26)
    reach = smooth(t / 0.22) * (1 - bend)                                   # vor dem Drücken strecken sich die Arme nach oben
    jolt = 0.05 * math.sin((t - 0.62) / 0.12 * math.pi) if 0.62 < t < 0.74 else 0.0
    p.hips(0, -0.07 + 0.20 * bend, -0.04 - 0.24 * bend - jolt)
    p.lean(6 + 42 * bend - 4 * reach)
    p.turn("Head", 4 * reach + 12 * bend)
    plant(p, 0.07, 0.18)
    for side, sign in SIDES.items():
        at = (0.05 * sign, 0.36 + 0.24 * bend, 1.40 + 0.06 * reach - 0.10 * sign - 0.86 * bend - jolt)
        p.hand(side, at, (0.9 * sign, -0.5, -0.5 + 0.8 * bend), (35 - 62 * bend, 0, 0))


# ------------------------------------------------------------------------------------------------ Angeln

ROD_HAND = (0.10, 0.32, 1.06)
REEL_HAND = (-0.02, 0.37, 1.00)


def fish_cast(p: BodyPose, t: float) -> None:
    """Rute über die Schulter nach hinten, dann nach vorn schnellen lassen."""
    back = smooth(t / 0.34) if t < 0.42 else 1 - smooth((t - 0.42) / 0.14)
    follow = smooth((t - 0.44) / 0.14) * (1 - smooth((t - 0.70) / 0.30))
    p.hips(0, -0.05 * back + 0.05 * follow, -0.04)
    p.lean(4 - 8 * back + 12 * follow, -16 * back + 6 * follow)
    p.turn("Head", 4 * back, 0, 12 * back)
    plant(p, 0.03, 0.09)
    grip = between(between(ROD_HAND, (0.21, 0.06, 1.52), back), (0.06, 0.52, 1.12), follow)
    p.hand("Right", grip, (0.8, -0.7, -0.4), (-52 + 78 * back - 28 * follow, 0, 0))
    p.hand("Left", between(between(REEL_HAND, (0.08, 0.10, 1.40), back), (-0.03, 0.50, 1.06), follow), (-0.8, -0.4, -0.7), (-30, 0, 0))


def _fishing(p: BodyPose, breath: float, lean: float, lift: float) -> None:
    p.hips(0, -0.02 - lean * 0.003, -0.03)
    p.lean(4 - lean + breath)
    p.turn("Head", -6 + lean * 0.7)
    plant(p, 0.04, 0.09)
    p.hand("Right", (ROD_HAND[0], ROD_HAND[1], ROD_HAND[2] + 0.09 * lift + 0.006 * breath), (0.7, -0.8, -0.4), (-52 + 26 * lift, 0, 0))


def fish_wait(p: BodyPose, t: float) -> None:
    _fishing(p, wave_of(t), 0, 0.06 * wave_of(t, 1, 0.3))
    p.hand("Left", (REEL_HAND[0], REEL_HAND[1], REEL_HAND[2] + 0.006 * wave_of(t)), (-0.8, -0.4, -0.7), (-30, 0, 0))


def fish_reel(p: BodyPose, t: float) -> None:
    _fishing(p, 1.5 * wave_of(t, 2), 9, 0.8 + 0.25 * wave_of(t))
    p.hand("Left", (-0.03 + 0.035 * wave_of(t, 2), 0.36, 1.08 + 0.035 * wave_of(t, 2, 0.25)), (-0.9, -0.3, -0.5), (-30, 0, 0))


def fish_show(p: BodyPose, t: float) -> None:
    """Den Fang zeigen: Rute zur Seite, der Fisch liegt auf der linken Hand."""
    share = hold(t, 0.14, 0.14)
    p.lean(-3 * share)
    p.turn("Head", -8 * share, 0, 6 * share)
    plant(p, 0.03)
    p.hand_blend("Right", (0.30, 0.20, 1.02), share, (0.8, -0.6, -0.4), (-10, 0, 0))
    p.hand_blend("Left", (-0.10, 0.38, 1.18 + 0.01 * wave_of(t, 3)), share, (-0.8, -0.5, -0.6), (0, 0, 0))


# ------------------------------------------------------------------------------------------------ Bogenschiessen

def _archer(p: BodyPose, draw: float, breath: float = 0) -> None:
    """Seitlich zum Ziel, der linke Arm hält den Bogen, die rechte Hand zieht die Sehne bis zum Kinn."""
    p.turn("Hips", 0, 0, -52)
    p.lean(0, -20)
    p.turn("Head", 0, 0, 66)
    for side, sign in SIDES.items():
        ankle = p.skeleton.ankle[side]
        p.foot(side, (0.02 + 0.02 * sign, -0.20 * sign, ankle.z), 0, (0.8, 0.6, 0))
    p.hand("Left", (0.02, 0.60, 1.40 + 0.004 * breath), (-0.7, -0.2, -0.7), (0, 78, 0))
    p.hand("Right", between((0.05, 0.40, 1.38), (0.12, 0.05, 1.43), draw), (0.9, -0.9, 0.25), (0, 0, 0))


def bow_aim(p: BodyPose, t: float) -> None:
    _archer(p, 1.0, wave_of(t))


def bow_shot(p: BodyPose, t: float) -> None:
    _archer(p, 1.0)
    away = smooth(t / 0.12) * (1 - smooth((t - 0.6) / 0.4))
    p.hand("Right", (0.12 + 0.13 * away, 0.05 - 0.16 * away, 1.43 - 0.03 * away), (0.9, -0.9, 0.25), (0, 0, 0))


# ------------------------------------------------------------------------------------------------ Gitarre

def play_guitar(p: BodyPose, t: float) -> None:
    """Im Sitzen (Sitzhöhe wie sit_bench): die rechte Hand schlägt an, die linke greift am Hals."""
    beat = wave_of(t, 2)
    p.hips(0, 0, 0.52 - p.skeleton.hip_height)
    p.lean(7 + 1.5 * beat, -4 + 2 * wave_of(t))
    p.turn("Head", -10 + 4 * beat, 3 * wave_of(t), 12 + 5 * wave_of(t, 1, 0.2))
    for side, sign in SIDES.items():
        tap = max(beat, 0) if side == "Right" else 0
        p.foot(side, (0.12 * sign, 0.33, p.skeleton.ankle[side].z), 12 * tap, (0.35 * sign, 0.6, 1))
    p.hand("Right", (0.13 + 0.01 * beat, 0.33, 0.80 + 0.055 * beat), (1, -0.4, 0.3), (-10, 0, 0))
    p.hand("Left", (-0.33 + 0.03 * wave_of(t, 1, 0.1), 0.32, 0.98), (-0.7, -0.4, -0.9), (10, 0, 0))


def play_guitar_ground(p: BodyPose, t: float) -> None:
    """Dasselbe im Sitzen am Boden (Sitzhöhe wie sit_ground), wenn keine Bank am Feuer steht."""
    beat = wave_of(t, 2)
    p.hips(0, 0, 0.13 - p.skeleton.hip_height)
    p.lean(10 + 1.5 * beat, -4 + 2 * wave_of(t))
    p.turn("Head", -10 + 4 * beat, 3 * wave_of(t), 12 + 5 * wave_of(t, 1, 0.2))
    for side, sign in SIDES.items():
        p.foot(side, (0.10 * sign, 0.44 + 0.05 * sign, p.skeleton.ankle[side].z), 0, (0.9 * sign, 0.5, 0.8))
    p.hand("Right", (0.13 + 0.01 * beat, 0.33, 0.41 + 0.055 * beat), (1, -0.4, 0.3), (-10, 0, 0))
    p.hand("Left", (-0.33 + 0.03 * wave_of(t, 1, 0.1), 0.32, 0.59), (-0.7, -0.4, -0.9), (10, 0, 0))


# Name → (Sekunden, Bewegung, Bildabstand)
ACTIONS = {
    "fell-loop": (0.7, fell, 2), "axe_ready-loop": (2.4, axe_ready, 6), "break_tree-loop": (0.9, break_tree, 3),
    "fish_cast": (1.1, fish_cast, 2), "fish_wait-loop": (4.0, fish_wait, 8), "fish_reel-loop": (0.9, fish_reel, 2), "fish_show": (3.0, fish_show, 4),
    "bow_aim-loop": (3.0, bow_aim, 8), "bow_shot": (0.8, bow_shot, 2), "play_guitar-loop": (2.0, play_guitar, 3),
    "play_guitar_ground-loop": (2.0, play_guitar_ground, 3),
}
