# Rückmeldung beim Benutzen von Arbeitsstellen (TaskSpot) am Beispiel des Jobs «Wegpflege»:
# Wer [E] drückt, sieht immer, was passiert ist – oder warum nichts passiert.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const QUEST_ID: String = "job_wegpflege"

var _main: Node
var _player: Player
var _messages: Array[String] = []


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_main.get_node("World/Clock").paused = true
	Server.player_notified.connect(_on_player_notified)
	await wait_physics_frames(10)


func after_all() -> void:
	(GameData.get_quest(QUEST_ID).objectives[1] as InteractObjective).required_tool = null
	Server.player_notified.disconnect(_on_player_notified)
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _on_player_notified(player_id: int, text: String) -> void:
	if player_id == PLAYER_ID:
		_messages.append(text)


func _go_to(target: Node3D) -> void:
	_player.global_position = target.global_position + target.global_basis.z * 1.3 + Vector3(0, 0.1, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(4)


# Geht zum Ast und drückt [E] – so wie im Spiel über den Interactor der Figur.
func _press_e_at(branch: int) -> String:
	await _go_to(_main.get_node("World/Interactables/WegpflegeAst%d" % branch))
	var interactor: Interactor = _player.get_node("Interactor")
	assert_not_null(interactor.current_target, "Ast %d ist in Reichweite" % branch)
	_messages.clear()
	interactor.try_interact()
	return _messages.back() if not _messages.is_empty() else ""


func _step() -> int:
	return Server.get_state(PLAYER_ID).quest_log.get_step(QUEST_ID)


func test_1_without_quest_explains_where_to_get_it() -> void:
	var text: String = await _press_e_at(1)
	assert_string_contains(text, "Wegpflege im Fuchsenwald")
	assert_string_contains(text, "Rüegg")


func test_2_wrong_order_names_the_current_step() -> void:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == "npc_rueegg":
			await _go_to(npc)
	assert_true(Server.request_accept_quest(PLAYER_ID, QUEST_ID).ok)
	var text: String = await _press_e_at(3)
	assert_eq(_step(), 0, "Ast 3 zählt noch nicht")
	assert_eq(text, "Zuerst: Äste beim Waldrand wegräumen")


func test_3_right_branch_confirms_and_then_is_done() -> void:
	var text: String = await _press_e_at(1)
	assert_eq(_step(), 1)
	assert_eq(text, "Erledigt: Äste beim Waldrand wegräumen")
	text = await _press_e_at(1)
	assert_eq(text, "Hier hast du schon alles erledigt.")


func test_4_missing_tool_is_named() -> void:
	var objective := GameData.get_quest(QUEST_ID).objectives[1] as InteractObjective
	objective.required_tool = GameData.get_item("wanderstock")
	var text: String = await _press_e_at(2)
	assert_eq(_step(), 1, "ohne Werkzeug kein Fortschritt")
	assert_eq(text, "Werkzeug benötigt: Wanderstock")
	Server.get_state(PLAYER_ID).inventory.add("wanderstock", 1)
	text = await _press_e_at(2)
	assert_eq(_step(), 2, "mit Werkzeug geht es weiter")
