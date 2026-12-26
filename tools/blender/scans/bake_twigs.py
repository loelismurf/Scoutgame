# Zweige für das Profil Ultra (E-100): Schneidet aus fotogescannten Bäumen (Poly Haven, CC0) einzelne Zweige heraus und
# «fotografiert» sie: Farbe mit Durchsicht (…_atlas.png) und Normalen (…_atlas_normal.png). Aus diesen Bildern baut
# make_scan_trees.py ganze Bäume. Ein Scan selbst hat bis zu 2 Millionen Dreiecke, das wäre im Spiel viel zu viel.
#
# Ausführen (Ordner mit den heruntergeladenen Modellen, siehe documentation/grafik/ultra-umgebung.md):
#   blender --background --factory-startup --python tools/blender/scans/bake_twigs.py -- <Ordner> fir|leaf

import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402

sys.path.insert(0, str(mx.REPO_ROOT / "tools" / "textures"))
import texture_import  # noqa: E402

TEXTURES: Path = mx.REPO_ROOT / "assets" / "textures" / "models"
CELL: int = 1024


class Scan:
    """Dreiecke eines Scans als Zahlen, aufgeteilt nach Material und zusammenhängenden Teilen."""

    def __init__(self, folder: Path, name: str) -> None:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(next((folder / name).glob("*.gltf"))))
        self.obj = [o for o in bpy.data.objects if o.type == "MESH"][0]
        mesh = self.obj.data
        self.points = _read(mesh.vertices, "co", 3)
        self.triangles = _read(mesh.loops, "vertex_index", 1, int).reshape(-1, 3)
        self.material = _read(mesh.polygons, "material_index", 1, int).ravel()
        self.names = [m.name for m in mesh.materials]
        self.middles = self.points[self.triangles].mean(1)

    def faces_of(self, ending: str) -> np.ndarray:
        return np.flatnonzero(self.material == next(i for i, n in enumerate(self.names) if n.endswith(ending)))

    def islands(self, faces: np.ndarray) -> np.ndarray:
        """Nummer des zusammenhängenden Teils pro Dreieck."""
        _unique, weld = np.unique(np.round(self.points, 5), axis=0, return_inverse=True)
        corners = weld.ravel()[self.triangles[faces]]
        label = np.arange(corners.max() + 1)
        while True:
            lowest = label[corners].min(1)
            new = label.copy()
            for k in range(3):
                np.minimum.at(new, corners[:, k], lowest)
            new = new[new]
            if (new == label).all():
                return label[corners[:, 0]]
            label = new

    def keep(self, faces: np.ndarray, name: str) -> bpy.types.Object:
        """Kopie nur mit diesen Dreiecken."""
        copy = self.obj.copy()
        copy.data = self.obj.data.copy()
        copy.name = name
        bpy.context.scene.collection.objects.link(copy)
        import bmesh
        work = bmesh.new()
        work.from_mesh(copy.data)
        wanted = np.zeros(len(self.triangles), bool)
        wanted[faces] = True
        bmesh.ops.delete(work, geom=[f for f in work.faces if not wanted[f.index]], context="FACES")
        work.to_mesh(copy.data)
        work.free()
        return copy


def _read(items, field: str, size: int, kind=float) -> np.ndarray:
    values = np.empty(len(items) * size, kind)
    items.foreach_get(field, values)
    return values.reshape(-1, size)


# ---------------------------------------------------------------------------------------------- Zweige auswählen

def fir_boughs(folder: Path) -> list[tuple[list[bpy.types.Object], Matrix, float]]:
    """Grosse Tannenäste, aus Zweigen der gescannten Jungtanne zusammengesetzt. Zwei von oben, zwei von der Seite gesehen."""
    scan = Scan(folder, "fir_sapling_medium")
    wood, twigs = scan.faces_of("_branches"), scan.faces_of("_twigs")
    parts = scan.islands(wood)
    names, counts = np.unique(parts, return_counts=True)
    trunk = names[np.argmax(counts)]
    tree = KDTree(len(wood))
    for i, face in enumerate(wood):
        tree.insert(scan.middles[face], i)
    tree.balance()
    twig_parts = scan.islands(twigs)
    ids, inverse = np.unique(twig_parts, return_inverse=True)
    centers = np.stack([np.bincount(inverse, scan.middles[twigs][:, k]) for k in range(3)], 1) / np.bincount(inverse)[:, None]
    owner = np.array([parts[tree.find(c)[1]] for c in centers])[inverse]
    choices = []
    for name in names:
        if name == trunk:
            continue
        mine = np.concatenate([wood[parts == name], twigs[owner == name]])
        spots = scan.middles[wood[parts == name]]
        root = spots[np.argmin(np.hypot(spots[:, 0], spots[:, 1]))]
        tip = spots[np.argmax(np.hypot(spots[:, 0], spots[:, 1]))]
        choices.append(((owner == name).sum(), mine, Vector(root), Vector(tip)))
    choices.sort(key=lambda c: -c[0])
    result = []
    for index, (_count, faces, root, tip) in enumerate(choices[:6]):
        along = (tip - root).normalized()
        across = along.cross(Vector((0, 0, 1))).normalized()
        out = across.cross(along)
        side = along.cross(out)
        points = scan.points[scan.triangles[faces].ravel()]
        reach = (points - np.array(root)) @ np.array(along)
        size = float(np.percentile(reach, 99.9)) * 1.02
        middle = root + along * size / 2
        result.append((scan.keep(faces, f"twig{index}"), _frame(root, side, along, out), size))
    return [_grown_bough(result, index, hanging=index >= 2) for index in range(4)]


def _grown_bough(twigs: list, seed: int, hanging: bool) -> tuple[list[bpy.types.Object], Matrix, float]:
    """Ein Ast der Länge 1 entlang +Y mit Seitenzweigen links und rechts, zur Spitze hin kürzer.
    hanging: von der Seite gesehen, die Zweige hängen nach links (−X), oben stehen nur kurze."""
    rng = random.Random(seed + 5)
    parts = []

    def add(at: Vector, angle: float, length: float) -> None:
        source, frame, size = rng.choice(twigs)
        copy = bpy.data.objects.new(f"part{len(parts)}", source.data)
        bpy.context.scene.collection.objects.link(copy)
        tilt = Matrix.Rotation(rng.uniform(-0.35, 0.35), 4, "Y")
        copy.matrix_world = (Matrix.Translation(at) @ Matrix.Rotation(angle, 4, "Z") @ tilt @ Matrix.Scale(length / size, 4) @ frame.inverted())
        parts.append(copy)

    count = 15
    for i in range(count):
        t = 0.06 + 0.86 * i / (count - 1)
        reach = 0.44 * (1.0 - t) ** 0.6 * min(t / 0.22 + 0.45, 1.0) + 0.09
        for side in (1.0, -1.0):   # +1 = nach links (−X)
            spread = 1.15 - 0.45 * t + rng.uniform(-0.12, 0.12)
            length = reach * rng.uniform(0.85, 1.12)
            if hanging:
                spread, length = (spread + 0.25, length) if side > 0 else (spread * 0.6, length * 0.38)
            add(Vector((0, t + rng.uniform(-0.02, 0.02), rng.uniform(-0.03, 0.03))), side * spread, length)
    add(Vector((0, 0.80, 0)), 0.0, 0.19)
    add(Vector((0, 0.60, 0.02)), 0.05, 0.3)
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.011, radius2=0.002, depth=0.92, location=(0, 0.46, 0), rotation=(-math.pi / 2, 0, 0))
    stem = bpy.context.active_object
    stem.data.materials.append(twigs[0][0].data.materials[0])
    parts.append(stem)
    middle = Vector((-0.12 if hanging else 0.0, 0.5, 0.0))
    return parts, _frame(middle, Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))), 1.0


def leaf_sprays(folder: Path) -> list[tuple[bpy.types.Object, Matrix, float]]:
    """Laubzweige vom Rand der Krone: zwei gefiederte, zwei mit ovalen Blättern."""
    result = []
    for name, size in (("tree_small_02", 0.62), ("island_tree_02", 0.52)):
        scan = Scan(folder, name)
        leaves, wood = scan.faces_of("_leaves"), scan.faces_of("_branches")
        spots = scan.middles[leaves]
        center = np.median(spots, axis=0)
        best = []
        for turn in np.linspace(0, 2 * np.pi, 24, endpoint=False):
            for lift in (0.2, 0.5):
                out = Vector((np.cos(turn), np.sin(turn), lift)).normalized()
                away = (spots - center) @ np.array(out)
                edge = np.percentile(away, 99.5)
                near = np.abs(away - edge + size * 0.35) < size * 0.4
                if not near.any():
                    continue
                middle = np.median(spots[near], axis=0)
                inside = np.linalg.norm(spots - middle, axis=1) < size * 0.48
                best.append((inside.sum(), turn, middle, out))
        best.sort(key=lambda b: -b[0])
        first = best[0]
        second = next(b for b in best if np.linalg.norm(b[2] - first[2]) > size)
        for _count, _turn, middle, out in (first, second):
            # Ganze Blätter behalten, auch wenn sie über den Rand der Kugel ragen.
            chosen = []
            for faces in (leaves, wood):
                parts = scan.islands(faces)
                ids, inverse = np.unique(parts, return_inverse=True)
                counts = np.bincount(inverse)
                low, high = np.full(len(ids), 9e9), np.full(len(ids), -9e9)
                np.minimum.at(low, inverse, scan.middles[faces][:, 2])
                np.maximum.at(high, inverse, scan.middles[faces][:, 2])
                centers = np.stack([np.bincount(inverse, scan.middles[faces][:, k]) for k in range(3)], 1) / counts[:, None]
                # Nur eine dünne Schicht Laub: So sieht man einzelne Blätter und Himmel dazwischen statt einer grünen Fläche.
                off = centers - middle
                chosen.append(faces[((np.linalg.norm(off, axis=1) < size * 0.44) & (np.abs(off @ np.array(out)) < size * 0.16) & (high - low < size * 0.5))[inverse]])
            along = (Vector((0, 0, 1)) - out * out.z).normalized()
            result.append((scan.keep(np.concatenate(chosen), f"cell{len(result)}"),
                           _frame(Vector(middle), along.cross(out), along, out), size, name))
        _render_cells([r[:3] for r in result if r[3] == name], "scan_leaf", len(result) - 2)
        result = [(None, r[1], r[2], "") for r in result]
    return []


def _frame(middle: Vector, right: Vector, up: Vector, towards_viewer: Vector) -> Matrix:
    frame = Matrix((right, up, towards_viewer)).transposed().to_4x4()
    frame.translation = middle
    return frame


# ---------------------------------------------------------------------------------------------- Fotografieren

_sheets: dict[str, dict[str, np.ndarray]] = {}


def _render_cells(cells: list, atlas: str, first: int = 0) -> None:
    """Rendert jede Lage in ihr Feld (2 × 2 Felder, das erste oben links)."""
    sheet = _sheets.setdefault(atlas, {kind: np.zeros((CELL * 2, CELL * 2, 4), np.float32) for kind in ("color", "normal")})
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    _use_gpu(scene)
    scene.cycles.samples = 32
    scene.cycles.use_denoising = False
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = CELL
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_depth = "16"
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    scene.collection.objects.link(camera)
    camera.data.type = "ORTHO"
    camera.data.clip_end = 100.0
    scene.camera = camera
    textures = {m.name: _color_image(m) for m in bpy.data.materials if m.use_nodes and _color_image(m)}
    for kind in ("color", "normal"):
        scene.view_settings.view_transform = "Standard" if kind == "color" else "Raw"
        for material in bpy.data.materials:
            if material.name in textures:
                _show(material, textures[material.name], kind)
        for index, (obj, frame, size) in enumerate(cells):
            for other in bpy.data.objects:
                if other.type == "MESH":
                    other.hide_render = other not in (obj if isinstance(obj, list) else [obj])
            camera.data.ortho_scale = size
            camera.matrix_world = frame @ Matrix.Translation((0, 0, 20))
            path = Path(bpy.app.tempdir) / "cell.png"
            scene.render.filepath = str(path)
            bpy.ops.render.render(write_still=True)
            image = bpy.data.images.load(str(path))
            image.colorspace_settings.name = "Non-Color"
            pixels = np.empty(CELL * CELL * 4, np.float32)
            image.pixels.foreach_get(pixels)
            bpy.data.images.remove(image)
            place = first + index
            row, column = (CELL, 0)[place // 2], (place % 2) * CELL
            sheet[kind][row:row + CELL, column:column + CELL] = pixels.reshape(CELL, CELL, 4)


def _color_image(material: bpy.types.Material):
    shader = next((n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if shader is None or not shader.inputs["Base Color"].links:
        return None
    node = shader.inputs["Base Color"].links[0].from_node
    while node.type != "TEX_IMAGE":
        node = next(i.links[0].from_node for i in node.inputs if i.links)
    return node.image


def _show(material: bpy.types.Material, image: bpy.types.Image, kind: str) -> None:
    """Farbe mit etwas Schatten in der Tiefe des Zweigs, oder die Normale aus Sicht der Kamera. Ohne Licht."""
    tree = material.node_tree
    tree.nodes.clear()
    emission = tree.nodes.new("ShaderNodeEmission")
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    tree.links.new(emission.outputs[0], output.inputs["Surface"])
    if kind == "color":
        texture = tree.nodes.new("ShaderNodeTexImage")
        texture.image = image
        shade = tree.nodes.new("ShaderNodeAmbientOcclusion")
        shade.inputs["Distance"].default_value = 0.12
        shade.samples = 8
        soften = tree.nodes.new("ShaderNodeMapRange")
        soften.inputs["To Min"].default_value = 0.35
        tree.links.new(shade.outputs["AO"], soften.inputs["Value"])
        product = tree.nodes.new("ShaderNodeVectorMath")
        product.operation = "MULTIPLY"
        tree.links.new(texture.outputs["Color"], product.inputs[0])
        tree.links.new(soften.outputs["Result"], product.inputs[1])
        tree.links.new(product.outputs[0], emission.inputs["Color"])
        return
    normal = tree.nodes.new("ShaderNodeNewGeometry")
    turn = tree.nodes.new("ShaderNodeVectorTransform")
    turn.vector_type, turn.convert_from, turn.convert_to = "NORMAL", "WORLD", "CAMERA"
    pack = tree.nodes.new("ShaderNodeVectorMath")
    pack.operation = "MULTIPLY_ADD"
    pack.inputs[1].default_value = (0.5, 0.5, -0.5)   # die Kamera von Blender schaut in −Z
    pack.inputs[2].default_value = (0.5, 0.5, 0.5)
    tree.links.new(normal.outputs["Normal"], turn.inputs[0])
    tree.links.new(turn.outputs[0], pack.inputs[0])
    tree.links.new(pack.outputs[0], emission.inputs["Color"])


def _use_gpu(scene: bpy.types.Scene) -> None:
    settings = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA"):
        try:
            settings.compute_device_type = kind
        except TypeError:
            continue
        settings.get_devices()
        for device in settings.devices:
            device.use = device.type != "CPU"
        scene.cycles.device = "GPU"
        return


def _save_sheets() -> None:
    for atlas, sheet in _sheets.items():
        normal = sheet["normal"]
        flat = np.array([0.5, 0.5, 1.0], np.float32)
        normal[..., :3] = np.where(normal[..., 3:] > 0.5, normal[..., :3], flat)
        normal[..., 3] = 1.0
        for ending, pixels, is_normal in (("_atlas", sheet["color"], False), ("_atlas_normal", normal, True)):
            path = TEXTURES / f"{atlas}{ending}.png"
            image = bpy.data.images.new(atlas + ending, CELL * 2, CELL * 2, alpha=True)
            image.alpha_mode = "STRAIGHT"
            image.colorspace_settings.name = "Non-Color" if is_normal else "sRGB"
            image.pixels.foreach_set(pixels.ravel())
            image.filepath_raw = str(path)
            image.file_format = "PNG"
            image.save()
            texture_import.write_import_settings(path, is_normal=is_normal, has_alpha=not is_normal)
            print("[bake_twigs]", path.name, "Deckung", round(float((sheet["color"][..., 3] > 0.4).mean()), 2))


def main() -> None:
    folder, kind = sys.argv[sys.argv.index("--") + 1:]
    if kind == "fir":
        _render_cells(fir_boughs(Path(folder)), "scan_fir")
    else:
        leaf_sprays(Path(folder))
    _save_sheets()


main()
