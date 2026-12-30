# Grundlage der Tests, die Aufgaben im echten Spiel durchspielen (test_story_middle.gd, test_story_late.gd, test_step_quests.gd):
# Jedes Ziel wird über die Server-Anfragen erreicht, wie es Welt-Objekte und Fenster auch tun. Orte und Figuren müssen
# also wirklich in der Welt stehen und zu sehen sein.
class_name QuestPlayTest
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID

var _main: Node
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	await wait_physics_frames(10)
	_state().account_id = "test-konto"  # Mitbauen braucht ein Konto (sonst vergibt es SaveSession)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _state() -> PlayerState:
	return Server.get_state(PLAYER_ID)


func _quests() -> QuestLog:
	return _state().quest_log


func _stand_at(place: Vector3) -> void:
	_player.global_position = place
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(3)


# Alles, was ein sichtbares Ziel dieser Art ist (genau wie die Markierung im Spiel).
func _target(objective: QuestObjective) -> Node3D:
	var found: Array[Node3D] = (_main.get_node("QuestMarkers") as QuestMarkers).find_targets(objective)
	return found[0] if not found.is_empty() else null


func _press(interaction_id: String) -> RequestResult:
	for spot: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if spot.interaction_id == interaction_id and spot.is_visible_in_tree():
			await _stand_at(spot.global_position + Vector3(0.6, 0.2, 0.6))
			return Server.request_interact(PLAYER_ID, spot)
	return RequestResult.failure("«%s» ist nicht zu sehen" % interaction_id)


# Eine Aufgabe bei der Figur holen, die sie vergibt.
func _accept(quest: QuestData) -> bool:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == quest.giver_npc_id and npc.is_visible_in_tree() and not npc.is_in_scene:
			await _stand_at(npc.global_position + Vector3(0.9, 0.1, 0.6))
			var talk: TalkResult = Server.request_talk(PLAYER_ID, npc)
			if talk != null and quest in talk.offers:
				return Server.request_accept_quest(PLAYER_ID, quest.id).ok
	return false


# Spielt eine Aufgabe zu Ende. Gibt false zurück, wenn es bei einem Ziel nicht weitergeht.
func _play(quest_id: String) -> bool:
	assert_true(_quests().is_active(quest_id), "%s beginnt von selbst" % quest_id)
	var quest: QuestData = GameData.get_quest(quest_id)
	while _quests().is_active(quest_id):
		var step: int = _quests().get_step(quest_id)
		await _reach(quest.objectives[step])
		if _quests().is_active(quest_id) and _quests().get_step(quest_id) == step:
			fail_test("%s: Bei Ziel %d geht es nicht weiter (%s)" % [quest_id, step, quest.objectives[step].description])
			return false
	return true


func _reach(objective: QuestObjective) -> void:
	if objective is TalkObjective or objective is DeliverObjective:
		if objective is DeliverObjective:
			_give((objective as DeliverObjective).item.id, (objective as DeliverObjective).amount)
		var npc := _target(objective) as Npc
		assert_not_null(npc, objective.description)
		if npc != null:
			await _stand_at(npc.global_position + Vector3(0.9, 0.1, 0.6))
			Server.request_talk(PLAYER_ID, npc)
	elif objective is InteractObjective:
		var result: RequestResult = await _press((objective as InteractObjective).interaction_id)
		assert_true(result.ok, result.message)
	elif objective is GoToObjective:
		var place: Node3D = _target(objective)
		assert_not_null(place, objective.description)
		if place != null:
			await _stand_at(place.global_position + Vector3(30, 6, 0))
			await _stand_at(place.global_position + Vector3(0, 0.3, 0))
			await wait_physics_frames(6)
	elif objective is CollectObjective:
		_give((objective as CollectObjective).item.id, (objective as CollectObjective).amount)
	elif objective is CraftObjective:
		await _craft(objective as CraftObjective)
	elif objective is MinigameObjective:
		var id: String = (objective as MinigameObjective).minigame_id.replace("*", "samariter")
		for index: int in (objective as MinigameObjective).amount:
			Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.MINIGAME_DONE, id))
	elif objective is KnotExamObjective:
		var talk: TalkResult = await _talk_to((objective as KnotExamObjective).npc_id)
		if talk != null:
			var shown: RequestResult = Server.request_show_knot(PLAYER_ID, talk.knot_exam, PackedInt32Array(GameData.get_knot(talk.knot_exam).order))
			assert_true(shown.ok, "%s: %s" % [objective.description, shown.message])
	elif objective is MapObjective:
		assert_true(Server.request_mark_map(PLAYER_ID, (objective as MapObjective).map_position).ok, objective.description)
	elif objective is SignatureObjective:
		for question_id: String in (objective as SignatureObjective).missing(_state().progression):
			var knowledge: KnowledgeData = GameData.get_knowledge(question_id)
			await _talk_to(knowledge.examiner)
			var signed: RequestResult = Server.request_answer(PLAYER_ID, question_id, knowledge.correct)
			assert_true(signed.ok, "%s: %s" % [question_id, signed.message])
	elif objective is CountObjective:
		for index: int in (objective as CountObjective).amount:
			Server.count_stat(PLAYER_ID, (objective as CountObjective).counter)
	else:
		fail_test("Dieses Ziel spielt der Test selbst: %s" % objective.description)
	await wait_physics_frames(2)


# Zu dieser Figur gehen und sie ansprechen (null = sie ist nirgends zu sehen).
func _talk_to(npc_id: String) -> TalkResult:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == npc_id and npc.is_visible_in_tree():
			await _stand_at(npc.global_position + Vector3(0.9, 0.1, 0.6))
			return Server.request_talk(PLAYER_ID, npc)
	fail_test("%s ist nirgends zu sehen" % npc_id)
	return null


# An der nächsten Werkbank, Feuerstelle … herstellen. Das Material kommt aus dem Nichts, der Rest ist echt.
func _craft(objective: CraftObjective) -> void:
	var station := _target(objective) as CraftingStation
	assert_not_null(station, objective.description)
	if station == null:
		return
	await _stand_at(station.global_position + Vector3(0.6, 0.2, 0.6))
	for recipe: RecipeData in GameData.get_recipes_for_station(station.station_id):
		if recipe.result.item == objective.item:
			for round_index: int in ceili(objective.amount / float(recipe.result.amount)):
				for part: ItemAmount in recipe.ingredients:
					_state().inventory.add(part.item.id, part.amount)
				var result: RequestResult = Server.request_craft(PLAYER_ID, recipe.id)
				assert_true(result.ok, "%s: %s" % [objective.description, result.message])
			return


func _give(item_id: String, amount: int) -> void:
	_state().inventory.add(item_id, amount)
	Server._process_quest_event(PLAYER_ID, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))


func _start_after(quest_id: String) -> void:
	var done: Array[String] = []
	for chapter: StoryChapterData in GameData.get_story_chapters():
		for id: String in chapter.quest_ids:
			done.append(id)
			if id == quest_id:
				_quests().load_from_dict({"completed": done})
				Server.start_story(PLAYER_ID)
				return
