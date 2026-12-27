# Kleine Natur-Modelle für das Profil Ultra (E-100): Felsen, Strünke, Totholz, Farn, Gras und Blumen aus Scans von
# Poly Haven (CC0). Jedes Modell nimmt einzelne Teile eines Scans, bringt sie auf Spielgrösse und spart Dreiecke.
# Die Texturen kommen verkleinert nach assets/textures/models/scan_*.
#
# Ausführen: blender --background --factory-startup --python tools/blender/scans/make_scan_props.py -- <Ordner> <Name>…

import math
import random
import sys
from dataclasses import dataclass
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402

sys.path.insert(0, str(mx.REPO_ROOT / "tools" / "textures"))
import texture_import  # noqa: E402

TEXTURES: Path = mx.REPO_ROOT / "assets" / "textures" / "models"
MATERIALS: Path = mx.REPO_ROOT / "assets" / "materials" / "models"

## Einfachere Pflanzen für weiter weg: (ab so vielen Metern × detail_distance_factor des Profils, Anteil der Dreiecke).
PLANT_STAGES: list[tuple[str, float, float]] = [("Mid", 9.0, 0.35), ("Far", 22.0, 0.09)]


@dataclass
class Piece:
    scan: str
    part: str                                   # Ende des Objektnamens im Scan
    at: tuple[float, float] = (0.0, 0.0)
    turn: float = 0.0                           # Grad
    scale: float = 1.0
    sink: float = 0.0                           # Anteil der Höhe, der im Boden steckt


@dataclass
class Prop:
    pieces: list[Piece]
    triangles: int                              # höchstens
    is_plant: bool = False                      # Laub-Shader mit Wind statt fester Oberfläche
    pixels: int = 1024
    sway: float = 0.6
    # Woran man im Scan erkennt, wo kein Blatt ist: "rough" = Rauheitskarte ganz weiss, "black" = Farbbild schwarz, "" = nirgends.
    empty: str = ""


def tuft(scan: str, parts: list[str], count: int, radius: float, scale: tuple[float, float], seed: int) -> list[Piece]:
    rng = random.Random(seed)
    return [Piece(scan, parts[k % len(parts)], (math.cos(k * 2.4) * radius * math.sqrt(k / count), math.sin(k * 2.4) * radius * math.sqrt(k / count)),
                  rng.uniform(0, 360), rng.uniform(*scale)) for k in range(count)]


PROPS: dict[str, Prop] = {
    "scan_rock_large": Prop([Piece("rock_moss_set_01", "rock02", scale=1.0, sink=0.15), Piece("rock_moss_set_01", "rock04", (1.15, 0.5), 70, 0.55, 0.2)], 7000, pixels=2048),
    "scan_rock_small": Prop([Piece("rock_moss_set_02", "rock08", scale=0.42, sink=0.18), Piece("rock_moss_set_02", "rock09", (0.36, 0.16), 40, 0.24, 0.15)], 2200),
    "scan_stump": Prop([Piece("tree_stump_01", "tree_stump_01", scale=1.15, sink=0.34)], 5000, pixels=2048),
    "scan_stump_old": Prop([Piece("tree_stump_02", "tree_stump_02", scale=1.15, sink=0.30)], 5000, pixels=2048),
    "scan_fern": Prop([Piece("fern_02", "fern_02_b", scale=1.0), Piece("fern_02", "fern_02_a", (0.42, 0.26), 120, 0.9)], 1300, True, sway=0.4, empty="rough"),
    "scan_grass": Prop(tuft("grass_medium_02", ["_d", "_e", "_b"], 5, 0.22, (0.9, 1.4), 3), 1500, True, sway=0.9, empty="black"),
    "scan_flowers": Prop(tuft("dandelion_01", ["_c_LOD0", "_d_LOD0", "_e_LOD0"], 5, 0.40, (1.7, 2.6), 5), 2600, True, sway=0.5, empty="black"),
    "scan_moss": Prop(tuft("moss_01", ["_tall_a_LOD0", "_c_LOD0", "_f_LOD0", "_tall_b_LOD0", "_a_LOD0", "_d_LOD0"], 150, 0.62, (2.6, 4.2), 9), 3400, True, sway=0.0,
                      empty="black"),
    "scan_branch": Prop([Piece("dead_tree_trunk", "dead_tree_trunk", sink=0.25)], 2600),
    "scan_branch_thick": Prop([Piece("dead_tree_trunk_02", "dead_tree_trunk_02", scale=0.5, sink=0.3)], 3000),
}


def build(folder: Path, name: str) -> None:
    prop = PROPS[name]
    mx.new_scene()
    loaded: dict[str, list[bpy.types.Object]] = {}
    joined: list[bpy.types.Object] = []
    for piece in prop.pieces:
        if piece.scan not in loaded:
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=str(next((folder / piece.scan).glob("*.gltf"))))
            loaded[piece.scan] = [o for o in bpy.data.objects if o not in before]
        source = next(o for o in loaded[piece.scan] if o.type == "MESH" and o.name.endswith(piece.part))
        copy = source.copy()
        copy.data = source.data.copy()
        copy.data.transform(source.matrix_world)     # der Scan stellt seine Teile nebeneinander auf
        copy.parent = None
        copy.matrix_world = Matrix.Identity(4)
        bpy.context.scene.collection.objects.link(copy)
        points = _points(copy)
        low, high = points.min(0), points.max(0)
        middle = Vector(((low[0] + high[0]) / 2, (low[1] + high[1]) / 2, low[2] + (high[2] - low[2]) * piece.sink))
        if prop.is_plant:   # Wurzelstelle statt Mitte der Blätter
            foot = points[points[:, 2] < low[2] + (high[2] - low[2]) * 0.08].mean(0)
            middle = Vector((foot[0], foot[1], max(low[2], 0.0) if low[2] > -0.05 else low[2]))
        copy.data.transform(Matrix.Translation((*piece.at, 0)) @ Matrix.Rotation(math.radians(piece.turn), 4, "Z")
                            @ Matrix.Scale(piece.scale, 4) @ Matrix.Translation(-middle))
        joined.append(copy)
    scan_material = joined[0].data.materials[0]
    for objects in loaded.values():
        for obj in objects:
            bpy.data.objects.remove(obj)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in joined:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = joined[0]
    if len(joined) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = "Near"
    total = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    if total > prop.triangles:
        modifier = obj.modifiers.new("Sparen", "DECIMATE")
        modifier.ratio = prop.triangles / total
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    if not prop.is_plant:
        _cut_below(obj, -0.25)
    _paint(obj, prop)
    textures = _write_textures(scan_material, name, prop)
    material = bpy.data.materials.new(name)
    obj.data.materials.clear()
    obj.data.materials.append(material)
    _write_material(name, prop, textures)
    if prop.is_plant:
        _add_far_stages(obj)
    mx.export_model(name, "scans", lods=not prop.is_plant)
    points = _points(obj)
    print("[scan_props]", name, "Grösse", np.round(points.max(0) - points.min(0), 2), "ab", np.round(points.min(0), 2))


def _add_far_stages(near: bpy.types.Object) -> None:
    """Pflanzen: weiter weg genügt ein Teil der Dreiecke (PLANT_STAGES)."""
    previous = near
    for stage_name, begin, share in PLANT_STAGES:
        stage = near.copy()
        stage.data = near.data.copy()
        for key in ("visible_from", "visible_to"):
            if key in stage:
                del stage[key]
        stage.name = stage_name
        bpy.context.scene.collection.objects.link(stage)
        bpy.context.view_layer.objects.active = stage
        modifier = stage.modifiers.new("Sparen", "DECIMATE")
        modifier.ratio = share
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        previous["visible_to"] = begin
        stage["visible_from"] = begin
        previous = stage


def _points(obj: bpy.types.Object) -> np.ndarray:
    values = np.empty(len(obj.data.vertices) * 3)
    obj.data.vertices.foreach_get("co", values)
    return values.reshape(-1, 3)


def _cut_below(obj: bpy.types.Object, height: float) -> None:
    """Was tief im Boden steckt, sieht niemand."""
    import bmesh
    work = bmesh.new()
    work.from_mesh(obj.data)
    bmesh.ops.delete(work, geom=[v for v in work.verts if v.co.z < height], context="VERTS")
    work.to_mesh(obj.data)
    work.free()


def _paint(obj: bpy.types.Object, prop: Prop) -> None:
    """Eckfarben: bei Pflanzen Wind (rot), Helligkeit (grün, unten dunkler) und «Fläche statt Karte» (blau); sonst weiss."""
    mesh = obj.data
    for layer in list(mesh.color_attributes):
        mesh.color_attributes.remove(layer)
    layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    colors = np.ones((len(mesh.vertices), 4))
    if prop.is_plant:
        height = np.clip(_points(obj)[:, 2] / max(_points(obj)[:, 2].max(), 0.01), 0, 1)
        colors[:, 0] = height ** 1.5 * prop.sway
        colors[:, 1] = 0.55 + 0.45 * height
    layer.data.foreach_set("color", colors.ravel())
    mesh.color_attributes.active_color = layer
    if prop.is_plant:   # vor allem von oben beleuchtet wie die Wiese darum herum, sonst wirken Halme schwarz
        normals = np.empty(len(mesh.vertices) * 3)
        mesh.vertices.foreach_get("normal", normals)
        normals = normals.reshape(-1, 3) * 0.35 + np.array([0.0, 0.0, 0.9])
        mesh.normals_split_custom_set_from_vertices((normals / np.linalg.norm(normals, axis=1)[:, None]).tolist())


def _write_textures(material: bpy.types.Material, name: str, prop: Prop) -> dict[str, str]:
    """Verkleinert Farbe (mit Durchsicht), Normale und ORM des Scans. Gibt Art → Dateiname zurück."""
    shader = next(n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    images = {"albedo": _image_behind(shader.inputs["Base Color"]), "normal": _image_behind(shader.inputs["Normal"]),
              "orm": _image_behind(shader.inputs["Roughness"])}
    result = {}
    for kind, image in images.items():
        if image is None or (kind == "orm" and "_arm_" not in Path(image.filepath).name):
            continue
        cut_out = kind == "albedo" and prop.empty != ""
        copy = _cut_leaves(image, images["orm"], prop.empty) if cut_out else image.copy()
        copy.scale(prop.pixels, prop.pixels)
        path = TEXTURES / f"{name}_{kind}.{'png' if cut_out else 'jpg'}"
        copy.filepath_raw = str(path)
        copy.file_format = "PNG" if cut_out else "JPEG"
        copy.save(quality=92)
        texture_import.write_import_settings(path, is_normal=kind == "normal", has_alpha=cut_out)
        result[kind] = path.name
    return result


def _cut_leaves(color: bpy.types.Image, orm: bpy.types.Image, empty: str) -> bpy.types.Image:
    """Farbbild mit Durchsicht neben den Blättern. Das Durchsichtige bekommt die mittlere Blattfarbe, sonst dunkle Ränder."""
    def pixels(image: bpy.types.Image) -> np.ndarray:
        values = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
        image.pixels.foreach_get(values)
        return values.reshape(-1, 4)

    result = pixels(color)
    is_leaf = pixels(orm)[:, 1] < 0.93 if empty == "rough" else result[:, :3].max(1) > 0.06
    result[~is_leaf, :3] = result[is_leaf, :3].mean(0)
    result[:, 3] = is_leaf
    image = bpy.data.images.new(color.name + "_cut", color.size[0], color.size[1], alpha=True)
    image.colorspace_settings.name = color.colorspace_settings.name
    image.alpha_mode = "STRAIGHT"
    image.pixels.foreach_set(result.ravel())
    return image


def _image_behind(socket: bpy.types.NodeSocket):
    if not socket.links:
        return None
    node = socket.links[0].from_node
    while node.type != "TEX_IMAGE":
        links = [i.links[0].from_node for i in node.inputs if i.links]
        if not links:
            return None
        node = links[0]
    return node.image


def _write_material(name: str, prop: Prop, textures: dict[str, str]) -> None:
    shader = "foliage" if prop.is_plant else "surface"
    lines = ['[gd_resource type="ShaderMaterial" format=3]', "",
             f'[ext_resource type="Shader" path="res://assets/materials/{shader}.gdshader" id="shader"]',
             '[ext_resource type="Texture2D" path="res://assets/textures/models/micro_detail.png" id="detail"]']
    kinds = [k for k in textures if not (prop.is_plant and k == "orm")]
    lines += [f'[ext_resource type="Texture2D" path="res://assets/textures/models/{textures[k]}" id="{k}"]' for k in kinds]
    lines += ["", "[resource]", f'resource_name = "{name}"', 'shader = ExtResource("shader")', 'shader_parameter/detail_texture = ExtResource("detail")']
    lines += [f'shader_parameter/{k}_texture = ExtResource("{k}")' for k in kinds]
    if prop.is_plant:
        lines += ["shader_parameter/normal_amount = 0.6", "shader_parameter/wind_strength = 0.08", "shader_parameter/detail_color = 0.3",
                  "shader_parameter/backlight_color = Color(0.1, 0.13, 0.04, 1)", "shader_parameter/tint = Color(1.15, 1.2, 1, 1)"]
    else:
        lines += ["shader_parameter/detail_repeat = Vector2(9, 9)", "shader_parameter/detail_color = 0.5", "shader_parameter/detail_normal = 0.5"]
    path = MATERIALS / f"{name}.tres"
    if not path.exists():       # von Hand angepasste Werte nicht überschreiben
        path.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def main() -> None:
    folder, *names = sys.argv[sys.argv.index("--") + 1:]
    for name in names:
        build(Path(folder), name)


main()
