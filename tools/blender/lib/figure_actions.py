# Tätigkeiten und Gesten für alle Figuren (läuft IN Blender). Orte in Metern für eine 1,70 m grosse Figur, siehe body_pose.py.
#
# Neue Bewegung: Funktion t → BodyPose schreiben (t läuft von 0 bis 1) und unten in ACTIONS eintragen. Der Name ist
# derselbe wie im Spiel (FigureMoves in scripts/player/figure_moves.gd). Namen auf «-loop» wiederholen sich.

import math
from collections.abc import Callable

import bpy
import figure as fg
import figure_crafts
import figure_leisure
import figure_water
from body_pose import SIDES, BodyPose, Skeleton

Action = Callable[[BodyPose, float], None]


def wave_of(t: float, times: float = 1, shift: float = 0) -> float:
    return math.sin((t * times + shift) * math.tau)


def smooth(value: float) -> float:
    value = min(max(value, 0.0), 1.0)
    return value * value * (3 - 2 * value)


def hold(t: float, rise: float = 0.2, fall: float = 0.2) -> float:
    """0 am Anfang und Ende, 1 dazwischen: So beginnt und endet eine Geste im Stehen."""
    return smooth(t / rise) * smooth((1 - t) / fall)


def between(a: tuple, b: tuple, share: float) -> tuple:
    return tuple(p + (q - p) * share for p, q in zip(a, b))


def plant(p: BodyPose, wide: float = 0.0) -> None:
    """Beide Füsse bleiben am Boden, die Knie beugen sich passend zur Hüfte."""
    for side, sign in SIDES.items():
        ankle = p.skeleton.ankle[side]
        p.foot(side, (ankle.x + sign * wide, ankle.y, ankle.z))


def crouch(p: BodyPose, share: float) -> None:
    p.hips(0, -0.10 * share, -0.36 * share)
    p.lean(42 * share)
    p.turn("Head", 18 * share)
    plant(p, 0.03 * share)


# ------------------------------------------------------------------------------------------------ Arbeit

def swing_share(t: float) -> float:
    """Schwung mit dem Werkzeug: langsam ausholen, schnell zuschlagen. 0 = oben, 1 = getroffen."""
    return smooth((t - 0.45) / 0.17) if t < 0.72 else 1 - smooth((t - 0.72) / 0.28)


def chop(p: BodyPose, t: float) -> None:
    """Schlag auf etwas am Boden: breitbeinig, damit die Klinge nie ein Bein trifft, wenn sie abgleitet."""
    hit = swing_share(t)
    p.hips(0, -0.03, -0.11 - 0.10 * hit)
    p.lean(4 + 26 * hit, -14 + 18 * hit)
    p.turn("Head", 10 * hit, 0, 8 - 10 * hit)
    plant(p, 0.20)
    grip = between((0.17, 0.05, 1.50), (0.02, 0.44, 0.78), hit)
    p.hand("Right", grip, (0.9, -0.5, -0.4), (-15 - 60 * hit, 0, 0))
    p.hand("Left", (grip[0] - 0.09, grip[1] - 0.01, grip[2] - 0.09), (-0.8, -0.2, -0.8), (-15 - 30 * hit, 0, 0))


def hammer(p: BodyPose, t: float) -> None:
    hit = swing_share(t)
    p.hips(0, -0.03, -0.05)
    p.lean(16 + 4 * hit)
    p.turn("Head", 4)
    plant(p, 0.02)
    p.hand("Right", between((0.20, 0.20, 1.28), (0.12, 0.40, 0.98), hit), (0.8, -0.7, -0.3), (-10 - 50 * hit, 0, 0))
    p.hand("Left", (-0.08, 0.38, 0.92), (-0.8, -0.5, -0.4))


def saw_reach(t: float) -> float:
    """Sägezug: Die erste Hälfte zieht zum Körper (1 → 0), die zweite stösst zurück (0 → 1). WorkGame verlässt sich darauf."""
    return 0.5 + 0.5 * math.cos(t * math.tau)


def saw(p: BodyPose, t: float) -> None:
    """Liegendes sägen: Die linke Hand hält das Holz, der ganze Oberkörper zieht mit."""
    reach = saw_reach(t)
    p.hips(0, -0.10 + 0.05 * reach, -0.14)
    p.lean(28 + 8 * reach, -9 + 12 * reach)
    p.turn("Head", 8)
    plant(p, 0.06)
    p.foot("Left", (p.skeleton.ankle["Left"].x - 0.04, 0.26, p.skeleton.ankle["Left"].z))
    p.hand("Right", (0.12, 0.20 + 0.27 * reach, 0.84 - 0.06 * reach), (0.5, -1, 0.3))
    p.aim("Right", (0, 1, -0.16), (0, 0, -1))
    p.hand("Left", (-0.16, 0.44, 0.72), (-0.8, -0.6, 0))


def saw_tree(p: BodyPose, t: float) -> None:
    """Stehenden Baum sägen: tief in den Knien, das Blatt liegt waagrecht, die linke Hand stützt sich am Stamm."""
    reach = saw_reach(t)
    p.hips(0.02, -0.14 + 0.05 * reach, -0.20)
    p.lean(26 + 8 * reach, -12 + 16 * reach)
    p.turn("Head", 2, 0, 4)
    plant(p, 0.10)
    p.foot("Left", (p.skeleton.ankle["Left"].x - 0.06, 0.24, p.skeleton.ankle["Left"].z))
    p.hand("Right", (0.20, 0.16 + 0.27 * reach, 0.80), (0.8, -0.9, 0.2))
    p.aim("Right", (-0.18, 1, 0), (-1, 0, 0))
    p.hand("Left", (-0.12, 0.42, 1.02), (-0.8, -0.6, -0.2), (55, 0, 0))


def gather(p: BodyPose, t: float) -> None:
    crouch(p, 1.0)
    for side, sign in SIDES.items():
        reach = wave_of(t, 1, 0.25 * sign)
        p.hand(side, (0.13 * sign, 0.36 + 0.05 * reach, 0.27 + 0.06 * reach), (0.7 * sign, -0.6, 0.3), (-20, 0, 0))


def pick_up(p: BodyPose, t: float) -> None:
    share = hold(t, 0.42, 0.45)
    crouch(p, share)
    p.hand_blend("Right", (0.08, 0.40, 0.20), share, (0.7, -0.6, 0.2), (-20, 0, 0))
    p.hand_blend("Left", (-0.16, 0.18, 0.48), share, (-0.7, -0.6, 0.2))


def pick_bush(p: BodyPose, t: float) -> None:
    share = hold(t, 0.2, 0.25)
    p.hips(0, -0.02 * share, -0.05 * share)
    p.lean(16 * share)
    p.turn("Head", 4 * share)
    plant(p)
    for side, sign in SIDES.items():
        reach = wave_of(t, 2, 0.25 * sign)
        p.hand_blend(side, (0.11 * sign, 0.36 + 0.06 * reach, 0.92 + 0.05 * reach), share, (0.7 * sign, -0.7, -0.3))


def use(p: BodyPose, t: float) -> None:
    share = hold(t, 0.35, 0.4)
    p.lean(6 * share, 6 * share)
    p.hand_blend("Right", (0.10, 0.42, 1.08), share, (0.6, -0.6, -0.6))


def climb(p: BodyPose, t: float) -> None:
    p.lean(4)
    p.turn("Head", 14)
    for side, sign in SIDES.items():
        up = 0.5 + 0.5 * wave_of(t, 1, 0.25 * sign)
        p.hand(side, (0.16 * sign, 0.30 - 0.06 * math.sin(up * math.pi), 1.18 + 0.30 * up), (0.8 * sign, -0.3, -0.8))
        p.foot(side, (0.10 * sign, 0.18 - 0.05 * math.sin(up * math.pi), 0.40 - 0.30 * up), 0, (0.5 * sign, 1, 0.2))


def knead(p: BodyPose, t: float) -> None:
    push = wave_of(t)
    p.hips(0, -0.03, -0.02)
    p.lean(20 + 4 * push)
    p.turn("Head", 4)
    plant(p)
    for side, sign in SIDES.items():
        p.hand(side, (0.10 * sign, 0.36 + 0.06 * push, 0.98 - 0.03 * push), (0.8 * sign, -0.6, 0), (30, 0, 0))


def stir(p: BodyPose, t: float) -> None:
    p.lean(12)
    plant(p)
    p.hand("Right", (0.06 + 0.06 * wave_of(t), 0.36 + 0.06 * wave_of(t, 1, 0.25), 1.02), (0.8, -0.6, -0.2))
    p.hand("Left", (-0.20, 0.10, 0.96), (-1, -0.4, 0))


# ------------------------------------------------------------------------------------------------ Ruhe und Gespräch

def talk(p: BodyPose, t: float) -> None:
    beat = 0.5 + 0.5 * wave_of(t, 2)
    p.lean(2, 3 * wave_of(t))
    p.turn("Head", 3 * wave_of(t, 3), 2 * wave_of(t, 1, 0.3), 4 * wave_of(t))
    p.hand("Right", (0.20 + 0.05 * wave_of(t), 0.28 + 0.03 * beat, 1.02 + 0.08 * beat), (0.7, -0.9, -0.5), (0, 0, 0))
    p.hand("Left", (-0.18, 0.24, 0.96 + 0.04 * wave_of(t, 1, 0.4)), (-0.7, -0.9, -0.5))


def look_out(p: BodyPose, t: float) -> None:
    aside = wave_of(t)
    p.lean(3, 10 * aside)
    p.turn("Head", 2, 0, 14 * aside)
    turn = math.radians(24 * aside)
    x, y = 0.10, 0.17
    p.hand("Right", (x * math.cos(turn) - y * math.sin(turn), x * math.sin(turn) + y * math.cos(turn), 1.50),
           (1, 0.1, -0.2), (-25, 0, 0))


def _sit(p: BodyPose, seat: float, feet: float, lean: float, breath: float) -> None:
    p.hips(0, 0, seat - p.skeleton.hip_height + 0.004 * breath)
    p.lean(lean + 1.0 * breath)
    for side, sign in SIDES.items():
        p.foot(side, (0.11 * sign, feet, p.skeleton.ankle[side].z), 0, (0.25 * sign, 0.6, 1))


def sit_ground(p: BodyPose, t: float) -> None:
    _sit(p, 0.13, 0.44, 12, wave_of(t))
    p.turn("Head", 2 * wave_of(t), 0, 7 * wave_of(t, 1, 0.2))
    for side, sign in SIDES.items():
        p.hand(side, (0.12 * sign, 0.34, 0.45), (0.9 * sign, -0.5, 0))


def sit_bench(p: BodyPose, t: float) -> None:
    _sit(p, 0.52, 0.31, 2, wave_of(t))
    p.turn("Head", 2 * wave_of(t), 0, 6 * wave_of(t, 1, 0.2))
    for side, sign in SIDES.items():
        p.hand(side, (0.12 * sign, 0.27, 0.66), (0.9 * sign, -0.6, 0))


def doze(p: BodyPose, t: float) -> None:
    _sit(p, 0.52, 0.33, -4, 2.2 * wave_of(t))
    p.turn("Head", -30 + 2.5 * wave_of(t), 9, 4)
    for side, sign in SIDES.items():
        p.hand(side, (0.05 * sign, 0.20, 0.68), (0.9 * sign, -0.6, 0))


# ------------------------------------------------------------------------------------------------ Gesten

def wave(p: BodyPose, t: float) -> None:
    share = hold(t)
    p.lean(0, 5 * share)
    p.turn("Head", 0, -4 * share, 0)
    p.hand_blend("Right", (0.34 + 0.09 * wave_of(t, 3) * share, 0.10, 1.56), share, (0.8, -0.2, -1))


def salute(p: BodyPose, t: float) -> None:
    share = hold(t, 0.16, 0.18)
    p.lean(-2 * share)
    p.hand_blend("Right", (0.31, 0.16, 1.30), share, (0.5, -0.4, -1))      # Hand auf Schulterhöhe, nicht an der Stirn


def thumbs_up(p: BodyPose, t: float) -> None:
    share = hold(t)
    p.lean(3 * share, 6 * share)
    p.turn("Head", 4 * share * wave_of(t, 2))
    p.hand_blend("Right", (0.15, 0.40, 1.16), share, (0.7, -0.6, -0.8), (0, 0, 60))


def clap(p: BodyPose, t: float) -> None:
    share = hold(t, 0.14, 0.14)
    apart = 0.5 + 0.5 * wave_of(t, 6, 0.25)
    p.lean(4 * share)
    p.turn("Head", 3 * wave_of(t, 3) * share)
    for side, sign in SIDES.items():
        p.hand_blend(side, ((0.035 + 0.11 * apart) * sign, 0.30, 1.16), share, (0.9 * sign, -0.5, -0.4))


def shrug(p: BodyPose, t: float) -> None:
    share = hold(t, 0.25, 0.3)
    p.turn("Head", 0, 9 * share, 0)
    for side, sign in SIDES.items():
        p.turn(side + "Shoulder", 0, -12 * sign * share, 0)
        p.hand_blend(side, (0.34 * sign, 0.22, 1.10), share, (0.5 * sign, -0.7, -0.8), (45, 0, 0))


def cheer(p: BodyPose, t: float) -> None:
    share = hold(t, 0.18, 0.22)
    hop = abs(wave_of(t, 1.5)) * share
    p.hips(0, 0, 0.10 * hop - 0.05 * share * (1 - hop))
    p.lean(-5 * share)
    p.turn("Head", 6 * share)
    for side, sign in SIDES.items():
        ankle = p.skeleton.ankle[side]
        p.foot(side, (ankle.x, ankle.y, ankle.z + max(0.10 * hop - 0.02, 0)), -20 * hop)
        p.hand_blend(side, (0.26 * sign, 0.10, 1.66 + 0.05 * hop), share, (0.9 * sign, -0.1, -0.5))


def point(p: BodyPose, t: float) -> None:
    share = hold(t, 0.22, 0.25)
    p.lean(3 * share, 10 * share)
    p.turn("Head", 0, 0, -8 * share)
    p.hand_blend("Right", (0.24, 0.62, 1.34), share, (0.7, -0.3, -0.9))


def dance(p: BodyPose, t: float) -> None:
    share = hold(t, 0.1, 0.1)
    side_step, beat = wave_of(t, 3), abs(wave_of(t, 3, 0.25))
    p.hips(0.06 * side_step * share, 0, (-0.07 + 0.05 * beat) * share)
    p.lean(3 * share, 16 * side_step * share, 6 * side_step * share)
    p.turn("Head", 0, -6 * side_step * share, 0)
    for side, sign in SIDES.items():
        ankle = p.skeleton.ankle[side]
        lifted = max(-sign * side_step, 0) * share
        p.foot(side, (ankle.x + 0.05 * sign * share, ankle.y + 0.04 * lifted, ankle.z + 0.10 * lifted), -15 * lifted)
        p.hand_blend(side, ((0.27 + 0.05 * side_step * sign) * sign, 0.26, 1.16 + 0.16 * side_step * sign), share,
                     (0.9 * sign, -0.5, -0.5))


# Name → (Sekunden, Bewegung, Bildabstand)
ACTIONS: dict[str, tuple[float, Action, int]] = {
    "chop-loop": (0.7, chop, 2), "hammer-loop": (0.7, hammer, 2), "saw-loop": (1.5, saw, 3), "saw_tree-loop": (1.5, saw_tree, 3), "gather-loop": (0.8, gather, 3),
    "pick_up": (1.0, pick_up, 3), "pick_bush": (1.4, pick_bush, 3), "use": (0.7, use, 3), "climb-loop": (1.0, climb, 3),
    "knead-loop": (1.2, knead, 4), "stir-loop": (1.6, stir, 4),
    "talk-loop": (4.0, talk, 5), "look_out-loop": (7.0, look_out, 7),
    "sit_ground-loop": (5.0, sit_ground, 10), "sit_bench-loop": (5.0, sit_bench, 10), "doze-loop": (5.0, doze, 10),
    "wave": (2.0, wave, 3), "salute": (2.2, salute, 3), "thumbs_up": (1.8, thumbs_up, 3), "clap": (2.4, clap, 2),
    "shrug": (1.6, shrug, 3), "cheer": (1.8, cheer, 2), "point": (2.0, point, 3), "dance": (4.8, dance, 4),
}


def add_all(rig: bpy.types.Object, standing: fg.Pose) -> None:
    skeleton = Skeleton(rig, standing)
    for name, (seconds, action, step) in (ACTIONS | figure_water.ACTIONS | figure_leisure.ACTIONS | figure_crafts.ACTIONS).items():
        def pose_at(t: float, action: Action = action) -> fg.Pose:
            pose = BodyPose(skeleton)
            action(pose, t)
            return pose.pose()
        fg.add_animation(rig, name, seconds, pose_at, step)
