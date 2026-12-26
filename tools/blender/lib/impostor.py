# Fernbild für Bäume (läuft IN Blender): Der fertige Baum wird von vorne und von der Seite «fotografiert».
# In der Ferne zeigt das Spiel nur noch zwei gekreuzte Flächen mit diesen Bildern (4 Dreiecke statt 1'000).
#
# Verwendung im Modellskript, nachdem der nahe Baum gebaut ist:
#   impostor.add_far_stage([near], "tree_pine", width=7.0, height=14.0, far_from=100.0)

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


def _render(objects: list[bpy.types.Object], name: str, width: float, height: float, bark_shade: float) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = False
    scene.cycles.transparent_max_bounces = 64
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_y = IMAGE_HEIGHT
    scene.render.resolution_x = int(IMAGE_HEIGHT * width / height / 4) * 4
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    for obj in objects:
        for slot in obj.material_slots:
            _show_unlit(slot.material, bark_shade)

    camera = bpy.data.objects.new("ImpostorCamera", bpy.data.cameras.new("ImpostorCamera"))
    scene.collection.objects.link(camera)
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(width, height)
    camera.data.clip_end = 200.0
    scene.camera = camera
    views = []
    for direction in (Vector((0, 1, 0)), Vector((1, 0, 0))):
        camera.location = direction * 50 + Vector((0, 0, height / 2))
        camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
        path = Path(bpy.app.tempdir) / "impostor.png"
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(str(path))
        pixels = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
        image.pixels.foreach_get(pixels)
        views.append(pixels.reshape(image.size[1], image.size[0], 4))
        bpy.data.images.remove(image)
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
    image_name = f"{atlas}_atlas.png" if is_leaf else f"{material.name}_albedo.png"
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
