# Kette Blender → .glb → Godot (documentation/grafik/modelle-erstellen.md).
# Die Referenzfigur (tools/blender/reference/make_ref_figure_170.py) prüft Massstab, Pivot, Achsen,
# Palettenmaterial und Kollision. Für alle anderen Modelle wird geprüft, dass der Import richtig eingestellt ist.
#
# Neue .glb-Dateien muss Godot zuerst importieren (Editor öffnen oder «godot --headless --path . --import»).
extends GutTest

const MODELS_DIR: String = "res://assets/models/"
const REFERENCE_FIGURE: String = "res://assets/models/reference/ref_figure_170.glb"
const PALETTE_MATERIAL: Material = preload("res://assets/materials/palette.tres")
const FIGURE_HEIGHT: float = 1.70
const TOLERANCE: float = 0.01


func test_reference_figure_has_game_scale_and_pivot() -> void:
	var figure: Node3D = _instantiate(REFERENCE_FIGURE)
	var bounds: AABB = ArtStandards.mesh_bounds(figure)
	assert_almost_eq(bounds.position.y, 0.0, TOLERANCE, "steht auf dem Boden (Pivot unten)")
	assert_almost_eq(bounds.end.y, FIGURE_HEIGHT, TOLERANCE, "1 Blender-Einheit = 1 m")
	assert_almost_eq(bounds.get_center().x, 0.0, TOLERANCE, "Pivot in der Mitte (x)")
	figure.free()


func test_reference_figure_faces_minus_z() -> void:
	var figure: Node3D = _instantiate(REFERENCE_FIGURE)
	var nose: MeshInstance3D = figure.find_child("nose", true, false) as MeshInstance3D
	assert_not_null(nose, "Nase vorhanden")
	if nose != null:
		var nose_box: AABB = nose.transform * nose.mesh.get_aabb()
		assert_lt(nose_box.get_center().z, -0.1, "Vorderseite zeigt in Godot nach −Z")
	figure.free()


func test_reference_figure_has_invisible_collision() -> void:
	var figure: Node3D = _instantiate(REFERENCE_FIGURE)
	var shapes: Array[Node] = figure.find_children("*", "CollisionShape3D", true, false)
	assert_eq(shapes.size(), 1, "Kollisionsbox aus dem Objekt «body-colonly»")
	assert_lt(ArtStandards.triangle_count(figure), 500, "Kollisionsbox ist kein sichtbares Mesh")
	figure.free()


func test_models_use_the_shared_palette_material() -> void:
	var models: PackedStringArray = ArtStandards.model_files(MODELS_DIR)
	assert_true(models.has(REFERENCE_FIGURE), "Referenzfigur ist importiert")
	for path: String in models:
		var model: Node3D = _instantiate(path)
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (node as MeshInstance3D).mesh
			for surface: int in mesh.get_surface_count():
				var material: Material = mesh.surface_get_material(surface)
				var unreplaced: bool = material != PALETTE_MATERIAL and material != null \
						and material.resource_name == "palette"
				assert_false(unreplaced, "%s/%s: Palettenmaterial nicht ersetzt (Importskript fehlt in .import)"
						% [path.get_file(), node.name])
		model.free()


func _instantiate(path: String) -> Node3D:
	return (load(path) as PackedScene).instantiate() as Node3D
