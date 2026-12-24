# Ressourcen abbauen (E-047): Baum fällen → Stamm zerlegen → vier Wachstumsgrössen, Steine abklopfen.
# Alles läuft über Server.request_harvest – genau so, wie es die Spielerfigur tut.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/harvest"
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const TREE_SEED: String = "11:"
const ROCK_SEED: String = "25:"
const GUEST: int = 77

var _main: Node
var _player: Player
var _field: HarvestField
var _hit_interval: float


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.endless.enabled = false
	_hit_interval = GameData.rules.hit_interval_seconds
	GameData.rules.hit_interval_seconds = 0.0
	await _start()


func after_each() -> void:
	_stop()
	GameData.rules.hit_interval_seconds = _hit_interval
	Server.endless.enabled = true
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _start() -> void:
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_field = _main.get_node("World/Harvest")
	(_main.get_node("World") as GameWorld).streamer.ensure_loaded_at(Vector3(-40, 0, 0))  # Fuchsenwald
	await wait_physics_frames(3)


func _stop() -> void:
	remove_child(_main)
	_main.free()
	Server.reset()


func _count(item_id: String) -> int:
	return Server.get_state(PLAYER_ID).inventory.count(item_id)


# Nächstes Objekt einer Schicht (Anfang der Kennung), die Figur steht danach 1 m daneben und schaut hin.
func _go_to_next(seed_prefix: String) -> HarvestSpot:
	var best: HarvestSpot = null
	for spot: HarvestSpot in _field.spots_near(_player.global_position, 120.0):
		if spot.id.begins_with(seed_prefix) and (best == null
				or spot.transform.origin.distance_to(_player.global_position)
				< best.transform.origin.distance_to(_player.global_position)):
			best = spot
	assert_not_null(best, "es gibt ein Objekt der Schicht %s" % seed_prefix)
	_player.restore_transform((_main.get_node("World") as GameWorld).ground_position(
		best.transform.origin + Vector3(0, 0, 1.0), 0.1), 0.0)
	await wait_physics_frames(4)
	return best


func _hit(spot: HarvestSpot, times: int) -> void:
	for i: int in times:
		assert_true(Server.request_harvest(PLAYER_ID, spot.id).ok, "Schlag %d" % (i + 1))


func _fell(spot: HarvestSpot) -> void:
	_hit(spot, spot.data.first_step.hits_by_hand)


func test_felled_tree_falls_and_can_be_cut_up() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	assert_false(tree.shape.disabled, "stehender Baum: man stösst an den Stamm")
	_hit(tree, tree.data.first_step.hits_by_hand - 1)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.STANDING, "steht bis zum letzten Schlag")
	assert_eq(_count("holz"), 0, "vorher gibt es nichts")
	_hit(tree, 1)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.FALLEN, "der Baum liegt")
	assert_eq(_count("holz"), tree.data.first_step.amount)
	await wait_physics_frames(3)
	assert_true(tree.shape.disabled, "kein unsichtbarer Stamm mehr")

	_hit(tree, tree.data.fallen_step.hits_by_hand)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.GONE, "nur noch der Strunk")
	assert_eq(_count("holz"), tree.data.first_step.amount + tree.data.fallen_step.amount)
	assert_false(Server.request_harvest(PLAYER_ID, tree.id).ok, "am Strunk gibt es nichts mehr")


func test_tree_grows_back_in_four_sizes() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	_fell(tree)
	_player.restore_transform(_player.global_position + Vector3(0, 0, 4), 0.0)
	_field.advance(tree.data.regrow_seconds)
	for stage: int in tree.data.growth.size() - 1:
		assert_eq(_field.phase_of(tree.id), HarvestField.Phase.STANDING)
		assert_eq(_field.stage_of(tree.id), stage, "Wachstumsgrösse %d" % (stage + 1))
		await wait_physics_frames(2)
		assert_eq(tree.shape.disabled, not tree.data.growth[stage].solid, "Kollision passt zur Grösse")
		_field.advance(tree.data.growth_seconds)
	assert_eq(_field.stage_of(tree.id), tree.data.growth.size() - 1, "ausgewachsen")
	assert_eq(_field.pack_all(), {}, "wie unberührt: kein Eintrag mehr")


func test_young_tree_gives_less() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	_fell(tree)
	var before: int = _count("holz")
	var here: Vector3 = _player.global_position
	_player.restore_transform(here + Vector3(0, 0, 4), 0.0)
	_field.advance(tree.data.regrow_seconds)
	_player.restore_transform(here, 0.0)
	await wait_physics_frames(2)
	_hit(tree, 1)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.GONE, "Schössling: ein Schlag, kein Stamm")
	assert_eq(_count("holz"), before, "und kein Holz")


func test_tool_halves_the_work() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	Server.get_state(PLAYER_ID).inventory.add("beil", 1)
	_hit(tree, tree.data.first_step.hits_with_tool)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.FALLEN)
	assert_lt(tree.data.first_step.hits_with_tool, tree.data.first_step.hits_by_hand)


func test_rock_is_knocked_off_and_comes_back() -> void:
	var rock: HarvestSpot = await _go_to_next(ROCK_SEED)
	_fell(rock)
	assert_eq(_count("stein"), rock.data.first_step.amount)
	assert_eq(_field.phase_of(rock.id), HarvestField.Phase.GONE)
	_player.restore_transform(_player.global_position + Vector3(0, 0, 4), 0.0)
	_field.advance(rock.data.regrow_seconds)
	assert_eq(_field.phase_of(rock.id), HarvestField.Phase.STANDING, "wieder da")
	assert_eq(_field.pack_all(), {})


func test_server_refuses_cheating() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	GameData.rules.hit_interval_seconds = 0.7
	assert_true(Server.request_harvest(PLAYER_ID, tree.id).ok)
	assert_false(Server.request_harvest(PLAYER_ID, tree.id).ok, "zu schnell hintereinander")
	GameData.rules.hit_interval_seconds = 0.0
	assert_false(Server.request_harvest(PLAYER_ID, "11:99999:99999").ok, "diesen Baum gibt es nicht")
	assert_false(Server.request_harvest(PLAYER_ID, "unsinn").ok)
	_player.restore_transform(_player.global_position + Vector3(0, 0, 8), 0.0)
	assert_false(Server.request_harvest(PLAYER_ID, tree.id).ok, "zu weit weg")
	assert_false(Client.handle_action(GUEST, &"harvest", [tree.id], Vector3.ZERO), "unbekannter Gast")


func test_full_backpack_wastes_no_work() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	var inventory: Inventory = Server.get_state(PLAYER_ID).inventory
	while inventory.can_add("stein", 1):
		inventory.add("stein", mini(inventory.get_free_space("stein"), 99))
	assert_false(Server.request_harvest(PLAYER_ID, tree.id).ok)
	assert_eq(_field.progress_of(tree.id), 0.0)


func test_holding_the_key_fells_the_tree_in_front() -> void:
	GameData.rules.hit_interval_seconds = 0.05
	_stop()
	await _start()  # Takt gilt ab dem Start
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	var interactor := _player.get_node("Interactor") as Interactor
	assert_not_null(interactor.current_target, "der Baum lässt sich benutzen")
	assert_eq(interactor.current_target.prompt_text, "Baum fällen")
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await wait_until(func() -> bool: return _field.phase_of(tree.id) != HarvestField.Phase.STANDING, 20.0)  # jeder Schlag braucht seine Bewegung
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.FALLEN, "gedrückt halten genügt")
	var release := InputEventAction.new()
	release.action = &"interact"
	Input.parse_input_event(release)
	await wait_physics_frames(3)


func test_nothing_grows_through_buildings() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	_fell(tree)
	var bench: Node3D = Server.restore_building({"object_id": Uuid.v4(), "building_id": "sitzbank",
		"position": [tree.transform.origin.x, tree.transform.origin.y, tree.transform.origin.z]})
	_field.advance(tree.data.regrow_seconds)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.CLEARED, "unter der Bank wächst nichts")
	Server.forget_building(bench.get_meta(&"object_id"))
	_player.restore_transform(_player.global_position + Vector3(0, 0, 4), 0.0)
	_field.advance(HarvestField.RETRY_SECONDS)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.STANDING, "Bank weg: der kleine Baum kommt")
	assert_eq(_field.stage_of(tree.id), 0)


func test_felled_tree_is_saved() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	var tree_id: String = tree.id
	_fell(tree)
	_stop()
	await _start()
	assert_eq(_field.phase_of(tree_id), HarvestField.Phase.FALLEN, "liegt nach dem Neustart noch da")
	assert_eq(_count("holz"), 1)


func test_client_shows_what_the_server_reports() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	_fell(tree)
	var packed: Dictionary = _field.pack_all()
	_field.regrow_all()
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.STANDING)
	_field.restore(packed)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.FALLEN, "Stand vom Server übernommen")
	_field.apply_state(tree.id, [])
	assert_eq(_field.pack_all(), {}, "leere Meldung = ausgewachsen")
	_field.apply_state("999:1:1", [1, 0, 5.0, 0.0, 0.0, 0.0, 0.0])
	assert_eq(_field.pack_all(), {}, "unbekannte Schicht wird übergangen")


func test_state_survives_zone_reload() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	var tree_id: String = tree.id
	_fell(tree)
	var streamer: WorldStreamer = (_main.get_node("World") as GameWorld).streamer
	streamer.set_vegetation_density(0.5)  # baut alle Zonen neu auf
	await wait_process_frames(3)
	assert_ne(_field.get_spot(tree_id), tree, "Zone wurde neu geladen")
	assert_eq(_field.phase_of(tree_id), HarvestField.Phase.FALLEN)
	assert_true(_field.get_spot(tree_id).shape.disabled)
