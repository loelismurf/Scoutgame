# Produktionsstandards (documentation/architecture/produktionsstandards.md) für alle Modelle und Bausatz-Teile.
# Budgets: data/art/polygon_budgets.tres. Messwerkzeuge: scripts/utils/art_standards.gd.
extends GutTest

const KITS_DIR: String = "res://scenes/buildings/kits/"
const MODELS_DIR: String = "res://assets/models/"
## Tore drehen sich um die Angel: Pivot links statt in der Mitte (Abschnitt 1).
const HINGED_PARTS: PackedStringArray = ["gate", "kit_holz_door"]

var _budgets: PolygonBudgets


func before_all() -> void:
	_budgets = load(PolygonBudgets.MAIN_PATH) as PolygonBudgets


func test_budget_lookup_uses_longest_prefix() -> void:
	assert_eq(_budgets.budget_for(KITS_DIR + "kit_holz/kit_holz_wall_2m.tscn"), 2000, "Bausatz-Teil")
	assert_eq(_budgets.budget_for("res://scenes/buildings/sitzbank.tscn"), 30000, "ganzes Gebäude")
	assert_eq(_budgets.budget_for("res://scenes/ui/hud.tscn"), -1, "Oberfläche hat kein Budget")
	assert_eq(_budgets.budget_for(MODELS_DIR + "vegetation/tree_birch.glb"), 8000, "Baum aus Blender")
	assert_eq(_budgets.budget_for(MODELS_DIR + "vegetation/fern.glb"), 1500, "Pflanze aus Blender")
	assert_eq(_budgets.budget_for(MODELS_DIR + "characters/npc_gisler.glb"), 16000, "NPC aus Blender")


func test_all_models_stay_within_triangle_budget() -> void:
	var checked: int = 0
	for path: String in ArtStandards.scene_files("res://scenes/") + _model_files():
		var budget: int = _budgets.budget_for(path)
		if budget < 0:
			continue
		var node: Node3D = _instantiate(path)
		var triangles: int = ArtStandards.triangle_count(node)
		assert_lte(triangles, budget, "%s: %d Dreiecke, Budget %d" % [path, triangles, budget])
		node.free()
		checked += 1
	assert_gt(checked, 20, "Budgets prüfen Bausatz und Weltobjekte")


func test_kit_parts_follow_the_standards() -> void:
	var parts: PackedStringArray = ArtStandards.scene_files(KITS_DIR)
	assert_gt(parts.size(), 20, "Bausätze vorhanden")
	for path: String in parts:
		var kit: String = path.get_base_dir().get_file()
		var file: String = path.get_file()
		assert_true(ArtStandards.is_valid_file_name(file), "%s: Dateiname klein mit Unterstrich" % file)
		assert_true(file.begins_with(kit + "_"), "%s: beginnt mit dem Bausatz-Namen %s" % [file, kit])
		var part: Node3D = _instantiate(path)
		var problems: PackedStringArray = ArtStandards.material_problems(part)
		assert_eq(problems.size(), 0, "%s: %s" % [file, ", ".join(problems)])
		_assert_pivot(part, file)
		part.free()


func test_demo_hut_is_built_from_kit_parts_only() -> void:
	var hut: Node3D = _instantiate("res://scenes/buildings/kit_demo_hut.tscn")
	assert_eq(ArtStandards.material_problems(hut).size(), 0, "nur gemeinsame Materialien")
	for child: Node in hut.get_children():
		assert_string_starts_with(child.scene_file_path, KITS_DIR, "%s ist ein Bausatz-Teil" % child.name)
	var bounds: AABB = ArtStandards.mesh_bounds(hut)
	assert_almost_eq(bounds.position.y, 0.0, 0.01, "steht auf dem Boden")
	assert_almost_eq(bounds.end.y, 4.53, 0.05, "First mit Abdeckung")
	hut.free()


func test_scene_and_model_file_names() -> void:
	for path: String in ArtStandards.scene_files("res://scenes/") + _model_files():
		assert_true(ArtStandards.is_valid_file_name(path.get_file()), "%s: Dateiname klein mit Unterstrich" % path)


func _assert_pivot(part: Node3D, file: String) -> void:
	var bounds: AABB = ArtStandards.mesh_bounds(part)
	var tolerance: float = _budgets.pivot_tolerance
	assert_almost_eq(bounds.position.y, 0.0, tolerance, "%s: Pivot unten" % file)
	var hinged: bool = false
	for marker: String in HINGED_PARTS:
		hinged = hinged or file.contains(marker)
	if hinged:
		assert_almost_eq(bounds.position.x, 0.0, tolerance, "%s: Pivot an der Angel" % file)
	else:
		assert_almost_eq(bounds.get_center().x, 0.0, tolerance, "%s: Pivot in der Mitte (x)" % file)
	assert_almost_eq(bounds.get_center().z, 0.0, tolerance, "%s: Pivot in der Mitte (z)" % file)


func _model_files() -> PackedStringArray:
	return ArtStandards.model_files(MODELS_DIR)


func _instantiate(path: String) -> Node3D:
	return (load(path) as PackedScene).instantiate() as Node3D
