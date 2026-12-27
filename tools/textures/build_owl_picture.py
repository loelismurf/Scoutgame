# Rechnet das Eulenbild für die Wand im Heim und das Bilderbuch: eine Waldohreule aus einzelnen Federn (im Spiel gibt es keine Eule).
# Läuft IN Blender und rechnet mit Cycles auf dem Prozessor, etwa eine Minute:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_owl_picture.py
#
# Ergebnis: documentation/grafik/bilder/wandbilder/eule.jpg (liest build_wall_pictures.py). Hintergrund ist das Waldbild daneben.

import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_model_textures as mt  # noqa: E402

FOLDER: Path = mt.IMAGES / "wandbilder"
UP: Vector = Vector((0, 0, 1))
RNG: random.Random = random.Random(8)
CREAM, SAND, BROWN, DARK = (0.62, 0.44, 0.25), (0.34, 0.18, 0.07), (0.095, 0.045, 0.018), (0.016, 0.009, 0.005)
EYE: Vector = Vector((0.030, -0.066, 0.352))        # rechtes Auge; das linke liegt gespiegelt
points: list[Vector] = []
faces: list[tuple[int, ...]] = []
colors: list[tuple[float, float, float]] = []


def mix(a: tuple, b: tuple, t: float) -> tuple[float, float, float]:
    t = min(max(t, 0.0), 1.0)
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def radius(z: float) -> tuple[float, float]:
    """Halbe Breite und halbe Tiefe des Körpers auf der Höhe z."""
    marks = [(0.00, 0.030, 0.030), (0.05, 0.064, 0.056), (0.12, 0.094, 0.082), (0.20, 0.104, 0.090), (0.26, 0.092, 0.078), (0.30, 0.078, 0.069),
             (0.35, 0.080, 0.070), (0.39, 0.064, 0.058), (0.42, 0.040, 0.038), (0.435, 0.012, 0.012)]
    for (z0, w0, d0), (z1, w1, d1) in zip(marks, marks[1:]):
        if z <= z1:
            t = min(max((z - z0) / (z1 - z0), 0), 1)
            t = t * t * (3 - 2 * t)
            return w0 + (w1 - w0) * t, d0 + (d1 - d0) * t
    return marks[-1][1:]


def body(angle: float, z: float) -> tuple[Vector, Vector]:
    """Punkt und Richtung nach aussen; angle 0 = vorne (−Y), positiv nach rechts."""
    w, d = radius(z)
    return Vector((math.sin(angle) * w, -math.cos(angle) * d, z)), Vector((math.sin(angle) / w, -math.cos(angle) / d, 0)).normalized()


def feather(root: Vector, along: Vector, out: Vector, length: float, width: float, paint, curve: float = 0.18) -> None:
    """Eine Feder: gewölbtes Blatt mit Kiel. paint(t, s) gibt die Farbe; t = 0 Ansatz bis 1 Spitze, s = −1 bis 1 quer."""
    along = along.normalized()
    side = along.cross(out).normalized()
    out = side.cross(along)
    start, rows, columns = len(points), 8, 9
    for i in range(rows):
        t = i / (rows - 1)
        wide = width / 2 * (0.35 + 0.65 * math.sin(min(t * 1.25, 1) * math.pi / 2)) * math.sqrt(max(1 - max(t - 0.55, 0) ** 2 / 0.2025, 0.02))
        for k in range(columns):
            s = k / (columns - 1) * 2 - 1
            points.append(root + along * length * (t - 0.05 * s * s * t) + side * wide * s + out * length * (curve * (t - t * t * 1.25) - 0.10 * s * s * width / length))
            colors.append(mix(paint(t, s), DARK, 0.5 if k == 4 and t > 0.1 else 0.0))
    for i in range(rows - 1):
        for k in range(columns - 1):
            a = start + i * columns + k
            faces.append((a, a + 1, a + columns + 1, a + columns))


def coat() -> None:
    rows = 40
    for row in range(rows):                         # von unten nach oben, die oberen Federn decken die unteren
        z = 0.02 + 0.417 * row / (rows - 1)
        head = min(max((z - 0.27) / 0.05, 0), 1)
        size = 0.046 - 0.026 * head
        count = max(6, int(math.tau * radius(z)[0] / (size * 0.33)))
        for k in range(count):
            angle = (k + 0.5 * (row % 2) + RNG.uniform(-0.25, 0.25)) / count * math.tau
            if angle > math.pi:
                angle -= math.tau
            spot, out = body(angle, z + RNG.uniform(-0.004, 0.004))
            if any((spot - Vector((EYE.x * way, EYE.y, EYE.z))).length < 0.026 for way in (-1, 1)):
                continue
            front = min(max((1.25 - abs(angle)) / 0.35, 0), 1)
            tone, bars = RNG.uniform(-0.12, 0.12), RNG.uniform(3.4, 4.6)

            def paint(t: float, s: float) -> tuple[float, float, float]:
                streak = max(min(1.7 - abs(s) / (0.22 + 0.18 * t), 1.0), 0.0) * (1.0 if t > 0.3 else 0.5) * (1.0 - 0.55 * head)
                chest = mix(mix(CREAM, SAND, 0.35 + tone), BROWN, streak)
                back = mix(mix(SAND, BROWN, 0.45 + tone), DARK, 0.75 * (math.sin(t * bars * math.tau) > 0.35) + 0.25 * (1 - t))
                return mix(back, chest, front)
            feather(spot + out * 0.002, -UP + out * (RNG.uniform(0.04, 0.20) + 0.10 * head) + out.cross(UP) * RNG.uniform(-0.16, 0.16), out, size * RNG.uniform(0.9, 1.15), size * 0.52, paint)
    for side in (-1, 1):
        for row in range(9):                        # Flügel: grosse, gebänderte Federn an den Flanken
            for k in range(5):
                angle = side * (0.98 + 0.24 * k)
                spot, out = body(angle, 0.245 - 0.020 * row - 0.006 * k)
                tone = RNG.uniform(-0.1, 0.1)
                feather(spot + out * (0.010 + 0.0006 * (9 - row)), -UP * 1.0 + Vector((-side * 0.10, 0.25, 0)), out, 0.062 + 0.007 * row, 0.027,
                        lambda t, s: mix(mix(SAND, BROWN, 0.40 + tone), CREAM if row % 3 == 0 and t > 0.8 else DARK, 0.8 if math.sin(t * 30 + 1) > 0.2 else 0.0), 0.10)
        eye = Vector((EYE.x * side, EYE.y, EYE.z))
        for ring, count in ((0.013, 30), (0.021, 40), (0.029, 52)):       # Gesichtsschleier: strahlenförmig um das Auge
            for k in range(count):
                a = k / count * math.tau + RNG.uniform(-0.05, 0.05)
                way = Vector((math.cos(a), 0, math.sin(a)))
                if way.x * side < -0.55 and ring > 0.02:
                    continue
                root = eye + way * ring
                root.y += 0.004 + 0.9 * (ring - 0.013) * (0.6 if way.x * side > 0 else -0.25)
                feather(root, way + Vector((0, 0.42 if way.x * side > 0 else -0.15, 0)), Vector((0.25 * side, -1, 0)), 0.017, 0.0065,
                        lambda t, s: mix(mix(CREAM, SAND, 0.45), DARK, 1.0 if ring > 0.028 and t > 0.62 else 0.55 * max(0, 1 - ring / 0.016)), 0.05)
        for k in range(14):                         # Federohren
            root = Vector((side * (0.030 + 0.0016 * (k % 5)), -0.030 + 0.004 * (k // 5), 0.402 - 0.002 * (k % 3)))
            feather(root, Vector((side * (0.32 + 0.05 * (k % 4)), -0.05 + 0.05 * (k // 5), 1)), Vector((0, -1, 0.2)), RNG.uniform(0.038, 0.060), 0.013,
                    lambda t, s: mix(DARK, SAND, 0.75 if abs(s) > 0.55 else 0.1), 0.06)
    for k in range(26):                             # helles X zwischen den Augen
        t = k / 25
        root = Vector((RNG.uniform(-0.006, 0.006), -0.072 - 0.004 * math.sin(t * math.pi), 0.322 + 0.062 * t))
        feather(root, Vector((RNG.choice((-1, 1)) * RNG.uniform(0.3, 0.8), -0.15, 0.4 + t)), Vector((0, -1, 0)), 0.016, 0.005, lambda t, s: mix(CREAM, (1, 0.96, 0.88), 0.6), 0.1)


def material(name: str, color: tuple, rough: float, **inputs) -> bpy.types.Material:
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    shader = made.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = rough
    for key, value in inputs.items():
        shader.inputs[key.replace("_", " ")].default_value = value
    return made


def add_mesh(name: str, corners: list, shapes: list, made: bpy.types.Material) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(corners, [], shapes)
    mesh.materials.append(made)
    mesh.shade_smooth()
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def ball(at: Vector, size: tuple[float, float, float], made: bpy.types.Material) -> None:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, location=at)
    thing = bpy.context.object
    thing.scale = size
    thing.data.shade_smooth()
    thing.data.materials.append(made)


def main() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    coat()
    plumage = material("plumage", (1, 1, 1), 0.85, Sheen_Weight=0.25)
    owl = add_mesh("Owl", points, faces, plumage)
    layer = owl.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    layer.data.foreach_set("color", [v for c in colors for v in (*c, 1.0)])
    tree = plumage.node_tree
    node = tree.nodes.new("ShaderNodeVertexColor")
    node.layer_name = "Col"
    tree.links.new(node.outputs["Color"], tree.nodes["Principled BSDF"].inputs["Base Color"])
    inner = material("inner", BROWN, 0.9)
    for z in range(3, 43):                          # dunkler Kern, damit nichts durchscheint
        w, d = radius(z / 100)
        ball(Vector((0, 0, z / 100)), (w * 0.95, d * 0.95, 0.012), inner)
    iris, pupil = material("iris", (0.95, 0.30, 0.02), 0.08, Coat_Weight=1.0), material("pupil", (0.004, 0.004, 0.005), 0.03, Coat_Weight=1.0)
    horn = material("horn", (0.05, 0.045, 0.045), 0.35)
    for side in (-1, 1):
        eye = Vector((EYE.x * side, EYE.y, EYE.z))
        ball(eye, (0.0125, 0.0105, 0.0125), iris)
        ball(eye + Vector((-side * 0.0008, -0.0052, 0)), (0.0072, 0.0062, 0.0072), pupil)
    for k in range(9):                              # Schnabel
        t = k / 8
        ball(Vector((0, -0.080 - 0.010 * math.sin(t * 2.2), 0.338 - 0.026 * t)), (0.0062 * (1 - t * 0.75), 0.0075 * (1 - t * 0.7), 0.0055), horn)
    branch = material("branch", (0.2, 0.15, 0.1), 0.9)
    picture = branch.node_tree.nodes.new("ShaderNodeTexImage")
    picture.image = bpy.data.images.load(str(mt.TARGET / "bark_beech_albedo.jpg"))
    branch.node_tree.links.new(picture.outputs["Color"], branch.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    rings, sides, corners, shapes = 60, 24, [], []
    for i in range(rings):
        x = (i / (rings - 1) - 0.5) * 1.5
        for k in range(sides):
            a = k / sides * math.tau
            r = 0.030 + 0.004 * math.sin(x * 9) + 0.0025 * math.sin(a * 5 + x * 23) + RNG.uniform(-0.0008, 0.0008)
            corners.append(Vector((x, math.cos(a) * r, -0.004 + 0.05 * x + 0.012 * math.sin(x * 5) + math.sin(a) * r)))
    for i in range(rings - 1):
        for k in range(sides):
            n = (k + 1) % sides
            shapes.append((i * sides + k, (i + 1) * sides + k, (i + 1) * sides + n, i * sides + n))
    perch = add_mesh("Branch", corners, shapes, branch)
    uv = perch.data.uv_layers.new()
    for loop in perch.data.loops:
        ring, k = divmod(loop.vertex_index, sides)
        uv.data[loop.index].uv = (k / sides, ring / rings * 5)
    for side in (-1, 1):                            # Krallen und befiederte Zehen
        for k in range(3):
            for m in range(6):
                a = 1.25 - m * 0.26
                at = Vector((side * 0.028 + (k - 1) * 0.013, -math.cos(a) * 0.034, 0.002 + math.sin(a) * 0.034))
                ball(at, (0.0055 - 0.0006 * m, 0.0065, 0.0055 - 0.0006 * m), horn if m > 3 else material("toe", mix(CREAM, SAND, 0.3), 0.9))

    back = material("back", (0, 0, 0), 1.0, Specular_IOR_Level=0.0)
    forest = mt.resize(mt.load(FOLDER / "wald.jpg"), 720, 504)
    soft = mt.np.dstack([mt.blur(forest[..., i], 9) for i in range(3)] + [mt.np.ones(forest.shape[:2], mt.np.float32)])
    image = bpy.data.images.new("forest", 720, 504)
    image.pixels.foreach_set(soft[::-1].astype(mt.np.float32).ravel())
    shown = back.node_tree.nodes.new("ShaderNodeTexImage")
    shown.image = image
    shader = back.node_tree.nodes["Principled BSDF"]
    back.node_tree.links.new(shown.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 1.5
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 2.4, 0.25), rotation=(math.pi / 2, 0, 0))
    wall = bpy.context.object
    wall.scale = (2.6, 1.82, 1)
    wall.data.materials.append(back)

    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    scene.collection.objects.link(camera)
    camera.location = (0.30, -1.62, 0.36)
    camera.rotation_euler = (Vector((0.055, 0, 0.235)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 80
    camera.data.dof.use_dof, camera.data.dof.focus_distance, camera.data.dof.aperture_fstop = True, 1.50, 4.0
    scene.camera = camera
    for kind, energy, size, at, tone in (("AREA", 40, 0.7, (-1.1, -1.3, 1.5), (1.0, 0.93, 0.80)), ("AREA", 14, 0.7, (1.2, 0.8, 1.0), (0.85, 0.95, 1.0))):
        lamp = bpy.data.objects.new("Lamp", bpy.data.lights.new("Lamp", kind))
        lamp.data.energy, lamp.data.size, lamp.data.color, lamp.location = energy, size, tone, at
        lamp.rotation_euler = (Vector((0, 0, 0.25)) - lamp.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lamp)
    scene.world = bpy.data.worlds.new("World")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.50, 0.46, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.45
    scene.render.engine = "CYCLES"
    scene.cycles.device, scene.cycles.samples, scene.cycles.use_denoising = "CPU", 96, True
    scene.render.resolution_x, scene.render.resolution_y = 1440, 1008
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.image_settings.file_format, scene.render.image_settings.quality = "JPEG", 92
    scene.render.filepath = str(FOLDER / "eule.jpg")
    bpy.ops.render.render(write_still=True)


main()
