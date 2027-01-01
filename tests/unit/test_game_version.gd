# Vergleich der Spielversionen beim Beitreten (GameVersion).
extends GutTest


func after_each() -> void:
	GameVersion.test_own = {}
	GameVersion.test_details = {}


func _server(version: String, content: String = "") -> Dictionary:
	return {"version": version, "content": content if not content.is_empty() else GameVersion.own()["content"]}


func test_same_game_fits() -> void:
	assert_eq(GameVersion.problem(GameVersion.from_bytes(GameVersion.to_bytes(GameVersion.own()))), "")


# Dieses Programm gibt sich als Version 0.9.0 mit eigenem Stand aus.
func _pretend_other_state() -> void:
	GameVersion.test_own = {"version": "0.9.0", "content": "hier"}


# Einzelheiten eines Servers, der more zusätzlich kennt und dem missing fehlt.
func _server_details(more: Array = [], missing: int = 0) -> Dictionary:
	var result: Dictionary = GameVersion.details().duplicate(true)
	result["ids"] = (result["ids"] as Array).slice(missing) + more
	return result


# Eine neue Funktion in einem bestehenden Skript verschiebt die Nummern der folgenden.
func _without_one_client_function() -> Array:
	var result: Array = (GameVersion.details()["functions"] as Array).duplicate()
	for function: String in result:
		if function.contains("/client.gd:"):
			result.erase(function)
			break
	return result


func test_messages_say_who_needs_an_update() -> void:
	_pretend_other_state()
	assert_string_contains(GameVersion.problem(_server("0.10.0", "anders")), "Bring dein Spiel")
	assert_string_contains(GameVersion.problem(_server("0.8.5", "anders")), "Der Server braucht")
	assert_string_contains(GameVersion.problem(_server("0.9.0", "anders")), "nicht denselben Stand")
	assert_string_contains(GameVersion.problem({}), "keine Spielversion")


func test_version_number_alone_does_not_matter() -> void:
	var content: String = GameVersion.own()["content"]
	GameVersion.test_own = {"version": "0.9.0", "content": content}
	for version: String in ["0.8.0", "0.10.0"]:
		assert_eq(GameVersion.problem(_server(version, content)), "", version)
		assert_false(GameVersion.needs_details(_server(version, content)), version)


# Neuer Gegenstand hier, Server noch von gestern: mitspielen, mit Hinweis.
func test_newer_game_fits_older_server() -> void:
	_pretend_other_state()
	var server: Dictionary = _server("0.8.0", "anders")
	assert_true(GameVersion.needs_details(server))
	assert_eq(GameVersion.problem(server, _server_details([], 3)), "")
	assert_string_contains(GameVersion.hint(server), "älteren Stand")


func test_older_game_is_told_what_to_do() -> void:
	_pretend_other_state()
	var server: Dictionary = _server("0.10.0", "anders")
	var details: Dictionary = _server_details(["ItemData:erfunden"])
	assert_eq(GameVersion.unknown_ids(details), ["ItemData:erfunden"] as Array[String])
	assert_string_contains(GameVersion.problem(server, details), "Bring dein Spiel")
	assert_eq(GameVersion.problem(server, _server_details()), "", "nur neue Farben, Texte oder Preise")
	assert_string_contains(GameVersion.hint(server), "neuere Version")


func test_other_network_or_ground_never_fits() -> void:
	_pretend_other_state()
	var functions: Array = GameVersion.details()["functions"]
	for change: Dictionary in [{"land": "anders"}, {"network": "anders", "functions": []}, {"network": "anders", "functions": _without_one_client_function()},
			{"network": "anders", "functions": functions + ["res://scripts/neu.gd:_x[2]"]}]:
		var details: Dictionary = _server_details()
		details.merge(change, true)
		assert_ne(GameVersion.problem(_server("0.8.0", "anders"), details), "", str(change.keys()))


# Ein ganz neues Skript hier verschiebt beim älteren Server keine Nummern.
func test_new_network_script_fits_older_server() -> void:
	var details: Dictionary = _server_details()
	_pretend_other_state()
	GameVersion.test_details = _server_details()
	GameVersion.test_details["network"] = "neuer"
	GameVersion.test_details["functions"] = details["functions"] + ["res://scripts/neu.gd:_x[2]"]
	assert_eq(GameVersion.problem(_server("0.9.0", "anders"), details), "")


# Gleiche Nummer, aber einer kennt mehr: Dann ist klar, wer den neusten Stand braucht.
func test_same_number_still_says_who_is_older() -> void:
	_pretend_other_state()
	var server: Dictionary = _server("0.9.0", "anders")
	assert_string_contains(GameVersion.problem(server, _server_details(["ItemData:neu"])), "Bring dein Spiel")
	var older: Dictionary = _server_details()
	older["network"] = "älter"
	older["functions"] = _without_one_client_function()
	assert_string_contains(GameVersion.problem(server, older), "Der Server braucht")
	older["ids"] = older["ids"] + ["ItemData:fremd"]
	assert_string_contains(GameVersion.problem(server, older), "nicht denselben Stand", "beide haben etwas Eigenes")


func test_log_names_what_differs() -> void:
	assert_eq(GameVersion.differences(GameVersion.details(), "beim Server"), PackedStringArray())
	var other: Dictionary = _server_details(["ItemData:neu\n=== Start gefälscht"], 30)
	other.merge({"network": "anders", "land": "anders", "functions": _without_one_client_function()}, true)
	var lines: PackedStringArray = GameVersion.differences(other, "beim Server")
	assert_eq(lines.size(), 4)
	assert_string_starts_with(lines[0], "Netzwerk-Funktionen nur hier (1): client.gd:")
	assert_string_contains(lines[1], "Tannental")
	assert_string_starts_with(lines[2], "Spieldaten nur hier (30): ")
	assert_string_ends_with(lines[2], " … und 10 weitere")
	assert_eq(lines[3], "Spieldaten nur beim Server (1): ItemData:neu???? Start gef?lscht")
	other["functions"] = []
	assert_string_contains(GameVersion.differences(other, "beim Server")[0], "nicht einzeln", "Server vom 1. Januar 2027")


func test_same_game_needs_no_hint() -> void:
	assert_eq(GameVersion.hint(GameVersion.own()), "")
	assert_eq(GameVersion.hint({}), "")


func test_details_survive_the_trip_and_foreign_ones_are_harmless() -> void:
	var bytes: PackedByteArray = GameVersion.to_bytes(GameVersion.details())
	assert_lt(bytes.size(), GameVersion.MAX_DETAILS_BYTES / 2, "viel Platz nach oben")
	assert_eq(GameVersion.details_from_bytes(bytes), GameVersion.details())
	for text: String in ["kein JSON", "[1]", '{"network": 1, "land": "x", "ids": []}', '{"network": "x", "land": "x", "ids": [1]}',
			'{"network": "x", "land": "x", "ids": [], "functions": 3}', '{"network": "x", "land": "x", "ids": [], "functions": [3]}']:
		assert_eq(GameVersion.details_from_bytes(text.to_utf8_buffer()), {}, text)


func test_foreign_bytes_are_harmless() -> void:
	assert_eq(GameVersion.from_bytes("kein JSON".to_utf8_buffer()), {})
	assert_eq(GameVersion.from_bytes("[1, 2]".to_utf8_buffer()), {})
	assert_eq(GameVersion.from_bytes('{"version": 3, "content": "x"}'.to_utf8_buffer()), {})
	var huge := PackedByteArray()
	huge.resize(GameVersion.MAX_BYTES + 1)
	assert_eq(GameVersion.from_bytes(huge), {})
	assert_false(GameVersion.problem(_server("9.9\n[b]ALARM[/b]", "anders")).contains("["), "fremder Text wird bereinigt")
	assert_false(GameVersion.hint(_server("9.9\n[b]ALARM[/b]", "anders")).contains("["), "auch im Hinweis")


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


## Boden und Bäume im Tannental rechnet jeder Rechner selbst: Schon eine geänderte Zahl fällt auf. Das offene Land schickt der Server.
func test_another_valley_is_noticed() -> void:
	var started: int = Time.get_ticks_usec()
	var world: WorldData = load(GameVersion.WORLD)
	var before: String = GameVersion.land_print(world)
	gut.p("Prüfsumme der Landschaft: %.1f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
	assert_eq(GameVersion.land_print(world), before)
	var other: WorldData = world.duplicate()
	other.noise_amplitude += 0.5
	assert_ne(GameVersion.land_print(other), before, "anderer Boden")
	other = world.duplicate()
	other.scatter_layers = world.scatter_layers.duplicate()
	other.scatter_layers[0] = other.scatter_layers[0].duplicate()
	other.scatter_layers[0].spacing += 1.0
	assert_ne(GameVersion.land_print(other), before, "andere Bäume")
	other = world.duplicate()
	other.wildland = world.wildland.duplicate()
	other.wildland.herd_size = Vector2i(9, 9)
	assert_ne(GameVersion.land_print(other), before, "andere Herden")
	other.wildland = world.wildland.duplicate()
	other.wildland.regions = world.wildland.regions.slice(2)
	other.wildland.village_distance = 350.0
	assert_eq(GameVersion.land_print(other), before, "das steht im Landbuch und kommt vom Server")


func test_land_with_unknown_models_is_refused() -> void:
	var land := LandKey.new()
	assert_eq(GameVersion.land_problem(land), "")
	land.renew_book((load(GameVersion.WORLD) as WorldData).wildland)
	assert_eq(GameVersion.land_problem(land), "")
	land.book.kinds[1]["trees"] = ["res://scenes/world/nature/tree_palm.tscn"]
	assert_string_contains(GameVersion.land_problem(land), "neusten Stand")
