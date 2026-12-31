# Speichern und Laden mit der echten Hauptszene, inklusive Absturz (Persistenzmodell, Abschnitt 7).
# «Fertig, wenn» aus entwicklung.md: Spiel abschiessen, neu starten → nichts verloren ausser Bewegung.
extends GutTest

const TestPlot = preload("res://tests/integration/helpers/test_plot.gd")
const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/save_load"

var _main: Node


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()


func after_each() -> void:
	if _main != null:
		await _stop()


func after_all() -> void:
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _start() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await wait_physics_frames(3)


# Spiel normal beenden (speichert beim Verlassen) und den Server leeren wie bei einem Neustart.
func _stop() -> void:
	remove_child(_main)
	_main.free()
	_main = null
	Server.reset()


func _session() -> SaveSession:
	return _main.get_node("SaveSession")


func _player() -> Player:
	return _main.get_node("Player")


func _inventory() -> Inventory:
	return Server.get_state(Server.LOCAL_PLAYER_ID).inventory


# Was die Spielerin gebaut hat (ohne ihr Grundstück und die Bauten des ganzen Tals, z. B. die Hängebrücke).
func _buildings() -> Array[Node]:
	return _main.get_node("World/Buildings").get_children().filter(func(node: Node) -> bool:
		return node.get_meta(&"owner") != Permissions.OWNER_WORLD and not node is HomePlot)


func _gather(point_name: String) -> void:
	var point := _main.get_node("World/GatherPoints/" + point_name) as GatherPoint
	_player().restore_transform(point.global_position + Vector3(0, 0.1, 1.4), 0.0)
	await wait_physics_frames(2)
	var hit_interval: float = GameData.rules.hit_interval_seconds
	GameData.rules.hit_interval_seconds = 0.0  # ohne Pause zwischen den Schlägen
	for i: int in point.source.hits_by_hand:
		assert_true(Server.request_gather(Server.LOCAL_PLAYER_ID, point).ok)
	GameData.rules.hit_interval_seconds = hit_interval


func _build_bench() -> void:
	var spot: Vector3 = (_main.get_node("World") as GameWorld).ground_position(Vector3(16, 0, 12))
	TestPlot.place(get_tree(), "player:" + _session().get_local_account_id(), spot)
	_inventory().add("holz", 6)
	_inventory().add("bretter", 2)
	_player().restore_transform(spot + Vector3(0, 0.1, 3), 0.0)
	await wait_physics_frames(2)
	assert_true(Server.request_build(Server.LOCAL_PLAYER_ID, "sitzbank", Transform3D(Basis(), spot)).ok)


func test_new_game_creates_save_files() -> void:
	await _start()
	var account: String = _session().get_local_account_id()
	assert_eq(account.length(), 36, "Spieler-ID ist eine UUID")
	assert_true(FileAccess.file_exists(ROOT.path_join("world.json")))
	assert_true(FileAccess.file_exists(ROOT.path_join("players/%s.json" % account)))


func test_everything_is_back_after_restart() -> void:
	await _start()
	var account: String = _session().get_local_account_id()
	await _gather("Totholz1")
	await _build_bench()
	var bench_id: String = _buildings()[0].get_meta(&"object_id")
	var rueegg: Node3D = _main.get_node("World/Interactables/Rueegg")
	_player().restore_transform(rueegg.global_position + Vector3(0, 0.1, 1.5), 1.0)
	await wait_physics_frames(2)
	Server.get_state(Server.LOCAL_PLAYER_ID).quest_log.load_from_dict({"completed": ["main_1_5"]})
	assert_true(Server.request_accept_quest(Server.LOCAL_PLAYER_ID, "side_feuerholz").ok)
	var position_before: Vector3 = _player().global_position
	await _stop()

	await _start()
	assert_eq(_session().get_local_account_id(), account, "gleicher Spieler")
	assert_eq(_inventory().count("holz"), 2, "Holz ist noch da")
	assert_true(Server.get_state(Server.LOCAL_PLAYER_ID).quest_log.is_active("side_feuerholz"))
	assert_eq(_buildings().size(), 1, "die Bank steht noch")
	assert_eq(_buildings()[0].get_meta(&"object_id"), bench_id, "mit derselben Objekt-ID")
	assert_almost_eq(_player().global_position.distance_to(position_before), 0.0, 0.2, "Position")
	var point := _main.get_node("World/GatherPoints/Totholz1") as GatherPoint
	assert_false(point.is_available(), "der leere Sammelpunkt ist noch leer")


func test_crash_loses_nothing_valuable() -> void:
	await _start()
	await _gather("Totholz1")
	await _build_bench()
	await wait_process_frames(2)  # Journal-Buchung wird am Ende des Bildes geschrieben
	_session().simulate_crash()  # ab hier wird nichts mehr gespeichert – wie ein Absturz
	await _stop()

	await _start()
	assert_eq(_inventory().count("holz"), 2, "Holz aus dem Journal wiederhergestellt")
	assert_eq(_buildings().size(), 1, "Bank aus dem Journal wiederhergestellt")
	await _stop()

	await _start()
	assert_eq(_buildings().size(), 1, "nach erneutem Neustart nicht doppelt")
	assert_eq(_inventory().count("holz"), 2)


func test_dismantled_building_stays_gone_after_crash() -> void:
	await _start()
	await _build_bench()
	assert_eq(_inventory().count("holz"), 0, "Bau hat das Holz verbraucht")
	var bench: Node3D = _buildings()[0]
	_player().restore_transform(bench.global_position + Vector3(0, 0.1, 1.2), 0.0)
	await wait_physics_frames(3)
	assert_eq(_player().get_dismantle_target(), bench, "Figur steht vor der eigenen Bank")
	var prompt: Label = _main.get_node("HUD").get_node("%PromptLabel")
	await wait_process_frames(1)
	assert_string_contains(prompt.text, "Abbauen", "HUD zeigt den Hinweis")
	assert_true(Server.request_dismantle(Server.LOCAL_PLAYER_ID, bench).ok, "eigene Bank abbauen")
	assert_eq(_buildings().size(), 0)
	assert_eq(_inventory().count("holz"), 6, "ganzes Material zurück")
	assert_eq(_inventory().count("bretter"), 2)
	await wait_process_frames(2)
	_session().simulate_crash()
	await _stop()

	await _start()
	assert_eq(_buildings().size(), 0, "abgebaute Bank kommt nicht zurück")
	assert_eq(_inventory().count("holz"), 6)


# Holz und Bretter brauchen zwei Plätze. Ist nur einer frei, bleibt die Bank stehen, statt dass die Bretter verschwinden.
func test_dismantling_with_too_little_room_loses_nothing() -> void:
	await _start()
	await _build_bench()
	var stone: ItemData = GameData.get_item("stein")
	while _inventory().add("stein", stone.max_stack):
		pass
	_inventory().remove("stein", stone.max_stack)
	assert_false(Server.request_dismantle(Server.LOCAL_PLAYER_ID, _buildings()[0]).ok)
	assert_eq(_buildings().size(), 1, "die Bank steht noch")
	_inventory().remove("stein", stone.max_stack)
	assert_true(Server.request_dismantle(Server.LOCAL_PLAYER_ID, _buildings()[0]).ok)
	assert_eq([_inventory().count("holz"), _inventory().count("bretter")], [6, 2], "alles zurück")


func test_newer_save_version_is_not_overwritten() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT)
	var file := FileAccess.open(ROOT.path_join("world.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"save_version": SaveStore.SAVE_VERSION + 1, "geheim": "neu"}))
	file.close()
	await _start()
	await _stop()
	assert_push_error("neueren Spielversion")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROOT.path_join("world.json")))
	assert_eq(int(data["save_version"]), SaveStore.SAVE_VERSION + 1, "Datei unverändert")


func test_second_start_makes_daily_backup() -> void:
	await _start()
	await _stop()
	await _start()
	var store := SaveStore.new(ROOT)
	assert_eq(store.list_backups().size(), 1, "eine Sicherung pro Tag")


func test_the_bridge_of_the_valley_keeps_its_progress() -> void:
	await _start()
	var site: BuildProject = Server.community_site("haengebruecke")
	_player().restore_transform(site.global_position + Vector3(-2, 0.2, 0), 0.0)
	await wait_physics_frames(2)
	_inventory().add("stein", 5)
	assert_true(Server.projects.request_donate(Server.LOCAL_PLAYER_ID, site, "stein", 5).ok)
	var before: Dictionary = site.get_project().duplicate(true)
	await _stop()

	await _start()
	var sites: Array[Node] = get_tree().get_nodes_in_group(BuildProject.GROUP)
	assert_eq(sites.size(), 1, "nur eine Brücke, auch nach dem Laden")
	assert_eq(int((sites[0] as BuildProject).get_project()["delivered"]["stein"]), 5, "das Material liegt noch da")
	assert_eq((sites[0] as BuildProject).get_project()["contributions"].size(), before["contributions"].size())


func _saved_world() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(ROOT.path_join("world.json")))


func _land() -> LandKey:
	return (_main.get_node("World") as GameWorld).streamer.land


## Das Landbuch: Wo jemand war, steht im Spielstand, welche Gegend dort liegt.
func test_the_land_is_written_down() -> void:
	await _start()
	Server.exploration.tick()
	var text: String = _land().text()
	assert_gt(_land().book.squares.size(), 0, "schon am Bahnhof")
	var planner: WildPlanner = (_main.get_node("World") as GameWorld).streamer.sampler.planner
	(_main.get_node("World") as GameWorld).remember_land(WorldPosition.new(34_000.0, 0.0, 2000.0))
	var cell: Vector2i = planner.regions.cell_at(34_000.0, 2000.0)
	var squares: Dictionary[Vector2i, int] = _land().book.squares.duplicate()
	assert_true(squares.has(cell))
	await _stop()
	var book: Dictionary = _saved_world()["land"]["book"]
	assert_eq(int(book["squares"]["%d,%d" % [cell.x, cell.y]]), squares[cell])
	await _start()
	assert_eq(_land().text(), text, "dasselbe Land")
	assert_eq(_land().book.squares, squares)


## Abenteuer von vor E-135 haben noch kein Landbuch. Es wird aus den aufgedeckten Karten nachgetragen, auch denen der anderen.
func test_old_adventures_get_a_book_from_their_maps() -> void:
	await _start()
	var text: String = _land().text()
	Server.exploration.reveal(Server.LOCAL_PLAYER_ID, Vector2(34_000, 2000), 100.0)
	await _stop()
	var other := ExploredMap.new()
	other.mark(Vector2(-52_000, 40_000), 100.0)
	var file := FileAccess.open(ROOT.path_join("players/jemand.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"save_version": SaveStore.SAVE_VERSION, "player_id": "jemand", "state": {}, "explored": other.to_dict()}))
	file.close()
	var world: Dictionary = _saved_world()
	world["land"].erase("book")
	file = FileAccess.open(ROOT.path_join("world.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(world))
	file.close()
	await _start()
	var regions: LandRegions = (_main.get_node("World") as GameWorld).streamer.sampler.planner.regions
	for place: Vector2 in [Vector2(34_000, 2000), Vector2(-52_000, 40_000)]:
		assert_true(_land().book.squares.has(regions.cell_at(place.x, place.y)), str(place))
	assert_eq(_land().text(), text, "das Land bleibt dasselbe")
	assert_true(_saved_world()["land"].has("book"), "und ist gleich gespeichert")
