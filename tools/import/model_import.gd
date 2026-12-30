# Nachbearbeitung beim Import eines Blender-Modells (.glb), nur im Editor.
# Die Blender-Skripte (tools/blender/lib/model_export.py) tragen dieses Skript in die Importdatei ein.
#
# Aufgaben:
# 1. Materialien einsetzen: «palette» → gemeinsames Palettenmaterial (Farbe aus den UVs, Produktionsstandards,
#    Abschnitt 4), jeder andere Name → assets/materials/models/<name>.tres (Textur-Materialien, z. B. «planks»).
# 2. Sichtweiten setzen: Bäume bestehen aus einer nahen Stufe und einem Fernbild. Die Entfernung steht im
#    Modellskript (FAR_FROM) und kommt als Eigenschaft «visible_from»/«visible_to» des Objekts mit.
# 3. Färbbare Teile: Objekte mit der Eigenschaft «swatch» (Name eines Farbfeldes) werden zu PaletteMesh, damit
#    das Spiel ihre Farbe ändern kann (Halstuch der Figuren).
# 4. Eckpunktfarben von linear (glTF) nach sRGB umrechnen: Der Compatibility-Renderer rechnet in sRGB und würde gemalte
#    Teile sonst fast schwarz zeigen. Die Materialien haben dafür «vertex_color_is_srgb».
#
# Nach einer Änderung hier muss Godot alle Modelle neu importieren. Das passiert nur, wenn sich die .import-Dateien
# ändern, zum Beispiel weil dieses Skript einen neuen Namen bekommt.
@tool
extends EditorScenePostImport

const PALETTE_MATERIAL_NAME: String = "palette"
const PALETTE_MATERIAL: Material = preload("res://assets/materials/palette.tres")
const PALETTE_MESH_SCRIPT: Script = preload("res://scripts/world/palette_mesh.gd")
const SURFACE_SHADER: Shader = preload("res://assets/materials/surface.gdshader")
const CLOTHES_SHADER: Shader = preload("res://assets/materials/player_clothes.gdshader")
const SCARF_SHADER: Shader = preload("res://assets/materials/player_scarf.gdshader")
const SKIN_SHADER: Shader = preload("res://assets/materials/human_skin.gdshader")
const BROWS_SHADER: Shader = preload("res://assets/materials/human_brows.gdshader")
const WEAR_SHADER: Shader = preload("res://assets/materials/human_wear.gdshader")
const HAIR_SHADER: Shader = preload("res://assets/materials/human_hair.gdshader")
const BEARD_SHADER: Shader = preload("res://assets/materials/human_beard.gdshader")
const STRANDS_SHADER: Shader = preload("res://assets/materials/human_strands.gdshader")
const MODEL_MATERIALS_DIR: String = "res://assets/materials/models/"


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		_use_game_materials(instance.mesh)
		_store_colors_as_srgb(instance.mesh as ArrayMesh)
		_set_visibility_range(instance)
		_make_paintable(instance)
	return scene


func _use_game_materials(mesh: Mesh) -> void:
	if mesh == null:
		return
	for surface: int in mesh.get_surface_count():
		var material: Material = mesh.surface_get_material(surface)
		if material == null:
			continue
		if material.resource_name == PALETTE_MATERIAL_NAME:
			mesh.surface_set_material(surface, PALETTE_MATERIAL)
			continue
		var path: String = MODEL_MATERIALS_DIR + material.resource_name + ".tres"
		if ResourceLoader.exists(path):
			mesh.surface_set_material(surface, load(path) as Material)
		else:
			push_error("%s: Material «%s» fehlt (%s)" % [get_source_file(), material.resource_name, path])


# Nur für Materialien, die sRGB erwarten (auch surface, player_clothes, player_scarf, human_skin, human_brows, human_wear, human_hair, human_strands und human_beard). Die anderen eigenen Shader (Laub, Boden) brauchen die Werte unverändert.
# Mehrere Objekte können dasselbe Netz benutzen, darum merkt sich das Netz, dass es schon umgerechnet ist.
# «_surfaces» enthält die fertigen Daten samt Detailstufen. add_surface_from_arrays würde die Detailstufen verlieren.
func _store_colors_as_srgb(mesh: ArrayMesh) -> void:
	if mesh == null or mesh.has_meta(&"srgb_colors"):
		return
	mesh.set_meta(&"srgb_colors", true)
	var surfaces: Array = mesh.get(&"_surfaces")
	for index: int in surfaces.size():
		var surface: Dictionary = surfaces[index]
		var format: int = surface["format"]
		if not _wants_srgb(mesh.surface_get_material(index)) or not format & Mesh.ARRAY_FORMAT_COLOR:
			continue
		var count: int = surface["vertex_count"]
		var stride: int = RenderingServer.mesh_surface_get_format_attribute_stride(format, count)
		var offset: int = RenderingServer.mesh_surface_get_format_offset(format, count, Mesh.ARRAY_COLOR)
		var data: PackedByteArray = surface["attribute_data"]
		for vertex: int in count:
			var at: int = offset + vertex * stride
			for channel: int in 3:
				data[at + channel] = _to_srgb(data[at + channel])
		surface["attribute_data"] = data
	mesh.set(&"_surfaces", surfaces)


static func _wants_srgb(material: Material) -> bool:
	if material is BaseMaterial3D:
		return (material as BaseMaterial3D).vertex_color_is_srgb
	return material is ShaderMaterial and (material as ShaderMaterial).shader in [SURFACE_SHADER, CLOTHES_SHADER, SCARF_SHADER, SKIN_SHADER, BROWS_SHADER, WEAR_SHADER, HAIR_SHADER, BEARD_SHADER, STRANDS_SHADER]


static func _to_srgb(value: int) -> int:
	return roundi(Color(value / 255.0, 0, 0).linear_to_srgb().r * 255.0)


func _set_visibility_range(instance: MeshInstance3D) -> void:
	var extras: Dictionary = instance.get_meta(&"extras", {})
	instance.visibility_range_begin = float(extras.get("visible_from", 0.0))
	instance.visibility_range_end = float(extras.get("visible_to", 0.0))


func _make_paintable(instance: MeshInstance3D) -> void:
	var extras: Dictionary = instance.get_meta(&"extras", {})
	if extras.has("swatch"):
		instance.set_script(PALETTE_MESH_SCRIPT)
		instance.set(&"swatch", StringName(extras["swatch"]))
