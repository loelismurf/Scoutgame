# Haltungen über Hand- und Fusspositionen (läuft IN Blender).
#
# Statt Winkel für Ober- und Unterarm zu raten, sagt man: «rechte Hand hierhin». BodyPose rechnet daraus die Beugung von
# Ellbogen und Knie. Alle Orte gelten in Metern für eine 1,70 m grosse Figur und werden auf jede Figur umgerechnet:
# x = zur rechten Hand der Figur, y = nach vorn, z = Höhe über dem Boden.

import math

import bpy
import figure as fg
from mathutils import Matrix, Quaternion, Vector

Point = tuple[float, float, float]
SIDES: dict[str, int] = {"Right": 1, "Left": -1}
MODEL_HEIGHT: float = 1.70
MAX_REACH: float = 0.995                 # Arme und Beine nie ganz durchstrecken, sonst springen Ellbogen und Knie


def euler(x: float, y: float, z: float) -> Quaternion:
    """Drehung in Grad, Reihenfolge wie in fg.add_animation."""
    return (Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y")
            @ Matrix.Rotation(math.radians(x), 3, "X")).to_quaternion()


def as_turn(value: tuple | Quaternion) -> Quaternion:
    return value if isinstance(value, Quaternion) else euler(*value)


def _frame(along: Vector, axis: Vector) -> Matrix:
    """Dreibein aus Knochenrichtung und Gelenkachse."""
    along = along.normalized()
    axis = (axis - along * axis.dot(along)).normalized()
    return Matrix((along, axis, along.cross(axis))).transposed()


class Skeleton:
    """Masse der Figur und ihre Haltung im Stehen (Vorgabe für alles, was eine Bewegung nicht festlegt)."""

    def __init__(self, rig: bpy.types.Object, standing: fg.Pose) -> None:
        self.head = {bone.name: bone.head_local.copy() for bone in rig.data.bones}
        self.tail = {bone.name: bone.tail_local.copy() for bone in rig.data.bones}
        self.parent = {bone.name: bone.parent.name if bone.parent else "" for bone in rig.data.bones}
        self.standing = standing
        self.scale = self.tail["Head"].z / MODEL_HEIGHT
        self.hip_height = self.head["Hips"].z / self.scale
        rest = BodyPose(self)
        self.hand = {side: rest.place(side + "Hand") / self.scale for side in SIDES}
        self.ankle = {side: rest.place(side + "Foot") / self.scale for side in SIDES}
        self.turned = {name: rest.total(name) for name in self.head}
        self.forearm = {side: (rest.place(side + "Hand") - rest.place(side + "LowerArm")).normalized() for side in SIDES}


class BodyPose:
    """Eine Haltung. Zuerst Hüfte und Oberkörper drehen, dann Hände und Füsse setzen."""

    def __init__(self, skeleton: Skeleton) -> None:
        self.skeleton = skeleton
        self.turns: dict[str, Quaternion] = {
            name: as_turn(value) for name, value in skeleton.standing.items() if name != "Hips_move"}
        self.hips_move = Vector((0, 0, 0))

    # ---------------------------------------------------------------- Körper

    def hips(self, x: float = 0, y: float = 0, z: float = 0) -> None:
        """Verschiebt die Hüfte (Meter)."""
        self.hips_move = Vector((x, y, z)) * self.skeleton.scale

    def turn(self, bone: str, x: float = 0, y: float = 0, z: float = 0) -> None:
        """Dreht einen Knochen zusätzlich zur Grundhaltung (Grad; x > 0 = nach hinten lehnen, z > 0 = nach links drehen)."""
        self.turns[bone] = euler(x, y, z) @ self.turns.get(bone, Quaternion())

    def lean(self, forward: float, twist: float = 0, side: float = 0) -> None:
        """Beugt den Oberkörper nach vorn (Grad), verteilt auf Wirbelsäule und Brust."""
        for bone in ("Spine", "Chest"):
            self.turn(bone, -forward / 2, side / 2, twist / 2)

    # ---------------------------------------------------------------- Lage der Knochen

    def total(self, bone: str) -> Quaternion:
        turn = self.turns.get(bone, Quaternion())
        parent = self.skeleton.parent[bone]
        return self.total(parent) @ turn if parent else turn

    def place(self, bone: str) -> Vector:
        """Ort des Knochenanfangs."""
        parent = self.skeleton.parent[bone]
        if not parent:
            return self.skeleton.head[bone] + self.hips_move
        offset = self.skeleton.head[bone] - self.skeleton.head[parent]
        return self.place(parent) + self.total(parent) @ offset

    # ---------------------------------------------------------------- Arme und Beine

    def hand(self, side: str, at: Point, elbow: Point | None = None, wrist: Point = (0, 0, 0)) -> None:
        """Setzt das Handgelenk an diesen Ort. elbow: Richtung, in die der Ellbogen zeigt. wrist: Hand zusätzlich drehen."""
        outward = elbow or (0.35 * SIDES[side], -1, -0.25)
        self._bend(side + "UpperArm", side + "LowerArm", side + "Hand", Vector(at), Vector(outward), Vector((1, 0, 0)))
        lower = self.skeleton.turned[side + "LowerArm"]
        self.turns[side + "Hand"] = lower.inverted() @ euler(*wrist) @ lower \
            @ as_turn(self.skeleton.standing.get(side + "Hand", (0, 0, 0)))

    def aim(self, side: str, tool: Point, edge: Point) -> None:
        """Dreht die Hand so, dass das Werkzeug darin nach «tool» zeigt und seine Arbeitsseite nach «edge». Nach hand() aufrufen.
        Im Stehen zeigt es nach vorn, die Arbeitsseite den Unterarm entlang nach unten (HandItem im Spiel)."""
        frames = []
        for along, towards in ((Vector((0, 1, 0)), self.skeleton.forearm[side]), (Vector(tool).normalized(), Vector(edge))):
            across = along.cross(towards).normalized()
            frames.append(Matrix((along, across, along.cross(across))).transposed())
        turn = (frames[1] @ frames[0].inverted()).to_quaternion()
        self.turns[side + "Hand"] = self.total(side + "LowerArm").inverted() @ turn @ self.skeleton.turned[side + "Hand"]

    def roll_hand(self, side: str, angle: float) -> None:
        """Dreht die Handfläche nach innen (Grad), verteilt auf Unterarm und Hand. Im Stehen zeigt sie nach vorn."""
        k = self.skeleton
        axis = (k.head[side + "Hand"] - k.head[side + "LowerArm"]).normalized()
        half = Quaternion(axis, math.radians(-SIDES[side] * angle / 2))
        self.turns[side + "LowerArm"] = self.turns.get(side + "LowerArm", Quaternion()) @ half
        self.turns[side + "Hand"] = half @ self.turns.get(side + "Hand", Quaternion())

    def hand_blend(self, side: str, at: Point, share: float, elbow: Point | None = None, wrist: Point = (0, 0, 0)) -> None:
        """Wie hand, aber erst «share» (0–1) des Weges von der hängenden Hand zum Ziel."""
        start = self.skeleton.hand[side]
        self.hand(side, tuple(start.lerp(Vector(at), share)), elbow, tuple(angle * share for angle in wrist))

    def foot(self, side: str, at: Point | None = None, pitch: float = 0, knee: Point | None = None) -> None:
        """Setzt das Fussgelenk. Ohne Ort: dort, wo der Fuss im Stehen ist. pitch > 0 = Zehen hoch."""
        place = Vector(at) if at else self.skeleton.ankle[side]
        self._bend(side + "UpperLeg", side + "LowerLeg", side + "Foot", place, Vector(knee or (0.15 * SIDES[side], 1, 0)),
                   Vector((-1, 0, 0)))
        self.turns[side + "Foot"] = self.total(side + "LowerLeg").inverted() @ euler(pitch, 0, 0) \
            @ self.skeleton.turned[side + "Foot"]

    def _bend(self, upper: str, lower: str, end: str, target: Vector, pole: Vector, axis: Vector) -> None:
        k = self.skeleton
        start, goal = self.place(upper), target * k.scale
        a, b = (k.head[lower] - k.head[upper]).length, (k.head[end] - k.head[lower]).length
        along = (goal - start).normalized()
        reach = min(max((goal - start).length, abs(a - b) + 0.01), (a + b) * MAX_REACH)
        sideways = (pole - along * pole.dot(along)).normalized()
        before = (a * a - b * b + reach * reach) / (2 * reach)
        joint = start + along * before + sideways * math.sqrt(max(a * a - before * before, 0))
        hinge = sideways.cross(along)                           # Achse, um die sich Ellbogen oder Knie beugt
        for bone, tip, direction in ((upper, lower, joint - start), (lower, end, start + along * reach - joint)):
            rest = k.turned[bone]
            stands = _frame(rest @ (k.head[tip] - k.head[bone]), axis)
            wanted = (_frame(direction, hinge) @ stands.inverted()).to_quaternion() @ rest
            self.turns[bone] = self.total(k.parent[bone]).inverted() @ wanted

    # ---------------------------------------------------------------- Ergebnis

    def pose(self) -> fg.Pose:
        result: fg.Pose = dict(self.turns)
        result["Hips_move"] = tuple(self.hips_move)
        return result
