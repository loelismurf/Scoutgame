# Gemeinsame Hilfen für alle Blender-Skripte (läuft IN Blender, nicht mit dem System-Python).
#
# Jedes Modellskript tools/blender/<bereich>/make_<name>.py macht drei Dinge:
#   1. new_scene()              – leere Szene in Metern
#   2. Formen bauen, mit set_swatch() einfärben, mit add_collision_box() Kollision anlegen
#   3. export_model("<name>", "<bereich>") – speichert .blend und .glb nach den Produktionsstandards
#
# Regeln: documentation/architecture/produktionsstandards.md, Anleitung: documentation/grafik/modelle-erstellen.md
#
# Achsen: In Blender ist Z oben. Der glTF-Export macht daraus Y oben und dreht dabei Blender −Y nach Godot +Z.
# Deshalb zeigt die Vorderseite eines Modells in Blender nach **+Y**, damit sie in Godot nach −Z zeigt.

import re
from pathlib import Path

import bmesh
import bpy

REPO_ROOT: Path = Path(__file__).resolve().parents[3]
PALETTE_DATA: Path = REPO_ROOT / "data" / "art" / "palette.tres"
PALETTE_IMAGE: Path = REPO_ROOT / "assets" / "textures" / "palette_main.png"
MODELS_DIR: Path = REPO_ROOT / "assets" / "models"
SOURCE_DIR: Path = MODELS_DIR / "source"

## Name des gemeinsamen Materials. Godot ersetzt es beim Import durch assets/materials/palette.tres.
PALETTE_MATERIAL_NAME: str = "palette"
## Das Palettenbild hat 16 × 16 Felder (wie palette.gdshader).
PALETTE_COLUMNS: int = 16

## Endungen, die Godot beim Import erkennt (Produktionsstandards, Abschnitt 6).
COLLISION_SUFFIX: str = "-colonly"
CONVEX_COLLISION_SUFFIX: str = "-convcolonly"
SKIP_IMPORT_SUFFIX: str = "-noimp"

## Godot-Importeinstellungen, die jedes Modell bekommt (siehe write_import_settings).
POST_IMPORT_SCRIPT: str = "res://tools/import/model_import.gd"

_swatch_cache: dict[str, int] = {}


# ---------------------------------------------------------------------------------------------- Szene

def new_scene() -> None:
    """Leert die Szene und stellt das metrische System mit Massstab 1,0 ein (1 Blender-Einheit = 1 m)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    units = bpy.context.scene.unit_settings
    units.system = "METRIC"
    units.scale_length = 1.0
    units.length_unit = "METERS"


# ---------------------------------------------------------------------------------------------- Palette

def swatch_index(name: str) -> int:
    """Nummer eines Farbfeldes aus data/art/palette.tres (Zeile × 16 + Spalte)."""
    if not _swatch_cache:
        _swatch_cache.update(_read_palette())
    if name not in _swatch_cache:
        raise ValueError(f"Farbfeld «{name}» gibt es nicht in {PALETTE_DATA.name}")
    return _swatch_cache[name]


def swatch_uv(name: str) -> tuple[float, float]:
    """UV-Mitte eines Farbfeldes in Blender-Koordinaten (V zählt von unten, der glTF-Export dreht es um)."""
    index = swatch_index(name)
    column = index % PALETTE_COLUMNS
    row = index // PALETTE_COLUMNS
    u = (column + 0.5) / PALETTE_COLUMNS
    v = 1.0 - (row + 0.5) / PALETTE_COLUMNS
    return u, v


def palette_material() -> bpy.types.Material:
    """Das eine gemeinsame Material. In Blender zeigt es das Palettenbild, damit man die Farben sieht."""
    material = bpy.data.materials.get(PALETTE_MATERIAL_NAME)
    if material is not None:
        return material
    material = bpy.data.materials.new(PALETTE_MATERIAL_NAME)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    image_node = nodes.new("ShaderNodeTexImage")
    image_node.image = bpy.data.images.load(str(PALETTE_IMAGE), check_existing=True)
    image_node.interpolation = "Closest"
    material.node_tree.links.new(image_node.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = 0.9
    return material


def set_swatch(obj: bpy.types.Object, name: str, faces: list[int] | None = None) -> None:
    """Färbt ein Objekt (oder nur die Flächen «faces») mit einem Farbfeld: alle UVs auf die Feldmitte."""
    mesh = obj.data
    if PALETTE_MATERIAL_NAME not in [m.name for m in mesh.materials if m is not None]:
        mesh.materials.append(palette_material())
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="UVMap")
    uv_layer = mesh.uv_layers.active.data
    u, v = swatch_uv(name)
    selected = set(faces) if faces is not None else None
    for polygon in mesh.polygons:
        if selected is not None and polygon.index not in selected:
            continue
        for loop_index in polygon.loop_indices:
            uv_layer[loop_index].uv = (u, v)


def _read_palette() -> dict[str, int]:
    text = PALETTE_DATA.read_text(encoding="utf-8")
    rows: dict[str, list[str]] = {}
    for block in re.finditer(r'\[sub_resource [^\]]*id="([^"]+)"\](.*?)(?=\n\[|\Z)', text, re.S):
        names = re.search(r"names = Array\[StringName\]\(\[(.*?)\]\)", block.group(2))
        if names:
            rows[block.group(1)] = re.findall(r'&"([^"]+)"', names.group(1))
    order = re.search(r"rows = Array\[[^\]]*\]\(\[(.*?)\]\)", text, re.S)
    if order is None:
        raise ValueError(f"{PALETTE_DATA.name}: Liste «rows» nicht gefunden")
    result: dict[str, int] = {}
    for row_index, row_id in enumerate(re.findall(r'SubResource\("([^"]+)"\)', order.group(1))):
        for column, name in enumerate(rows[row_id]):
            result[name] = row_index * PALETTE_COLUMNS + column
    return result


# ---------------------------------------------------------------------------------------------- Formen

def add_box(name: str, size: tuple[float, float, float], location: tuple[float, float, float] = (0, 0, 0),
            swatch: str | None = None) -> bpy.types.Object:
    """Quader mit Grösse (x, y, z) in Metern; «location» ist die Mitte der Unterseite."""
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(location[0], location[1], location[2] + size[2] / 2))
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    apply_transform(obj)
    if swatch is not None:
        set_swatch(obj, swatch)
    return obj


def add_cylinder(name: str, radius: float, height: float, location: tuple[float, float, float] = (0, 0, 0),
                 vertices: int = 12, swatch: str | None = None) -> bpy.types.Object:
    """Stehender Zylinder; «location» ist die Mitte der Unterseite."""
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=height,
                                        location=(location[0], location[1], location[2] + height / 2))
    obj = bpy.context.active_object
    obj.name = name
    if swatch is not None:
        set_swatch(obj, swatch)
    return obj


def add_sphere(name: str, radius: float, location: tuple[float, float, float], segments: int = 12,
               swatch: str | None = None) -> bpy.types.Object:
    """Kugel um den Mittelpunkt «location»."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=max(4, segments // 2), radius=radius,
                                         location=location)
    obj = bpy.context.active_object
    obj.name = name
    if swatch is not None:
        set_swatch(obj, swatch)
    return obj


def add_collision_box(name: str, size: tuple[float, float, float],
                      location: tuple[float, float, float] = (0, 0, 0)) -> bpy.types.Object:
    """Unsichtbare Kollisionsbox (Godot erzeugt daraus eine BoxShape-Kollision und entfernt das Mesh)."""
    obj = add_box(name + COLLISION_SUFFIX, size, location)
    obj.display_type = "WIRE"
    return obj


def apply_transform(obj: bpy.types.Object) -> None:
    """Übernimmt Grösse und Drehung ins Mesh, damit der Export keine verzerrten Objekte enthält."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def triangle_count() -> int:
    """Dreiecke aller sichtbaren Meshes (ohne Kollision und Hilfsobjekte) – zum Vergleich mit dem Budget."""
    total = 0
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH" or _is_helper(obj.name):
            continue
        mesh = bmesh.new()
        mesh.from_mesh(obj.data)
        total += sum(len(face.verts) - 2 for face in mesh.faces)
        mesh.free()
    return total


def _is_helper(name: str) -> bool:
    return name.endswith((COLLISION_SUFFIX, CONVEX_COLLISION_SUFFIX, SKIP_IMPORT_SUFFIX))


# ---------------------------------------------------------------------------------------------- Export

def export_model(name: str, area: str, has_shape_keys: bool = False, lods: bool = True) -> Path:
    """Speichert assets/models/source/<name>.blend und exportiert assets/models/<area>/<name>.glb.

    Gibt den Pfad der .glb-Datei zurück. Beim ersten Export entsteht auch die Godot-Importdatei (.glb.import),
    die das gemeinsame Palettenmaterial einsetzt.
    lods: Godot soll beim Import einfachere Stufen rechnen (bei Blattkarten aus: dort entstehen Löcher).
    has_shape_keys: Formen (Blend Shapes) mitnehmen; Blender kann dann keine Modifikatoren anwenden.
    """
    if not re.fullmatch(r"[a-z0-9]+(_[a-z0-9]+)*", name):
        raise ValueError(f"Modellname «{name}»: nur Kleinbuchstaben, Ziffern und Unterstriche")
    SOURCE_DIR.mkdir(parents=True, exist_ok=True)
    target_dir = MODELS_DIR / area
    target_dir.mkdir(parents=True, exist_ok=True)
    glb_path = target_dir / f"{name}.glb"

    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE_DIR / f"{name}.blend"), compress=True)
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        export_yup=True,
        export_apply=not has_shape_keys,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_image_format="NONE",
        export_vertex_color="ACTIVE",
        export_cameras=False,
        export_lights=False,
        export_extras=True,  # Sichtweiten der Fernstufen (impostor.py)
    )
    write_import_settings(glb_path, lods)
    print(f"[model_export] {glb_path.relative_to(REPO_ROOT).as_posix()}: {triangle_count()} Dreiecke")
    return glb_path


def write_import_settings(glb_path: Path, lods: bool = True) -> None:
    """Legt die Godot-Importdatei an, falls sie fehlt. Godot ergänzt beim nächsten Import den Rest selbst.

    Das Nachbearbeitungsskript setzt das gemeinsame Palettenmaterial ein (Material mit Namen «palette»).
    """
    import_path = glb_path.with_name(glb_path.name + ".import")
    if import_path.exists():
        return
    import_path.write_text(
        "[remap]\n\n"
        'importer="scene"\n'
        'importer_version=1\n'
        'type="PackedScene"\n\n'
        "[params]\n\n"
        f'import_script/path="{POST_IMPORT_SCRIPT}"\n'
        + ("" if lods else "meshes/generate_lods=false\n"),
        encoding="utf-8",
        newline="\n",
    )
