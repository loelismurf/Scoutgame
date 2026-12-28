# Gehen, traben und rennen für alle Figuren (läuft IN Blender). Orte in Metern für eine 1,70 m grosse Figur (body_pose.py).
#
# So entsteht ein Schrittpaar (t von 0 bis 1): Bei t = 0 setzt der rechte Fuss auf, bei t = 0.5 der linke.
#   Standphase  Der Fuss klebt am Boden: Er wandert genau so schnell nach hinten, wie die Figur vorwärts kommt. Zuerst
#               berührt die Ferse, dann der ganze Fuss, zuletzt rollt er über den Ballen ab.
#   Schwung     Der Fuss löst sich, die Ferse hebt sich nach hinten, das Bein schwingt nach vorn.
# Knie und Hüftgelenk rechnet BodyPose aus dem Ort des Fusses. Becken und Schultern drehen gegeneinander, die Arme
# schwingen etwas verspätet mit, der Kopf bleibt ruhig.
# «stride» (Meter pro Schrittpaar) kommt mit ins Modell; damit spielt FigureAnimator die Bewegung im richtigen Tempo.

import math
from dataclasses import dataclass

from body_pose import SIDES, BodyPose

HEEL: float = 0.06               # So weit liegt die Ferse hinter dem Fussgelenk …
BALL: float = 0.155              # … und der Ballen davor.


@dataclass(frozen=True)
class Gait:
    seconds: float               # Dauer eines Schrittpaars im Modell
    stride: float                # Weg eines Schrittpaars
    stance: float                # Anteil, in dem ein Fuss am Boden ist (unter 0.5: Flugphase)
    reach: float                 # So weit vor der Hüfte setzt der Fuss auf
    strike: float                # Zehen hoch beim Aufsetzen (Grad)
    push: float                  # Ferse hoch beim Abstossen (Grad)
    heel_from: float             # Ab diesem Teil der Standphase hebt sich die Ferse
    kick: float                  # So hoch hebt sich der Fuss im Schwung zusätzlich
    drop: float                  # So viel tiefer ist die Hüfte als im Stehen
    bob: float                   # Auf und Ab der Hüfte
    sway: float                  # Hin und Her der Hüfte
    track: float                 # Spurbreite (1 = wie im Stehen)
    lean: float
    pelvis: float                # Drehung des Beckens mit dem Bein
    shoulders: float             # Gegendrehung der Schultern
    tilt: float                  # Absinken des Beckens auf der Schwungseite
    arm: float
    elbow: float
    palm: float                  # So weit zeigt die Handfläche nach innen statt nach vorn (Grad)


WALK = Gait(0.9, 1.15, 0.61, 0.29, 20, 42, 0.52, 0.05, 0.040, 0.018, 0.018, 0.70, 3, 7, 8, 3.5, 25, 16, 45)
JOG = Gait(0.667, 2.65, 0.29, 0.25, 8, 52, 0.42, 0.21, 0.050, 0.038, 0.012, 0.50, 9, 9, 13, 3.0, 34, 78, 70)
RUN = Gait(0.567, 4.0, 0.20, 0.26, 2, 58, 0.38, 0.38, 0.055, 0.042, 0.008, 0.38, 16, 12, 17, 3.0, 50, 92, 75)
ELDER_WALK = Gait(1.0, 0.86, 0.64, 0.22, 12, 30, 0.56, 0.025, 0.045, 0.010, 0.020, 0.85, 4, 5, 5, 3.0, 15, 18, 30)


def _smooth(value: float) -> float:
    value = min(max(value, 0.0), 1.0)
    return value * value * (3 - 2 * value)


def _foot_on_ground(gait: Gait, t: float, height: float) -> tuple[float, float, float]:
    """Fussgelenk (vor der Hüfte, Höhe) und Neigung des Fusses in der Standphase. t: 0 bis gait.stance."""
    flat = gait.reach - gait.stride * t
    share = t / gait.stance
    if share < 0.22:                                            # rollt über die Ferse auf den ganzen Fuss
        pitch = gait.strike * (1 - _smooth(share / 0.22))
        a = math.radians(pitch)
        return flat - HEEL + HEEL * math.cos(a) - height * math.sin(a), HEEL * math.sin(a) + height * math.cos(a), pitch
    lifted = max(share - gait.heel_from, 0) / (1 - gait.heel_from)
    pitch = gait.push * lifted ** 1.7                           # rollt über den Ballen ab
    a = math.radians(pitch)
    return flat + BALL - BALL * math.cos(a) + height * math.sin(a), BALL * math.sin(a) + height * math.cos(a), -pitch


def _foot(gait: Gait, t: float, height: float) -> tuple[float, float, float]:
    t %= 1.0
    if t <= gait.stance:
        return _foot_on_ground(gait, t, height)
    share = (t - gait.stance) / (1 - gait.stance)
    y0, z0, pitch0 = _foot_on_ground(gait, gait.stance, height)
    y1, z1, pitch1 = _foot_on_ground(gait, 0.0, height)
    drag = -0.35 * gait.stride * (1 - gait.stance)              # löst sich und landet mit dem Boden mitlaufend
    s2, s3 = share * share, share ** 3
    y = y0 * (2 * s3 - 3 * s2 + 1) + y1 * (3 * s2 - 2 * s3) + drag * (s3 - 2 * s2 + share + s3 - s2)
    z = z0 + (z1 - z0) * _smooth(share) + gait.kick * math.sin(math.pi * share ** 0.72) ** 1.3
    trailing = 0.35 * gait.push * math.sin(math.pi * min(share / 0.55, 1.0))
    pitch = pitch0 + (pitch1 - pitch0) * _smooth(share / 0.92) - trailing
    return y, z, pitch


def pose(p: BodyPose, gait: Gait, t: float) -> None:
    turn = math.tau * t
    lowest = gait.stance / 2 if gait.stance < 0.5 else (gait.stance - 0.5) / 2
    p.hips(gait.sway * math.sin(turn), 0, -gait.drop - gait.bob * math.cos(2 * (turn - math.tau * lowest)))
    pelvis, tilt = gait.pelvis * math.cos(turn), -gait.tilt * math.sin(turn)
    chest = -gait.shoulders * math.cos(turn - 0.25)
    nod = 0.12 * gait.lean * math.cos(2 * turn)
    p.turn("Hips", -0.35 * gait.lean, tilt, pelvis)
    p.turn("Spine", -0.35 * gait.lean, -0.7 * tilt, (chest - pelvis) * 0.5)
    p.turn("Chest", -0.30 * gait.lean - nod, -0.6 * tilt, (chest - pelvis) * 0.5)
    p.turn("Head", 0.85 * gait.lean + nod, 0.25 * tilt, -chest * 0.9)
    for side, sign in SIDES.items():
        start = 0.0 if side == "Right" else 0.5
        ankle = p.skeleton.ankle[side]
        y, z, pitch = _foot(gait, t + start, ankle.z)
        p.foot(side, (ankle.x * gait.track + gait.sway * 0.3 * math.sin(turn), ankle.y + y, z), pitch, (0.06 * sign, 1, 0))
        swing = -math.cos(turn - 0.30 + math.tau * start)       # der Arm schwingt mit dem Bein der anderen Seite
        lag = -math.cos(turn - 0.75 + math.tau * start)
        bent = gait.elbow / 80
        p.turn(side + "UpperArm", gait.arm * (swing - 0.28 * bent), sign * -5 * bent, 0)
        p.turn(side + "LowerArm", gait.elbow + (0.35 * gait.arm + 4) * lag, 0, sign * 14 * bent)
        p.roll_hand(side, gait.palm)
        p.turn(side + "Hand", 6 * lag, 0, 0)
