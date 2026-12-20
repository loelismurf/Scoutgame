# Nachbearbeitung beim Import eines Blender-Modells (.glb), nur im Editor.
# Die Blender-Skripte (tools/blender/lib/model_export.py) tragen dieses Skript in die Importdatei ein.
#
# Aufgabe: Jede Fläche mit dem Material «palette» bekommt das gemeinsame Palettenmaterial des Spiels
# (assets/materials/palette.tres). Die Farbe kommt dann aus den UVs des Modells (Produktionsstandards,
# Abschnitt 4) – alle Modelle teilen sich ein Material.
@tool
extends EditorScenePostImport

const PALETTE_MATERIAL_NAME: String = "palette"
const PALETTE_MATERIAL: Material = preload("res://assets/materials/palette.tres")


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		_use_palette_material((node as MeshInstance3D).mesh)
	return scene


func _use_palette_material(mesh: Mesh) -> void:
	if mesh == null:
		return
	for surface: int in mesh.get_surface_count():
		var material: Material = mesh.surface_get_material(surface)
		if material != null and material.resource_name == PALETTE_MATERIAL_NAME:
			mesh.surface_set_material(surface, PALETTE_MATERIAL)
