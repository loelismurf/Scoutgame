# Figuren mit Skelett (läuft IN Blender): Körperteile aus Querschnitten, Textur von vorn, Knochen, Animationen.
#
# Die Masse werden direkt aus dem Konzeptblatt gelesen: Alle Angaben x/y sind PIXEL im Bild (1024 × 1024,
# y nach unten), «Tiefe» zählt ebenfalls in Pixeln (vorn positiv). pixel_point() rechnet in Meter um.
#
# Knochen heissen wie im Humanoid-Profil von Godot (Hips, Spine, LeftUpperArm …). Dadurch lassen sich später
# Animationen aus Mixamo per Retargeting auf dieselbe Figur übertragen (Auftrag 11).
# Vorderseite = Blender +Y; die linke Hand der Figur liegt im Bild rechts, in Blender bei −X.

import math
from collections.abc import Callable

import bpy
import model_shapes as ms
from mathutils import Matrix, Quaternion, Vector

IMAGE_SIZE: float = 1024.0
CENTER_X: float = 513.0
GROUND_Y: float = 992.0          # Schuhsohlen im Bild
METERS_PER_PIXEL: float = 1.70 / 974.0
PATCH_SIZE: float = 200.0
FPS: int = 30

## Ein Querschnitt: (y im Bild, Mitte x, halbe Breite, Tiefe vorn, Tiefe hinten)
Ring = tuple[float, float, float, float, float]


def pixel_point(x: float, y: float, depth: float) -> Vector:
    return Vector((-(x - CENTER_X), depth, GROUND_Y - y)) * METERS_PER_PIXEL


def painted_uv(x: float, y: float, is_back: bool) -> tuple[float, float]:
    """Textur-Koordinate im gemalten Bild (linke Hälfte = vorn, rechte = hinten)."""
    return (x / IMAGE_SIZE + (1.0 if is_back else 0.0)) / 2.0, 1.0 - y / IMAGE_SIZE


def patch_uv(corner: tuple[int, int], u: float, v: float) -> tuple[float, float]:
    """Stelle (0–1, 0–1) in einem Stoffmuster (Ecken wie PATCHES in build_character_texture.py)."""
    x = corner[0] + 4 + min(max(u, 0.0), 1.0) * (PATCH_SIZE - 8)
    y = corner[1] + 4 + min(max(v, 0.0), 1.0) * (PATCH_SIZE - 8)
    return painted_uv(x, y, False)


def move_depth(part: ms.Part, first_point: int, pixels: float) -> None:
    """Schiebt alle Punkte ab «first_point» nach vorn (positiv) oder hinten."""
    for point in part.points[first_point:]:
        point.y += pixels * METERS_PER_PIXEL


def loft(part: ms.Part, rings: list[Ring], sides: int, material: str, square: float = 2.0, inset: float = 0.94,
         caps: tuple[bool, bool] = (False, False), patch: tuple[int, int] | None = None, patch_size: float = 240.0,
         shade: float = 1.0, bump: Callable[[float, float], float] | None = None) -> None:
    """Körperteil aus waagrechten Querschnitten von oben nach unten.

    square: 2 = Ellipse, höher = eckiger. inset: zieht die Textur etwas nach innen, damit am Rand kein Hintergrund
    erscheint. patch: Stoffmuster statt gemaltem Bild. shade: Helligkeit. bump(x, y): Zusatztiefe vorn (Nase).
    """
    grid: list[list[tuple[Vector, float, float]]] = []
    for y, center, half, front, back in rings:
        ring = []
        for k in range(sides):
            angle = k / sides * math.tau
            c, s = math.cos(angle), math.sin(angle)
            x_unit = math.copysign(abs(c) ** (2.0 / square), c)
            y_unit = math.copysign(abs(s) ** (2.0 / square), s)
            depth = y_unit * (front if s >= 0 else back)
            x = center + half * x_unit
            if bump is not None and s > 0:
                depth += bump(x, y)
            ring.append((pixel_point(x, y, depth), center + half * inset * x_unit, y))
        grid.append(ring)

    def uv(cell: tuple[Vector, float, float], k: int, is_back: bool) -> tuple[float, float]:
        if patch is not None:
            return patch_uv(patch, 0.5 + 0.49 * math.cos(k / sides * math.tau), (cell[2] - rings[0][0]) / patch_size)
        return painted_uv(cell[1], cell[2], is_back)

    color = (shade, shade, shade)
    for i in range(len(grid) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            is_back = k >= sides // 2
            cells = [(grid[i][k], k), (grid[i][n], k + 1), (grid[i + 1][n], k + 1), (grid[i + 1][k], k)]
            part.face([c[0] for c, _ in cells], [uv(c, j, is_back) for c, j in cells], material, color)
    for ring, wanted, is_top in ((grid[0], caps[0], True), (grid[-1], caps[1], False)):
        if wanted:
            order = list(enumerate(ring))
            if is_top:
                order.reverse()
            part.face([c[0] for _, c in order], [uv(c, k, False) for k, c in order], material, color)


def limb(part: ms.Part, stations: list[tuple[float, float, float, float]], sides: int, material: str,
         inset: float = 0.88) -> None:
    """Schräges Glied (Arm, Finger): Stationen (x, y, halbe Breite, halbe Tiefe) entlang der Mitte."""
    centers = [Vector((s[0], s[1])) for s in stations]
    rings = []
    for i, (_, _, half, depth) in enumerate(stations):
        along = (centers[min(i + 1, len(centers) - 1)] - centers[max(i - 1, 0)]).normalized()
        across = Vector((along.y, -along.x))
        ring = []
        for k in range(sides):
            c, s = math.cos(k / sides * math.tau), math.sin(k / sides * math.tau)
            place, texture = centers[i] + across * half * c, centers[i] + across * half * inset * c
            ring.append((pixel_point(place.x, place.y, depth * s), texture))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            is_back = k >= sides // 2
            cells = [rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k]]
            part.face([c[0] for c in cells], [painted_uv(c[1].x, c[1].y, is_back) for c in cells], material)
    part.face([c[0] for c in rings[-1]], [painted_uv(c[1].x, c[1].y, False) for c in rings[-1]], material)


# ---------------------------------------------------------------------------------------------- Skelett

## Knochen: Name → (übergeordneter Knochen, Anfang, Ende) in Metern
Bones = dict[str, tuple[str, Vector, Vector]]
Weights = dict[str, float]


def make_rig(bones: Bones) -> bpy.types.Object:
    rig = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (parent, head, tail) in bones.items():
        bone = rig.data.edit_bones.new(name)
        bone.head, bone.tail = head, tail
        if parent:
            bone.parent = rig.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def blend(value: float, start: float, end: float) -> float:
    """0 vor «start», 1 nach «end», dazwischen weich."""
    t = min(max((value - start) / (end - start), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def chain_weights(value: float, bones: list[str], borders: list[float], softness: float) -> Weights:
    """Gewichte entlang einer Knochenkette: bei jeder Grenze (steigende Werte) weicher Übergang zum nächsten."""
    weights: Weights = {}
    rest = 1.0
    for i, border in enumerate(borders):
        next_share = blend(value, border - softness, border + softness)
        weights[bones[i]] = rest * (1.0 - next_share)
        rest *= next_share
    weights[bones[-1]] = rest
    return weights


def bind(obj: bpy.types.Object, rig: bpy.types.Object, weights_at: Callable[[Vector], Weights]) -> None:
    """Verbindet ein Objekt mit dem Skelett; weights_at(Punkt) sagt, welche Knochen den Punkt bewegen."""
    for vertex in obj.data.vertices:
        for bone, weight in weights_at(vertex.co).items():
            if weight > 0.001:
                group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
                group.add([vertex.index], weight, "REPLACE")
    obj.parent = rig
    modifier = obj.modifiers.new("Rig", "ARMATURE")
    modifier.object = rig


def join(name: str, objects: list[bpy.types.Object]) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    objects[0].name = name
    objects[0].data.name = name
    return objects[0]


# ---------------------------------------------------------------------------------------------- Animationen

## Eine Haltung: Knochen → Drehung in Grad um (X, Y, Z). X positiv = Glied schwingt nach vorn,
## Y = seitlich, Z = um die Hochachse. «Hips_move» verschiebt das Becken (Meter).
Pose = dict[str, tuple[float, float, float]]


def add_animation(rig: bpy.types.Object, name: str, seconds: float, pose_at: Callable[[float], Pose],
                  step: int = 2, scaled: tuple[str, ...] = ()) -> None:
    """Legt eine Animation an. pose_at(t) mit t von 0 bis 1. Namen auf «-loop» wiederholt Godot endlos.
    scaled: Knochen, deren Grösse sich ändert («<Knochen>_scale» in der Haltung, z. B. aufgeklappte Flügel)."""
    frames = max(round(seconds * FPS / step), 1) * step
    bpy.context.scene.render.fps = FPS
    rig.animation_data_create()
    rig.animation_data.action = bpy.data.actions.new(name)
    for frame in range(0, frames + 1, step):
        pose = pose_at(frame / frames)
        for bone in rig.pose.bones:
            rest: Quaternion = bone.bone.matrix_local.to_quaternion()
            turn = pose.get(bone.name, (0.0, 0.0, 0.0))
            if not isinstance(turn, Quaternion):                # Winkel in Grad statt fertiger Drehung (body_pose.py)
                x, y, z = turn
                turn = (Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y")
                        @ Matrix.Rotation(math.radians(x), 4, "X")).to_quaternion()
            bone.rotation_mode = "QUATERNION"
            bone.rotation_quaternion = rest.inverted() @ turn @ rest
            bone.keyframe_insert("rotation_quaternion", frame=frame)
            if bone.name == "Hips":
                bone.location = rest.inverted() @ Vector(pose.get("Hips_move", (0.0, 0.0, 0.0)))
                bone.keyframe_insert("location", frame=frame)
            if bone.name in scaled:
                size = pose.get(f"{bone.name}_scale", 1.0)
                bone.scale = (size, size, size)
                bone.keyframe_insert("scale", frame=frame)
