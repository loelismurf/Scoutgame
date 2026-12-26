# Zweite Kopie der Spielstände auf einem anderen Gerät (BackupMirror).
extends GutTest

const ROOT: String = "user://test_saves/mirror_source"
const TARGET: String = "user://test_saves/mirror_target"

var _store: SaveStore
var _mirror: BackupMirror


func before_each() -> void:
	_clean()
	_store = SaveStore.new(ROOT)
	_store.write_json("world.json", {"v": 1})
	_store.write_json("players/a.json", {"v": 1})
	_mirror = BackupMirror.new(_store, TARGET, 30.0, 2)


func after_all() -> void:
	_clean()


func _clean() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveStore.delete_recursive(TARGET)


func _run() -> void:
	_mirror.start()
	_mirror.finish()


func _copied(relative: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TARGET.path_join(relative)))
	return data if data is Dictionary else {}


func test_copies_current_state_and_daily_backups() -> void:
	_store.make_daily_backup("2026-01-01", 7)
	_run()
	assert_eq(_mirror.last_problem, "")
	assert_eq(int(_copied("aktuell/players/a.json")["v"]), 1)
	assert_eq(int(_copied("2026-01-01/world.json")["v"]), 1)
	_store.write_json("world.json", {"v": 2})
	_run()
	assert_eq(int(_copied("aktuell/world.json")["v"]), 2, "der neue Stand ersetzt den alten")
	assert_false(DirAccess.dir_exists_absolute(TARGET + "/aktuell.alt"))


func test_only_own_old_backups_are_deleted() -> void:
	for day: String in ["2026-01-01", "2026-01-02", "2026-01-03"]:
		_store.make_daily_backup(day, 7)
	DirAccess.make_dir_recursive_absolute(TARGET + "/Ferienfotos")
	DirAccess.make_dir_recursive_absolute(TARGET + "/2020-01-01")  # Datum, aber keine Sicherung von hier
	_run()
	assert_false(DirAccess.dir_exists_absolute(TARGET + "/2026-01-01"))
	assert_true(DirAccess.dir_exists_absolute(TARGET + "/2026-01-03"))
	assert_true(DirAccess.dir_exists_absolute(TARGET + "/Ferienfotos"))
	assert_true(DirAccess.dir_exists_absolute(TARGET + "/2020-01-01"))


func test_unreachable_target_is_reported_and_harmless() -> void:
	var blocker := FileAccess.open("user://test_saves/keinordner", FileAccess.WRITE)
	blocker.store_string("x")
	blocker.close()
	_mirror = BackupMirror.new(_store, "user://test_saves/keinordner/ziel", 30.0, 2)
	_run()
	assert_engine_error("Method/function failed")
	assert_ne(_mirror.last_problem, "")
	assert_eq(int(_store.read_json("world.json")["v"]), 1)
	DirAccess.remove_absolute("user://test_saves/keinordner")


func test_restores_like_a_normal_backup() -> void:
	_run()
	_store.write_json("world.json", {"v": 9})
	SaveStore.copy_tree(TARGET + "/aktuell", ROOT + "/backups/2026-01-05")
	assert_eq(_store.restore_backup("2026-01-05"), "")
	assert_eq(int(_store.read_json("world.json")["v"]), 1)
