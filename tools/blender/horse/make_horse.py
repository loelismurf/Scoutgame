# Das Pferd (animal_horse.glb): Körper, Hufe, Augen, Ohren und Haar aus horse_body.py, Skelett und Bewegungen aus lib/.
# Farben kommen erst im Spiel dazu: assets/materials/horse_coat.gdshader (Fell) und horse_hair.gdshader (Mähne, Schweif).
#
# Danach auch das Sattelzeug neu bauen, denn es liegt auf dieser Haut:
#   python tools/blender/build_models.py horse --import

import sys
from pathlib import Path

LIB = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(LIB / "lib"), str(Path(__file__).resolve().parent)]
import animal  # noqa: E402
import bpy  # noqa: E402
import figure as fg  # noqa: E402
import horse_body as hb  # noqa: E402
import model_export as mx  # noqa: E402
import numpy as np  # noqa: E402

MATERIALS = ("horse_coat", "horse_hair")


def make_mesh(builder: animal.Builder, parts: list[hb.Part], rig: bpy.types.Object) -> None:
    points, faces, materials, normals, uvs, colors, weights = [], [], [], [], [], [], []
    for part in parts:
        first = len(points)
        points += [builder.place(*p) for p in part.points]
        faces += [tuple(first + int(v) for v in t[::-1]) for t in part.triangles]
        materials += [MATERIALS.index(part.material)] * len(part.triangles)
        normals += [(n[2], n[0], -n[1]) for n in part.normals]
        uvs += part.uvs.tolist()
        colors += part.colors.tolist()
        weights += part.weights
    mesh = bpy.data.meshes.new("Body")
    mesh.from_pydata(points, [], faces)
    for name in MATERIALS:
        mesh.materials.append(bpy.data.materials.new(name))
    mesh.polygons.foreach_set("material_index", materials)
    mesh.polygons.foreach_set("use_smooth", [True] * len(faces))
    layer, rest = mesh.uv_layers.new(name="UVMap"), mesh.uv_layers.new(name="Rest")
    for loop in mesh.loops:                                                 # der Export dreht v um
        u, v = uvs[loop.vertex_index]
        layer.data[loop.index].uv = (u, 1.0 - v)
        place = points[loop.vertex_index]
        rest.data[loop.index].uv = (place.y, 1.0 - place.z)                 # Ort im Stehen: vorn, hoch (Meter)
    mesh.uv_layers.active = layer
    shade = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    for index, color in enumerate(colors):
        shade.data[index].color = (*color, 1.0)
    mesh.color_attributes.active_color = shade
    mesh.normals_split_custom_set_from_vertices(normals)
    obj = bpy.data.objects.new("Body", mesh)
    bpy.context.scene.collection.objects.link(obj)
    for index, found in enumerate(weights):
        for bone, weight in found.items():
            if weight > 0.01:
                group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
                group.add([index], weight, "REPLACE")
    obj.parent = rig
    obj.modifiers.new("Rig", "ARMATURE").object = rig
    if not np.isfinite([tuple(p) for p in points]).all():
        raise ValueError("Pferd: ungültige Punkte im Netz")


def main() -> None:
    mx.new_scene()
    builder = animal.Builder("animal_horse", hb.horse())
    joints = builder._joints()
    for tube in builder.animal.tubes:
        tube.find_borders(joints)
    parts = hb.all_parts(builder.animal.tubes)
    rig = fg.make_rig(builder._bones())
    make_mesh(builder, parts, rig)
    builder._animate(rig)
    mx.export_model("animal_horse", "animals")


if __name__ == "__main__":
    main()
