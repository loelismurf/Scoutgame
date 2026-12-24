# Lagerbauten (bauen.md 2.7): Lagerfeld zuteilen, aufstellen, einpacken, abbauen – und erst dann abschliessen.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const OTHER_ID: int = 77
const TEMPLATE: String = "wochenendlager_falkennest"

var _main: Node
var _player: Player


func before_each() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_state().account_id = "aaaaaaaa-0000-4000-8000-000000000001"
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


func _field() -> CampField:
	return CampField.find(get_tree(), _camp().field)


func _spot(field: CampField, x: float, z: float) -> Transform3D:
	return field.global_transform * Transform3D(Basis(), Vector3(x, 0.0, z))


func _build(building_id: String, x: float, z: float) -> RequestResult:
	for cost: ItemAmount in GameData.get_building(building_id).costs:
		_state().inventory.add(cost.item.id, cost.amount)
	_player.global_position = _field().global_position + Vector3(-4.5, 0.1, 4.5)
	await wait_physics_frames(2)
	var place: Transform3D = _spot(_field(), x, z)
	return Server.request_build(PLAYER_ID, building_id, place)


func _count_builds() -> int:
	return get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP).get_children().filter(func(node: Node) -> bool:
		return node.get_meta(&"owner") != Permissions.OWNER_WORLD).size()  # ohne die Hängebrücke des Tals


func test_only_in_a_running_camp_on_the_own_field() -> void:
	var field: CampField = CampField.find(get_tree(), 1)
	assert_false(CampFields.build_problem(_camp(), field).is_empty(), "ohne Lager kein Lagerbau")
	_start_camp()
	assert_eq(_camp().field, 1, "Feld zugeteilt")
	assert_eq(CampFields.build_problem(_camp(), field), "")
	assert_false(CampFields.build_problem(_camp(), CampField.find(get_tree(), 2)).is_empty(), "nicht auf fremden Feldern")
	var tent: BuildingData = GameData.get_building("lagerzelt")
	var zone: Node3D = _main.get_node("World/BuildZone")
	assert_string_contains(BuildRules.check_placement(zone, tent, zone.global_transform), "Lagerfeld")
	assert_string_contains(BuildRules.check_placement(field, GameData.get_building("naehtisch"), _spot(field, 0, 0)), "nicht auf ein Lagerfeld")


func test_every_camp_building_fits_and_comes_back() -> void:
	_start_camp()
	for building: BuildingData in GameData.get_all_buildings():
		if not building.is_allowed_in(BuildZone.Kind.CAMP):
			continue
		assert_true((await _build(building.id, 2.0, -2.0)).ok, "%s aufstellen" % building.id)
		assert_eq(_camp().builds.size(), 1)
		var instance: Node3D = Server.find_building(_camp().builds[0]["id"])
		assert_true(Client.may_modify(instance))
		assert_true(Server.request_dismantle(PLAYER_ID, instance).ok, "%s abbauen" % building.id)
		assert_true(_state().inventory.has_all(building.costs), "%s: Material zurück" % building.id)
		await wait_physics_frames(2)
	assert_true(_camp().builds.is_empty())


func test_camp_ends_only_on_an_empty_field() -> void:
	_start_camp()
	assert_true((await _build("lagerzelt", -3, -3)).ok)
	assert_true((await _build("lagertisch", 3, 3)).ok)
	_camp().set_phase(CampState.TEARDOWN)
	Server.camps.resume(PLAYER_ID)
	var quests: QuestLog = _state().quest_log
	assert_eq(quests.get_step("camp_abbau"), 0, "zuerst das eigene Feld")
	assert_eq(quests.get_current_objective("camp_abbau").get_status(_state()), "noch 2")
	assert_false((await _build("lagerzelt", 0, 0)).ok, "in der Abbauphase wird nicht mehr aufgestellt")
	var ids: Array = _camp().builds.map(func(build: Dictionary) -> String: return build["id"])
	assert_true(Server.request_dismantle(PLAYER_ID, Server.find_building(ids[0])).ok)
	assert_eq(quests.get_step("camp_abbau"), 0, "eins steht noch")
	assert_true(Server.request_dismantle(PLAYER_ID, Server.find_building(ids[1])).ok)
	assert_eq(quests.get_step("camp_abbau"), 1, "Feld leer")
	var site: CampSite = _main.get_node("World/CampSite")
	await wait_process_frames(2)
	assert_true((site.get_node("Tents") as Node3D).visible)
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.OBJECT_INTERACTED, "camp_zelte"))
	await wait_process_frames(2)
	assert_false((site.get_node("Tents") as Node3D).visible, "auch die Zelte der Falkennest sind abgebaut")
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.OBJECT_INTERACTED, "camp_aufraeumen"))
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.NPC_TALKED, "npc_luca"))
	assert_eq(_camp().phase, "", "Lager abgeschlossen")
	assert_eq(_camp().field, 0, "Feld wieder frei")


func test_full_backpack_does_not_block_the_end() -> void:
	_start_camp()
	assert_true((await _build("lagertor", 0, 3)).ok)
	while _state().inventory.can_add("kompass", 1):
		_state().inventory.add("kompass", 1)
	assert_true(Server.request_dismantle(PLAYER_ID, Server.find_building(_camp().builds[0]["id"])).ok)
	assert_eq(_camp().depot, {"holz": 8, "seil": 2}, "wartet in der Lagerkiste")
	_state().inventory.remove("kompass", 5)
	Server.camps.fields.hand_out(PLAYER_ID)
	assert_true(_camp().depot.is_empty())
	assert_eq(_state().inventory.count("holz"), 8)


func test_pausing_packs_the_camp_and_sets_it_up_elsewhere() -> void:
	_start_camp()
	assert_true((await _build("lagerzelt", -3, 2)).ok)
	Server.register_player(OTHER_ID, autofree(Node3D.new()))
	Server.restore_player(OTHER_ID, "bbbbbbbb-0000-4000-8000-000000000002", {})
	_start_camp(OTHER_ID)
	assert_eq(Server.get_state(OTHER_ID).camp.field, 2, "jedes Lager hat ein eigenes Feld")
	var tent: Node3D = Server.find_building(_camp().builds[0]["id"])
	assert_false(Permissions.can_modify(String(tent.get_meta(&"owner")), Server.get_state(OTHER_ID).account_id))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_state().to_dict()))
	var account_id: String = _state().account_id
	Server.remove_player(PLAYER_ID)
	assert_eq(_count_builds(), 0, "eingepackt: das Feld ist leer")
	# Jemand anders belegt inzwischen Feld 1.
	Server.camps.fields.leave(OTHER_ID)
	Server.camps.fields.settle(OTHER_ID)
	assert_eq(Server.get_state(OTHER_ID).camp.field, 1)
	Server.register_player(PLAYER_ID, _player)
	Server.restore_player(PLAYER_ID, account_id, saved)
	assert_eq(_camp().field, 2)
	assert_eq(_count_builds(), 1, "steht wieder")
	var again: Node3D = Server.find_building(_camp().builds[0]["id"])
	assert_almost_eq(again.global_position, _spot(_field(), -3, 2).origin, Vector3.ONE * 0.05)


func test_waiting_camp_gets_the_next_free_field() -> void:
	var fields: int = get_tree().get_nodes_in_group(CampField.FIELD_GROUP).size()
	for index: int in fields:
		Server.register_player(100 + index, autofree(Node3D.new()))
		_start_camp(100 + index)
	_start_camp()
	assert_eq(_camp().field, 0, "alles besetzt")
	Server.remove_player(101)
	assert_eq(_camp().field, 2, "das frei gewordene Feld")


func test_public_zones_have_a_limit_per_player() -> void:
	var zone: Node3D = _main.get_node("World/BuildZone")
	for index: int in GameData.rules.max_public_buildings:
		Server.restore_building({"object_id": "bank%d" % index, "building_id": "sitzbank",
			"owner": Permissions.player_owner(_state().account_id),
			"position": [zone.global_position.x - 4.5 + (index % 4) * 2.0, zone.global_position.y, zone.global_position.z - 4 + int(index / 4.0)]})
	assert_eq(_count_builds(), GameData.rules.max_public_buildings)
	_state().inventory.add("holz", 6)
	_state().inventory.add("bretter", 2)
	_player.global_position = zone.global_position + Vector3(0, 0.1, 0)
	await wait_physics_frames(2)
	var spot: Transform3D = zone.global_transform.translated(Vector3(3, 0, 3))
	assert_false(Server.request_build(PLAYER_ID, "sitzbank", spot).ok)
	assert_true(Server.request_dismantle(PLAYER_ID, Server.find_building("bank0")).ok)
	assert_true(Server.request_build(PLAYER_ID, "sitzbank", spot).ok)


func test_world_save_leaves_camp_buildings_out() -> void:
	_start_camp()
	assert_true((await _build("lagerzelt", 0, 0)).ok)
	var session := SaveSession.new()
	var is_tent := func(data: Dictionary) -> bool: return data["building_id"] == "lagerzelt"
	assert_eq(Server.get_buildings_data().filter(is_tent).size(), 1, "Mitspieler sehen das Zelt")
	assert_eq(Server.get_buildings_data().filter(session._belongs_to_world).filter(is_tent).size(), 0)
	session.free()
