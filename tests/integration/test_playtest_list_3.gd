# Dritte Liste aus dem Spieltest (29.12.2026): Bank auf dem Falkenhügel, junge Tannen, eigene Worte beim Abgeben.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const FIR_SEED: String = "61:"

var _main: Node
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false
	Server.endless.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	await wait_physics_frames(6)


func after_all() -> void:
	SaveSession.enabled = true
	Server.endless.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _go_to(place: Vector3) -> void:
	_player.global_position = place
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


func _talk(npc_name: String) -> TalkResult:
	var npc := _main.get_node("World/Interactables/" + npc_name) as Npc
	await _go_to(npc.global_position + Vector3(0, 0.1, 1.3))
	return Server.request_talk(PLAYER_ID, npc)


func test_bench_on_the_falkenhuegel() -> void:
	var shelter: Node3D = _main.get_node("World/UnterstandFalkenhuegel")
	var bench := shelter.get_node("Bench") as RestSpot
	await _go_to(bench.global_position - shelter.global_basis.z * 0.8 + Vector3(0, 0.1, 0))
	(bench.get_node("Interactable") as Interactable).interact(_player)
	await wait_physics_frames(3)
	assert_true(_player.is_sitting(), "man sitzt")
	var out: Vector3 = -shelter.global_basis.z
	assert_gt(-bench.seat_for(_player.global_position).basis.z.dot(out), 0.9, "Blick ins Tal, nicht an die Wand")
	_player.stand_up()


func test_resting_place_on_the_trail_is_a_real_bench() -> void:
	var place: Node = _main.get_node("World/Discoveries/RastplatzWanderweg/Landmark/Model")
	assert_is(place, RestSpot)


func test_young_firs_are_broken_by_hand() -> void:
	var field: HarvestField = _main.get_node("World/Harvest")
	(_main.get_node("World") as GameWorld).streamer.ensure_loaded_at(Vector3(-40, 0, 0))
	await wait_physics_frames(3)
	var firs: Array[HarvestSpot] = field.spots_near(Vector3(-60, 0, 0), 60.0).filter(func(spot: HarvestSpot) -> bool: return spot.id.begins_with(FIR_SEED))
	assert_gt(firs.size(), 10, "im Fuchsenwald wachsen junge Tannen")
	var fir: HarvestSpot = firs[0]
	await _go_to((_main.get_node("World") as GameWorld).ground_position(fir.place() + Vector3(0, 0, 1), 0.1))
	var before: int = _state().inventory.count("holz")
	var pause: float = GameData.rules.hit_interval_seconds
	GameData.rules.hit_interval_seconds = 0.0
	for index: int in 12:
		if field.phase_of(fir.id) == HarvestField.Phase.STANDING:
			assert_true(Server.request_harvest(PLAYER_ID, fir.id).ok)
	GameData.rules.hit_interval_seconds = pause
	assert_eq(field.phase_of(fir.id), HarvestField.Phase.GONE)
	assert_gt(_state().inventory.count("holz"), before, "gibt etwas Holz")


# Nichts, was wie ein Baum aussieht, ist nur Zier (E-128 und dritte Liste).
func test_no_tree_is_mere_decoration() -> void:
	var layers: Array[ScatterLayer] = (load("res://data/world/tannental.tres") as WorldData).scatter_layers + NatureSet.main().extra_layers
	for layer: ScatterLayer in layers:
		for scene: PackedScene in layer.scenes:
			var name: String = scene.resource_path.get_file()
			if (name.begins_with("tree_") and not name.contains("stump")) or name.contains("sapling"):
				assert_not_null(layer.harvest, "%s in «%s» kann man abbauen" % [name, layer.name])


func test_gisler_asks_for_berries_himself() -> void:
	_state().quest_log.load_from_dict({"active": {"main_2_2": {"step": 1, "progress": 0}}, "completed": ["main_1_6", "main_2_1"]})
	var talk: TalkResult = await _talk("Gisler")
	assert_string_contains(talk.text, "Bringst du mir 3")
	assert_string_contains(talk.text, "Waldrand", "er sagt, wo sie wachsen")
	assert_false("Bäcker Gisler" in talk.text, "er spricht nicht von sich selbst wie von jemand anderem")
	talk = await _talk("Imhof")
	assert_false("Bringst du mir" in talk.text, "Frau Imhof will die Beeren nicht")


func test_everyone_asks_for_deliveries_in_the_first_person() -> void:
	for quest: QuestData in GameData.get_all_quests():
		for step: int in quest.objectives.size():
			var delivery := quest.objectives[step] as DeliverObjective
			if delivery == null:
				continue
			_state().quest_log.load_from_dict({"active": {quest.id: {"step": step, "progress": 0}}})
			var text: String = Server._reminder_for_quest(_state(), quest, delivery.npc_id)
			assert_false(text.begins_with("Wir sind noch an"), "%s: %s" % [quest.id, text])


func test_ayla_sits_down_when_you_play() -> void:
	_state().quest_log.load_from_dict({"active": {"side_lagerlied": {"step": 0, "progress": 0}}})
	var ayla := _main.get_node("World/Interactables/Ayla") as Npc
	var place := _main.get_node("World/Geschichte/AylaAmFeuer") as StoryPresence
	await _go_to(ayla.global_position + Vector3(0, 0.1, 2))
	place.refresh()
	assert_true(ayla.visible, "von weitem ist sie noch dort, wo sie immer ist")
	await _go_to((_main.get_node("World/Interactables/Leihgitarre") as Node3D).global_position + Vector3(0, 0.1, 1.2))
	await wait_until(func() -> bool: return place.visible, 3.0)
	assert_true(place.visible, "wer zur Gitarre geht, bekommt Gesellschaft")
	assert_false(ayla.visible, "und sie steht nicht zweimal da")
	var guest := place.get_node("Ayla") as Npc
	assert_eq(guest.pose, FigureMoves.SIT_BENCH)
	var fire: Vector3 = (_main.get_node("World/Interactables/Feuerschale") as Node3D).global_position
	assert_gt(guest.global_basis.z.dot(guest.global_position.direction_to(fire)), 0.8, "sie schaut ins Feuer")


func test_old_saves_keep_the_fire_pit_quest() -> void:
	_state().quest_log.load_from_dict({"completed": ["main_2_2", "main_2_3"]})
	assert_true(_state().quest_log.is_completed("side_feuerstelle"), "sie heisst jetzt anders, ist aber erledigt")
	assert_true(_state().quest_log.can_accept(GameData.get_quest("main_3_1")), "die Geschichte geht ohne Feuerstelle weiter")
