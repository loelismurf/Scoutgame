# Lagerplatz frei setzen und Lagerbauten (E-096): aufstellen, umziehen, einpacken, abbauen – und erst dann abschliessen.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const OTHER_ID: int = 77
const TEMPLATE: String = "wochenendlager_falkennest"
## Zeltwiese im Tannental und eine freie Stelle neben dem Lagerplatz.
const MEADOW := Vector2(23.5, 47)
const FREE := Vector2(17, 3)

var _main: Node
var _player: Player


func before_each() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_state().account_id = "aaaaaaaa-0000-4000-8000-000000000001"
	_state().pfadiname = "Kompass"  # sonst käme noch die Taufe (test_camp_baptism.gd)
	await wait_physics_frames(6)


func after_each() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _camp() -> CampState:
	return _state().camp


# Ein laufendes Lager, ohne den Weg über die Tafel (den prüft test_camp.gd).
func _start_camp(player_id: int = PLAYER_ID) -> void:
	var camp: CampState = Server.get_state(player_id).camp
	var template: CampTemplate = GameData.get_camp_template(TEMPLATE)
	camp.start_planning(template)
	camp.set_program(template.suggested_program)
	camp.set_phase(CampState.RUNNING)
	Server.camps.resume(player_id)


func _world() -> GameWorld:
	return _main.get_node("World")


func _at(place: Vector2) -> Transform3D:
	return Transform3D(Basis(), _world().ground_position(Vector3(place.x, 0, place.y)))


func _stake(place: Vector2 = MEADOW) -> RequestResult:
	_player.global_position = _at(place).origin + Vector3(0, 0.1, -13)
	await wait_physics_frames(3)
	return Server.request_build(PLAYER_ID, "lagerplatz", _at(place))


# Eine Stelle neben den Zelten, gemessen ab der Mitte des Lagerplatzes.
func _spot(x: float, z: float) -> Transform3D:
	var place: Transform3D = CampGround.transform_of(_camp()) * Transform3D(Basis(), Vector3(x, 0, z))
	return Transform3D(place.basis, _world().ground_position(place.origin))


func _build(building_id: String, x: float, z: float) -> RequestResult:
	for cost: ItemAmount in GameData.get_building(building_id).costs:
		_state().inventory.add(cost.item.id, cost.amount)
	_player.global_position = _spot(x, z).origin + Vector3(0, 0.1, -5.5)
	await wait_physics_frames(2)
	return Server.request_build(PLAYER_ID, building_id, _spot(x, z))


func _count_builds() -> int:
	return get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP).get_children().filter(func(node: Node) -> bool:
		return node.get_meta(&"owner") != Permissions.OWNER_WORLD and not node is CampSite).size()  # ohne die Hängebrücke des Tals


func test_camp_waits_for_its_place() -> void:
	assert_false((await _stake()).ok, "ohne Lager kein Lagerplatz")
	_start_camp()
	assert_true(_state().quest_log.is_active("camp_platz"), "erste Aufgabe: einen Platz suchen")
	assert_false(_state().quest_log.is_active("camp_%s_%s" % [TEMPLATE, _camp().current_block()["activity"]]))
	assert_string_contains(CampGround.build_problem(_camp(), GameData.get_building("lagerzelt"), _at(MEADOW)), "Lagerplatz")
	assert_true((await _stake()).ok)
	assert_false(_state().quest_log.is_active("camp_platz"))
	assert_true(_state().quest_log.is_active("camp_%s_%s" % [TEMPLATE, _camp().current_block()["activity"]]), "das Programm beginnt")
	assert_true(_state().quest_log.is_active("aemtli_material"), "die Ämtli auch")
	var luca := _main.get_node("World/Interactables/Luca") as Npc
	assert_false(luca.visible, "Luca ist im Lager")
	assert_eq(get_tree().get_nodes_in_group(CampSite.GROUP).size(), 1)


# Tief im offenen Land: freie Wiesen suchen und dort je ein Lager aufstellen.
func test_camp_stands_anywhere_in_the_open_land() -> void:
	_start_camp()
	var found: int = 0
	var plan: BuildingData = GameData.get_building("lagerplatz")
	for index: int in 400:
		var place := Vector2(700 + (index % 20) * 40, -900 + floorf(index / 20.0) * 90)
		if not _world().streamer.sampler.is_tree_free(place.x, place.y) or not BuildRules.check_ground(_player, plan, _at(place)).is_empty():
			continue
		var result: RequestResult = await _stake(place)
		if not result.ok:
			continue
		found += 1
		var site: CampSite = get_tree().get_nodes_in_group(CampSite.GROUP).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())[0]
		for part: String in ["Kochstelle", "Fahne", "Leitung", "Posten", "PostenLocation", "AussichtLocation"]:
			var node: Node3D = site.get_node(part)
			assert_almost_eq(node.global_position.y, _world().ground_position(node.global_position).y, 0.05, "%s steht auf dem Boden" % part)
		assert_gt(site.get_node("Posten").global_position.distance_to(site.global_position), 30.0, "Posten in der Umgebung")
		assert_gt(site.get_node("AussichtLocation").global_position.distance_to(site.global_position), 80.0)
		if found == 3:
			break
	assert_eq(found, 3, "an drei Orten fern vom Tannental")


func test_moving_only_without_own_buildings() -> void:
	_start_camp()
	assert_true((await _stake()).ok)
	assert_true((await _stake(MEADOW + Vector2(2, 1))).ok, "ein paar Meter weiter, über den alten Platz")
	assert_true((await _build("lagerzelt", FREE.x, FREE.y)).ok)
	assert_false((await _stake()).ok, "zuerst abbauen")


func test_camp_buildings_need_the_camp_nearby() -> void:
	_start_camp()
	await _stake()
	var tent: BuildingData = GameData.get_building("lagerzelt")
	assert_eq(CampGround.build_problem(_camp(), tent, _spot(0, 30)), "")
	assert_string_contains(CampGround.build_problem(_camp(), tent, _spot(0, 60)), "Zu weit")
	assert_true((await _build("sitzbank", FREE.x, FREE.y)).ok)
	assert_eq(_camp().builds.size(), 1, "eine Bank im Lager gehört zum Lager")
	assert_eq(CampGround.build_problem(_camp(), GameData.get_building("sitzbank"), _spot(0, 60)), "", "anderswo ist es eine gewöhnliche Bank (dann gilt BuildRules: eigener Grund)")
	assert_false(CampGround.takes(_camp(), GameData.get_building("sitzbank"), _spot(0, 60)))


func test_nobody_builds_in_a_foreign_camp() -> void:
	_start_camp()
	await _stake()
	var bench: BuildingData = GameData.get_building("sitzbank")
	assert_eq(BuildRules.check_placement(_player, bench, _spot(0, 0), _state().account_id, null, true), "", "im eigenen Lager braucht es kein Grundstück")
	assert_string_contains(BuildRules.check_placement(_player, bench, _spot(0, 0), "jemand"), "Lager")


func test_every_camp_building_fits_and_comes_back() -> void:
	_start_camp()
	await _stake()
	for building: BuildingData in GameData.get_all_buildings():
		if not building.is_for_camp() or building.is_camp_site:
			continue
		assert_true((await _build(building.id, FREE.x, FREE.y)).ok, "%s aufstellen: %s" % [building.id, BuildRules.check_placement(_player, building, _spot(FREE.x, FREE.y), _state().account_id, null, true)])
		assert_eq(_camp().builds.size(), 1)
		var instance: Node3D = Server.find_building(_camp().builds[0]["id"])
		assert_true(Client.may_modify(instance))
		assert_true(Server.request_dismantle(PLAYER_ID, instance).ok, "%s abbauen" % building.id)
		assert_true(_state().inventory.has_all(building.costs), "%s: Material zurück" % building.id)
		await wait_physics_frames(2)
	assert_true(_camp().builds.is_empty())


func test_camp_ends_only_when_all_is_taken_down() -> void:
	_start_camp()
	await _stake()
	assert_true((await _build("lagerzelt", 17, -3)).ok)
	assert_true((await _build("lagertisch", 17, 3)).ok)
	_camp().set_phase(CampState.TEARDOWN)
	Server.camps.resume(PLAYER_ID)
	var quests: QuestLog = _state().quest_log
	assert_eq(quests.get_step("camp_abbau"), 0, "zuerst die eigenen Bauten")
	assert_eq(quests.get_current_objective("camp_abbau").get_status(_state()), "noch 2")
	assert_false((await _build("lagerzelt", 17, 8)).ok, "in der Abbauphase wird nicht mehr aufgestellt")
	var ids: Array = _camp().builds.map(func(build: Dictionary) -> String: return build["id"])
	assert_true(Server.request_dismantle(PLAYER_ID, Server.find_building(ids[0])).ok)
	assert_eq(quests.get_step("camp_abbau"), 0, "eins steht noch")
	assert_true(Server.request_dismantle(PLAYER_ID, Server.find_building(ids[1])).ok)
	assert_eq(quests.get_step("camp_abbau"), 1, "alles abgebaut")
	var site: CampSite = get_tree().get_first_node_in_group(CampSite.GROUP)
	await wait_process_frames(2)
	assert_true((site.get_node("Tents") as Node3D).visible)
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.OBJECT_INTERACTED, "camp_zelte"))
	await wait_process_frames(2)
	assert_false((site.get_node("Tents") as Node3D).visible, "auch die Zelte der Falkennest sind abgebaut")
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.OBJECT_INTERACTED, "camp_aufraeumen"))
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.NPC_TALKED, "npc_luca"))
	assert_eq(_camp().phase, "", "Lager abgeschlossen")
	assert_false(_camp().has_place())
	await wait_process_frames(2)
	assert_eq(get_tree().get_nodes_in_group(CampSite.GROUP).size(), 0, "der Platz gehört wieder der Natur")
	assert_true((_main.get_node("World/Interactables/Luca") as Npc).visible, "Luca ist zurück")


# Der Abfall im Lager: [E] gibt es nur, wenn das Aufräumen dran ist, und danach nicht mehr.
func test_camp_spots_are_offered_only_when_needed() -> void:
	_start_camp()
	await _stake()
	var site: CampSite = get_tree().get_first_node_in_group(CampSite.GROUP)
	var litter: TaskSpot = site.get_node("Aufraeumen")
	var button: Interactable = litter.get_node("Interactable")
	assert_true((site.get_node("Materialzelt/Interactable") as Interactable).enabled, "das Ämtli ist dran")
	assert_false(button.enabled, "Aufräumen kommt erst am Schluss")
	_camp().set_phase(CampState.TEARDOWN)
	Server.camps.resume(PLAYER_ID)
	assert_false(button.enabled, "zuerst die Zelte")
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.OBJECT_INTERACTED, "camp_zelte"))
	assert_true(button.enabled, "jetzt ist der Abfall dran")
	var owner_id: String = site.get_meta(&"owner")
	site.set_meta(&"owner", "jemand")
	Client.needs_changed.emit()
	assert_false(button.enabled, "in einem fremden Lager nicht")
	site.set_meta(&"owner", owner_id)
	Client.needs_changed.emit()
	assert_true(button.enabled)
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.OBJECT_INTERACTED, "camp_aufraeumen"))
	Client.needs_changed.emit()
	assert_false(button.enabled, "aufgeräumt, also kein [E] mehr")
	await wait_seconds(TaskSpot.CLEAR_SECONDS + 0.2)
	assert_false(litter.visible, "der Abfall ist weg")


func test_full_backpack_does_not_block_the_end() -> void:
	_start_camp()
	await _stake()
	assert_true((await _build("lagertor", 17, 3)).ok)
	while _state().inventory.can_add("kompass", 1):
		_state().inventory.add("kompass", 1)
	assert_true(Server.request_dismantle(PLAYER_ID, Server.find_building(_camp().builds[0]["id"])).ok)
	assert_eq(_camp().depot, {"holz": 8, "seil": 2}, "wartet in der Lagerkiste")
	_state().inventory.remove("kompass", 5)
	Server.camps.ground.hand_out(PLAYER_ID)
	assert_true(_camp().depot.is_empty())
	assert_eq(_state().inventory.count("holz"), 8)


func test_pausing_packs_the_camp_and_brings_it_back() -> void:
	_start_camp()
	await _stake()
	assert_true((await _build("lagerzelt", 17, -3)).ok)
	var before: Vector3 = Server.find_building(_camp().builds[0]["id"]).global_position
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_state().to_dict()))
	var account_id: String = _state().account_id
	Server.remove_player(PLAYER_ID)
	await wait_process_frames(2)
	assert_eq(_count_builds(), 0, "eingepackt")
	assert_eq(get_tree().get_nodes_in_group(CampSite.GROUP).size(), 0)
	Server.register_player(PLAYER_ID, _player)
	Server.restore_player(PLAYER_ID, account_id, saved)
	assert_almost_eq(Server.find_building(_camp().builds[0]["id"]).global_position, before, Vector3.ONE * 0.05)
	# Beim nächsten Mal hat jemand mitten auf dem Platz eine Bank gebaut.
	Server.remove_player(PLAYER_ID)
	await wait_process_frames(2)
	var middle: Vector3 = _at(MEADOW).origin
	Server.restore_building({"object_id": "fremd", "building_id": "sitzbank", "owner": Permissions.player_owner("jemand"),
		"position": [middle.x, middle.y, middle.z]})
	Server.register_player(PLAYER_ID, _player)
	Server.restore_player(PLAYER_ID, account_id, saved)
	var moved: float = CampGround.transform_of(_camp()).origin.distance_to(middle)
	assert_between(moved, 10.0, 130.0, "gleich daneben")
	assert_eq(get_tree().get_nodes_in_group(CampSite.GROUP).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).size(), 1)


func test_old_save_with_a_camp_field_loses_nothing() -> void:
	_start_camp()
	var saved: Dictionary = _state().to_dict()
	(saved["camp"] as Dictionary).erase("place")
	saved["camp"]["field"] = 2
	saved["camp"]["builds"] = [{"id": "alt", "building": "lagerzelt", "x": 1.0, "y": 0.0, "z": 1.0, "turn": 0.0}]
	Server.restore_player(PLAYER_ID, _state().account_id, saved)
	assert_true(_camp().has_place(), "das Lager steht auf der Zeltwiese")
	assert_true(_camp().builds.is_empty())
	assert_true(_state().inventory.has_all(GameData.get_building("lagerzelt").costs), "Material zurück")


func test_world_save_leaves_camp_buildings_out() -> void:
	_start_camp()
	await _stake()
	assert_true((await _build("lagerzelt", 17, -3)).ok)
	var session := SaveSession.new()
	var is_tent := func(data: Dictionary) -> bool: return data["building_id"] == "lagerzelt"
	assert_eq(Server.get_buildings_data().filter(is_tent).size(), 1, "Mitspieler sehen das Zelt")
	assert_eq(Server.get_buildings_data().filter(session._belongs_to_world).filter(is_tent).size(), 0)
	session.free()
