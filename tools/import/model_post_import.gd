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
@tool
extends EditorScenePostImport

const PALETTE_MATERIAL_NAME: String = "palette"
const PALETTE_MATERIAL: Material = preload("res://assets/materials/palette.tres")
const PALETTE_MESH_SCRIPT: Script = preload("res://scripts/world/palette_mesh.gd")
const MODEL_MATERIALS_DIR: String = "res://assets/materials/models/"


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		_use_game_materials(instance.mesh)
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


func _set_visibility_range(instance: MeshInstance3D) -> void:
	var extras: Dictionary = instance.get_meta(&"extras", {})
	instance.visibility_range_begin = float(extras.get("visible_from", 0.0))
	instance.visibility_range_end = float(extras.get("visible_to", 0.0))


func _make_paintable(instance: MeshInstance3D) -> void:
	var extras: Dictionary = instance.get_meta(&"extras", {})
	if extras.has("swatch"):
		instance.set_script(PALETTE_MESH_SCRIPT)
		instance.set(&"swatch", StringName(extras["swatch"]))
