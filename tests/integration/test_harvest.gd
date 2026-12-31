# Ressourcen abbauen (E-047, E-128): Baum fällen → Stamm zerlegen → vier Wachstumsgrössen, Steine ausgraben, Bäumchen von Hand.
# Alles läuft über Server.request_harvest – genau so, wie es die Spielerfigur tut.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/harvest"
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const TREE_SEED: String = "11:"
const ROCK_SEED: String = "25:"
const SAPLING_SEED: String = "48:"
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
				or spot.place().distance_to(_player.global_position)
				< best.place().distance_to(_player.global_position)):
			best = spot
	assert_not_null(best, "es gibt ein Objekt der Schicht %s" % seed_prefix)
	_player.restore_transform((_main.get_node("World") as GameWorld).ground_position(
		best.place() + Vector3(0, 0, 1.0), 0.1), 0.0)
	await wait_physics_frames(4)
	return best


func _hit(spot: HarvestSpot, times: int) -> void:
	for i: int in times:
		assert_true(Server.request_harvest(PLAYER_ID, spot.id).ok, "Schlag %d" % (i + 1))


# So viele gute Schläge braucht dieser Schritt gerade.
func _hits_needed(spot: HarvestSpot) -> int:
	var step: HarvestStep = _field.current_step(spot.id)
	var tool: ItemData = step.pick_tool(Server.get_state(PLAYER_ID).inventory)
	return maxi(roundi(step.hits_for(tool) * _field._work_factor(spot.id)), 1)


# Den nächsten Schritt ganz erledigen; ein Baum braucht dafür ein Beil.
func _fell(spot: HarvestSpot) -> void:
	if _field.current_step(spot.id).needs_tool and _count("beil") == 0:
		Server.get_state(PLAYER_ID).inventory.add("beil", 1)
	_hit(spot, _hits_needed(spot))


func test_felled_tree_falls_and_can_be_cut_up() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	assert_false(tree.shape.disabled, "stehender Baum: man stösst an den Stamm")
	Server.get_state(PLAYER_ID).inventory.add("beil", 1)
	_hit(tree, _hits_needed(tree) - 1)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.STANDING, "steht bis zum letzten Schlag")
	assert_eq(_count("holz"), 0, "vorher gibt es nichts")
	var first: int = _field.current_amount(tree.id)
	_hit(tree, 1)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.FALLEN, "der Baum liegt")
	assert_eq(_count("holz"), first)
	await wait_physics_frames(3)
	assert_true(tree.shape.disabled, "kein unsichtbarer Stamm mehr")

	var second: int = _field.current_amount(tree.id)
	_hit(tree, _hits_needed(tree))
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.GONE, "nur noch der Strunk")
	assert_eq(_count("holz"), first + second)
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


func test_big_trees_need_a_tool() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	assert_false(Server.request_harvest(PLAYER_ID, tree.id).ok, "nicht mit blossen Händen")
	assert_eq(_field.progress_of(tree.id), 0.0)
	await wait_physics_frames(2)
	assert_string_contains((_player.get_node("Interactor") as Interactor).current_target.prompt_text, "Beil oder Säge")
	Server.get_state(PLAYER_ID).inventory.add("saege", 1)
	assert_true(Server.request_harvest(PLAYER_ID, tree.id).ok, "eine Säge geht auch")


func test_bigger_trees_give_more_and_take_longer() -> void:
	var small: HarvestSpot = await _go_to_next(TREE_SEED)
	var big: HarvestSpot = small
	for spot: HarvestSpot in _field.spots_near(_player.global_position, 150.0):
		if spot.id.begins_with(TREE_SEED):
			small = spot if spot.transform.basis.get_scale().y < small.transform.basis.get_scale().y else small
			big = spot if spot.transform.basis.get_scale().y > big.transform.basis.get_scale().y else big
	Server.get_state(PLAYER_ID).inventory.add("beil", 1)
	assert_gt(_hits_needed(big), _hits_needed(small), "länger zum Fällen")
	for tree: HarvestSpot in [small, big]:
		_player.restore_transform(tree.place() + Vector3(0, 0.1, 1.0), 0.0)
		_fell(tree)
	assert_gt(_field.current_amount(big.id), _field.current_amount(small.id), "mehr Holz")


func test_better_tools_are_faster_and_give_a_little_more() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	var inventory: Inventory = Server.get_state(PLAYER_ID).inventory
	inventory.add("beil", 1)
	var hits: int = _hits_needed(tree)
	inventory.add("beil_3", 1)
	var best: ItemData = GameData.get_item("beil_3")
	assert_eq(_field.current_step(tree.id).pick_tool(inventory), best, "das beste Werkzeug zuerst")
	assert_eq(_field.current_step(tree.id).pick_tool(inventory, "saege"), best, "gewünschte Säge fehlt")
	assert_lt(_hits_needed(tree), hits)
	_fell(tree)
	assert_gt(_field.current_amount(tree.id, best), _field.current_amount(tree.id), "etwas mehr Holz")
	assert_true(best.is_kind_of(GameData.get_item("beil")) and best.level() == 3)
	assert_false(best.is_kind_of(GameData.get_item("saege")))


func test_poor_blows_count_less() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	Server.get_state(PLAYER_ID).inventory.add("beil", 1)
	Server.request_harvest(PLAYER_ID, tree.id, 0.4)
	var weak: float = _field.progress_of(tree.id)
	Server.request_harvest(PLAYER_ID, tree.id, 50.0)
	assert_almost_eq(_field.progress_of(tree.id) - weak, weak / 0.4, 0.001, "mehr als ein guter Schlag geht nicht")


func test_saplings_are_broken_by_hand() -> void:
	var sapling: HarvestSpot = await _go_to_next(SAPLING_SEED)
	assert_lt(sapling.transform.basis.get_scale().y, 0.4)
	_hit(sapling, sapling.data.first_step.hits_by_hand)
	assert_eq(_field.phase_of(sapling.id), HarvestField.Phase.GONE)
	assert_eq(_count("holz"), 1)
	# Auch ein nachgewachsener kleiner Baum geht ohne Werkzeug, und es bleibt kein Stamm liegen.
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	_fell(tree)
	_player.restore_transform(_player.global_position + Vector3(0, 0, 4), 0.0)
	_field.advance(tree.data.regrow_seconds)
	_field.advance(tree.data.growth_seconds)
	assert_eq(_field.stage_of(tree.id), 1)
	assert_false(_field.current_step(tree.id).needs_tool)
	_player.restore_transform(tree.place() + Vector3(0, 0.1, 1.0), 0.0)
	var before: int = _count("holz")
	_hit(tree, _field.current_step(tree.id).hits_by_hand)
	assert_eq(_field.phase_of(tree.id), HarvestField.Phase.GONE)
	assert_eq(_count("holz"), before + 1)


func test_rock_is_knocked_off_and_comes_back() -> void:
	var rock: HarvestSpot = await _go_to_next(ROCK_SEED)
	_hit(rock, rock.data.first_step.hits_by_hand)
	assert_eq(_count("stein"), rock.data.first_step.amount)
	assert_eq(_field.phase_of(rock.id), HarvestField.Phase.GONE)
	_player.restore_transform(_player.global_position + Vector3(0, 0, 4), 0.0)
	_field.advance(rock.data.regrow_seconds)
	assert_eq(_field.phase_of(rock.id), HarvestField.Phase.STANDING, "wieder da")
	assert_eq(_field.pack_all(), {})


func test_server_refuses_cheating() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	Server.get_state(PLAYER_ID).inventory.add("beil", 1)
	GameData.rules.hit_interval_seconds = 0.7
	assert_true(Server.request_harvest(PLAYER_ID, tree.id).ok)
	assert_false(Server.request_harvest(PLAYER_ID, tree.id).ok, "zu schnell hintereinander")
	GameData.rules.hit_interval_seconds = 0.0
	assert_false(Server.request_harvest(PLAYER_ID, "11:99999:99999").ok, "diesen Baum gibt es nicht")
	assert_false(Server.request_harvest(PLAYER_ID, "unsinn").ok)
	_player.restore_transform(_player.global_position + Vector3(0, 0, 8), 0.0)
	assert_false(Server.request_harvest(PLAYER_ID, tree.id).ok, "zu weit weg")
	assert_false(Client.handle_action(GUEST, &"harvest", [tree.id, 1.0, ""], WorldPosition.new()), "unbekannter Gast")


func test_full_backpack_wastes_no_work() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	var inventory: Inventory = Server.get_state(PLAYER_ID).inventory
	inventory.add("beil", 1)
	while inventory.can_add("stein", 1):
		inventory.add("stein", mini(inventory.get_free_space("stein"), 99))
	assert_false(Server.request_harvest(PLAYER_ID, tree.id).ok)
	assert_eq(_field.progress_of(tree.id), 0.0)


func _press(is_down: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = is_down
	Input.parse_input_event(event)


func test_holding_the_key_breaks_the_sapling_in_front() -> void:
	GameData.rules.hit_interval_seconds = 0.05
	_stop()
	await _start()  # Takt gilt ab dem Start
	var sapling: HarvestSpot = await _go_to_next(SAPLING_SEED)
	var interactor := _player.get_node("Interactor") as Interactor
	assert_not_null(interactor.current_target, "das Bäumchen lässt sich benutzen")
	assert_eq(interactor.current_target.prompt_text, "Bäumchen abbrechen")
	_press(true)
	await wait_until(func() -> bool: return _field.phase_of(sapling.id) != HarvestField.Phase.STANDING, 20.0)  # jeder Griff braucht seine Bewegung
	assert_eq(_field.phase_of(sapling.id), HarvestField.Phase.GONE, "gedrückt halten genügt")
	_press(false)
	await wait_physics_frames(3)


## Beil: Ein Schlag im grünen Feld zählt ganz, daneben gar nicht.
func test_axe_has_to_hit_the_target() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	Server.get_state(PLAYER_ID).inventory.add("beil", 1)
	var work: WorkGame = _player.work_game
	_press(true)
	_press(false)
	await wait_until(func() -> bool: return work.is_active(), 3.0)  # auf langsamen Computern kommt die Taste erst nach einigen Bildern an
	assert_eq(work.phase, WorkGame.Phase.AIM, "zuerst zielt man")
	assert_eq(_field.progress_of(tree.id), 0.0, "noch kein Schlag")
	work.marker = work.target
	work.press()
	assert_eq(work.result, WorkGame.Result.GOOD)
	await wait_until(func() -> bool: return work.phase == WorkGame.Phase.AIM, 3.0)
	var after_hit: float = _field.progress_of(tree.id)
	assert_almost_eq(after_hit, 1.0 / _hits_needed(tree), 0.001)
	work.marker = work.target + 0.5
	work.press()
	assert_eq(work.result, WorkGame.Result.MISS)
	await wait_until(func() -> bool: return work.phase == WorkGame.Phase.AIM, 3.0)
	assert_eq(_field.progress_of(tree.id), after_hit, "daneben zählt nicht")
	Input.action_press(&"move_back")
	await wait_physics_frames(4)
	Input.action_release(&"move_back")
	assert_false(work.is_active(), "weggehen hört auf")


## Säge: Beim Ziehen drücken, beim Stossen loslassen. Dauernd drücken klemmt.
func test_saw_wants_the_right_rhythm() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	Server.get_state(PLAYER_ID).inventory.add("saege", 1)
	var work: WorkGame = _player.work_game
	_press(true)
	await wait_until(func() -> bool: return work.result != WorkGame.Result.NONE, 5.0)
	assert_eq(work.result, WorkGame.Result.MISS, "immer gedrückt: Die Säge klemmt")
	assert_eq(_field.progress_of(tree.id), 0.0)
	var started: int = Engine.get_physics_frames()
	while _field.progress_of(tree.id) <= 0.0 and Engine.get_physics_frames() - started < 400:
		_press(work.is_pulling)
		await wait_physics_frames(1)
	assert_gt(_field.progress_of(tree.id), 0.0, "im Takt frisst sich die Säge durch")
	_press(false)
	work.stop()
	Server.get_state(PLAYER_ID).inventory.add("beil", 1)
	_press(true)
	_press(false)
	await wait_physics_frames(3)
	assert_eq(work.tool.id, "saege", "dasselbe Werkzeug wie vorher")
	work.switch_tool()
	assert_eq(work.tool.id, "beil")
	work.stop()


func test_nothing_grows_through_buildings() -> void:
	var tree: HarvestSpot = await _go_to_next(TREE_SEED)
	_fell(tree)
	var bench: Node3D = Server.restore_building({"object_id": Uuid.v4(), "building_id": "sitzbank",
		"position": [tree.place().x, tree.place().y, tree.place().z]})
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
	assert_gt(_count("holz"), 0)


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


func test_sapling_snaps_and_leaves_a_splintered_stub() -> void:
	var sapling: HarvestSpot = await _go_to_next(SAPLING_SEED)
	var step: HarvestStep = _field.current_step(sapling.id)
	_hit(sapling, 1)
	assert_true(_field._bends.has(sapling.id), "nach dem ersten Griff bleibt es schief")
	_hit(sapling, _hits_needed(sapling) - 1)
	assert_eq(_field.phase_of(sapling.id), HarvestField.Phase.GONE)
	var visual: Node3D = _field._visuals[sapling.id]
	assert_not_null(visual.get_node_or_null("Stub"), "der Stummel bleibt")
	assert_eq(visual.get_node("Stub").scene_file_path, step.snapped_stump.resource_path)
	var top := visual.get_node("Trunk") as Node3D
	assert_gt(top.global_basis.y.normalized().y, 0.5, "das Stück darüber steht zuerst noch")
	await wait_seconds(0.8)
	assert_lt(top.global_basis.y.normalized().y, 0.35, "und knickt dann um")
	await wait_seconds(1.6)
	assert_null(visual.get_node_or_null("Trunk"), "danach ist es aufgeräumt")


func test_dead_trees_can_be_felled() -> void:
	for layer: ScatterLayer in _field.streamer.world_data.scatter_layers:
		for scene: PackedScene in layer.scenes:
			if scene.resource_path.get_file().begins_with("tree_") and not scene.resource_path.contains("stump"):
				assert_not_null(layer.harvest, "%s (%s) lässt sich fällen" % [layer.name, scene.resource_path.get_file()])


func test_kept_trees_say_why() -> void:
	watch_signals(Events)
	for path: String in ["Nature/AlteBuche", "Nature/BaumhausBaum1"]:
		var kept := _main.get_node("World/%s/Kept" % path) as KeptTree
		kept.interact(_player)
		assert_signal_emitted_with_parameters(Events, "message_requested", [kept.title, kept.message])
		assert_false(kept.message.is_empty())
