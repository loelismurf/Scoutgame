# Arbeiten mit Werkzeug: Melkschemel, Schermaschine, Misten, Herstellen (data/handwork/, HarvestStep.hand_tool) und die Wolle
# des Schafs, die nach dem Scheren weg ist und nachwächst.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/handwork"

var _main: Node
var _player: Player
var _animator: FigureAnimator


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.endless.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_animator = _player.get_node("Visual/Animator")
	await wait_physics_frames(3)


func after_each() -> void:
	remove_child(_main)
	_main.free()
	Server.reset()
	Server.endless.enabled = true
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _point(node_name: String) -> GatherPoint:
	return _main.get_node("World/GatherPoints/" + node_name)


func _stand_at(node: Node3D, away := Vector3(0.4, 0.1, 1.0)) -> void:
	_player.restore_transform(node.global_transform * away, 0.0)
	await wait_physics_frames(12)



func test_every_task_with_handwork_exists() -> void:
	var ids: Array[String] = []
	for quest: QuestData in GameData.get_all_quests():
		for objective: QuestObjective in quest.objectives:
			if objective is InteractObjective:
				ids.append((objective as InteractObjective).interaction_id)
	for work: Handwork in GameData.get_all_handwork():
		assert_true(FigureMoves.is_known(work.move), "%s: Bewegung %s" % [work.id, work.move])
		for place: String in work.used_at:
			if place.begins_with("craft:"):
				assert_false(GameData.get_recipes_for_station(place.trim_prefix("craft:")).is_empty(), place)
			elif place.begins_with("horse:"):
				assert_true(StablePanel.CARE.has(place.trim_prefix("horse:")), place)
			else:
				assert_true(ids.any(func(id: String) -> bool: return id.match(place)), "%s kommt in keiner Aufgabe vor" % place)


func test_milking_happens_on_the_stool_and_ends_where_it_began() -> void:
	var cow: GatherPoint = _point("KuhMelken")
	await _stand_at(cow)
	var before: Vector3 = _player.global_position
	cow._on_interacted(_player)
	assert_true(_animator.is_performing(FigureMoves.MILK))
	await wait_physics_frames(20)
	assert_almost_eq(_player.global_position.distance_to((cow.get_node("WorkPlace") as Node3D).global_position), 0.0, 0.25, "sitzt auf dem Schemel")
	assert_true(await wait_until(func() -> bool: return not _player.is_sitting(), 4.0), "steht von selbst wieder auf")
	assert_almost_eq(_player.global_position.distance_to(before), 0.0, 0.2, "und steht, wo sie vorher war")


func test_sheep_loses_its_wool_and_it_grows_back() -> void:
	var point: GatherPoint = _point("SchafScheren1")
	var sheep := point.get_node("Tier") as AnimalStand
	await _stand_at(point)
	sheep.process_mode = Node.PROCESS_MODE_ALWAYS  # ohne Bildschirm läuft das Tier sonst nicht (VisibleOnScreenEnabler3D)
	await wait_physics_frames(3)
	assert_almost_eq(sheep.get_wool(), 1.0, 0.01, "volle Wolle")
	point._on_interacted(_player)
	assert_true(_animator.is_performing(FigureMoves.SHEAR))
	assert_not_null(_player.find_child("HeldRightHand", true, false), "mit der Schermaschine in der Hand")
	assert_eq(Server.get_state(Server.LOCAL_PLAYER_ID).inventory.count("schermaschine"), 0, "sie liegt nur bereit")
	for hit: int in 20:
		if not point.is_available():
			break
		point._on_interacted(_player)
		await wait_until(func() -> bool: return not _animator.is_performing(), 3.0)
	assert_false(point.is_available(), "geschoren")
	assert_gt(Server.get_state(Server.LOCAL_PLAYER_ID).inventory.count("wolle"), 0)
	await wait_until(func() -> bool: return sheep.get_wool() < 0.05, 3.0)
	assert_lt(sheep.get_wool(), 0.05, "ohne Wolle")
	var mesh: MeshInstance3D = sheep.find_children("*", "MeshInstance3D", true, false)[0]
	assert_gt(mesh.get_blend_shape_value(mesh.find_blend_shape_by_name(AnimalStand.SHORN_SHAPE)), 0.9, "schmaler, ohne Locken")
	point.deplete_for(point.source.respawn_seconds * 0.5)
	assert_almost_eq(point.share_left(), 0.5, 0.02, "nach der halben Zeit ist sie halb nachgewachsen")
	point.respawn_now()
	assert_almost_eq(point.share_left(), 1.0, 0.001)


func test_task_with_a_tool_counts_when_it_hits() -> void:
	var spot := _main.get_node("World/Interactables/HofMist") as TaskSpot
	var interactable := spot.get_node("Interactable") as Interactable
	interactable.enabled = true
	await _stand_at(spot, Vector3(0, 0.1, 1.2))
	watch_signals(interactable)
	(_player.get_node("Interactor") as Interactor).current_target = interactable
	_player._use_target()
	assert_true(_animator.is_performing(FigureMoves.FORK), "mistet mit der Gabel")
	assert_signal_not_emitted(interactable, "interacted")
	await wait_until(func() -> bool: return get_signal_emit_count(interactable, "interacted") > 0, 3.0)
	assert_signal_emit_count(interactable, "interacted", 1, "zählt, wenn die Gabel zusticht")


func test_crafting_is_shown_at_the_station() -> void:
	Client.request_finished.emit(&"craft", true, "seil")
	assert_true(_animator.is_performing(FigureMoves.HAMMER), "an der Werkbank mit dem Hammer")
	assert_not_null(_player.find_child("HeldRightHand", true, false))
