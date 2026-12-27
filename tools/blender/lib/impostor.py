# Fernbild für Bäume (läuft IN Blender): Der fertige Baum wird von vorne und von der Seite «fotografiert».
# In der Ferne zeigt das Spiel nur noch zwei gekreuzte Flächen mit diesen Bildern (4 Dreiecke statt 1'000).
#
# Verwendung im Modellskript, nachdem der nahe Baum gebaut ist:
#   impostor.add_far_stage([near], "tree_pine", width=7.0, height=14.0, far_from=100.0)

import math
import sys
from pathlib import Path

import atlas_cells
import bpy
import numpy as np
from mathutils import Vector

import model_export as mx
import model_shapes as ms

sys.path.insert(0, str(mx.REPO_ROOT / "tools" / "textures"))
import texture_import  # noqa: E402

TEXTURES: Path = mx.REPO_ROOT / "assets" / "textures" / "models"
IMAGE_HEIGHT: int = 1024
SAMPLES: int = 12
# Rundes Fernbild (add_round_far_stage): so viele Blickrichtungen, verteilt auf Spalten × Zeilen (wie in far_tree.gdshader).
VIEW_COLUMNS, VIEW_ROWS = 4, 2
VIEW_HEIGHT: int = 512
NORMAL_LAYER: str = "far_normal"
UP: Vector = Vector((0, 0, 1))


def add_far_stage(near: list[bpy.types.Object], name: str, width: float, height: float, far_from: float,
                  bark_shade: float = 1.0) -> None:
    """Rendert das Fernbild und fügt das Objekt «Far» hinzu. Ab «far_from» Metern ersetzt es die nahen Teile.

    bark_shade < 1: Stamm und Äste dunkler, weil sie im Schatten der Krone liegen (das Fernbild kennt keinen Schatten)."""
    _render(near, name, width, height, bark_shade)
    part = ms.Part()

    def outward(point: Vector) -> Vector:
        return (Vector((point.x, point.y, 0.0)) / width + Vector((0, 0, 0.45))).normalized()

    for view, across in enumerate((Vector((-1, 0, 0)), Vector((0, 1, 0)))):  # von vorne (+Y) bzw. von +X gesehen
        u0, u1 = view * 0.5, view * 0.5 + 0.5
        half = across * width / 2
        up = Vector((0, 0, height))
        points = [-half, half, half + up, -half + up]
        part.face(points, [(u0, 0), (u1, 0), (u1, 1), (u0, 1)], f"{name}_far", (0.0, 1.0, 1.0),
                  [outward(p) for p in points])
    far = part.build("Far")
    far["visible_from"] = far_from
    for obj in near:
        obj["visible_to"] = far_from


def add_round_far_stage(near: list[bpy.types.Object], name: str, width: float, height: float, far_from: float,
                        bark_shade: float = 1.0) -> None:
    """Fernbild für gescannte Bäume: acht Ansichten rundherum, je mit Farbe und Relief. Im Spiel dreht sich eine einzige Fläche zur
    Kamera und zeigt die passende Ansicht (assets/materials/far_tree.gdshader). So sieht der Baum rund aus, ohne gekreuzte Platten."""
    _render_round(near, name, width, height, bark_shade)
    part = ms.Part()
    # Die Fläche steht schräg, damit ihre Hülle so breit und tief ist wie der Baum. Der Shader stellt sie richtig hin.
    half = Vector((width / 2, width / 2, 0))
    up = Vector((0, 0, height))
    part.face([-half, half, half + up, -half + up], [(0, 0), (1, 0), (1, 1), (0, 1)], f"{name}_far", (0.0, 1.0, 1.0), [Vector((0, 0, 1))] * 4)
    far = part.build("Far")
    far["visible_from"] = far_from
    for obj in near:
        obj["visible_to"] = far_from


def _render_round(objects: list[bpy.types.Object], name: str, width: float, height: float, bark_shade: float) -> None:
    scene = bpy.context.scene
    camera = _prepare(scene, width, height, VIEW_HEIGHT)
    count = VIEW_COLUMNS * VIEW_ROWS
    directions = [Vector((math.cos(k * math.tau / count), math.sin(k * math.tau / count), 0)) for k in range(count)]
    materials = {slot.material.name: slot.material for obj in objects for slot in obj.material_slots}
    for material in materials.values():
        _show_unlit(material, bark_shade)
    colors = [_photo(scene, camera, d, height) for d in directions]
    # Relief: die Richtung der Oberfläche aus Sicht der Kamera (rechts, oben, zur Kamera), wie in einer Normalen-Textur.
    for obj in objects:
        _store_normals(obj)
    scene.view_settings.view_transform = "Raw"
    for material in materials.values():
        _show_normals(material)
    reliefs = []
    for direction in directions:
        right = UP.cross(direction)
        pixels = _photo(scene, camera, direction, height)
        found = pixels[..., 3:4] > 0.02
        n = pixels[..., :3] / np.maximum(pixels[..., 3:4], 0.02) * 2 - 1
        n = np.stack([n @ np.array(axis, dtype=np.float32) for axis in (right, UP, direction)], axis=-1)
        n[..., 2] = np.maximum(n[..., 2], 0.12)
        n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
        n = np.where(found, n, np.array([0.0, 0.0, 1.0], dtype=np.float32))
        reliefs.append(np.concatenate([n * 0.5 + 0.5, np.ones_like(n[..., :1])], axis=-1).astype(np.float32))
    bpy.data.objects.remove(camera)
    _save_sheet(colors, TEXTURES / f"{name}_far.png", is_normal=False)
    _save_sheet(reliefs, TEXTURES / f"{name}_far_normal.png", is_normal=True)


def _save_sheet(views: list[np.ndarray], target: Path, is_normal: bool) -> None:
    """Ansichten 0–3 in der oberen Zeile, 4–7 in der unteren (Blender zählt Bildzeilen von unten)."""
    rows = [np.hstack(views[r * VIEW_COLUMNS:(r + 1) * VIEW_COLUMNS]) for r in reversed(range(VIEW_ROWS))]
    sheet = np.vstack(rows)
    result = bpy.data.images.new(target.stem, sheet.shape[1], sheet.shape[0], alpha=not is_normal, is_data=is_normal)
    if not is_normal:
        result.alpha_mode = "STRAIGHT"
    result.pixels.foreach_set(sheet.ravel())
    result.filepath_raw = str(target)
    result.file_format = "PNG"
    result.save()
    bpy.data.images.remove(result)
    texture_import.write_import_settings(target, is_normal=is_normal, has_alpha=not is_normal)


def _store_normals(obj: bpy.types.Object) -> None:
    """Legt die weichen Normalen als Farbe ab: Blender dreht sie sonst bei Blattrückseiten um."""
    mesh = obj.data
    normals = np.empty(len(mesh.loops) * 3, dtype=np.float32)
    mesh.corner_normals.foreach_get("vector", normals)
    layer = mesh.attributes.new(NORMAL_LAYER, "FLOAT_VECTOR", "CORNER")
    layer.data.foreach_set("vector", normals * 0.5 + 0.5)


def _show_normals(material: bpy.types.Material) -> None:
    tree = material.node_tree
    emission = next(node for node in tree.nodes if node.type == "EMISSION")
    layer = tree.nodes.new("ShaderNodeAttribute")
    layer.attribute_name = NORMAL_LAYER
    tree.links.new(layer.outputs["Vector"], emission.inputs["Color"])
    emission.inputs["Strength"].default_value = 1.0


def _prepare(scene: bpy.types.Scene, width: float, height: float, lines: int) -> bpy.types.Object:
    """Stellt die Szene auf Fotos ohne Hintergrund ein und gibt die Kamera zurück."""
    scene.render.engine = "CYCLES"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = False
    scene.cycles.transparent_max_bounces = 64
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_y = lines
    scene.render.resolution_x = int(lines * width / height / 4) * 4
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    camera = bpy.data.objects.new("ImpostorCamera", bpy.data.cameras.new("ImpostorCamera"))
    scene.collection.objects.link(camera)
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(width, height)
    camera.data.clip_end = 200.0
    scene.camera = camera
    return camera


def _photo(scene: bpy.types.Scene, camera: bpy.types.Object, direction: Vector, height: float) -> np.ndarray:
    camera.location = direction * 50 + Vector((0, 0, height / 2))
    camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    path = Path(bpy.app.tempdir) / "impostor.png"
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(str(path))
    if scene.view_settings.view_transform == "Raw":
        image.colorspace_settings.name = "Non-Color"
    pixels = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    result = pixels.reshape(image.size[1], image.size[0], 4)
    bpy.data.images.remove(image)
    return result


def _render(objects: list[bpy.types.Object], name: str, width: float, height: float, bark_shade: float) -> None:
    scene = bpy.context.scene
    camera = _prepare(scene, width, height, IMAGE_HEIGHT)
    for obj in objects:
        for slot in obj.material_slots:
            _show_unlit(slot.material, bark_shade)
    views = [_photo(scene, camera, direction, height) for direction in (Vector((0, 1, 0)), Vector((1, 0, 0)))]
    both = np.hstack(views)
    result = bpy.data.images.new(name + "_far", both.shape[1], both.shape[0], alpha=True)
    result.alpha_mode = "STRAIGHT"
    result.pixels.foreach_set(both.ravel())
    target = TEXTURES / f"{name}_far.png"
    result.filepath_raw = str(target)
    result.file_format = "PNG"
    result.save()
    bpy.data.images.remove(result)
    bpy.data.objects.remove(camera)
    texture_import.write_import_settings(target, is_normal=False, has_alpha=True)


def _show_unlit(material: bpy.types.Material, bark_shade: float) -> None:
    """Zeigt im Blender-Material die Textur × Vertex-Farbe ohne Licht (Licht kommt im Spiel dazu)."""
    atlas = atlas_cells.SHARED_ATLAS.get(material.name, material.name)
    is_leaf = (TEXTURES / f"{atlas}_atlas.png").exists()
    image_name = f"{atlas}_atlas.png" if is_leaf else next(TEXTURES.glob(f"{material.name}_albedo.*g")).name
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    texture = tree.nodes.new("ShaderNodeTexImage")
    texture.image = bpy.data.images.load(str(TEXTURES / image_name), check_existing=True)
    color = tree.nodes.new("ShaderNodeVertexColor")
    color.layer_name = "Color"
    multiply = tree.nodes.new("ShaderNodeVectorMath")
    multiply.operation = "MULTIPLY"
    tree.links.new(texture.outputs["Color"], multiply.inputs[0])
    if is_leaf:  # nur der Grün-Kanal ist Helligkeit
        split = tree.nodes.new("ShaderNodeSeparateColor")
        join = tree.nodes.new("ShaderNodeCombineXYZ")
        tree.links.new(color.outputs["Color"], split.inputs[0])
        for axis in range(3):
            tree.links.new(split.outputs[1], join.inputs[axis])
        tree.links.new(join.outputs[0], multiply.inputs[1])
    else:
        tree.links.new(color.outputs["Color"], multiply.inputs[1])
    emission = tree.nodes.new("ShaderNodeEmission")
    emission.inputs["Strength"].default_value = 1.0 if is_leaf else bark_shade
    tree.links.new(multiply.outputs[0], emission.inputs["Color"])
    mix = tree.nodes.new("ShaderNodeMixShader")
    tree.links.new(tree.nodes.new("ShaderNodeBsdfTransparent").outputs[0], mix.inputs[1])
    tree.links.new(emission.outputs[0], mix.inputs[2])
    if is_leaf:
        tree.links.new(texture.outputs["Alpha"], mix.inputs[0])
    else:
        mix.inputs[0].default_value = 1.0
    tree.links.new(mix.outputs[0], output.inputs["Surface"])
