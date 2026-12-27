# Kopf der Dorfleute (läuft IN Blender): derselbe modellierte Kopf wie bei der Spielfigur (player_kit.py, player_hair.py),
# aber für jede Person anders geformt: Kiefer, Nase, Länge, Alter, Bart und Frisur. Die Kleider kommen weiterhin aus dem Blatt (person.py).
#
# Masse in Bildpixeln der Spielfigur (player_shape.py). HeadFrame rechnet sie auf die Grösse der Person um. Damit passen auch
# Hüte und Brillen (person_gear.py) auf jeden Kopf.

import math
from dataclasses import dataclass
from functools import cache

import model_export as mx
import model_shapes as ms
import numpy as np
import player_hair as hair
import player_sculpt as sculpt
import player_shape as ps
from person import Person
from player_kit import Piece, ear_on_head, head_skin, neck_skin

HEAD_SIDES: int = 64
HEAD_ROWS = np.concatenate([[12.2, 14, 18], np.linspace(24, 60, 6), np.linspace(64, 72, 5), np.linspace(73.5, 124, 36), np.linspace(127, 135.5, 5)])
EAR_TRIANGLES: int = 700
FINEST: int = 2                                  # dünne Nebensträhnen je Haarsträhne (Spielfigur: 4)
MATERIALS = mx.REPO_ROOT / "assets" / "materials" / "models"
SKIN_FILE: str = """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://assets/materials/player_skin.gdshader" id="1_shader"]
[ext_resource type="Texture2D" path="res://assets/textures/models/player_faces.png" id="2_faces"]
[ext_resource type="Texture2D" path="res://assets/textures/models/player_faces_mask.png" id="3_mask"]
[ext_resource type="Texture2D" path="res://assets/textures/models/player_faces_normal.png" id="4_normal"]
[ext_resource type="Texture2D" path="res://assets/textures/models/player_skin_detail.png" id="5_detail"]
[ext_resource type="Texture2D" path="res://assets/textures/models/player_skin_normal.png" id="6_pores"]
[ext_resource type="Texture2D" path="res://assets/textures/models/player_age.png" id="7_age"]

[resource]
resource_name = "{name}"
shader = ExtResource("1_shader")
shader_parameter/face_texture = ExtResource("2_faces")
shader_parameter/face_mask = ExtResource("3_mask")
shader_parameter/face_normal = ExtResource("4_normal")
shader_parameter/skin_detail = ExtResource("5_detail")
shader_parameter/skin_normal = ExtResource("6_pores")
shader_parameter/age_texture = ExtResource("7_age")
shader_parameter/skin_color = Color({skin}, 1)
shader_parameter/hair_color = Color({hair}, 1)
shader_parameter/eye_color = Color({eyes}, 1)
shader_parameter/face = Vector2({column}, {row})
shader_parameter/age = {age}
shader_parameter/stubble = {stubble}
"""
HAIR_FILE: str = """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://assets/materials/player_hair.gdshader" id="1_shader"]
[ext_resource type="Texture2D" path="res://assets/textures/models/player_hair.png" id="2_strands"]
[ext_resource type="Texture2D" path="res://assets/textures/models/player_hair_normal.png" id="3_normal"]

[resource]
resource_name = "{name}"
shader = ExtResource("1_shader")
shader_parameter/strand_texture = ExtResource("2_strands")
shader_parameter/strand_normal = ExtResource("3_normal")
shader_parameter/hair_color = Color({hair}, 1)
"""
Color = tuple[float, float, float]


@cache
def sculpted_ear() -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    return sculpt.ear(EAR_TRIANGLES)


def _bump(value: np.ndarray, middle: float, reach: float) -> np.ndarray:
    return np.exp(-((value - middle) / reach) ** 2)


def _step(value: np.ndarray, start: float, end: float) -> np.ndarray:
    t = np.clip((value - start) / (end - start), 0, 1)
    return t * t * (3 - 2 * t)


@dataclass
class HeadLook:
    """Aussehen des Kopfs. Farben in sRGB wie in data/looks/options.tres; 1.0 bei den Formen = wie die Spielfigur."""
    face: int                                    # Gesicht in player_faces.png (0–5)
    skin: Color
    hair: Color
    eyes: Color
    style: str                                   # Frisur aus player_hair.STYLES
    age: float = 0.0                             # 0 = jung, 1 = alt: Falten, schwerere Nase und Ohren
    jaw: float = 1.0                             # Breite von Kiefer und Kinn
    nose: float = 1.0                            # Grösse der Nase
    long: float = 1.0                            # Länge der unteren Gesichtshälfte
    full: float = 0.0                            # volle Wangen (Pixel)
    neck: float = 1.0                            # Dicke des Halses
    smile: float = 1.0                           # Mundwinkel: 0 = ernst
    beard: str = ""                              # "", "stoppeln", "schnauz" oder "vollbart"
    hat: bool = False                            # Haare liegen unter der Kopfbedeckung flach an
    eye_size: float = 0.88                       # Augen im Verhältnis zur Spielfigur (Erwachsene haben kleinere)

    def shape(self, p: np.ndarray) -> np.ndarray:
        """Formt den Kopf der Spielfigur um; p sind Punkte (…, 3)."""
        p = np.array(p, dtype=float)
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        front = _step(z, 5, 25)
        dx, dy = np.abs(x) - ps.EYE_X, y - 78.2                 # Augen und Lider kleiner
        pull = (1 - self.eye_size) * np.exp(-(np.hypot(dx, dy) / 11.0) ** 6) * front
        new_x = np.where(x < 0, -1.0, 1.0) * (ps.EYE_X + dx * (1 - pull)) * front + x * (1 - front)
        new_y = y - dy * pull
        on_nose = np.exp(-(x / 13.0) ** 4) * _bump(y, 95.0, 9.0) * front
        size = self.nose - 1 + 0.10 * self.age
        new_x = new_x * (1 + size * on_nose)
        new_z = z + 9.0 * size * on_nose * np.exp(-(x / 7.0) ** 2)
        new_y = new_y + 3.5 * size * on_nose
        new_x = new_x * (1 + (self.jaw - 1) * _step(y, 84, 118) * (1 - _step(y, 150, 175)))
        cheek = self.full * _bump(y, 106.0, 15.0) * np.exp(-((np.abs(x) - 30) / 14.0) ** 2)
        new_x, new_z = new_x + np.sign(x) * cheek, new_z + cheek * 0.5 * front
        new_y = new_y + 0.3 * _bump(np.abs(x), 9.0, 6.0) * _bump(y, 66.0, 5.0) * front                        # Brauen innen tiefer: wacher Blick
        new_y = new_y - self.smile * 1.7 * _bump(np.abs(x), 13.0, 5.5) * _bump(y, 113.0, 5.0) * front
        new_x = new_x * (1 + 0.05 * self.smile * _bump(np.abs(x), 12.0, 6.0) * _bump(y, 113.0, 5.0) * front)
        sag = 1.6 * self.age * _bump(y, 119.0, 8.0) * np.exp(-((np.abs(x) - 24) / 7.0) ** 2)           # Hängebäckchen
        new_x, new_y = new_x + np.sign(x) * sag, new_y + sag
        new_y = np.where(y > 98, new_y + np.minimum(y - 98, 38) * (self.long - 1), new_y)
        return np.stack([new_x, new_y, new_z], axis=-1)

    @property
    def chin(self) -> float:
        return 98 + (ps.CHIN_Y - 98) * self.long


class HeadFrame(Person):
    """Der Kopf einer Person als eigenes Koordinatensystem: Bildpixel der Spielfigur → Meter."""

    def __init__(self, person: Person, look: HeadLook, tall: float) -> None:
        self.person, self.look, self.name = person, look, person.name
        self.ratio: float = tall / (look.chin - ps.CROWN_Y)      # Pixel der Person je Pixel der Spielfigur
        self.scale: float = person.scale * self.ratio
        self.flat: bool = False                                  # Haare unter dem Hut anlegen
        self.low = max(person.shoulder_y, person.chin + 24) - person.chin
        self.neck_half: float = 25.0 * look.neck * self.ratio    # halbe Breite des Halses in Pixeln der Person

    def on_person(self, p: np.ndarray) -> np.ndarray:
        """Bildpixel der Spielfigur → Bildpixel der Person. Der Hals reicht immer bis zu den Schultern."""
        x, y, z = self.look.shape(p)
        below = y - self.look.chin
        deep = below * self.ratio if below < 0 else below / 36.0 * self.low
        return np.array([x * self.ratio, self.person.chin + deep, z * self.ratio])

    def point(self, x: float, y: float, z: float) -> ms.Vector:
        p = np.array([x, y, z], dtype=float)
        return self.person.point(*self.on_person(hair.under_hat(p) if self.flat else p))

    def uv(self, region: str, u: float, v: float) -> tuple[float, float]:
        return self.person.uv(region, u, v)

    def torso(self, y: float, ease: float = 0.0) -> np.ndarray:
        """Ring um den Rumpf in Pixeln der Spielfigur, damit Zöpfe über die Schultern fallen."""
        own = self.person.chin + (y - self.look.chin) / 36.0 * self.low
        ys, grid = self.person.torso_rows
        ring = np.array([[np.interp(own, ys, grid[:, k, c]) for c in range(3)] for k in range(grid.shape[1])]) / self.ratio
        ring[:, 1] = y
        away = ring * np.array([1.0, 0.0, 1.0])
        return ring + away / np.maximum(np.linalg.norm(away, axis=1, keepdims=True), 1e-6) * ease

    def skull_ring(self, y: float, grow: float, tilt: float = 5.0, sides: int = 32) -> np.ndarray:
        """Ring für Hüte um die breiteste Stelle des Kopfs, «grow» Pixel weiter; tilt: vorn höher (Grad)."""
        ring = self.ring(y, 0, max(ps.SKULL[0] + grow, 1), max(ps.SKULL[2] + grow, 1), max(ps.SKULL[3] + grow, 1), sides)
        ring[:, 1] -= ring[:, 2] * math.tan(math.radians(tilt))
        return ring


def head_share(height: float) -> float:
    """Kopfhöhe (Scheitel bis Kinn) im Verhältnis zur Körpergrösse: Kinder haben grössere Köpfe."""
    return float(np.interp(height, [1.15, 1.30, 1.50, 1.65, 1.80], [0.172, 0.160, 0.146, 0.139, 0.132]))


def build(person: Person, look: HeadLook) -> None:
    """Baut Kopf, Ohren, Hals, Haare und Bart und schreibt die Materialien der Person."""
    frame = person.head
    skin = Piece(frame, "Skin", person.skin)
    points, uvs, shades = head_skin(HEAD_ROWS, HEAD_SIDES)
    skin.grid(points, uvs, shades, caps=(True, True), flip=True)
    ear, faces, tones = sculpted_ear()
    for side in (-1, 1):
        grown = ear * np.array([1.0, 1 + 0.12 * look.age, 1.0])
        skin.clay(ear_on_head(grown, side), faces, tones)
    person.add(skin.part, lambda p: {"Head": 1.0})
    neck = Piece(frame, "Neck", person.skin)
    rows, tones = neck_skin(np.linspace(106, 174, 14), 32)
    neck.skin(rows * np.array([look.neck, 1.0, look.neck]), tones)
    person.add(neck.part, person.head_weights)

    frame.flat = look.hat
    strands = hair.Strands(Piece(frame, "Hair", person.hair), 5, FINEST)
    hair.STYLES[look.style](strands)
    frame.flat = False
    person.add(strands.piece.part, lambda p: {"Head": 1.0}, 75.0)
    if look.beard in ("schnauz", "vollbart"):
        beard = hair.Strands(Piece(frame, "Beard", person.hair), 9, 0)
        _moustache(beard)
        if look.beard == "vollbart":
            _full_beard(beard)
        person.add(beard.piece.part, lambda p: {"Head": 1.0}, 75.0)
    _write_materials(person, look)


def _on_face(x: float, y: float, lift: float) -> np.ndarray:
    """Punkt vor der Gesichtshaut (vordere Kopfhälfte)."""
    half, front, _ = ps.head_size(min(y, 134.0))
    x = float(np.clip(x, -half * 0.995, half * 0.995))
    z = front * (1 - (abs(x) / half) ** 2.1) ** (1 / 2.1)
    z += float(sculpt.face_relief(np.array([x]), y)[0]) * min(z / front * 1.6, 1)
    away = np.array([x / half ** 2, 0.0, z / front ** 2])
    return np.array([x, y, z]) + away / np.linalg.norm(away) * lift


def _moustache(s: hair.Strands) -> None:
    for n in range(90):
        x = s.rng.uniform(-13.5, 13.5)
        y = s.rng.uniform(104.8, 108.2) + 0.012 * x * x
        out = math.copysign(s.rng.uniform(1.0, 3.2), x) * min(abs(x) / 5, 1)
        s.lock([_on_face(x, y, 0.4), _on_face(x + out * 0.6, y + 2.6, 2.2), _on_face(x + out, y + s.rng.uniform(4.0, 5.4), 1.4)],
               s.rng.uniform(2.6, 3.8), 1.1, 0.15, s.rng.uniform(0.85, 1.1), 0.7, 4, 0)


def _full_beard(s: hair.Strands) -> None:
    """Kurz geschnittener Bart: viele kleine Strähnen, die nach unten liegen."""
    placed = 0
    while placed < 760:
        x, y = s.rng.uniform(-41, 41), s.rng.uniform(88, 134.5)
        half = ps.head_size(y)[0]
        if abs(x) > half * 0.99 or float(ps.beard_area(np.array([x]), y)[0]) < 0.6:
            continue
        placed += 1
        thick = float(np.interp(y, [88, 104, 120, 134], [0.6, 1.4, 2.6, 3.2]))
        long = s.rng.uniform(4.5, 7.5) * (0.7 + 0.12 * thick)
        lean = s.rng.uniform(-1.2, 1.2) - 0.05 * x
        path = [_on_face(x, y, 0.2), _on_face(x + lean * 0.5, min(y + long * 0.55, 134.8), thick)]
        s.lock(path + [path[-1] + (lean * 0.5, long * 0.45, -0.6)], s.rng.uniform(2.3, 3.6), 1.1, 0.15, s.rng.uniform(0.82, 1.12), 0.7, 4, 0)


def _write_materials(person: Person, look: HeadLook) -> None:
    def text(color: Color) -> str:
        return ", ".join(f"{value:g}" for value in color)
    stubble = {"": 0.0, "stoppeln": 0.28, "schnauz": 0.10, "vollbart": 0.80}[look.beard]
    for name, content in ((person.skin, SKIN_FILE), (person.hair, HAIR_FILE)):
        filled = content.format(name=name, skin=text(look.skin), hair=text(look.hair), eyes=text(look.eyes), column=float(look.face % 3),
                                row=float(look.face // 3), age=look.age, stubble=stubble)
        (MATERIALS / f"{name}.tres").write_text(filled, encoding="utf-8", newline="\n")
