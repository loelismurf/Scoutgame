# Datenprüfung aller Inhalte in data/ (Technik-Kapitel 9.9):
# eindeutige IDs, gültige Verweise, Quest-Regeln aus Konzept Kapitel 6.1.
extends GutTest


func test_every_item_has_id_and_name() -> void:
	assert_gt(GameData.get_all_items().size(), 0, "es gibt Gegenstände")
	for item: ItemData in GameData.get_all_items():
		assert_false(item.display_name.is_empty(), "%s hat einen Namen" % item.id)
		assert_eq(item.id, item.id.to_lower(), "%s: ID in Kleinbuchstaben" % item.id)


func test_ids_are_unique_and_match_file_names() -> void:
	for dir_path: String in [GameData.ITEMS_DIR, GameData.RECIPES_DIR, GameData.BUILDINGS_DIR,
			GameData.NPCS_DIR, GameData.QUESTS_DIR, GameData.GATHERING_DIR]:
		var seen: Dictionary = {}
		for path: String in GameData.list_resource_files(dir_path):
			var id: String = load(path).get("id")
			assert_false(seen.has(id), "ID %s ist eindeutig (%s)" % [id, path])
			seen[id] = true
			assert_eq(path.get_file().get_basename(), id, "Dateiname passt zur ID: %s" % path)


func test_rules_are_set() -> void:
	assert_not_null(GameData.rules)
	assert_gt(GameData.rules.backpack_slots, 0)
	assert_gt(GameData.rules.max_use_distance, 0.0)
	assert_gt(GameData.rules.max_station_distance, 0.0)
	assert_gt(GameData.rules.max_build_distance, 0.0)
