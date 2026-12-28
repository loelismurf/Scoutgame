# Bauernhof auf der Alp Sonnenegg: alle Hofaufgaben in der echten Welt durchspielen, Tiere streicheln, Jungtiere.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")

var _main: Node
var _world: GameWorld
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	await wait_physics_frames(5)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _log() -> QuestLog:
	return Client.get_state().quest_log


func _stand_at(node: Node3D) -> void:
	_player.restore_transform(node.global_position + Vector3(0.9, 0.3, 0.9), 0.0)
	await wait_physics_frames(3)


func _npc(npc_id: String) -> Npc:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == npc_id:
			return npc
	return null


# Nimmt die Aufgabe an und erledigt jedes Ziel dort, wo es in der Welt steht.
func _play(quest_id: String) -> void:
	var quest: QuestData = GameData.get_quest(quest_id)
	await _stand_at(_npc(quest.giver_npc_id))
	assert_true(Server.request_accept_quest(1, quest_id).ok, "%s: annehmen" % quest_id)
	for step: int in quest.objectives.size():
		var objective: QuestObjective = quest.objectives[step]
		assert_eq(_log().get_step(quest_id), step, "%s: Schritt %d" % [quest_id, step])
		if objective is InteractObjective:
			await _use((objective as InteractObjective).interaction_id)
		elif objective is CollectObjective:
			await _collect(objective as CollectObjective)
		else:
			var npc: Npc = _npc(objective.get("npc_id"))
			await _stand_at(npc)
			Server.request_talk(1, npc)
	assert_false(_log().get_active_ids().has(quest_id), "%s: fertig" % quest_id)


func _use(interaction_id: String) -> void:
	for spot: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if spot.interaction_id == interaction_id:
			await _stand_at(spot.get_parent() as Node3D)
			assert_true((spot.get_parent() as Node3D).visible, "%s ist zu sehen" % interaction_id)
			spot.interact(_player)
			return
	fail_test("Keine Stelle für %s" % interaction_id)


func _collect(objective: CollectObjective) -> void:
	for point: GatherPoint in get_tree().get_nodes_in_group(GatherPoint.GROUP):
		if point.source.item != objective.item:
			continue
		await _stand_at(point)
		for blow: int in point.source.hits_by_hand:
			if point.is_available():
				Server.request_gather(1, point)
				await wait_seconds(GameData.rules.hit_interval_seconds + 0.05)
	for point: GatherPoint in get_tree().get_nodes_in_group(GatherPoint.GROUP):
		point.respawn_now()


func test_all_farm_quests_can_be_played() -> void:
	for quest_id: String in ["side_stallhilfe", "side_ferkel", "side_wolle", "side_nero"]:
		await _play(quest_id)


func test_stable_job_pays() -> void:
	(get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock).set_time(1, 9.0)
	var before: int = Client.get_state().progression.batzen
	await _play("job_stalldienst")
	assert_gt(Client.get_state().progression.batzen, before, "Lohn")


func test_piglet_hides_without_quest() -> void:
	for spot: String in ["Ferkel1", "Ferkel2", "Ferkel3"]:
		var piglet := _main.find_child(spot, true, false) as TaskSpot
		assert_not_null(piglet)
		assert_false(piglet.visible, spot)


func test_tame_animals_can_be_petted() -> void:
	var herd := _world.get_node("Tiere/Pferde") as AnimalHerd
	_player.restore_transform(_world.ground_position(herd.global_position) + Vector3.UP * 0.2, 0.0)
	herd.update_now()
	await wait_physics_frames(3)
	var horse: Animal = herd.animals()[0]
	watch_signals(Events)
	(horse.get_node("Streicheln") as Interactable).interact(_player)
	assert_signal_emitted_with_parameters(Events, "message_requested", [HorseManners.TITLE, HorseManners.WARNING])
	assert_ne(horse.current_move(), Animal.CALL, "fremde Pferde lässt man in Ruhe")
	var stables: Array[Node] = get_tree().get_nodes_in_group(HorseStable.GROUP)
	stables.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_to(horse.global_position) < b.global_position.distance_to(horse.global_position))
	HorseManners.ask_at(stables[0])  # der Reitstall in Lindwil gibt die Erlaubnis bis hinauf zur Alp
	(horse.get_node("Streicheln") as Interactable).interact(_player)
	HorseManners.forget()
	assert_eq(horse.current_move(), Animal.CALL)
	assert_eq(horse.state, Animal.State.PAUSE)


func test_young_animals_are_smaller() -> void:
	var grown := _world.get_node("Tiere/Schweine") as AnimalHerd
	var young := _world.get_node("Tiere/Ferkel") as AnimalHerd
	_player.restore_transform(_world.ground_position(grown.global_position + Vector3(-7, 0, 0)) + Vector3.UP * 0.2, 0.0)
	grown.update_now()
	young.update_now()
	await wait_physics_frames(2)
	assert_lt(young.animals()[0].size, grown.animals()[0].size * 0.6)
	for animal: Animal in grown.animals() + young.animals():
		assert_lt(animal.global_position.distance_to(_world.ground_position(grown.global_position)), 8.0, "bleibt im Gehege")
