# Fortbewegung (stehen, gehen, traben, rennen, springen) für alle Figuren mit dem Skelett aus lib/figure.py (läuft IN Blender).
# Die Schritte rechnet figure_gaits.py. Tätigkeiten und Gesten stehen in figure_actions.py; add_all legt beide an.
# Eine Haltung ist eine Tabelle Knochen → Drehung in Grad (X = nach vorn schwingen, Y = seitlich, Z = Hochachse).

import math
from collections.abc import Callable

import bpy
import figure as fg
import figure_actions
import figure_gaits as gaits
from body_pose import BodyPose, Skeleton

ARMS_HANG: float = 6.0          # Grad: So weit stehen hängende Arme vom Körper ab.


class Moves:
    """base: Haltung im Stehen (siehe hanging_arms)."""

    def __init__(self, base: fg.Pose) -> None:
        self.base = base

    def standing(self, extra: fg.Pose) -> fg.Pose:
        """Grundhaltung, «extra» kommt dazu."""
        pose = dict(self.base)
        for bone, turn in extra.items():
            pose[bone] = tuple(a + b for a, b in zip(pose.get(bone, (0, 0, 0)), turn))
        return pose

    def jump(self, _t: float) -> fg.Pose:
        return self.standing({
            "RightUpperLeg": (38, 0, 0), "RightLowerLeg": (-55, 0, 0), "RightFoot": (-15, 0, 0),
            "LeftUpperLeg": (-8, 0, 0), "LeftLowerLeg": (-28, 0, 0), "LeftFoot": (-20, 0, 0), "Chest": (-6, 0, 0),
            "RightUpperArm": (-20, -28, 0), "LeftUpperArm": (25, 28, 0),
            "RightLowerArm": (30, 0, 0), "LeftLowerArm": (30, 0, 0)})


def hanging_arms(arm_angle: float, elder: bool = False) -> fg.Pose:
    """Haltung im Stehen. arm_angle: Winkel der Arme im Konzeptbild (A-Pose), damit sie neben dem Körper hängen."""
    down = arm_angle - ARMS_HANG
    pose: fg.Pose = {"RightUpperArm": (0, down, 0), "LeftUpperArm": (0, -down, 0),
                     "RightLowerArm": (12, 3, 0), "LeftLowerArm": (12, -3, 0)}
    if elder:                                                   # leicht gebeugt
        pose.update({"Spine": (-3, 0, 0), "Chest": (-5, 0, 0), "Head": (7, 0, 0)})
    return pose


def idle(p: BodyPose, t: float) -> None:
    """Ruhiges Stehen: atmen, das Gewicht langsam von einem Bein aufs andere verlagern, sich umschauen."""
    turn = t * math.tau
    shift, breath = math.sin(turn), math.sin(2 * turn)
    p.hips(0.014 * shift, 0, -0.006 - 0.004 * abs(shift))
    p.turn("Hips", 0, 1.2 * shift, 1.5 * shift)
    p.turn("Spine", 0, -1.0 * shift, -0.8 * shift)
    p.turn("Chest", 0.9 * breath, -0.5 * shift, -0.7 * shift)
    p.turn("Head", -0.7 * breath, 0, 4 * math.sin(turn + 1))
    for side, sign in figure_actions.SIDES.items():
        p.foot(side)
        p.turn(side + "UpperArm", 1.6 * math.sin(2 * turn - 0.5), sign * -0.7 * breath, 0)
        p.turn(side + "LowerArm", 1.5 * math.sin(2 * turn - 0.9), 0, 0)


def add_all(rig: bpy.types.Object, base: fg.Pose, elder: bool = False) -> None:
    m = Moves(base)
    skeleton = Skeleton(rig, base)

    def with_body(move: Callable[[BodyPose, float], None]) -> Callable[[float], fg.Pose]:
        def pose_at(t: float) -> fg.Pose:
            pose = BodyPose(skeleton)
            move(pose, t)
            return pose.pose()
        return pose_at

    fg.add_animation(rig, "idle-loop", 6.0, with_body(idle), 6)
    for name, gait in (("walk", gaits.ELDER_WALK if elder else gaits.WALK), ("jog", gaits.JOG), ("run", gaits.RUN)):
        fg.add_animation(rig, name + "-loop", gait.seconds, with_body(lambda p, t, gait=gait: gaits.pose(p, gait, t)), 1)
        rig[name + "_stride"] = gait.stride * skeleton.scale    # liest FigureAnimator: Meter pro Schrittpaar
    fg.add_animation(rig, "jump", 0.2, m.jump, 2)
    figure_actions.add_all(rig, base)
