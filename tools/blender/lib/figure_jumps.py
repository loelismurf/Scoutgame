# Springen und Landen für alle Figuren (läuft IN Blender). Orte in Metern für eine 1,70 m grosse Figur (body_pose.py).
#
# «jump» ist der Sprung aus dem Stand (beide Beine), «leap» der Sprung im Laufen (Schrittsprung, rechtes Bein voraus: Beim
# Landen setzt der rechte Fuss auf, und damit beginnt jeder Laufschritt). «land» fängt die Landung im Stand mit den Knien ab.
# Die Höhe macht das Spiel, hier bewegt sich nur der Körper. Eine Bewegung ist eine Reihe von Haltungen (Pose) mit
# Zeitpunkt; dazwischen wird weich übergeblendet. FigureAnimator beginnt einen Sturz ohne Absprung bei FALLS_FROM.

from dataclasses import dataclass, fields

from body_pose import SIDES, BodyPose

# Dauer im Modell: So lange fliegt die Figur mit data/balancing/player.tres (5 m/s nach oben). Danach hält sie die letzte Haltung.
AIR_SECONDS: float = 1.0
LAND_SECONDS: float = 0.45


@dataclass(frozen=True)
class Pose:
    """Füsse: (vor der Hüfte, Höhe des Fussgelenks über der Sohle im Stehen, Neigung; Zehen hoch > 0). Arme: (nach vorn, zur Seite, Ellbogen)."""
    at: float
    hips: float
    lean: float
    right_foot: tuple[float, float, float]
    left_foot: tuple[float, float, float]
    right_arm: tuple[float, float, float]
    left_arm: tuple[float, float, float]
    twist: float = 0.0


JUMP: list[Pose] = [
    Pose(0.00, 0.05, 1, (-0.03, 0.11, -46), (-0.05, 0.11, -46), (56, 16, 78), (56, 16, 78)),        # abgestossen, gestreckt
    Pose(0.22, 0.02, 6, (0.04, 0.17, -28), (-0.07, 0.13, -36), (40, 28, 74), (34, 28, 74)),
    Pose(0.50, -0.02, 10, (0.13, 0.25, -12), (0.00, 0.20, -24), (14, 44, 56), (8, 44, 56)),         # oben: Knie angezogen
    Pose(0.80, 0.00, 6, (0.08, 0.08, 2), (0.00, 0.06, -8), (4, 50, 38), (0, 50, 38)),               # Beine suchen den Boden
    Pose(1.00, -0.03, 8, (0.07, 0.03, 4), (0.00, 0.03, -4), (12, 40, 42), (8, 40, 42)),
]
LEAP: list[Pose] = [
    Pose(0.00, 0.00, 8, (0.20, 0.40, -6), (-0.40, 0.10, -50), (-42, 8, 62), (48, 6, 88), 10),       # links abgestossen, rechtes Knie hoch
    Pose(0.25, 0.00, 9, (0.32, 0.38, 4), (-0.46, 0.27, -54), (-46, 14, 52), (50, 12, 80), 12),
    Pose(0.55, -0.01, 8, (0.38, 0.26, 10), (-0.40, 0.33, -48), (-30, 24, 50), (36, 22, 72), 8),     # weit offen
    Pose(0.82, -0.02, 9, (0.32, 0.09, 12), (-0.33, 0.36, -52), (-36, 16, 60), (32, 14, 80), 9),
    Pose(1.00, -0.04, 10, (0.24, 0.02, 8), (-0.30, 0.38, -58), (-40, 8, 68), (38, 6, 88), 10),      # rechts setzt auf
]
LAND: list[Pose] = [
    Pose(0.00, -0.06, 10, (0.07, 0.00, 0), (0.00, 0.00, 0), (12, 38, 42), (8, 38, 42)),
    Pose(0.28, -0.24, 26, (0.07, 0.00, 0), (0.00, 0.00, 0), (-12, 24, 30), (-14, 24, 30)),          # Knie fangen ab
    Pose(0.65, -0.07, 9, (0.05, 0.00, 0), (0.00, 0.00, 0), (6, 10, 20), (6, 10, 20)),
    Pose(1.00, 0.00, 0, (0.00, 0.00, 0), (0.00, 0.00, 0), (0, 0, 0), (0, 0, 0)),                    # steht
]


def _mix(a: Pose, b: Pose, share: float) -> Pose:
    share = share * share * (3 - 2 * share)
    mixed = {}
    for field in fields(Pose):
        x, y = getattr(a, field.name), getattr(b, field.name)
        mixed[field.name] = tuple(i + (j - i) * share for i, j in zip(x, y)) if isinstance(x, tuple) else x + (y - x) * share
    return Pose(**mixed)


def _pose_at(keys: list[Pose], t: float) -> Pose:
    for a, b in zip(keys, keys[1:]):
        if t <= b.at:
            return _mix(a, b, max(t - a.at, 0) / (b.at - a.at))
    return keys[-1]


def _take(p: BodyPose, pose: Pose) -> None:
    p.hips(0, 0, pose.hips)
    p.turn("Hips", -0.25 * pose.lean, 0, pose.twist * 0.5)
    p.lean(0.75 * pose.lean, -pose.twist * 1.4)
    p.turn("Head", 0.7 * pose.lean, 0, pose.twist * 0.8)
    for side, sign in SIDES.items():
        ahead, height, pitch = pose.right_foot if side == "Right" else pose.left_foot
        ankle = p.skeleton.ankle[side]
        p.foot(side, (ankle.x, ankle.y + ahead, ankle.z + height), pitch, (0.10 * sign, 1, 0))
        swing, aside, elbow = pose.right_arm if side == "Right" else pose.left_arm
        p.turn(side + "UpperArm", swing, sign * -aside, 0)
        p.turn(side + "LowerArm", elbow, 0, 0)
        p.roll_hand(side, min(abs(elbow), 60))


def jump(p: BodyPose, t: float) -> None:
    _take(p, _pose_at(JUMP, t))


def leap(p: BodyPose, t: float) -> None:
    _take(p, _pose_at(LEAP, t))


def land(p: BodyPose, t: float) -> None:
    _take(p, _pose_at(LAND, t))
