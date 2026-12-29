# Baut ein Tier: Haut (animal_body), Augen, Fell und Federn (animal_coat), Skelett und Bewegungen (animal_moves).
# Die Masse der einzelnen Tiere stehen in animals/make_animals.py. Läuft IN Blender.

import os
from dataclasses import dataclass, field, replace
from typing import Callable

import animal_body as body
import animal_coat as coats
import animal_moves as moves
import bpy
import figure as fg
import model_export as mx
import numpy as np
from animal_body import Skin, Tube
from mathutils import Vector
from person_sheet import mt

Spot = tuple[float, float]


@dataclass
class Wing:
    """Ausgebreiteter Flügel zum Fliegen (am Boden unsichtbar klein; der angelegte Flügel liegt als Federn auf dem Körper).
    look: Farben, siehe animal_coat.paint_wings."""
    shoulder: tuple[float, float, float]        # (s, y, l)
    span: float                                 # Länge eines Flügels in Bildpunkten
    chord: float                                # Breite an der Schulter
    look: dict
    feathers: int = 5                           # lange Federn an der Spitze


@dataclass
class Animal:
    height: float                               # Meter pro Bildpunkt
    ground: float                               # y des Bodens
    tubes: list[Tube]
    spine: list[Spot]                           # Becken, Brust, Halsansatz, Kopfansatz, Nase
    legs: dict[str, tuple[float, list[Spot]]]   # «Front»/«Hind» → (Abstand l, vier Gelenke)
    style: moves.Style
    tail: list[Spot] = ()
    ears: list[tuple[float, float, float]] = ()    # Ansatz und Spitze (s, y, l)
    dye: Callable | None = None                 # Farben, siehe animals/coats.py
    eye: coats.Eye | None = None
    foot: str = ""                              # hoof = zwei Klauen, paw = vier Zehen, leer = wie in tubes
    slim: float = 1.0                           # Unterschenkel gegenüber tubes dünner
    muscles: float = 0.0                        # so stark zeichnen sich Schulter und Schenkel ab
    head: float = 1.0                           # Kopf gegenüber den Zahlen in tubes verkleinern
    fur: float = 0.012                          # Länge der Haare in Metern (0 = keine, z. B. Vögel)
    fray: float = 5.0                           # so weit fransen Farbgrenzen aus (Bildpunkte)
    strands: tuple[float, float] = (0.16, 0.12)     # Hell-Dunkel einzelner Haare und ganzer Büschel
    curls: float = 0.0                          # Grösse der Locken (Schaf)
    is_bird: bool = False
    feathering: float = 0.34                    # Abstand der Federn (Anteil ihrer Länge)
    triangles: int = 9000
    texture: int = 2048
    wool: int | None = None                     # Nummer des Schlauchs mit Locken (Rumpf); der nächste ist der Hals
    spikes: Callable | None = None
    wing: Wing | None = None
    belly: float = 0.0                          # y des Bauchs (für das Liegen)
    float_line: float = 0.0                     # y der Wasserlinie (Ente)


MATERIAL: str = """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://assets/materials/animal.gdshader" id="1_shader"]
[ext_resource type="Texture2D" path="res://assets/textures/models/{name}.png" id="2_albedo"]
[ext_resource type="Texture2D" path="res://assets/textures/models/{name}_normal.jpg" id="3_normal"]

[resource]
resource_name = "{name}"
shader = ExtResource("1_shader")
shader_parameter/albedo_texture = ExtResource("2_albedo")
shader_parameter/normal_texture = ExtResource("3_normal")
shader_parameter/fur_length = {fur}
shader_parameter/strands_per_uv = {strands}
"""


class Builder:
    def __init__(self, name: str, animal: Animal) -> None:
        self.name, self.animal = name, _with_legs(_with_head(animal))
        self.middle: float = (animal.spine[0][0] + animal.spine[1][0]) / 2       # Drehpunkt zwischen Vorder- und Hinterbeinen

    def place(self, s: float, y: float, l: float = 0.0) -> Vector:
        """Bildpunkt → Meter in Blender (vorn +Y, oben +Z)."""
        size = self.animal.height
        return Vector((l * size, (s - self.middle) * size, (self.animal.ground - y) * size))

    def build(self) -> None:
        animal = self.animal
        joints = self._joints()
        for tube in animal.tubes:
            tube.find_borders(joints)
        skin = body.build_skin(animal.tubes, animal.triangles, animal.wool)
        eyes = coats.add_eyes(skin, animal.eye)
        if animal.spikes is not None:
            body.add_spikes(skin, 2600, animal.spikes, 38, 3.4)
        if animal.wing is not None:
            self._add_wings(skin, animal.wing)
        uvs = make_uvs(skin, eyes)
        ways = coats.grow(skin, animal.tubes)
        self._paint(skin, uvs, ways)
        rig = fg.make_rig(self._bones())
        self._bind(self._mesh(skin, uvs, ways), rig, skin)
        self._write_material(skin, uvs)
        self._animate(rig)

    def _paint(self, skin: Skin, uvs: np.ndarray, ways: np.ndarray) -> None:
        """Farbe und Relief der Textur. Alpha der Farbe: 1 = Fell oder Federn, 0 = nackte Haut, Horn, Huf."""
        animal, size = self.animal, self.animal.texture // (2 if os.environ.get("DRAFT") else 1)     # DRAFT=1: schnell zum Ausprobieren
        spots = coats.texels(uvs, size)
        on_skin = coats.unit(spots.blend(skin, ways))
        canvas = coats.Coat(spots.blend(skin, skin.points), coats.unit(spots.blend(skin, skin.normals)),
                            skin.tube_of[skin.triangles[spots.triangle, 0]], animal.spine[3], animal.head, animal.eye)
        if animal.is_bird:
            color, height = coats.feathers(canvas, animal, skin, ways)
        else:
            on_picture = coats.pixel_ways(skin, uvs, spots, on_skin)
            color, height = coats.paint_fur(canvas, animal, spots, on_picture, on_skin)
        if animal.wing is not None:
            mask, wing_color, wing_height = coats.paint_wings(canvas, spots.blend(skin, skin.source), animal.wing.look)
            color[mask], height[mask], canvas.soft[mask] = wing_color, wing_height, 1.0
        known = np.zeros((size, size), dtype=bool)
        known[spots.y, spots.x] = True
        extra = np.column_stack([canvas.soft, height, height])
        picture = np.dstack([mt.fill(spots.picture(color), known), mt.fill(spots.picture(extra), known)[..., :2]])
        corner = int(size * coats.EYE_CORNER)
        picture[:corner, -corner:, :3], picture[:corner, -corner:, 3:] = coats.eye_picture(animal.eye, corner), 0.0
        mt.save(self.name, picture[..., :4], has_alpha=True)
        mt.save(f"{self.name}_normal", coats.relief(picture[..., 4], 1.1 if animal.is_bird else 0.9), is_normal=True, is_jpeg=True)

    def _write_material(self, skin: Skin, uvs: np.ndarray) -> None:
        """Neue Materialien anlegen; bestehende bleiben, damit man sie im Inspector anpassen kann."""
        path = mx.REPO_ROOT / "assets" / "materials" / "models" / f"{self.name}.tres"
        if path.exists() and "animal.gdshader" in path.read_text(encoding="utf-8"):
            return
        corners = skin.points[skin.triangles] * self.animal.height
        metres = np.linalg.norm(np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]), axis=1).sum()
        flat = np.abs(np.cross(uvs[:, 1] - uvs[:, 0], uvs[:, 2] - uvs[:, 0])).sum()
        per_metre = 1.0 / max(self.animal.fur * 0.16, 0.0009)               # lange Haare sind auch dicker
        path.write_text(MATERIAL.format(name=self.name, fur=self.animal.fur, strands=round(per_metre * float(np.sqrt(metres / flat)))),
                        encoding="utf-8", newline="\n")

    def _mesh(self, skin: Skin, uvs: np.ndarray, ways: np.ndarray) -> bpy.types.Object:
        """Das Netz mit allem, was animal.gdshader braucht: COLOR rot = Haarlänge, grün = Auge, blau = Licht in Falten;
        UV2 = Wuchsrichtung, quer und längs zur Textur."""
        mesh = bpy.data.meshes.new("Body")
        # Umlaufsinn umdrehen: Im Bild zeigt y nach unten, in Blender z nach oben.
        mesh.from_pydata([self.place(*p) for p in skin.points], [], [tuple(int(v) for v in t[::-1]) for t in skin.triangles])
        layer = mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", uvs[:, ::-1].ravel())
        mesh.materials.append(bpy.data.materials.new(self.name))
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.normals_split_custom_set_from_vertices([(n[2], n[0], -n[1]) for n in skin.normals])
        order = skin.triangles[:, ::-1]
        dyed = coats.dyed_vertices(skin, self.animal)
        is_eye = skin.tube_of == coats.EYE_PART
        lit = coats.shade(skin, 60.0 if self.animal.height > 0.001 else 90.0)
        values = np.column_stack([dyed.hair * dyed.soft * (skin.tube_of >= 0) / 2.0, is_eye, np.where(is_eye, 1.0, lit), np.ones(len(lit))])
        colors = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        colors.data.foreach_set("color", values[order].ravel())
        lay = mesh.uv_layers.new(name="Grow")
        lay.data.foreach_set("uv", self._ways_on_texture(skin, uvs, ways)[:, ::-1].ravel())
        mesh.uv_layers.active = layer
        obj = bpy.data.objects.new("Body", mesh)
        bpy.context.scene.collection.objects.link(obj)
        if self.animal.wool is not None:
            self._add_shorn_shape(obj, skin, dyed.hair * dyed.soft / 2.0)
        return obj

    def _add_shorn_shape(self, obj: bpy.types.Object, skin: Skin, hair: np.ndarray) -> None:
        """Form «Shorn»: frisch geschoren. animal_stand.gd blendet sie ein. Wo das Haar kurz ist, ändert sich nichts."""
        is_apart = np.isin(skin.tube_of, [i for i, tube in enumerate(self.animal.tubes) if tube.is_apart])
        amount = np.clip((hair - 0.25) / 0.20, 0.0, 1.0) * (skin.tube_of >= 0) * ~is_apart
        bare = body.bare_points(skin, self.animal.tubes, self.animal.wool, amount)
        obj.shape_key_add(name="Basis", from_mix=False)
        shape = obj.shape_key_add(name="Shorn", from_mix=False)
        shape.data.foreach_set("co", np.array([self.place(*p) for p in bare], dtype=np.float32).ravel())

    def _ways_on_texture(self, skin: Skin, uvs: np.ndarray, ways: np.ndarray) -> np.ndarray:
        corners = skin.points[skin.triangles]
        across = np.stack([corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]], axis=2)
        flat = np.stack([uvs[:, 1] - uvs[:, 0], uvs[:, 2] - uvs[:, 0]], axis=2)
        steps = np.einsum("nij,njk->nik", across, np.linalg.pinv(flat))                 # Schritt am Tier je Schritt auf der Textur
        steps /= np.maximum(np.linalg.norm(steps, axis=1, keepdims=True), 1e-9)
        return np.einsum("nij,nki->nkj", steps, ways[skin.triangles]) * 0.5 + 0.5

    def _bind(self, obj: bpy.types.Object, rig: bpy.types.Object, skin: Skin) -> None:
        for index, weights in enumerate(skin.weights):
            for bone, weight in weights.items():
                group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
                group.add([index], weight, "REPLACE")
        obj.parent = rig
        modifier = obj.modifiers.new("Rig", "ARMATURE")
        modifier.object = rig

    def _joints(self) -> dict[str, Spot]:
        """Wo beginnt welcher Knochen (Seitenansicht)?"""
        animal = self.animal
        joints = dict(zip(("Hips", "Chest", "Neck", "Head"), animal.spine)) | dict(zip(("Tail1", "Tail2"), animal.tail))
        for name, (_l, points) in animal.legs.items():
            joints |= {f"{name}*{part}": point for part, point in zip(("Upper", "Lower", "Foot"), points)}
        return joints

    def _bones(self) -> fg.Bones:
        animal = self.animal
        hips, chest, neck, head, nose = (self.place(*p) for p in animal.spine)
        bones: fg.Bones = {"Hips": (None, hips, chest), "Chest": ("Hips", chest, neck), "Neck": ("Chest", neck, head),
                           "Head": ("Neck", head, nose)}
        if animal.tail:
            points = [self.place(*p) for p in animal.tail]
            bones["Tail1"] = ("Hips", points[0], points[1])
            bones["Tail2"] = ("Tail1", points[1], points[2])
        for letter, sign in (("L", -1), ("R", 1)):
            for name, (l, joints) in animal.legs.items():
                points = [self.place(s, y, l * sign) for s, y in joints]
                parent = "Chest" if name == "Front" else "Hips"
                for part, start, end in zip(("Upper", "Lower", "Foot"), points, points[1:]):
                    bones[f"{name}{letter}{part}"] = (parent, start, end)
                    parent = f"{name}{letter}{part}"
            if animal.ears:
                (s0, y0, l0), (s1, y1, l1) = animal.ears
                bones[f"Ear{letter}"] = ("Head", self.place(s0, y0, l0 * sign), self.place(s1, y1, l1 * sign))
            if animal.wing is not None:
                s, y, l = animal.wing.shoulder
                bones[f"Wing{letter}"] = ("Hips", self.place(s, y, l * sign), self.place(s, y, (l + animal.wing.span * 0.45) * sign))
                bones[f"WingTip{letter}"] = (f"Wing{letter}", bones[f"Wing{letter}"][2],
                                             self.place(s, y, (l + animal.wing.span) * sign))
        return bones

    def _animate(self, rig: bpy.types.Object) -> None:
        animal = self.animal

        def flat(spot: Spot) -> moves.Point:
            point = self.place(*spot)
            return point.y, point.z
        legs = [moves.Leg(f"{name}*", [flat(j) for j in joints], name == "Front") for name, (_l, joints) in animal.legs.items()]
        mover = moves.AnimalMoves(rig, flat(animal.spine[0]), flat(animal.spine[1]), legs, animal.style,
                                  animal.wing is not None, (animal.ground - animal.float_line) * animal.height)
        mover.drop = (animal.ground - animal.belly) * animal.height * 0.97
        mover.add_all()

    def _add_wings(self, skin: Skin, wing: Wing) -> None:
        """Flügel waagrecht zur Seite: eine Fläche mit Wölbung und einzelnen Schwungfedern an der Spitze, beidseitig."""
        s, y, l = wing.shoulder
        steps, across = 8, 5

        def outline(u: float) -> tuple[float, float]:
            front = 0.10 * wing.chord * np.sin(u * np.pi)               # Vorderkante leicht nach vorn gebogen
            return front, wing.chord * (1.0 - 0.22 * u)
        for sign in (-1, 1):
            grids = []
            rows = []
            for u in np.linspace(0, 0.72, steps):
                front, width = outline(u)
                rows.append([(u, v, front - v * width, 0.10 * wing.chord * np.sin(np.pi * v) * (1 - 0.5 * u))
                             for v in np.linspace(0, 1, across)])
            grids.append(rows)
            for k in range(wing.feathers):                              # Schwungfedern: gefächert, vorn am längsten
                share = k / max(wing.feathers - 1, 1)
                front, width = outline(0.70)
                root, reach = front - (0.06 + 0.88 * share) * width, 0.30 * (1.0 - 0.45 * share ** 1.5)
                half = 0.62 * width / wing.feathers
                sweep = -0.75 * share * wing.chord * reach / 0.30 * 0.6
                rows = []
                for step, thin in ((0.0, 1.0), (0.5, 1.05), (0.85, 0.75), (1.0, 0.15)):
                    rows.append([(0.66 + step * reach, min(max(0.06 + 0.88 * share + (side - 0.5) * 0.3, 0), 1),
                                  root + sweep * step + (0.5 - side) * 2 * half * thin, 3.0 * share - 2.0 * abs(side - 0.5))
                                 for side in (0.0, 0.5, 1.0)])
                grids.append(rows)
            for rows in grids:
                self._add_sheet(skin, wing, rows, sign, (s, y, l))

    def _add_sheet(self, skin: Skin, wing: Wing, rows: list, sign: int, root: tuple) -> None:
        s, y, l = root
        letter = "R" if sign > 0 else "L"
        for up in (1, -1):
            first, width = len(skin.points), len(rows[0])
            points, source, weights = [], [], []
            for row in rows:
                for u, v, forward, high in row:
                    points.append((s + forward, y - high - up * 1.5, sign * (l + u * wing.span)))
                    source.append((u, v))
                    t = moves.soft((u - 0.35) / 0.2)
                    weights.append({f"Wing{letter}": 1 - t, f"WingTip{letter}": t} if 0 < t < 1 else
                                   {f"WingTip{letter}" if t >= 1 else f"Wing{letter}": 1.0})
            triangles = []
            for i in range(len(rows) - 1):
                for k in range(width - 1):
                    p = first + i * width + k
                    triangles += [(p, p + 1, p + width), (p + 1, p + width + 1, p + width)]
            body.add_points(skin, np.array(points), np.tile([0.0, -float(up), 0.0], (len(points), 1)), np.array(triangles),
                            weights, np.array(source))


def _with_head(animal: Animal) -> Animal:
    """Verkleinert Kopf, Ohren und Auge um den Kopfansatz. Der Hals wird am Ende halb mit verkleinert."""
    k, (s, y) = animal.head, animal.spine[3]
    middle = np.array([s, y, 0.0])

    def near(spot: tuple) -> tuple:
        return (s + (spot[0] - s) * k, y + (spot[1] - y) * k, *(value * k for value in spot[2:]))
    tubes = []
    for tube in animal.tubes:
        rows = tube.rows.copy()
        if tube.bones[0] in ("Head", "Ear*"):
            rows[:, :3] = middle + (rows[:, :3] - middle) * k
            rows[:, 3:] *= k
        elif tube.bones[-1] == "Head":
            rows[-1, 3:] *= (1 + k) / 2
        tubes.append(replace(tube, rows=rows))
    eye = replace(animal.eye, spot=near(animal.eye.spot), radius=animal.eye.radius * k) if animal.eye else None
    return replace(animal, tubes=tubes, spine=[*animal.spine[:4], near(animal.spine[4])], ears=[near(ear) for ear in animal.ears], eye=eye)


def _with_legs(animal: Animal) -> Animal:
    """Dünnere Unterschenkel, Klauen oder Zehen, Schulter- und Schenkelmuskeln."""
    if not animal.foot and not animal.muscles:
        return animal
    tubes, extra = list(animal.tubes), []
    trunk = body.refine(tubes[0].rows)
    for index, tube in enumerate(animal.tubes):
        name = tube.bones[0].split("*")[0]
        if name not in ("Front", "Hind"):
            continue
        rows = tube.rows.copy()
        rows[2:-1, 3:] *= animal.slim
        rows[-1, 3:] *= (1 + animal.slim) / 2
        rows[1, 3:] *= (1 + animal.slim) / 2
        tubes[index] = replace(tube, rows=rows)
        (s, y, l), long, wide = rows[-1, :3], rows[-1, 3], rows[-1, 8]
        foot = f"{name}*Foot"
        if animal.foot == "hoof":
            r = wide * 0.52
            for side in (-0.5, 0.5):
                extra.append(replace(body.path([(s - long * 0.35, y - r * 1.9, l + wide * side, r * 0.95), (s + long * 0.25, y - r * 1.25, l + wide * side * 1.05, r),
                                                (s + long * 0.85, y - r * 0.8, l + wide * side * 1.1, r * 0.75)], [foot]), like=index))
        elif animal.foot == "paw":
            r = wide * 0.33
            for side, ahead in ((-0.80, 0.78), (-0.27, 1.0), (0.27, 1.0), (0.80, 0.78)):
                extra.append(replace(body.path([(s, y - r * 2.1, l + wide * side * 0.9, r * 0.9), (s + long * 0.55 * ahead, y - r * 1.7, l + wide * side, r * 1.08),
                                                (s + long * 0.98 * ahead, y - r * 0.95, l + wide * side, r * 0.85)], [foot]), like=index))
        if animal.muscles:
            top = animal.legs[name][1][0]
            half = float(np.interp(top[0], trunk[:, 0], trunk[:, 8]))
            tall = float(np.interp(top[0], trunk[:, 0], np.abs(trunk[:, 4])))
            size = (tall * 0.42, tall * 0.62, half * 0.36)
            tilt = 24.0 if name == "Front" else -14.0
            extra.append(body.knob(top[0], top[1] - tall * 0.10, half * (0.62 + 0.10 * animal.muscles), size, "Chest" if name == "Front" else "Hips", 0, tilt))
    return replace(animal, tubes=tubes + extra)


def make_uvs(skin: Skin, eyes: list[tuple[int, np.ndarray]]) -> np.ndarray:
    """Wickelt die Haut ab (Smart UV Project), die Augen kommen in ihr Feld oben rechts. Ergebnis: (Dreiecke, 3, 2)."""
    mesh = bpy.data.meshes.new("Unwrap")
    is_eye = skin.tube_of[skin.triangles[:, 0]] == coats.EYE_PART
    mesh.from_pydata([tuple(p / 100.0) for p in skin.points], [], [tuple(int(v) for v in t) for t in skin.triangles[~is_eye]])
    obj = bpy.data.objects.new("Unwrap", mesh)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    mesh.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.003, area_weight=0.3)
    bpy.ops.object.mode_set(mode="OBJECT")
    values = np.empty(len(mesh.loops) * 2)
    mesh.uv_layers[0].data.foreach_get("uv", values)
    bpy.data.objects.remove(obj)
    result = np.zeros((len(skin.triangles), 3, 2))
    corner = coats.EYE_CORNER
    result[~is_eye] = values.reshape(-1, 3, 2) * (1.0 - corner - 0.004)
    flat = np.zeros((len(skin.points), 2))
    for first, spots in eyes:
        flat[first:first + len(spots)] = 1.0 - corner / 2 + spots * corner * 0.47
    result[is_eye] = flat[skin.triangles[is_eye]]
    return result


def make(name: str, animal: Animal) -> None:
    mx.new_scene()
    Builder(name, animal).build()
    mx.export_model(name, "animals", has_shape_keys=animal.wool is not None)
