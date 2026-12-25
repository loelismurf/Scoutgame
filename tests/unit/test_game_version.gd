# Vergleich der Spielversionen beim Beitreten (GameVersion).
extends GutTest


func after_each() -> void:
	GameVersion.version_override = ""


func _server(version: String, content: String = "") -> Dictionary:
	return {"version": version, "content": content if not content.is_empty() else GameVersion.own()["content"]}


func test_same_game_fits() -> void:
	assert_eq(GameVersion.problem(GameVersion.from_bytes(GameVersion.to_bytes(GameVersion.own()))), "")


func test_messages_say_who_needs_an_update() -> void:
	GameVersion.version_override = "0.9.0"
	assert_string_contains(GameVersion.problem(_server("0.10.0")), "Bring dein Spiel")
	assert_string_contains(GameVersion.problem(_server("0.8.5")), "Der Server braucht")
	assert_string_contains(GameVersion.problem(_server("0.9.0", "anders")), "nicht denselben Stand")
	assert_string_contains(GameVersion.problem({}), "keine Spielversion")


func test_foreign_bytes_are_harmless() -> void:
	assert_eq(GameVersion.from_bytes("kein JSON".to_utf8_buffer()), {})
	assert_eq(GameVersion.from_bytes("[1, 2]".to_utf8_buffer()), {})
	assert_eq(GameVersion.from_bytes('{"version": 3, "content": "x"}'.to_utf8_buffer()), {})
	var huge := PackedByteArray()
	huge.resize(GameVersion.MAX_BYTES + 1)
	assert_eq(GameVersion.from_bytes(huge), {})
	assert_false(GameVersion.problem(_server("9.9\n[b]ALARM[/b]")).contains("["), "fremder Text wird bereinigt")


# Fehlt hier ein Skript, merkt das Spiel Änderungen an dessen Netzwerk-Funktionen nicht.
func test_all_network_scripts_are_listed() -> void:
	var found: Array[String] = []
	_collect("res://scripts", found)
	found.sort()
	var listed: Array[String] = GameVersion.NETWORK_SCRIPTS.duplicate()
	listed.sort()
	assert_eq(found, listed)
	for path: String in listed:
		assert_false((load(path) as Script).get_rpc_config().is_empty(), "%s: RPC-Liste lesbar" % path)


func _collect(folder: String, found: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file)
		if file.ends_with(".gd") and FileAccess.get_file_as_string(path).contains("\n@rpc("):
			found.append(path)
	for child: String in DirAccess.get_directories_at(folder):
		_collect(folder.path_join(child), found)
