# Fortbewegung (stehen, gehen, rennen, springen) für alle Figuren mit dem Skelett aus lib/figure.py (läuft IN Blender).
# Tätigkeiten und Gesten stehen in figure_actions.py; add_all legt beide an.
# Eine Haltung ist eine Tabelle Knochen → Drehung in Grad (X = nach vorn schwingen, Y = seitlich, Z = Hochachse).

import math
from collections.abc import Callable

import bpy
import figure as fg
import figure_actions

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

    def idle(self, t: float) -> fg.Pose:
        breath = math.sin(t * math.tau)
        return self.standing({
            "Chest": (-0.8 * breath, 0, 0), "Head": (0.6 * breath, 0, 3 * math.sin(t * math.tau + 1)),
            "RightUpperArm": (1.5 * breath, -0.6 * breath, 0), "LeftUpperArm": (1.5 * breath, 0.6 * breath, 0),
            "Hips_move": (0, 0, 0.003 * breath)})

    def stride(self, t: float, swing: float, knee: float, arm: float, elbow: float, lean: float,
               bounce: float) -> fg.Pose:
        """Ein Schrittpaar. swing/arm: Ausschlag, knee/elbow: Beugung, lean: Vorlage in Grad, bounce: Wippen in Metern."""
        turn = math.sin(t * math.tau)
        pose: fg.Pose = {
            "Hips": (-lean * 0.4, 0, 4 * turn), "Chest": (-lean * 0.6, 0, -8 * turn), "Head": (lean * 0.8, 0, 4 * turn),
            "Hips_move": (0, 0, bounce * (math.cos(2 * t * math.tau) - 1) * 0.5)}
        for side, phase in (("Right", 0.0), ("Left", math.pi)):
            angle = t * math.tau + phase
            forward = math.sin(angle)
            lifted = max(math.cos(angle), 0.0) ** 1.5           # 1, während das Bein nach vorn schwingt
            pose[side + "UpperLeg"] = (swing * forward + knee * 0.32 * lifted + lean * 0.4, 0, 0)
            pose[side + "LowerLeg"] = (-6 - knee * lifted, 0, 0)
            pose[side + "Foot"] = (8 * forward - 10 * max(-forward, 0) + 4, 0, 0)
            pose[side + "UpperArm"] = (-arm * forward, 0, 0)
            pose[side + "LowerArm"] = (elbow - 0.35 * arm * forward, 0, 0)
        return self.standing(pose)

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


def add_all(rig: bpy.types.Object, base: fg.Pose, elder: bool = False) -> None:
    m = Moves(base)
    slow = 0.7 if elder else 1.0
    table: list[tuple[str, float, Callable[[float], fg.Pose], int]] = [
        ("idle-loop", 4.0, m.idle, 6),
        ("walk-loop", 0.9 / slow, lambda t: m.stride(t, 27 * slow, 48 * slow, 24 * slow, 14, 3, 0.035 * slow), 3),
        ("run-loop", 0.6, lambda t: m.stride(t, 42, 85, 42, 62, 14, 0.06), 2),
        ("jump", 0.2, m.jump, 2)]
    for name, seconds, pose, step in table:
        fg.add_animation(rig, name, seconds, pose, step)
    figure_actions.add_all(rig, base)
