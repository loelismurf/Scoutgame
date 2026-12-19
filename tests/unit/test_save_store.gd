# Tests für den Dateizugriff des Spielstands (scripts/save/save_store.gd), die Migrationen und das
# Umwandeln von Rucksack/Quests in speicherbare Daten.
extends GutTest

const ROOT: String = "user://test_saves/store"

var _store: SaveStore


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	_store = SaveStore.new(ROOT)


func after_all() -> void:
	SaveStore.delete_recursive(ROOT)


func test_write_and_read_json() -> void:
	assert_true(_store.write_json("players/a.json", {"x": 1, "name": "Holz"}))
	var data: Dictionary = _store.read_json("players/a.json")
	assert_eq(int(data["x"]), 1)
	assert_false(FileAccess.file_exists(_store.path("players/a.json.tmp")), "keine .tmp-Datei übrig")


func test_overwrite_keeps_newest() -> void:
	_store.write_json("world.json", {"v": 1})
	_store.write_json("world.json", {"v": 2})
	assert_eq(int(_store.read_json("world.json")["v"]), 2)


func test_missing_file_gives_empty() -> void:
	assert_eq(_store.read_json("gibts_nicht.json"), {})


func test_complete_tmp_is_used_when_main_file_missing() -> void:
	# Absturz zwischen «alte Datei entfernt» und «.tmp umbenannt» (kann unter Windows passieren).
	var file := FileAccess.open(_store.path("world.json.tmp"), FileAccess.WRITE)
	file.store_string('{"v": 3}')
	file.close()
	assert_eq(int(_store.read_json("world.json")["v"]), 3)


func test_partial_tmp_is_ignored_when_main_file_exists() -> void:
	_store.write_json("world.json", {"v": 1})
	var file := FileAccess.open(_store.path("world.json.tmp"), FileAccess.WRITE)
	file.store_string('{"v": 2, "kaput')
	file.close()
	assert_eq(int(_store.read_json("world.json")["v"]), 1, "Hauptdatei gilt")


func test_corrupt_file_gives_empty() -> void:
	var file := FileAccess.open(_store.path("world.json"), FileAccess.WRITE)
	file.store_string("das ist kein JSON")
	file.close()
	assert_eq(_store.read_json("world.json"), {})
	assert_push_error("beschädigt")


func test_journal_append_read_and_archive() -> void:
	_store.append_journal({"tx": "a"})
	_store.append_journal({"tx": "b"})
	var entries: Array[Dictionary] = _store.read_journal()
	assert_eq(entries.size(), 2)
	assert_eq(entries[1]["tx"], "b", "Reihenfolge bleibt")
	_store.archive_journal("2026-12-19T10-00-00")
	assert_eq(_store.read_journal().size(), 0, "nach dem Archivieren leer")
	assert_eq(DirAccess.get_files_at(_store.path(SaveStore.JOURNAL_ARCHIVE_DIR)).size(), 1)


func test_half_written_journal_line_is_skipped() -> void:
	_store.append_journal({"tx": "a"})
	var file := FileAccess.open(_store.path(SaveStore.JOURNAL_FILE), FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string('{"tx": "b", "players": {')  # Absturz mitten in der Zeile
	file.close()
	var entries: Array[Dictionary] = _store.read_journal()
	assert_eq(entries.size(), 1)
	assert_eq(entries[0]["tx"], "a")


func test_daily_backups_are_limited() -> void:
	_store.write_json("world.json", {"v": 1})
	for day: String in ["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-04"]:
		_store.make_daily_backup(day, 3)
	assert_eq(_store.list_backups(), PackedStringArray(["2026-12-02", "2026-12-03", "2026-12-04"]))
	assert_true(FileAccess.file_exists(_store.path("backups/2026-12-04/world.json")))


func test_migration_rejects_newer_versions() -> void:
	assert_true(SaveMigrations.is_too_new({"save_version": SaveStore.SAVE_VERSION + 1}))
	assert_eq(SaveMigrations.migrate({"save_version": SaveStore.SAVE_VERSION + 1}), {})
	var old: Dictionary = SaveMigrations.migrate({"buildings": []})  # ohne Versionsangabe = Version 1
	assert_eq(int(old["save_version"]), SaveStore.SAVE_VERSION)


func test_inventory_round_trip() -> void:
	var inventory := Inventory.new(10)
	inventory.add("holz", 120)  # zwei Stapel
	inventory.add("seil", 2)
	var copy := Inventory.new(10)
	copy.load_from_dict(JSON.parse_string(JSON.stringify(inventory.to_dict())))
	assert_eq(copy.count("holz"), 120)
	assert_eq(copy.count("seil"), 2)
	assert_eq(copy.get_slots(), inventory.get_slots())


func test_inventory_keeps_unknown_items() -> void:
	var inventory := Inventory.new(5)
	inventory.load_from_dict({"slots": [{"id": "alter_gegenstand", "count": 3}, {}]})
	assert_eq(inventory.count("alter_gegenstand"), 3, "nichts geht verloren")


func test_quest_log_round_trip() -> void:
	var quest_log := QuestLog.new()
	quest_log.accept(GameData.get_quest("side_feuerholz"))
	var copy := QuestLog.new()
	copy.load_from_dict(JSON.parse_string(JSON.stringify(quest_log.to_dict())))
	assert_true(copy.is_active("side_feuerholz"))
	assert_eq(copy.get_step("side_feuerholz"), 0)
	copy.load_from_dict({"active": {"gibts_nicht": {"step": 0}}, "completed": ["side_feuerholz"]})
	assert_false(copy.is_active("gibts_nicht"), "unbekannte Quest übersprungen")
	assert_true(copy.is_completed("side_feuerholz"))
