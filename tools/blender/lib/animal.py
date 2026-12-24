# Baut ein Tier aus seinem Konzeptblatt: Haut (animal_body), Farbe (animal_sheet), Skelett und Bewegungen (animal_moves).
# Die Masse der einzelnen Tiere stehen in animals/make_animals.py. Läuft IN Blender.

from dataclasses import dataclass, field
from typing import Callable

import animal_body as body
import animal_moves as moves
import animal_sheet as sheets
import bpy
import figure as fg
import model_export as mx
import numpy as np
from animal_body import Skin, Tube
from mathutils import Vector
from person import MATERIAL_FILE
from person_sheet import mt

Spot = tuple[float, float]


@dataclass
class Wing:
    """Ausgebreiteter Flügel zum Fliegen (am Boden unsichtbar klein; der angelegte Flügel ist auf den Körper gemalt).
    source: vier Ecken des angelegten Flügels in der Seitenansicht (Schulter oben/unten, Spitze oben/unten)."""
    shoulder: tuple[float, float, float]        # (s, y, l)
    span: float                                 # Länge eines Flügels in Bildpunkten
    chord: float                                # Breite an der Schulter
    source: tuple[Spot, Spot, Spot, Spot]
    feathers: int = 5                           # lange Federn an der Spitze


@dataclass
class Animal:
    height: float                               # Meter pro Bildpunkt
    ground: float                               # y des Bodens
    center: tuple[float, float]                 # Körpermitte in Vorder- und Rückansicht (x im Bild)
    tubes: list[Tube]
    spine: list[Spot]                           # Becken, Brust, Halsansatz, Kopfansatz, Nase
    legs: dict[str, tuple[float, list[Spot]]]   # «Front»/«Hind» → (Abstand l, vier Gelenke)
    style: moves.Style
    tail: list[Spot] = ()
    ears: list[tuple[float, float, float]] = ()    # Ansatz und Spitze (s, y, l)
    eye: tuple | None = None                    # siehe animal_sheet.paint
    covers: list[tuple] = field(default_factory=list)
    cut: int = 0                                # Spalte, die zwei fast berührende Ansichten trennt
    fringe: int = 3                             # so viel vom hellen Haarsaum in der Seitenansicht weglassen
    triangles: int = 5500
    texture: int = 1024
    wool: int | None = None
    spikes: Callable | None = None
    wing: Wing | None = None
    belly: float = 0.0                          # y des Bauchs (für das Liegen)
    float_line: float = 0.0                     # y der Wasserlinie (Ente)


class Builder:
    def __init__(self, name: str, animal: Animal) -> None:
        self.name, self.animal = name, animal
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
        if animal.spikes is not None:
            body.add_spikes(skin, 420, animal.spikes, 34, 7)
        if animal.wing is not None:
            self._add_wings(skin, animal.wing)
        sheet = sheets.AnimalSheet(mt.IMAGES / "tiere" / f"{self.name}_concept.png", animal.center, animal.covers, animal.belly, animal.cut, animal.fringe)
        uvs = sheets.make_uvs(skin)
        mt.save(self.name, sheets.paint(skin, animal.tubes, sheet, uvs, animal.texture, animal.eye))
        rig = fg.make_rig(self._bones())
        self._bind(self._mesh(skin, uvs), rig, skin)
        material = mx.REPO_ROOT / "assets" / "materials" / "models" / f"{self.name}.tres"
        if not material.exists():
            material.write_text(MATERIAL_FILE.format(name=self.name), encoding="utf-8", newline="\n")
        self._animate(rig)

    def _mesh(self, skin: Skin, uvs: np.ndarray) -> bpy.types.Object:
        mesh = bpy.data.meshes.new("Body")
        # Umlaufsinn umdrehen: Im Bild zeigt y nach unten, in Blender z nach oben.
        mesh.from_pydata([self.place(*p) for p in skin.points], [], [tuple(int(v) for v in t[::-1]) for t in skin.triangles])
        layer = mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", uvs[:, ::-1].ravel())
        mesh.materials.append(bpy.data.materials.new(self.name))
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.normals_split_custom_set_from_vertices([(n[2], n[0], -n[1]) for n in skin.normals])
        obj = bpy.data.objects.new("Body", mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj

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
        a, b, c, d = (np.array(p, dtype=float) for p in wing.source)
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
                self._add_sheet(skin, wing, rows, sign, (s, y, l), (a, b, c, d))

    def _add_sheet(self, skin: Skin, wing: Wing, rows: list, sign: int, root: tuple, corners: tuple) -> None:
        s, y, l = root
        a, b, c, d = corners
        letter = "R" if sign > 0 else "L"
        for up in (1, -1):
            first, width = len(skin.points), len(rows[0])
            points, source, weights = [], [], []
            for row in rows:
                for u, v, forward, high in row:
                    points.append((s + forward, y - high - up * 1.5, sign * (l + u * wing.span)))
                    source.append((a * (1 - v) + b * v) * (1 - u) + (c * (1 - v) + d * v) * u)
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


def make(name: str, animal: Animal) -> None:
    mx.new_scene()
    Builder(name, animal).build()
    mx.export_model(name, "animals")
