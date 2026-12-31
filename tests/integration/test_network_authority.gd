# Server-Autorität mit Mitspielern (Block B, Woche 7), ohne echtes Netzwerk:
# Der Test spielt den Server und ruft die Empfangsfunktionen so auf, wie es eine RPC-Nachricht täte.
# «Fertig, wenn» aus entwicklung.md: Ein manipulierter Client kann sich kein Material geben.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/network_authority"
const GUEST: int = 77

var _main: Node
var _sync: PlayerSync
var _save: SaveSession


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_sync = _main.get_node("PlayerSync")
	_save = _main.get_node("SaveSession")
	await wait_physics_frames(2)


func after_each() -> void:
	remove_child(_main)
	_main.free()
	Server.reset()


func after_all() -> void:
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _guest_count(item_id: String, peer_id: int = GUEST) -> int:
	return Server.get_state(peer_id).inventory.count(item_id)


# Punkt auf dem Gelände (Füsse 10 cm über dem Boden).
func _ground(x: float, z: float) -> Vector3:
	return (_main.get_node("World") as GameWorld).ground_position(Vector3(x, 0.0, z), 0.1)


# Dasselbe als Stelle der Welt, wie sie ein Mitspieler meldet.
func _at(x: float, z: float) -> WorldPosition:
	return WorldPosition.of(_ground(x, z))


# Gast läuft ehrlich vom Platz vor dem Pfadiheim zu einem Punkt: so lange warten, wie man mit Renn-Tempo bräuchte.
# (Neue Gäste kommen am Bahnhof an, das wäre für den Test zu weit weg.)
func _walk_to(peer_id: int, target: Vector3) -> void:
	_sync.server_teleport(peer_id, _at(1.8, 9.8), 0.0)
	await wait_seconds(1.3)
	assert_true(_sync.accept_position(peer_id, WorldPosition.of(target)), "ehrliches Laufen wird angenommen")


func test_honest_guest_can_gather() -> void:
	assert_true(_sync.server_add_player(GUEST, "Dachs", ""))
	await _walk_to(GUEST, _ground(-9.5, 9.0))  # neben Nesseln5
	assert_true(Client.handle_gather(GUEST, NodePath("World/GatherPoints/Nesseln5"),
		_at(-9.5, 9.0)))
	assert_gt(_guest_count("fasern"), 0, "Material liegt im Rucksack des Gasts")
	assert_eq(Client.get_state().inventory.count("fasern"), 0, "nicht im Rucksack des Hosts")


# Jeder Rechner hat seinen eigenen Nullpunkt der Szene. Der Host ist hier 1600 km weit weg, der Gast im Tannental.
func test_guest_plays_at_home_while_the_host_is_far_away() -> void:
	var world: GameWorld = _main.get_node("World")
	var player: Player = _main.get_node("Player")
	var target: WorldPosition = _at(-9.5, 9.0)
	var start: WorldPosition = _at(1.8, 9.8)
	player.restore_at(world.ground_at(WorldPosition.new(1_600_000.0, 0.0, 0.0), 0.1), 0.0)
	await wait_physics_frames(3)
	assert_gt(WorldPosition.origin.x, 1_500_000.0)
	assert_true(_sync.server_add_player(GUEST, "Dachs", ""))
	_sync.server_teleport(GUEST, start, 0.0)
	await wait_seconds(1.3)
	assert_true(_sync.accept_position(GUEST, target), "ehrliches Laufen wird angenommen")
	assert_true(Client.handle_gather(GUEST, NodePath("World/GatherPoints/Nesseln5"), target))
	assert_gt(_guest_count("fasern"), 0)
	assert_lt(Server.position_for_save(GUEST).distance_to(target), 0.2, "gespeichert wird die Stelle im Tannental")
	assert_false(Client.handle_gather(GUEST, NodePath("World/GatherPoints/Nesseln5"), WorldPosition.of(player.global_position)),
		"der Sprung zum Host wird nicht geglaubt")


# Eine unendliche Blickrichtung (veränderte App) darf weder zu den anderen noch in den Spielstand.
func test_infinite_yaw_is_ignored() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	_sync.server_teleport(GUEST, _at(1.8, 9.8), 0.5)
	assert_true(_sync.accept_position(GUEST, _at(1.8, 9.8), INF))
	assert_almost_eq(float(_sync._joined[GUEST]["yaw"]), 0.5, 0.001)


func test_teleporting_guest_gets_nothing() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	var at_stones := _ground(19, -17)  # 30 m vom Startplatz, sofort gemeldet
	assert_false(Client.handle_gather(GUEST, NodePath("World/GatherPoints/Steine1"), WorldPosition.of(at_stones)))
	assert_eq(_guest_count("stein"), 0)
	assert_true(Server.get_player_node(GUEST).global_position.distance_to(at_stones) > 10.0,
		"der Server glaubt die Position nicht")


func test_far_away_requests_are_refused() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	var here: WorldPosition = WorldPosition.of(Server.get_player_node(GUEST).global_position)
	assert_false(Client.handle_gather(GUEST, NodePath("World/GatherPoints/Totholz1"), here),
		"Sammelpunkt zu weit weg")
	assert_false(Client.handle_accept_quest(GUEST, "side_feuerholz", here),
		"Quest nur beim Förster")


func test_missing_material_is_refused() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	var here: WorldPosition = WorldPosition.of(Server.get_player_node(GUEST).global_position)
	assert_false(Client.handle_craft(GUEST, "brett", here))
	assert_false(Client.handle_build(GUEST, "sitzbank", Basis(), here.moved(Vector3(0, 0, -2)), here))
	assert_eq(_guest_count("bretter"), 0, "kein Brett ohne Holz")
	assert_false(Server.get_buildings_data().any(func(data: Dictionary) -> bool: return data["building_id"] == "sitzbank"),
		"keine Bank ohne Material")


func test_tricky_paths_and_unknown_senders_are_ignored() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	var here: WorldPosition = WorldPosition.of(Server.get_player_node(GUEST).global_position)
	assert_null(Client.resolve(NodePath("../..")), "aus der Hauptszene hinaus geht nicht")
	assert_null(Client.resolve(NodePath("/root/Server")), "absolute Pfade gehen nicht")
	assert_false(Client.handle_gather(GUEST, NodePath("Player"), here), "falscher Objekttyp")
	assert_false(Client.handle_gather(99, NodePath("World/GatherPoints/Nesseln5"), here),
		"unbekannter Absender")
	assert_false(Client.handle_gather(1, NodePath("World/GatherPoints/Nesseln5"), here),
		"niemand gibt sich als Host aus")


func test_guest_is_saved_on_leave_and_restored_with_key() -> void:
	var account: Dictionary = _save.resolve_account("")
	assert_true(_sync.server_add_player(GUEST, "Dachs", account["access_key"]))
	await _walk_to(GUEST, _ground(-9.5, 9.0))
	Client.handle_gather(GUEST, NodePath("World/GatherPoints/Nesseln5"), _at(-9.5, 9.0))
	var gathered: int = _guest_count("fasern")
	assert_gt(gathered, 0)

	_sync.server_remove_player(GUEST)
	assert_null(Server.get_state(GUEST), "Server vergisst den Gast nach dem Gehen")
	assert_true(FileAccess.file_exists("%s/players/%s.json" % [ROOT, account["account_id"]]))

	# Mit demselben Schlüssel (neue Verbindungsnummer) ist alles wieder da – auch der Ort.
	assert_true(_sync.server_add_player(GUEST + 1, "Dachs", account["access_key"]))
	assert_eq(_guest_count("fasern", GUEST + 1), gathered)
	assert_eq(Server.get_state(GUEST + 1).account_id, account["account_id"])
	assert_almost_eq(Server.get_player_node(GUEST + 1).global_position.x, -9.5, 0.01)


func test_new_guest_arrives_at_station_like_everyone() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	var arrival: Node3D = get_tree().get_first_node_in_group(GameWorld.ARRIVAL_GROUP) as Node3D
	assert_lt(Server.get_player_node(GUEST).global_position.distance_to(arrival.global_position), 4.0)


func test_same_key_twice_is_rejected() -> void:
	var account: Dictionary = _save.resolve_account("")
	assert_true(_sync.server_add_player(GUEST, "Dachs", account["access_key"]))
	assert_false(_sync.server_add_player(GUEST + 1, "Dachs2", account["access_key"]))
	assert_null(Server.get_state(GUEST + 1))


func test_unknown_key_gets_a_new_account() -> void:
	var account: Dictionary = _save.resolve_account("gibt-es-nicht")
	assert_ne(account["access_key"], "gibt-es-nicht")
	assert_eq(account["access_key"].length(), 32)
	var saved: String = FileAccess.get_file_as_string(ROOT + "/accounts.json")
	assert_false(account["access_key"] in saved, "der Server speichert nur den Hash")


func test_guest_may_not_dismantle_others_buildings() -> void:
	var spot: Vector3 = _ground(16, 12)
	var bench: Node3D = Server.restore_building({
		"object_id": Uuid.v4(), "building_id": "sitzbank",
		"owner": Permissions.player_owner(_save.get_local_account_id()),
		"position": [spot.x, spot.y, spot.z],
	})
	assert_not_null(bench)
	_sync.server_add_player(GUEST, "Dachs", "")
	await _walk_to(GUEST, _ground(14, 14))
	var path: NodePath = _main.get_path_to(bench)
	assert_false(Client.handle_dismantle(GUEST, path, _at(14, 14)), "Bank des Hosts")
	assert_true(is_instance_valid(bench) and bench.is_inside_tree(), "Bank steht noch")
	assert_eq(_guest_count("holz"), 0)

	bench.set_meta(&"access", Permissions.ACCESS_ALL)  # Host gibt die Bank für alle frei
	assert_false(Client.handle_dismantle(GUEST, path, _at(14, 14)), "die Freigabe gilt fürs Mithelfen, nicht fürs Abbauen")
	assert_eq(_guest_count("holz"), 0)


func test_moves_of_guests_are_checked() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	var animator := _sync.get_avatar(GUEST).get_node("Visual/Animator") as FigureAnimator
	assert_false(_sync.accept_move(GUEST, &"fliegen", "", 1.0), "unbekannte Bewegung")
	assert_false(_sync.accept_move(GUEST, FigureMoves.CHOP, "", NAN), "unsinnige Dauer")
	assert_true(_sync.accept_move(GUEST, FigureMoves.CHOP, "beil", 9999.0))
	assert_true(animator.is_performing(FigureMoves.CHOP), "die anderen sehen ihn hacken")
	assert_between(animator.action_time_left(), 0.1, PlayerSync.MAX_MOVE_SECONDS, "nicht endlos")
	assert_null(_sync.get_avatar(GUEST).find_child("HeldRightHand", true, false), "kein Beil im Rucksack, keines in der Hand")
	assert_false(_sync.accept_move(GUEST, FigureMoves.WAVE, "", 0.0), "zu schnell hintereinander")


func test_tools_lying_ready_are_shown_without_owning_them() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	assert_true(_sync.accept_move(GUEST, FigureMoves.SHEAR, "schermaschine", 1.0))
	assert_not_null(_sync.get_avatar(GUEST).find_child("HeldRightHand", true, false), "die anderen sehen die Schermaschine")


func test_only_owned_lamps_shine() -> void:
	assert_false(_sync.accept_lamp(GUEST, "taschenlampe"), "unbekannter Spieler")
	_sync.server_add_player(GUEST, "Dachs", "")
	var figure := _sync.get_avatar(GUEST).get_node("Visual") as Node3D
	assert_false(_sync.accept_lamp(GUEST, "taschenlampe"), "nicht im Rucksack")
	Server.get_state(GUEST).inventory.add("holz", 1)
	assert_false(_sync.accept_lamp(GUEST, "holz"), "Holz leuchtet nicht")
	Server.get_state(GUEST).inventory.add("taschenlampe", 1)
	assert_true(_sync.accept_lamp(GUEST, "taschenlampe"))
	assert_true(HandLamp.is_on(figure), "die anderen sehen das Licht")
	assert_false(_sync.accept_lamp(GUEST, ""), "zu schnell hintereinander")
	_sync._joined[GUEST].erase("lamp_at")
	assert_true(_sync.accept_lamp(GUEST, ""))
	assert_false(HandLamp.is_on(figure))


func test_look_is_checked_and_shown() -> void:
	assert_false(_sync.accept_look(GUEST, {}), "unbekannter Spieler")
	_sync.server_add_player(GUEST, "Dachs", "")
	assert_true(_sync.accept_look(GUEST, {"hair": "bob", "garments": {"oberteil": "ruestung", "kopf": "cap"}}))
	var figure := _sync.get_avatar(GUEST).get_node("Visual") as PlayerVisual
	assert_eq(figure.look.hair, "bob")
	assert_eq(figure.look.garments[&"kopf"], "cap")
	assert_eq(figure.look.garments[&"oberteil"], GameData.default_look.garments[&"oberteil"], "Unbekanntes wird Standard")
	assert_false(_sync.accept_look(GUEST, {}), "zu schnell hintereinander")


func test_earned_step_appears_on_the_uniform_for_everyone() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	assert_true(_sync.accept_look(GUEST, {"uniform": "pfadi", "step_badge": "pfadi_etappe_3"}))
	var figure := _sync.get_avatar(GUEST).get_node("Visual") as PlayerVisual
	assert_eq(figure.look.step_badge, "", "Ein Abzeichen kann man sich nicht selbst anziehen")
	Server.get_state(GUEST).progression.stage = "pfadi"  # als Wölfli gäbe es diese Abzeichen noch nicht (E-157)
	for step: String in ["pfadi_etappe_1", "pfadi_etappe_2"]:
		for task: BadgeTask in GameData.get_badge(step).tasks:
			Server.raise_stat(GUEST, task.stat, task.amount)
		assert_eq(figure.look.step_badge, step, "von selbst nach der letzten Aufgabe")
	assert_eq(_sync._looks[GUEST]["step_badge"], "pfadi_etappe_2", "auch wer später dazukommt, sieht es")


func test_new_guests_need_the_invite_code() -> void:
	_save.open_access([])
	var access: ServerAccess = _save.get_access()
	assert_false(_sync.server_add_player(GUEST, "Dachs", ""), "ohne Code")
	assert_false(_sync.server_add_player(GUEST, "Dachs", "", "falsch22"), "falscher Code")
	assert_null(Server.get_state(GUEST))
	assert_true(_sync.server_add_player(GUEST, "Dachs", "", access.shown_code()))
	assert_true(FileAccess.file_exists(ROOT + "/" + ServerAccess.FILE), "der Code übersteht einen Neustart")


func test_known_guests_come_back_without_a_code() -> void:
	var account: Dictionary = _save.resolve_account("")
	_save.open_access([])
	_save.get_access().renew()
	assert_true(_sync.server_add_player(GUEST, "Dachs", account["access_key"]))


func test_open_flag_is_only_for_this_run() -> void:
	_save.open_access(["--open"])
	assert_true(_sync.server_add_player(GUEST, "Dachs", ""))
	_save.open_access([])
	assert_true(_save.get_access().invite_required)
