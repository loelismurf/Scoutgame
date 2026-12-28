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


# --- Beschädigte Dateien -----------------------------------------------------------------------

func _damage(relative: String) -> void:
	var file := FileAccess.open(_store.path(relative), FileAccess.WRITE)
	file.store_string('{"v": 9, "halb')
	file.close()


func test_damaged_file_falls_back_to_the_previous_version() -> void:
	_store.write_json("world.json", {"v": 1})
	_store.write_json("world.json", {"v": 2})
	_damage("world.json")
	assert_eq(int(_store.read_json("world.json").get("v", 0)), 1, "die Version vor dem letzten Speichern")
	assert_push_error("beschädigt")
	assert_true(_store.recovered.has("world.json"))
	assert_eq(DirAccess.get_files_at(_store.path(SaveStore.DAMAGED_DIR)).size(), 1, "die beschädigte Datei ist aufgehoben")
	# Neu schreiben darf die heile Kopie nicht durch die beschädigte Datei ersetzen.
	_store.write_json("world.json", {"v": 3})
	_damage("world.json")
	assert_eq(int(_store.read_json("world.json").get("v", 0)), 1)
	assert_push_error("beschädigt")


func test_new_file_has_a_copy_at_once() -> void:
	_store.write_json("world.json", {"v": 1})
	_damage("world.json")
	assert_eq(int(_store.read_json("world.json").get("v", 0)), 1)
	assert_push_error("beschädigt")


func test_damaged_file_falls_back_to_the_newest_backup() -> void:
	_store.write_json("accounts.json", {"v": 1})
	_store.write_json("world.json", {})
	_store.make_daily_backup("2026-12-01", 7)
	_store.write_json("accounts.json", {"v": 2})
	_store.make_daily_backup("2026-12-02", 7)
	_damage("accounts.json")
	_damage("accounts.json.bak")
	assert_eq(int(_store.read_json("accounts.json").get("v", 0)), 2)
	assert_push_error("beschädigt")


func test_damaged_file_without_copy_is_reported_as_lost() -> void:
	_damage("world.json")
	assert_eq(_store.read_json("world.json"), {})
	assert_push_error("beschädigt")
	assert_true(_store.lost.has("world.json"))
	assert_true(FileAccess.file_exists(_store.path("world.json")), "bleibt liegen")


func test_archive_gives_only_entries_since_a_time() -> void:
	for stamp: String in ["2026-12-19T10-00-00_1", "2026-12-19T10-01-00_2", "2026-12-19T10-02-00_3"]:
		_store.append_journal({"tx": stamp})
		_store.archive_journal(stamp)
	assert_eq(_store.read_archive("2026-12-19T10:01:00").size(), 2)
	assert_eq(_store.read_archive("").size(), 3)


# --- Sicherung zurückspielen --------------------------------------------------------------------

func _write_all(version: int) -> void:
	for relative: String in ["world.json", "accounts.json", "moderation.json", "players/a.json", "departments/d.json"]:
		_store.write_json(relative, {"v": version})


func test_backup_contains_every_file() -> void:
	_write_all(1)
	_store.make_daily_backup("2026-12-01", 7)
	for relative: String in ["world.json", "accounts.json", "moderation.json", "players/a.json", "departments/d.json"]:
		assert_true(FileAccess.file_exists(_store.path("backups/2026-12-01").path_join(relative)), relative)


func test_backup_never_copies_a_damaged_file() -> void:
	_write_all(1)
	_write_all(2)
	_damage("players/a.json")
	_store.make_daily_backup("2026-12-01", 7)
	var copy: Variant = SaveStore.parse_dictionary(
		FileAccess.get_file_as_string(_store.path("backups/2026-12-01/players/a.json")))
	assert_eq(int(copy["v"]), 1, "die heile Vorversion statt der beschädigten Datei")


func test_restore_brings_back_the_day_and_keeps_todays_state() -> void:
	_write_all(1)
	_store.make_daily_backup("2026-12-01", 7)
	_write_all(2)
	_store.write_json("players/neu.json", {"v": 2})
	_store.append_journal({"tx": "spaeter"})
	assert_eq(_store.restore_backup("2026-12-01"), "")
	for relative: String in ["world.json", "players/a.json", "departments/d.json"]:
		assert_eq(int(_store.read_json(relative)["v"]), 1, relative)
	assert_eq(int(_store.read_json("accounts.json")["v"]), 2, "neuere Konten bleiben, sonst wären sie ausgesperrt")
	assert_eq(_store.read_journal().size(), 0, "spätere Buchungen gelten nicht mehr")
	assert_false(_store.has_file("players/neu.json"))
	var aside: String = _store.path(SaveStore.BEFORE_RESTORE_DIR)
	aside = aside.path_join(DirAccess.get_directories_at(aside)[0])
	assert_true(FileAccess.file_exists(aside.path_join("players/neu.json")), "der heutige Stand ist aufgehoben")
	assert_true(FileAccess.file_exists(aside.path_join("journal/current.jsonl")))


func test_restore_replaces_damaged_accounts() -> void:
	_write_all(1)
	_store.make_daily_backup("2026-12-01", 7)
	_damage("accounts.json")
	assert_eq(_store.restore_backup("2026-12-01"), "")
	assert_eq(int(_store.read_json("accounts.json")["v"]), 1)


func test_restore_of_an_old_backup_keeps_departments() -> void:
	_write_all(2)
	DirAccess.make_dir_recursive_absolute(_store.path("backups/2026-11-01"))
	DirAccess.copy_absolute(_store.path("world.json"), _store.path("backups/2026-11-01/world.json"))
	assert_eq(_store.restore_backup("2026-11-01"), "")
	assert_eq(int(_store.read_json("departments/d.json")["v"]), 2, "fehlten in alten Sicherungen")


func test_restore_of_an_unknown_day_changes_nothing() -> void:
	_write_all(1)
	assert_ne(_store.restore_backup("2020-01-01"), "")
	assert_eq(int(_store.read_json("world.json")["v"]), 1)


func test_running_game_is_noticed() -> void:
	assert_false(_store.is_running(120.0))
	_store.mark_running()
	assert_true(_store.is_running(120.0))
	_store.clear_running()
	assert_false(_store.is_running(120.0))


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
	quest_log.load_from_dict({"completed": ["main_1_5"]})  # zuerst muss man Feuer machen können
	quest_log.accept(GameData.get_quest("side_feuerholz"))
	var copy := QuestLog.new()
	copy.load_from_dict(JSON.parse_string(JSON.stringify(quest_log.to_dict())))
	assert_true(copy.is_active("side_feuerholz"))
	assert_eq(copy.get_step("side_feuerholz"), 0)
	copy.load_from_dict({"active": {"gibts_nicht": {"step": 0}}, "completed": ["side_feuerholz"]})
	assert_false(copy.is_active("gibts_nicht"), "unbekannte Quest übersprungen")
	assert_true(copy.is_completed("side_feuerholz"))
