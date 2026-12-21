# Pfadi-Figur (Stil-Test, Bild documentation/grafik/bilder/stiltest/char_scout_teen_concept.png).
# Der Körper folgt den Umrissen im Konzeptblatt; das gemalte Bild liegt als Textur darauf
# (tools/textures/build_character_texture.py). Skelett und Animationen: lib/figure.py.
#
# Das Halstuch ist ein eigenes Teil im Palettenstil, weil die Abteilung seine Farbe bestimmt (NeckerchiefPainter).
#
# Ausführen: python tools/blender/build_models.py char_scout_teen --import

import math
import random
import sys
from collections.abc import Callable
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import figure as fg  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Vector  # noqa: E402

NAME: str = "char_scout_teen"
AREA: str = "characters"
MATERIAL: str = "char_scout_teen"
SEED: int = 5

# Ecken der Stoffmuster in der Textur (wie PATCHES in build_character_texture.py)
HAIR, SHIRT, CLOTH, LEATHER = (20, 20), (804, 20), (20, 804), (804, 804)

ARMS_DOWN: float = 22.0         # Grad: aus der A-Pose des Bildes in die natürliche Haltung

# Querschnitte (y, Mitte x, halbe Breite, Tiefe vorn, Tiefe hinten) in Bildpixeln, von oben nach unten
HEAD: list[fg.Ring] = [
    (26, 508, 20, 14, 20), (40, 508, 42, 32, 42), (60, 510, 52, 46, 58), (85, 513, 55, 53, 64),
    (100, 514, 54, 54, 63), (110, 515, 52, 53, 60), (120, 515, 50, 53, 56), (127, 515, 49, 53, 52),
    (134, 515, 47, 53, 46), (142, 515, 44, 53, 38), (152, 515, 38, 52, 27), (162, 515, 28, 49, 18),
    (170, 515, 17, 44, 10), (174, 515, 7, 36, 2)]
NECK: list[fg.Ring] = [(150, 515, 25, 20, 32), (175, 514, 27, 20, 33), (205, 513, 34, 24, 36), (235, 513, 40, 26, 38)]
TORSO: list[fg.Ring] = [
    (190, 513, 34, 26, 38), (200, 513, 50, 34, 44), (212, 513, 70, 42, 48), (226, 513, 84, 49, 52),
    (250, 513, 88, 56, 56), (285, 513, 87, 60, 57), (320, 512, 84, 57, 53), (360, 511, 82, 52, 49),
    (400, 511, 83, 51, 51), (440, 512, 87, 53, 56), (470, 512, 91, 55, 60), (482, 512, 91, 55, 60),
    (478, 512, 80, 46, 50)]
LEG_RIGHT: list[fg.Ring] = [
    (455, 466, 44, 46, 52), (490, 465, 49, 49, 57), (535, 462, 50, 48, 55), (590, 455, 45, 44, 47),
    (635, 448, 42, 41, 40), (660, 444, 41, 41, 38), (690, 440, 39, 38, 39), (745, 432, 37, 34, 41),
    (800, 425, 38, 34, 40), (860, 416, 37, 35, 38), (900, 412, 37, 37, 38), (902, 412, 30, 30, 30)]
LEG_LEFT: list[fg.Ring] = [
    (455, 557, 44, 46, 52), (490, 558, 47, 49, 57), (535, 559, 48, 48, 55), (590, 562, 43, 44, 47),
    (635, 564, 39, 41, 40), (660, 565, 38, 41, 38), (690, 565, 38, 38, 39), (745, 567, 37, 34, 41),
    (800, 570, 36, 34, 40), (860, 574, 38, 35, 38), (900, 574, 38, 37, 38), (902, 574, 31, 30, 30)]
BOOT_RIGHT: list[fg.Ring] = [
    (880, 412, 30, 34, 34), (905, 411, 32, 40, 38), (922, 409, 35, 52, 40), (938, 405, 39, 80, 42),
    (950, 402, 42, 103, 44), (964, 400, 45, 116, 46), (974, 399, 47, 121, 50), (991, 399, 46, 119, 49)]
BOOT_LEFT: list[fg.Ring] = [
    (880, 574, 30, 34, 34), (905, 577, 32, 40, 38), (922, 582, 35, 52, 40), (938, 587, 41, 80, 42),
    (950, 590, 46, 103, 44), (964, 591, 50, 116, 46), (974, 591, 54, 121, 50), (991, 592, 54, 119, 49)]

# Arme: (x, y, halbe Breite, halbe Tiefe)
SLEEVE_RIGHT = [(462, 224, 24, 26), (440, 238, 31, 35), (420, 268, 35, 38), (397, 305, 34, 36), (374, 340, 32, 34),
                (371, 345, 31, 35), (356, 369, 31, 35), (354, 372, 26, 30)]
SLEEVE_LEFT = [(564, 224, 24, 26), (586, 238, 31, 35), (604, 268, 35, 38), (616, 305, 34, 36), (629, 334, 32, 34),
               (631, 339, 31, 35), (644, 365, 31, 35), (646, 368, 26, 30)]
FOREARM_RIGHT = [(362, 356, 21, 23), (345, 390, 21, 22), (325, 425, 18, 18), (304, 462, 13, 12), (296, 478, 17, 12),
                 (288, 496, 23, 12), (282, 514, 22, 11), (280, 522, 17, 8)]
FOREARM_LEFT = [(638, 352, 21, 23), (655, 390, 21, 22), (677, 425, 18, 18), (699, 462, 13, 12), (708, 478, 17, 12),
                (716, 496, 23, 12), (724, 514, 22, 11), (726, 522, 17, 8)]
# Finger: (Ansatz, Spitze), der letzte ist der Daumen
FINGERS_RIGHT = [((266, 510), (256, 551)), ((276, 516), (268, 565)), ((287, 516), (283, 565)),
                 ((297, 510), (298, 552)), ((276, 484), (258, 517))]
FINGERS_LEFT = [((707, 510), (706, 552)), ((718, 516), (721, 565)), ((729, 516), (736, 565)),
                ((739, 510), (749, 550)), ((729, 484), (746, 517))]

# Haarsträhnen: (Ansatz 0 = Scheitel bis 1 = Haaransatz unten, Anzahl rundum, Länge)
LOCK_ROWS = [(0.02, 8, 0.50), (0.22, 13, 0.50), (0.44, 17, 0.48), (0.66, 20, 0.46), (0.84, 22, 0.34)]


def bone_table() -> fg.Bones:
    p = fg.pixel_point
    bones: fg.Bones = {
        "Hips": ("", p(513, 475, 0), p(513, 440, 0)),
        "Spine": ("Hips", p(513, 440, 0), p(513, 360, 0)),
        "Chest": ("Spine", p(513, 360, 0), p(513, 215, -6)),
        "Neck": ("Chest", p(513, 215, -6), p(514, 165, 0)),
        "Head": ("Neck", p(514, 165, 0), p(510, 24, 0)),
    }
    for side, inner, shoulder, elbow, wrist, fingers in (
            ("Right", 490, (446, 236), (360, 366), (304, 462), (278, 530)),
            ("Left", 536, (580, 236), (641, 362), (699, 462), (728, 530))):
        bones[side + "Shoulder"] = ("Chest", p(inner, 226, -4), p(*shoulder, 0))
        bones[side + "UpperArm"] = (side + "Shoulder", p(*shoulder, 0), p(*elbow, 0))
        bones[side + "LowerArm"] = (side + "UpperArm", p(*elbow, 0), p(*wrist, 0))
        bones[side + "Hand"] = (side + "LowerArm", p(*wrist, 0), p(*fingers, 0))
    for side, hip, knee, ankle in (("Right", (466, 492), (444, 660), (411, 908)),
                                   ("Left", (558, 492), (565, 660), (577, 908))):
        bones[side + "UpperLeg"] = ("Hips", p(*hip, 0), p(*knee, 2))
        bones[side + "LowerLeg"] = (side + "UpperLeg", p(*knee, 2), p(*ankle, 0))
        bones[side + "Foot"] = (side + "LowerLeg", p(*ankle, 0), p(ankle[0], 970, 60))
    return bones


# ---------------------------------------------------------------------------------------------- Kopf

def nose(x: float, y: float) -> float:
    return 15.0 * math.exp(-((x - 516) / 8.0) ** 2 - ((y - 127) / 10.0) ** 2)


def build_head() -> ms.Part:
    part = ms.Part()
    fg.loft(part, HEAD, 28, MATERIAL, inset=0.97, caps=(True, True), bump=nose)
    fg.loft(part, NECK, 14, MATERIAL, inset=0.8, shade=0.82)
    for x in (460, 569):  # Ohren
        fg.loft(part, [(112, x, 3, 2, 8), (118, x, 8, 5, 12), (130, x, 8, 5, 12), (142, x, 5, 4, 8), (147, x, 2, 1, 4)],
                8, MATERIAL, inset=0.8, caps=(True, True))
    return part


def hairline(angle: float) -> float:
    """Unterkante der Haare (y im Bild) rund um den Kopf; angle: 90° = vorn, 270° = hinten."""
    front = max(math.sin(angle), 0.0)
    back = max(-math.sin(angle), 0.0)
    return 118.0 - 52.0 * fg.blend(front, 0.15, 0.75) + 42.0 * fg.blend(back, 0.0, 0.6)


def hair_point(angle: float, t: float, lift: float) -> Vector:
    """Punkt über der Kopfhaut: t = 0 Scheitel, 1 Haaransatz unten; lift = Abstand vom Kopf in Pixeln."""
    y = 24.0 + (hairline(angle) - 24.0) * t
    ring = HEAD[0]
    for low, high in zip(HEAD, HEAD[1:]):
        if low[0] <= y <= high[0]:
            share = (y - low[0]) / (high[0] - low[0])
            ring = tuple(a + (b - a) * share for a, b in zip(low, high))
    _, center, half, front, back = ring
    s = math.sin(angle)
    depth = s * ((front if s >= 0 else back) + lift)
    return fg.pixel_point(center + (half + lift) * math.cos(angle), y - lift * 1.7 * max(1.0 - t, 0.0) ** 2, depth)


def build_hair(rng: random.Random) -> ms.Part:
    """Haube, die dem Kopf folgt, und viele gebogene Strähnen darauf."""
    part = ms.Part()
    sides, rows = 24, 7
    for i in range(rows):
        for k in range(sides):
            a0, a1 = k / sides * math.tau, (k + 1) / sides * math.tau
            t0, t1 = i / rows, (i + 1) / rows
            corners = [(a0, t0), (a1, t0), (a1, t1), (a0, t1)]
            part.face([hair_point(a, t, 7.0 - 3.0 * t) for a, t in corners],
                      [fg.patch_uv(HAIR, 0.5 + 0.49 * math.cos(a), t) for a, t in corners],
                      MATERIAL, [(0.62 + 0.25 * (1 - t),) * 3 for _, t in corners])
    around = [k / sides * math.tau for k in reversed(range(sides))]
    part.face([hair_point(a, 0.0, 7.0) for a in around],
              [fg.patch_uv(HAIR, 0.5 + 0.2 * math.cos(a), 0.3 + 0.1 * math.sin(a)) for a in around], MATERIAL, (0.8,) * 3)
    for start, count, length in LOCK_ROWS:
        for k in range(count):
            add_lock(part, start, (k + rng.uniform(-0.35, 0.35)) / count * math.tau, length * rng.uniform(0.8, 1.2), rng)
    return part


def add_lock(part: ms.Part, start: float, angle: float, length: float, rng: random.Random) -> None:
    """Eine Strähne: dreikantig, läuft spitz aus und steht am Ende leicht vom Kopf ab."""
    swirl = rng.uniform(-0.28, 0.28) + 0.12
    width = rng.uniform(0.15, 0.22) * (1.7 if start < 0.1 else 1.0)
    tone = rng.uniform(0.82, 1.22)
    u = rng.random() * 0.8
    stand = rng.uniform(4.0, 10.0) * (1.0 - 0.6 * start)  # am Scheitel wuschelig, unten anliegend
    rows = []
    for s, slim, lift in ((0.0, 0.7, 6.0), (0.35, 1.0, 10.0 + stand * 0.5), (0.7, 0.7, 9.0 + stand),
                          (1.0, 0.0, 6.0 + stand * 1.4)):
        a, t = angle + swirl * s, start + length * s
        rows.append((s, [hair_point(a - width * slim, t, lift - 5.0), hair_point(a, t, lift + 3.0),
                         hair_point(a + width * slim, t, lift - 5.0)]))
    for (s0, low), (s1, high) in zip(rows, rows[1:]):
        for k in range(2):
            points = [low[k], low[k + 1], high[k + 1], high[k]]
            uvs = [fg.patch_uv(HAIR, u + 0.1 * a, 0.02 + 0.95 * b) for a, b in ((k, s0), (k + 1, s0), (k + 1, s1), (k, s1))]
            shades = [(tone * (0.78 + 0.3 * s),) * 3 for s in (s0, s0, s1, s1)]
            if s1 >= 1.0:  # Spitze: alle drei Kanten laufen in einem Punkt zusammen
                points, uvs, shades = [low[k], low[k + 1], high[1]], uvs[:3], shades[:3]
            part.face(points, uvs, MATERIAL, shades)


# ---------------------------------------------------------------------------------------------- Körper und Ausrüstung

def build_arm(sleeve: list, forearm: list, fingers: list) -> ms.Part:
    part = ms.Part()
    fg.limb(part, sleeve, 12, MATERIAL)
    fg.limb(part, forearm, 10, MATERIAL)
    for index, (base, tip) in enumerate(fingers):
        width = 5.6 if index < 4 else 6.6
        middle = ((base[0] + tip[0]) / 2, (base[1] + tip[1]) / 2)
        fg.limb(part, [(*base, width, width), (*middle, width, width), (*tip, width * 0.55, width * 0.55)], 6,
                MATERIAL, inset=0.6)
    return part


def strap(part: ms.Part, path: list[tuple[float, float, float]], half: float, thick: float, tone: float) -> None:
    """Lederriemen: flaches Band entlang von Punkten (x, y, Tiefe) in Bildpixeln."""
    points = [fg.pixel_point(*p) for p in path]
    side = Vector((half * fg.METERS_PER_PIXEL, 0, 0))
    rings = []
    for i, point in enumerate(points):
        along = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        out = side.cross(along).normalized() * thick * fg.METERS_PER_PIXEL
        rings.append([point - side - out, point + side - out, point + side + out, point - side + out])
    uvs = [fg.patch_uv(LEATHER, a, b) for a, b in ((0.1, 0.1), (0.3, 0.1), (0.3, 0.6), (0.1, 0.6))]
    for low, high in zip(rings, rings[1:]):
        for k in range(4):
            n = (k + 1) % 4
            part.face([low[k], low[n], high[n], high[k]], uvs, MATERIAL, (tone,) * 3)


def cushion(part: ms.Part, rows: list[fg.Ring], depth: float, tone: float) -> None:
    """Kissenförmiger Quader aus Stoff hinter dem Rücken; depth = Mitte (negativ = hinten)."""
    first = len(part.points)
    fg.loft(part, rows, 16, MATERIAL, square=4.5, caps=(True, True), patch=CLOTH, shade=tone)
    fg.move_depth(part, first, depth)


def build_backpack() -> ms.Part:
    part = ms.Part()
    cushion(part, [(228, 513, 52, 26, 26), (236, 513, 66, 36, 36), (300, 513, 72, 40, 42), (400, 513, 74, 42, 44),
                   (442, 513, 70, 38, 40), (452, 513, 58, 28, 30)], -98, 0.95)                        # Sack
    cushion(part, [(218, 513, 50, 26, 28), (226, 513, 68, 38, 42), (250, 513, 72, 42, 48), (264, 513, 71, 40, 47),
                   (268, 513, 66, 36, 42)], -99, 0.80)                                                # Deckel
    cushion(part, [(338, 513, 44, 12, 12), (346, 513, 52, 16, 17), (420, 513, 54, 16, 18), (430, 513, 46, 12, 12)],
            -146, 0.84)                                                                               # Aussentasche
    start, end = fg.pixel_point(430, 200, -96), fg.pixel_point(596, 200, -96)                         # Schlafmatte
    first = len(part.uvs)
    ms.tube(part, [start, start.lerp(end, 0.5), end], [0.045] * 3, 12, MATERIAL, colors=[(0.55, 0.78, 0.95)] * 3,
            caps=(MATERIAL, MATERIAL))
    part.uvs[first:] = [fg.patch_uv(SHIRT, 0.05 + (u % 1.0) * 0.5, 0.05 + (v % 1.0) * 0.5) for u, v in part.uvs[first:]]
    for x in (470, 556):  # Riemen über Matte und Deckel
        strap(part, [(x, 236, -62), (x, 200, -68), (x, 172, -96), (x, 200, -126), (x, 232, -146), (x, 296, -147)], 5, 2, 0.8)
    for side in (-1, 1):  # Träger über die Schultern
        strap(part, [(513 + side * dx, y, depth) for dx, y, depth in (
            (46, 236, -58), (52, 208, -40), (55, 205, 0), (58, 218, 38), (61, 250, 54), (66, 300, 55), (75, 350, 36),
            (86, 385, 0), (74, 405, -50))], 9, 2.5, 0.72)
    first = len(part.points)                                                                          # Halstuchring
    fg.loft(part, [(246, 524, 10, 9, 9), (250, 524, 14, 13, 12), (264, 524, 14, 13, 12), (269, 524, 10, 9, 9)], 10,
            MATERIAL, caps=(True, True), patch=LEATHER, shade=1.1)
    fg.move_depth(part, first, 66)
    return part


def build_neckerchief() -> ms.Part:
    """Rolle um den Kragen, Dreieck auf dem Rücken, zwei Zipfel unter dem Ring."""
    part = ms.Part()
    cloth = mx.PALETTE_MATERIAL_NAME
    side = [(500, 236, 58, 13), (472, 214, 44, 15), (456, 200, 14, 15), (462, 190, -26, 15), (486, 186, -47, 14)]
    path = [(524, 256, 64, 9)] + side + [(513, 185, -52, 14)] + [(1026 - x, y, d, r) for x, y, d, r in reversed(side)] \
        + [(526, 256, 64, 9)]
    ms.tube(part, [fg.pixel_point(x, y, d) for x, y, d, _ in path], [r * fg.METERS_PER_PIXEL for *_, r in path], 8, cloth)
    for lean in (-1, 1):
        first = len(part.points)
        fg.loft(part, [(262, 524, 5, 5, 5), (285, 524 + lean * 8, 11, 6, 6), (315, 524 + lean * 13, 14, 6, 6),
                       (342, 524 + lean * 16, 9, 4, 4), (366, 524 + lean * 17, 1, 1, 1)], 8, cloth, caps=(False, True))
        fg.move_depth(part, first, 64 + lean * 1.5)
    part.face([fg.pixel_point(452, 196, -44), fg.pixel_point(574, 196, -44), fg.pixel_point(513, 232, -58)],
              [(0, 0)] * 3, cloth)
    return part


# ---------------------------------------------------------------------------------------------- Bewegung

def standing(extra: fg.Pose) -> fg.Pose:
    """Grundhaltung: Arme hängen neben dem Körper, Füsse etwas näher zusammen als im Bild. «extra» kommt dazu."""
    pose: fg.Pose = {
        "RightUpperArm": (0, ARMS_DOWN, 0), "LeftUpperArm": (0, -ARMS_DOWN, 0),
        "RightLowerArm": (12, 5, 0), "LeftLowerArm": (12, -5, 0),
        "RightHand": (0, 0, 55), "LeftHand": (0, 0, -55),
        "RightUpperLeg": (0, 4, 0), "LeftUpperLeg": (0, -3, 0),
        "RightFoot": (0, -3, 0), "LeftFoot": (0, 3, 0),
    }
    for bone, turn in extra.items():
        pose[bone] = tuple(a + b for a, b in zip(pose.get(bone, (0, 0, 0)), turn))
    return pose


def idle(t: float) -> fg.Pose:
    breath = math.sin(t * math.tau)
    return standing({
        "Chest": (-0.8 * breath, 0, 0), "Head": (0.6 * breath, 0, 3 * math.sin(t * math.tau + 1)),
        "RightUpperArm": (1.5 * breath, -0.6 * breath, 0), "LeftUpperArm": (1.5 * breath, 0.6 * breath, 0),
        "Hips_move": (0, 0, 0.003 * breath)})


def stride(t: float, swing: float, knee: float, arm: float, elbow: float, lean: float, bounce: float) -> fg.Pose:
    """Ein Schrittpaar. swing/arm: Ausschlag in Grad, knee/elbow: Beugung, lean: Vorlage, bounce: Wippen in Metern."""
    turn = math.sin(t * math.tau)
    pose: fg.Pose = {
        "Hips": (-lean * 0.4, 0, 4 * turn), "Chest": (-lean * 0.6, 0, -8 * turn), "Head": (lean * 0.8, 0, 4 * turn),
        "Hips_move": (0, 0, bounce * (math.cos(2 * t * math.tau) - 1) * 0.5)}
    for side, phase in (("Right", 0.0), ("Left", math.pi)):
        angle = t * math.tau + phase
        forward = math.sin(angle)
        lifted = max(math.cos(angle), 0.0) ** 1.5       # 1, während das Bein nach vorn schwingt
        pose[side + "UpperLeg"] = (swing * forward + knee * 0.32 * lifted + lean * 0.4, 0, 0)
        pose[side + "LowerLeg"] = (-6 - knee * lifted, 0, 0)
        pose[side + "Foot"] = (8 * forward - 10 * max(-forward, 0) + 4, 0, 0)
        pose[side + "UpperArm"] = (-arm * forward, 0, 0)
        pose[side + "LowerArm"] = (elbow - 0.35 * arm * forward, 0, 0)
    return standing(pose)


def jump(_t: float) -> fg.Pose:
    return standing({
        "RightUpperLeg": (38, 0, 0), "RightLowerLeg": (-55, 0, 0), "RightFoot": (-15, 0, 0),
        "LeftUpperLeg": (-8, 0, 0), "LeftLowerLeg": (-28, 0, 0), "LeftFoot": (-20, 0, 0), "Chest": (-6, 0, 0),
        "RightUpperArm": (-20, -28, 0), "LeftUpperArm": (25, 28, 0),
        "RightLowerArm": (30, 0, 0), "LeftLowerArm": (30, 0, 0)})


# ---------------------------------------------------------------------------------------------- Zusammenbau

def pixel_y(point: Vector) -> float:
    return fg.GROUND_Y - point.z / fg.METERS_PER_PIXEL


def head_weights(point: Vector) -> fg.Weights:
    return fg.chain_weights(-pixel_y(point), ["Chest", "Neck", "Head"], [-205, -172], 10)


def torso_weights(point: Vector) -> fg.Weights:
    return fg.chain_weights(-pixel_y(point), ["Hips", "Spine", "Chest"], [-440, -350], 30)


def leg_weights(side: str) -> Callable[[Vector], fg.Weights]:
    names = ["Hips", side + "UpperLeg", side + "LowerLeg", side + "Foot"]
    return lambda point: fg.chain_weights(pixel_y(point), names, [488, 660, 905], 22)


def arm_weights(side: str, bones: fg.Bones) -> Callable[[Vector], fg.Weights]:
    shoulder, wrist = bones[side + "UpperArm"][1], bones[side + "Hand"][1]
    axis = (wrist - shoulder).normalized()
    elbow = (bones[side + "LowerArm"][1] - shoulder).dot(axis)
    names = ["Chest", side + "UpperArm", side + "LowerArm", side + "Hand"]
    return lambda point: fg.chain_weights((point - shoulder).dot(axis), names,
                                          [-0.01, elbow, (wrist - shoulder).length], 0.03)


def build() -> None:
    rng = random.Random(SEED)
    mx.new_scene()
    bones = bone_table()
    rig = fg.make_rig(bones)
    body: list = []

    def add(part: ms.Part, name: str, weights: Callable[[Vector], fg.Weights], smooth: float = 60.0) -> None:
        obj = part.build(name, smooth)
        fg.bind(obj, rig, weights)
        body.append(obj)

    add(build_head(), "Head", head_weights)
    add(build_hair(rng), "Hair", lambda point: {"Head": 1.0}, 50.0)
    torso = ms.Part()
    fg.loft(torso, TORSO, 24, MATERIAL, square=2.3, inset=0.95, caps=(True, True))
    add(torso, "Torso", torso_weights)
    for side, leg, boot, sleeve, forearm, fingers in (
            ("Right", LEG_RIGHT, BOOT_RIGHT, SLEEVE_RIGHT, FOREARM_RIGHT, FINGERS_RIGHT),
            ("Left", LEG_LEFT, BOOT_LEFT, SLEEVE_LEFT, FOREARM_LEFT, FINGERS_LEFT)):
        part = ms.Part()
        fg.loft(part, leg, 14, MATERIAL, inset=0.92, caps=(True, False))
        fg.loft(part, boot, 16, MATERIAL, square=2.4, inset=0.92, caps=(False, True))
        add(part, side + "Leg", leg_weights(side))
        add(build_arm(sleeve, forearm, fingers), side + "Arm", arm_weights(side, bones))
    add(build_backpack(), "Backpack", lambda point: {"Chest": 1.0})
    fg.join("Body", body)

    cloth = build_neckerchief().build("Neckerchief", 60.0)
    fg.bind(cloth, rig, lambda point: {"Chest": 1.0})
    cloth["swatch"] = "halstuch"  # Godot macht daraus ein PaletteMesh (tools/import/model_post_import.gd)

    fg.add_animation(rig, "idle-loop", 4.0, idle, step=6)
    fg.add_animation(rig, "walk-loop", 0.9, lambda t: stride(t, 27, 48, 24, 14, 3, 0.035), step=3)
    fg.add_animation(rig, "run-loop", 0.6, lambda t: stride(t, 42, 85, 42, 62, 14, 0.06), step=2)
    fg.add_animation(rig, "jump", 0.2, jump)
    mx.export_model(NAME, AREA)


build()
