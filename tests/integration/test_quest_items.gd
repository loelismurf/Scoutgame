# Dinge, die man für eine Aufgabe aufhebt (Abfall, Äste, Laub; TaskSpot.clears_away): Sie liegen immer da, [E] gibt es aber nur
# mit der Aufgabe. Aufgehoben sind sie weg, für jede Person einzeln, bis es die Aufgabe wieder gibt.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const GUEST: int = 2
const QUEST_ID: String = "gt_seegrund"
const LITTER: Array[String] = ["AbfallSee1", "AbfallSee2", "AbfallSee3"]
const PICK_UPS: Array[String] = ["AbfallSee1", "AbfallSee2", "AbfallSee3", "AbfallBach1", "AbfallBach2",
	"AbfallBach3", "WegpflegeAst1", "WegpflegeAst2", "WegpflegeAst3", "WegpflegeAst4", "BrunnenLaub"]

var _main: Node
var _player: Player
var _guest: Node3D


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_guest = Node3D.new()
	_main.add_child(_guest)
	Server.register_player(GUEST, _guest)
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _spot(spot_name: String) -> TaskSpot:
	return _main.get_node("World/Interactables/" + spot_name)


func _visible_litter() -> Array[String]:
	return LITTER.filter(func(spot_name: String) -> bool: return _spot(spot_name).visible)


# Wo wird [E] angeboten?
func _offered_litter() -> Array[String]:
	return LITTER.filter(func(spot_name: String) -> bool: return (_spot(spot_name).get_node("Interactable") as Interactable).enabled)


# Fragt den Server direkt, wie es das Programm dieser Person tun würde.
func _pick_up(player_id: int, spot_name: String) -> bool:
	var node: Node3D = _player if player_id == PLAYER_ID else _guest
	node.global_position = _spot(spot_name).global_position + Vector3(0, 0.3, 0.8)
	return Server.request_interact(player_id, _spot(spot_name).get_node("Interactable") as Interactable).ok


func _wait_until_cleared() -> void:
	await wait_seconds(TaskSpot.CLEAR_SECONDS + 0.2)


func _log(player_id: int) -> QuestLog:
	return Server.get_state(player_id).quest_log


func test_1_without_quest_all_lies_there_but_nothing_is_offered() -> void:
	for spot_name: String in PICK_UPS:
		assert_true(_spot(spot_name).clears_away, "%s verschwindet beim Aufheben" % spot_name)
		assert_true(_spot(spot_name).visible, "%s liegt da" % spot_name)
		assert_false((_spot(spot_name).get_node("Interactable") as Interactable).enabled, "%s ohne [E]" % spot_name)
	assert_false(_pick_up(PLAYER_ID, "AbfallSee1"), "auch der Server lehnt ab")


func test_2_the_quest_of_somebody_else_changes_nothing() -> void:
	assert_true(_log(GUEST).accept(GameData.get_quest(QUEST_ID)))
	assert_eq(_offered_litter(), [] as Array[String], "kein [E] wegen einer fremden Aufgabe")
	assert_false(_pick_up(PLAYER_ID, "AbfallSee1"))
	assert_eq(_log(GUEST).get_step(QUEST_ID), 0)


func test_3_picked_up_litter_is_gone_only_for_oneself() -> void:
	assert_true(_log(PLAYER_ID).accept(GameData.get_quest(QUEST_ID)))
	var left: Array[String] = LITTER.duplicate()
	for spot_name: String in LITTER:
		assert_eq(_offered_litter(), [spot_name] as Array[String], "nur dieser Abfall ist dran")
		assert_true(_pick_up(PLAYER_ID, spot_name))
		left.erase(spot_name)
		await _wait_until_cleared()
		assert_eq(_visible_litter(), left, "%s ist weg, der Rest liegt noch da" % spot_name)
	assert_eq(_log(GUEST).get_step(QUEST_ID), 0, "der andere hat seinen Abfall noch")
	assert_true(_pick_up(GUEST, "AbfallSee1"), "und kann ihn aufheben")
	assert_eq(_log(GUEST).get_step(QUEST_ID), 1)


func test_4_new_litter_after_the_waiting_time() -> void:
	var quests: QuestLog = _log(PLAYER_ID)
	quests.handle_event(QuestEvent.new(QuestEvent.NPC_TALKED, "npc_boat_renter"), Server.get_state(PLAYER_ID).inventory)
	assert_false(quests.is_active(QUEST_ID), "abgeschlossen")
	await _wait_until_cleared()
	assert_eq(_visible_litter(), [] as Array[String], "der See bleibt vorerst sauber")
	var saved: Dictionary = quests.to_dict()
	saved["ready_at"][QUEST_ID] = ServerTime.now() - 1
	quests.load_from_dict(saved)
	Client.quests_changed.emit()
	await _wait_until_cleared()
	assert_eq(_visible_litter(), LITTER, "nach der Wartezeit liegt wieder Abfall da")
	assert_true(quests.accept(GameData.get_quest(QUEST_ID)), "wiederholbar")
	assert_eq(_offered_litter(), ["AbfallSee1"] as Array[String])
	assert_eq(_log(GUEST).get_step(QUEST_ID), 1, "unabhängig vom anderen")
