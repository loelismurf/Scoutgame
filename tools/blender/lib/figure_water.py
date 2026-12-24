# Bewegungen im Wasser für alle Figuren (läuft IN Blender): Brustschwimmen, Wassertreten und Tauchen.
#
# Der Ursprung der Figur liegt auch im Wasser dort, wo im Stehen die Füsse sind: 1,35 m unter dem Wasserspiegel
# (PlayerConfig.float_depth). Beim Schwimmen liegt der Körper waagrecht dicht unter der Oberfläche, darum hebt sich die
# Hüfte. Welche Bewegung wann kommt, entscheidet FigureAnimator nach der Wassertiefe.

import math

from body_pose import SIDES, BodyPose

HIP_HEIGHT: float = 1.13                 # so hoch liegt die Hüfte beim Schwimmen
HIP_BACK: float = -0.30                  # Hüfte hinter dem Ursprung: Der Schwerpunkt bleibt in der Mitte


def smooth(value: float) -> float:
    value = min(max(value, 0.0), 1.0)
    return value * value * (3 - 2 * value)


def along(t: float, keys: list[tuple[float, tuple[float, float, float]]]) -> tuple[float, float, float]:
    """Ort zur Zeit t auf einem Weg aus (Zeit, Ort); beginnt nach dem letzten Punkt wieder beim ersten."""
    for (t0, a), (t1, b) in zip(keys, keys[1:] + [(keys[0][0] + 1, keys[0][1])]):
        if t0 <= t < t1:
            share = smooth((t - t0) / (t1 - t0))
            return a[0] + (b[0] - a[0]) * share, a[1] + (b[1] - a[1]) * share, a[2] + (b[2] - a[2]) * share
    return keys[-1][1]


def lie(p: BodyPose, rise: float, look: float) -> None:
    """Körper waagrecht, Bauch nach unten. rise: Oberkörper so viel angehoben, look: Kopf in den Nacken (Grad)."""
    p.hips(0, HIP_BACK, HIP_HEIGHT - p.skeleton.hip_height)
    p.turn("Hips", -84)
    p.turn("Spine", rise * 0.5)
    p.turn("Chest", rise * 0.5)
    p.turn("Head", look)


def swim(p: BodyPose, t: float) -> None:
    """Brustschwimmen: gleiten, ziehen, atmen, Beine anziehen, zustossen."""
    breath = smooth((t - 0.30) / 0.22) * (1 - smooth((t - 0.62) / 0.22))
    lie(p, 6 + 16 * breath, 38 + 18 * breath)
    for side, sign in SIDES.items():
        hand = along(t, [(0.0, (0.06, 1.02, 1.12)), (0.22, (0.09, 1.02, 1.11)), (0.42, (0.50, 0.72, 0.98)),
                         (0.58, (0.24, 0.42, 0.90)), (0.70, (0.08, 0.50, 1.00)), (0.88, (0.06, 1.02, 1.12))])
        p.hand(side, (hand[0] * sign, hand[1], hand[2]), (0.9 * sign, -0.3, -0.7), (-80, 0, 0))
        foot = along(t, [(0.0, (0.07, -1.10, 1.02)), (0.42, (0.08, -1.10, 1.02)), (0.64, (0.17, -0.70, 1.16)),
                         (0.76, (0.40, -0.84, 1.05)), (0.90, (0.09, -1.10, 1.02))])
        kick = smooth((t - 0.5) / 0.14) * (1 - smooth((t - 0.74) / 0.14))
        p.foot(side, (foot[0] * sign, foot[1], foot[2]), -165 + 75 * kick, (0.75 * sign, 0.35, -0.8))


def tread(p: BodyPose, t: float) -> None:
    """Wassertreten: aufrecht, die Hände kreisen vor dem Körper, die Füsse strampeln."""
    turn = math.tau * t
    p.hips(0, -0.03, 0.025 * math.sin(2 * turn))
    p.lean(10)
    p.turn("Head", 9 + 2 * math.sin(turn), 0, 5 * math.sin(turn))
    for side, sign in SIDES.items():
        p.hand(side, ((0.40 + 0.13 * math.sin(turn * 2)) * sign, 0.30 + 0.06 * math.cos(turn * 2), 1.10),
               (0.9 * sign, -0.6, -0.5), (-50, 0, 0))
        step = turn + (math.pi if side == "Left" else 0)
        p.foot(side, (0.15 * sign, 0.04 + 0.20 * math.sin(step), 0.26 + 0.12 * math.cos(step)), -35 + 20 * math.sin(step),
               (0.35 * sign, 1, 0))


def dive(p: BodyPose, t: float) -> None:
    """Tauchen: Arme nach vorn, weite Züge bis zur Hüfte, dazu Wechselschlag mit den Beinen."""
    pull = smooth((t - 0.35) / 0.25) * (1 - smooth((t - 0.70) / 0.25))
    lie(p, 4 + 5 * pull, 30)
    roll = math.sin(math.tau * 3 * t)
    p.turn("Chest", 0, 0, 2.5 * roll)
    for side, sign in SIDES.items():
        hand = along(t, [(0.0, (0.05, 1.05, 1.12)), (0.35, (0.05, 1.05, 1.12)), (0.50, (0.48, 0.55, 1.06)),
                         (0.63, (0.26, -0.12, 1.04)), (0.78, (0.14, 0.40, 0.96)), (0.95, (0.05, 1.05, 1.12))])
        p.hand(side, (hand[0] * sign, hand[1], hand[2]), (0.95 * sign, 0.0, -0.5), (-80, 0, 0))
        beat = math.sin(math.tau * 3 * t + (math.pi if side == "Left" else 0))
        p.foot(side, (0.09 * sign, -1.09 + 0.02 * abs(beat), 1.04 + 0.15 * beat), -168 + 14 * beat, (0.1 * sign, 0.3, -1))


# Name → (Sekunden, Bewegung, Bildabstand)
ACTIONS = {"swim-loop": (1.7, swim, 2), "tread-loop": (2.0, tread, 3), "dive-loop": (2.0, dive, 2)}
