# Bewegungen der Tiere. Beine werden über den Ort des Fusses gesteuert: Knie und Sprunggelenk beugen sich von selbst
# (Rechnung in der Seitenebene: f = nach vorn, u = nach oben, Meter). Läuft IN Blender.

import math
from dataclasses import dataclass, field

import bpy
import figure as fg

Point = tuple[float, float]

## So lange bleibt ein Fuss im Trab und im ruhigen Galopp am Boden (Anteil am Umlauf).
TROT_GROUND: float = 0.42
CANTER_GROUND: float = 0.40


def wave(t: float, shift: float = 0.0) -> float:
    return math.sin(2 * math.pi * (t + shift))


def soft(t: float) -> float:
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def hold(t: float, rise: float = 0.2, fall: float = 0.2) -> float:
    """0 → 1 → 0: hin, halten, zurück."""
    return soft(t / rise) * soft((1 - t) / fall)


def turn(point: Point, degrees: float) -> Point:
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return point[0] * c - point[1] * s, point[0] * s + point[1] * c


def angle_of(a: Point, b: Point) -> float:
    return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))


@dataclass
class Leg:
    """Gelenke in Ruhe: Hüfte/Schulter, Knie/Ellbogen, Sprunggelenk, Fuss. bone: «Front*» oder «Hind*» mit * = L/R."""
    bone: str
    joints: list[Point]
    on_chest: bool


@dataclass
class Style:
    """Gangart und Eigenheiten eines Tiers. Längen als Anteil der Beinlänge, Winkel in Grad."""
    walk: float = 0.62              # Schrittlänge
    run: float = 1.25
    walk_seconds: float = 1.1
    run_seconds: float = 0.55
    lift: float = 0.16              # so hoch hebt es die Füsse
    fold: float = 45.0              # so stark knickt der Fuss beim Heben nach hinten
    bound: bool = True              # rennt in Sprüngen (sonst Trab)
    eat: tuple[float, float, float] = (-55.0, 10.0, -8.0)   # Hals, Kopf, Brust beim Fressen
    rest: str = "lie"               # lie = liegen, sit = sitzen (Hund), curl = einrollen (Igel), sit_up = aufrecht, crouch = kauern
    call: float = 14.0              # Kopf heben beim Rufen
    hop: bool = False               # Vogel hüpft statt zu gehen
    bob: float = 9.0                # Vogel nickt beim Gehen
    extra: tuple[str, ...] = ()     # wag, stand, swim, fly, glide, trot, canter, leap (Reiten)
    trot: float = 0.95              # Schrittlänge im Trab und im ruhigen Galopp (nur mit trot, canter)
    canter: float = 1.15
    trot_seconds: float = 0.62
    canter_seconds: float = 0.72
    run_tail: float = 12.0          # Schweif beim Rennen (Grad; negativ = nach hinten weg)


@dataclass
class Pose:
    """Eine Haltung im Bau: Winkel positiv = vorn nach oben. feet: Fuss → (vor, hoch, Winkel des Fusses)."""
    move: Point = (0.0, 0.0)
    hips: float = 0.0
    chest: float = 0.0
    feet: dict[str, tuple[float, float, float]] = field(default_factory=dict)
    free: dict[str, tuple[float, float, float]] = field(default_factory=dict)     # Bein ohne Bodenkontakt: drei Winkel
    turns: dict[str, tuple[float, float, float]] = field(default_factory=dict)    # Hals, Kopf, Schwanz, Ohren, Flügel
    scales: dict[str, float] = field(default_factory=dict)


class AnimalMoves:
    def __init__(self, rig: bpy.types.Object, hips: Point, chest: Point, legs: list[Leg], style: Style,
                 wings: bool, float_line: float = 0.0) -> None:
        self.rig, self.hips, self.chest, self.legs, self.style = rig, hips, chest, legs, style
        self.wings, self.float_line = wings, float_line
        self.bird = not any(leg.on_chest for leg in legs)
        self.length = max(leg.joints[0][1] for leg in legs)
        self.scaled = ("WingL", "WingR") if wings else ()

    # ------------------------------------------------------------------------------------------ Haltung → Knochen

    def bones(self, pose: Pose) -> dict:
        result: dict = {"Hips": (pose.hips, 0, 0), "Hips_move": (0.0, *pose.move), "Chest": (pose.chest, 0, 0)}
        for leg in self.legs:
            for letter in "LR":
                name = leg.bone.replace("*", letter)
                if name in pose.free:
                    values = pose.free[name]
                else:
                    values = self._reach(leg, pose, pose.feet.get(name, (0.0, 0.0, 0.0)))
                for part, value in zip(("Upper", "Lower", "Foot"), values):
                    result[f"{name}{part}"] = (value, 0, 0)
        for bone, values in pose.turns.items():
            result[bone] = values
        for wing in self.scaled:
            result[f"{wing}_scale"] = pose.scales.get(wing, 0.001)
        for bone, size in pose.scales.items():
            result[f"{bone}_scale"] = size
        return result

    def _at(self, point: Point, pose: Pose, on_chest: bool) -> Point:
        """Wohin wandert ein Punkt des Rumpfs in dieser Haltung?"""
        if on_chest:
            around = turn((point[0] - self.chest[0], point[1] - self.chest[1]), pose.chest)
            point = (self.chest[0] + around[0], self.chest[1] + around[1])
        around = turn((point[0] - self.hips[0], point[1] - self.hips[1]), pose.hips)
        return self.hips[0] + around[0] + pose.move[0], self.hips[1] + around[1] + pose.move[1]

    def _reach(self, leg: Leg, pose: Pose, foot: tuple[float, float, float]) -> tuple[float, float, float]:
        top, knee, ankle, toe = leg.joints
        start = self._at(top, pose, leg.on_chest)
        body = pose.hips + (pose.chest if leg.on_chest else 0.0)
        back = turn((ankle[0] - toe[0], ankle[1] - toe[1]), foot[2])
        goal = (toe[0] + foot[0] + back[0], toe[1] + foot[1] + back[1])
        first, second = math.dist(top, knee), math.dist(knee, ankle)
        far = min(max(math.dist(start, goal), abs(first - second) + 0.002 * first), (first + second) * 0.999)
        cosine = (first ** 2 + far ** 2 - second ** 2) / (2 * first * far)
        bend = math.degrees(math.acos(min(max(cosine, -1.0), 1.0)))
        side = (ankle[0] - top[0]) * (knee[1] - top[1]) - (ankle[1] - top[1]) * (knee[0] - top[0])
        upper = angle_of(start, goal) + math.copysign(bend, side)
        middle = (start[0] + first * math.cos(math.radians(upper)), start[1] + first * math.sin(math.radians(upper)))
        lower = angle_of(middle, goal)
        upper_turn, lower_turn = upper - angle_of(top, knee), lower - angle_of(knee, ankle)
        return tuple(_short(v) for v in (upper_turn - body, lower_turn - upper_turn, foot[2] - lower_turn))

    # ------------------------------------------------------------------------------------------ Gangarten

    def step(self, phase: float, stride: float, lift: float, fold: float, ground: float) -> tuple[float, float, float]:
        """Ein Fuss: auf dem Boden nach hinten, in der Luft wieder nach vorn. ground = Anteil am Boden."""
        phase %= 1.0
        if phase < ground:
            return stride * (0.5 - phase / ground), 0.0, 0.0
        air = (phase - ground) / (1 - ground)
        return stride * (soft(air) - 0.5), lift * math.sin(math.pi * air), -fold * math.sin(math.pi * air)

    def walk(self, t: float) -> Pose:
        style, length = self.style, self.length
        if self.bird:
            return self._bird_walk(t, style.walk, 0.6)
        shifts = {"HindL": 0.0, "FrontL": 0.25, "HindR": 0.5, "FrontR": 0.75}
        pose = Pose((0.0, length * 0.012 * (wave(2 * t) - 1.5)), 0.8 * wave(2 * t, 0.1), 0.8 * wave(2 * t, 0.4))
        pose.feet = {n: self.step(t + s, style.walk * length, style.lift * length, style.fold, 0.64) for n, s in shifts.items()}
        pose.turns = {"Neck": (3 * wave(2 * t, 0.2), 0, 2 * wave(t)), "Head": (-3 * wave(2 * t, 0.2), 0, 0),
                      **self.tail(t, 7), **self.ears(3 * wave(2 * t))}
        return pose

    def run(self, t: float) -> Pose:
        style, length = self.style, self.length
        if self.bird:
            return self._bird_walk(t, style.run, 0.45)
        if style.bound:
            shifts, swing, ground = {"HindL": 0.0, "HindR": 0.08, "FrontL": 0.46, "FrontR": 0.56}, 9.0, 0.36
            pose = Pose((0.0, length * (0.07 * wave(t, 0.1) - 0.03)), swing * 0.7 * wave(t, 0.33), -swing * wave(t, 0.40))
        else:
            shifts, ground = {"HindL": 0.0, "FrontR": 0.02, "HindR": 0.5, "FrontL": 0.52}, 0.42
            pose = Pose((0.0, length * (0.035 * wave(2 * t, 0.4) - 0.03)), 1.5 * wave(2 * t), 0.0)
        pose.feet = {n: self.step(t + s, style.run * length, style.lift * 1.9 * length, style.fold * 1.6, ground)
                     for n, s in shifts.items()}
        pose.turns = {"Neck": (-8 + 5 * wave(t, 0.6), 0, 0), "Head": (6 - 4 * wave(t, 0.6), 0, 0),
                      **self.tail(t, 4, style.run_tail), **self.ears(-14)}
        return pose

    def trot(self, t: float) -> Pose:
        """Zweitakt: Die Beine einer Diagonale treten gleichzeitig auf, dazwischen schwebt das Tier kurz."""
        style, length = self.style, self.length
        shifts = {"HindL": 0.0, "FrontR": 0.01, "HindR": 0.5, "FrontL": 0.51}
        pose = Pose((0.0, length * (0.032 * wave(2 * t, 0.43) - 0.02)), 1.0 * wave(2 * t), -1.0 * wave(2 * t))
        pose.feet = {n: self.step(t + s, style.trot * length, style.lift * 1.7 * length, style.fold * 1.7, TROT_GROUND)
                     for n, s in shifts.items()}
        pose.turns = {"Neck": (3 + 1.5 * wave(2 * t, 0.2), 0, 0), "Head": (-5 - 1.5 * wave(2 * t, 0.2), 0, 0),
                      **self.tail(t, 6, style.run_tail * 0.5), **self.ears(2 * wave(2 * t))}
        return pose

    def canter(self, t: float) -> Pose:
        """Dreitakt (Linksgalopp): hinten rechts, dann hinten links mit vorn rechts, zuletzt vorn links, danach Schwebephase."""
        style, length = self.style, self.length
        shifts = {"HindR": 0.0, "HindL": -0.20, "FrontR": -0.22, "FrontL": -0.42}
        pose = Pose((0.0, length * (0.045 * wave(t, 0.02) - 0.03)), 5.0 * wave(t, 0.30), -3.0 * wave(t, 0.38))
        pose.feet = {n: self.step(t + s, style.canter * length, style.lift * 1.8 * length, style.fold * 1.6, CANTER_GROUND)
                     for n, s in shifts.items()}
        pose.turns = {"Neck": (-2 + 5 * wave(t, 0.6), 0, 0), "Head": (1 - 4 * wave(t, 0.6), 0, 0),
                      **self.tail(t, 4, style.run_tail * 0.8), **self.ears(-6)}
        return pose

    def leap(self, t: float) -> Pose:
        """Sprung über ein Hindernis: vorn anziehen, strecken, hinten nachziehen, vorn landen. Hoch und weit bewegt es das Spiel."""
        style, length = self.style, self.length
        lean = 15 * hold(min(t / 0.5, 1.0), 0.35, 0.6) - 13 * hold(min(max((t - 0.45) / 0.55, 0), 1), 0.5, 0.4)
        tuck, trail = hold(min(t / 0.72, 1.0), 0.35, 0.3), hold(min(max((t - 0.12) / 0.86, 0), 1), 0.3, 0.25)
        pose = Pose((0.0, 0.0), lean, 4 * tuck)
        reach = 0.25 * length * soft((t - 0.55) / 0.3) * soft((1 - t) / 0.12)
        for letter, late in (("L", 0.0), ("R", 0.04)):
            pose.feet[f"Front{letter}"] = (0.10 * length * tuck + reach, (0.42 - late) * length * tuck, -95 * tuck)
            pose.feet[f"Hind{letter}"] = (-0.38 * length * trail, (0.30 - late) * length * trail, -80 * trail)
        pose.turns = {"Neck": (-14 * hold(t, 0.35, 0.35), 0, 0), "Head": (6 * hold(t, 0.35, 0.35), 0, 0),
                      **self.tail(t, 2, style.run_tail * hold(t)), **self.ears(8 * hold(t))}
        return pose

    def _bird_walk(self, t: float, stride: float, ground: float) -> Pose:
        style, length = self.style, self.length
        pose = Pose((0.0, length * 0.03 * (wave(2 * t, 0.3) - 1)), 2 * wave(2 * t), 0.0)
        shifts = {"HindL": 0.0, "HindR": 0.0 if style.hop else 0.5}
        if style.hop:                                                       # beide Beine zusammen, der Körper hebt ab
            air = max(0.0, math.sin(math.pi * (t - ground) / (1 - ground))) if t > ground else 0.0
            pose.move = (0.0, length * (0.5 * air - 0.10 * math.sin(math.pi * min(t / ground, 1.0))))
        pose.feet = {n: self.step(t + s, stride * length, style.lift * 1.5 * length + (0.35 * length if style.hop else 0),
                                  style.fold, ground) for n, s in shifts.items()}
        bob = wave(2 * t) * style.bob / 9
        pose.turns = {"Neck": (-9 * bob, 0, 0), "Head": (9 * bob, 0, 0), "Tail1": (3 * bob, 0, 0),
                      "Hips": (pose.hips, 3 * wave(t), 0)}
        return pose

    # ------------------------------------------------------------------------------------------ Stehen, fressen, rufen

    def tail(self, t: float, swing: float, up: float = 0.0) -> dict:
        return {"Tail1": (up, 0, swing * wave(t)), "Tail2": (up * 0.6, 0, swing * 1.3 * wave(t, -0.15))}

    def ears(self, back: float, left: float = 0.0) -> dict:
        return {"EarL": (back + left, 0, 0), "EarR": (back, 0, 0)}

    def idle(self, t: float) -> Pose:
        glance = 22 * (hold(min(max((t - 0.12) / 0.36, 0), 1)) - hold(min(max((t - 0.56) / 0.34, 0), 1)))
        pose = Pose((0.0, self.length * 0.008 * (wave(2 * t) - 1)), 0.0, 0.5 * wave(2 * t))
        twitch = 18 * hold(min(max((t - 0.30) / 0.06, 0), 1)) + 18 * hold(min(max((t - 0.40) / 0.06, 0), 1))
        pose.turns = {"Neck": (1.5 * wave(2 * t), 0, glance * 0.4), "Head": (2 * wave(t), 0, glance * 0.6),
                      **self.tail(t, 9), **self.ears(0, twitch)}
        return pose

    def eat(self, t: float) -> Pose:
        neck, head, chest = self.style.eat
        if self.style.rest == "sit_up":                                     # Eichhörnchen: aufrecht, Pfoten am Mund
            pose = self.upright(t, 48)
            nibble = 5 * wave(6 * t)
            pose.turns["Head"] = (-26 + nibble, 0, 4 * wave(t))
            return pose
        if self.bird:                                                       # dreimal picken, dann aufschauen
            peck = sum(hold(min(max((t - start) / 0.17, 0), 1), 0.45, 0.45) for start in (0.10, 0.27, 0.44))
            pose = Pose((0.0, -0.05 * self.length * peck), chest * peck, 0.0)
            pose.turns = {"Neck": (neck * peck, 0, 0), "Head": (head * peck, 0, 10 * wave(t) * (1 - min(peck, 1)))}
            return pose
        chew = wave(4 * t)
        pose = Pose((0.0, -0.05 * self.length), chest * 0.3, chest)
        pose.turns = {"Neck": (neck + 2 * chew, 0, 9 * wave(t)), "Head": (head + 4 * chew, 0, 5 * wave(t, 0.1)),
                      **self.tail(2 * t, 10), **self.ears(0, 8 * wave(2 * t))}
        return pose

    def call(self, t: float) -> Pose:
        share = hold(t, 0.22, 0.3)
        pose = Pose((0.0, 0.0), 0.0, 2 * share)
        shake = 3 * wave(6 * t) * share
        up = self.style.call * share
        pose.turns = {"Neck": (up, 0, 0), "Head": (up * 0.7 + shake, 0, 0), **self.tail(3 * t, 8 * share), **self.ears(-10 * share)}
        return pose

    # ------------------------------------------------------------------------------------------ Ruhen

    def rest(self, t: float) -> Pose:
        kind, breath = self.style.rest, wave(t)
        if kind == "sit":
            return self.sit(t)
        if kind == "sit_up":
            pose = self.upright(t, 30)
            pose.turns["Head"] = (-18, 0, 18 * wave(t))
            return pose
        if kind == "curl":                                                  # Kopf und Füsse verschwinden unter den Stacheln
            low = min(leg.joints[0][1] for leg in self.legs)
            pose = Pose((0.0, -0.42 * low), -6.0, -14.0)
            pose.free = {n: (0.0, 0.0, 0.0) for n in ("HindL", "HindR", "FrontL", "FrontR")}
            pose.scales = {f"{n}Upper": 0.05 for n in pose.free}
            pose.turns = {"Neck": (-55, 0, 0), "Head": (-60 + breath, 0, 0)}
            pose.scales["Head"] = 0.5
            return pose
        if kind == "crouch":
            pose = Pose((0.0, -0.85 * self.drop + 0.006 * self.length * breath))
            pose.turns = {"Neck": (-10, 0, 0), "Head": (6 + breath, 0, 9 * wave(t, 0.2)), "Tail1": (18, 0, 0)}
            return pose
        return self.lie(t)

    def lie(self, t: float) -> Pose:
        """Liegt auf dem Bauch: Vorderbeine unter der Brust eingeschlagen, Hinterbeine nach vorn gezogen."""
        top = {leg.bone[:-1]: leg.joints for leg in self.legs}
        drop = self.drop
        pose = Pose((0.0, -drop + 0.004 * self.length * wave(t)), 0.0, 0.0)
        front, hind = top["Front"], top["Hind"]
        cannon = math.dist(front[2], front[3])
        fold_front = -100.0
        ankle = turn((front[2][0] - front[3][0], front[2][1] - front[3][1]), fold_front)
        knee_place = (front[0][0] + cannon * 0.55, 0.07 * self.length)
        pose.feet["FrontL"] = pose.feet["FrontR"] = (knee_place[0] - ankle[0] - front[3][0],
                                                     knee_place[1] - ankle[1] - front[3][1], fold_front)
        fold_hind = 72.0
        ankle = turn((hind[2][0] - hind[3][0], hind[2][1] - hind[3][1]), fold_hind)
        hock_place = (hind[0][0] - cannon * 0.25, 0.06 * self.length)
        pose.feet["HindL"] = pose.feet["HindR"] = (hock_place[0] - ankle[0] - hind[3][0],
                                                   hock_place[1] - ankle[1] - hind[3][1], fold_hind)
        pose.turns = {"Neck": (4 + 1.5 * wave(t), 0, 8 * wave(t, 0.1)), "Head": (3 * wave(2 * t), 0, 6 * wave(t, 0.2)),
                      **self.tail(t, 3), **self.ears(0, 5 * wave(3 * t))}
        return pose

    def sit(self, t: float) -> Pose:
        length = self.length
        lean = 34.0
        pose = Pose((-0.10 * length, -0.44 * length), lean, -2.0)
        pose.feet = {n: (0.30 * length, 0.0, 62.0) for n in ("HindL", "HindR")}
        pose.feet |= {n: (-0.02 * length, 0.0, 0.0) for n in ("FrontL", "FrontR")}
        pose.turns = {"Neck": (-12, 0, 5 * wave(t)), "Head": (-20 + 2 * wave(2 * t), 5 * wave(t, 0.2), 8 * wave(t)),
                      **self.tail(4 * t, 14, -18)}
        return pose

    def upright(self, t: float, lean: float) -> Pose:
        """Auf den Hinterbeinen aufgerichtet, Vorderpfoten vor der Brust (Murmeltier, Eichhörnchen)."""
        length = self.length
        pose = Pose((-0.05 * length, -0.05 * length + 0.01 * length * wave(2 * t)), lean, lean * 0.22)
        for name in ("FrontL", "FrontR"):
            pose.free[name] = (-30.0, 98.0 + 3 * wave(3 * t), -25.0)
        pose.turns = {"Neck": (-lean * 0.35, 0, 7 * wave(t)), "Head": (-lean * 0.75, 0, 16 * wave(t)),
                      "Tail1": (-lean * 0.8, 0, 0), "Tail2": (0, 0, 0)}
        return pose

    # ------------------------------------------------------------------------------------------ Eigenheiten

    def wag(self, t: float) -> Pose:
        pose = self.idle(t)
        swing = wave(5 * t)
        pose.turns |= {"Tail1": (0, 0, 24 * swing), "Tail2": (0, 0, 20 * swing), "Head": (6, 7 * wave(t), 0),
                       "Hips": (0, 0, 4 * swing)}
        return pose

    def swim(self, t: float) -> Pose:
        """Auf dem Wasser: Der Ursprung liegt auf der Wasserlinie. Die Füsse paddeln darunter."""
        pose = Pose((0.0, -self.float_line + 0.01 * self.length * wave(t)), 1.5 * wave(t, 0.2), 0.0)
        for name, shift in (("HindL", 0.0), ("HindR", 0.5)):
            pose.free[name] = (-58 + 16 * wave(2 * t + shift), 0.0, -55 + 25 * wave(2 * t + shift, 0.2))
        pose.turns = {"Neck": (3 * wave(t), 0, 6 * wave(t, 0.3)), "Head": (-2 * wave(t), 0, 8 * wave(t, 0.3)),
                      "Tail1": (0, 0, 5 * wave(3 * t)), "Hips": (pose.hips, 1.5 * wave(t), 0)}
        return pose

    def fly(self, t: float, beat: float = 1.0) -> Pose:
        """Flügel ausgebreitet, Körper waagrecht, Beine nach hinten."""
        up = 42 * beat * wave(t) + 4
        bend = 24 * beat * wave(t, -0.22)
        level = -self.style_flight                                          # Flügel bleiben waagrecht
        pose = Pose((0.0, -0.10 * self.length * beat * wave(t, -0.05)), self.style_flight, 0.0)
        for name in ("HindL", "HindR"):
            pose.free[name] = (-62.0, 20.0, -50.0)
        pose.turns = {"Neck": (-self.style_flight * 0.6, 0, 0), "Head": (-self.style_flight * 0.4, 0, 0),
                      "Tail1": (-self.style_flight * 0.45, 0, 0), "WingL": (level, up, 0), "WingR": (level, -up, 0),
                      "WingTipL": (0, bend, 0), "WingTipR": (0, -bend, 0)}
        pose.scales = {"WingL": 1.0, "WingR": 1.0}
        return pose

    def glide(self, t: float) -> Pose:
        pose = self.fly(t, 0.0)
        pose.turns |= {"WingL": (-self.style_flight, 9 + 2 * wave(t), 0), "WingR": (-self.style_flight, -9 - 2 * wave(t), 0),
                       "WingTipL": (0, 7, 0), "WingTipR": (0, -7, 0), "Head": (pose.turns["Head"][0], 0, 10 * wave(t))}
        return pose

    style_flight: float = -34.0         # so weit kippt der Körper im Flug nach vorn
    drop: float = 0.0                   # so weit sinkt der Rumpf beim Liegen (Bauch am Boden)

    # ------------------------------------------------------------------------------------------ Alle zusammen

    def add_all(self) -> None:
        style = self.style
        moves = {"idle-loop": (5.0, self.idle), "walk-loop": (style.walk_seconds, self.walk),
                 "run-loop": (style.run_seconds, self.run), "eat-loop": (3.2, self.eat), "rest-loop": (4.0, self.rest),
                 "call": (1.4, self.call)}
        extras = {"wag": ("wag-loop", 2.0, self.wag), "stand": ("stand-loop", 4.0, lambda t: self.upright(t, 52)),
                  "swim": ("swim-loop", 2.4, self.swim), "glide": ("glide-loop", 5.0, self.glide),
                  "fly": ("fly-loop", 0.3 if self.length < 0.12 else 0.9, self.fly),
                  "trot": ("trot-loop", style.trot_seconds, self.trot), "canter": ("canter-loop", style.canter_seconds, self.canter),
                  "leap": ("leap", 1.0, self.leap)}
        for name in style.extra:
            label, seconds, pose_at = extras[name]
            moves[label] = (seconds, pose_at)
        for name, (seconds, pose_at) in moves.items():
            fg.add_animation(self.rig, name, seconds, lambda t, at=pose_at: self.bones(at(t)),
                             2 if seconds >= 0.5 else 1, self.scaled + self._small(pose_at))
        walk_ground, run_ground = (0.6, 0.45) if self.bird else (0.64, 0.36 if style.bound else 0.42)
        print("[animal] Schritt pro Umlauf: gehen %.3f m, rennen %.3f m" % (
            style.walk * self.length / walk_ground, style.run * self.length / run_ground))
        if "trot" in style.extra:
            print("[model_export] Schritt pro Umlauf: Trab %.3f m, ruhiger Galopp %.3f m" % (
                style.trot * self.length / TROT_GROUND, style.canter * self.length / CANTER_GROUND))

    def _small(self, _pose_at) -> tuple[str, ...]:
        if self.style.rest != "curl":
            return ()
        return ("Head", "HindLUpper", "HindRUpper", "FrontLUpper", "FrontRUpper")


def _short(degrees: float) -> float:
    return (degrees + 180.0) % 360.0 - 180.0
