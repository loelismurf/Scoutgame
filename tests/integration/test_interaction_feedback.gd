# Rückmeldung beim Benutzen von Arbeitsstellen (TaskSpot) am Beispiel des Jobs «Wegpflege»:
# [E] gibt es nur, wo gerade etwas zu tun ist. Wer es drückt, sieht immer, was passiert ist – oder warum nichts passiert.
# Weggeräumte Äste sind weg und liegen erst nach der Wartezeit wieder da.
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


func _branch(number: int) -> TaskSpot:
	return _main.get_node("World/Interactables/WegpflegeAst%d" % number) as TaskSpot


# Geht zum Ast und schaut, ob [E] angeboten wird.
func _is_offered_at(number: int) -> bool:
	await _go_to(_branch(number))
	return (_player.get_node("Interactor") as Interactor).current_target != null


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


func _go_to_npc(npc_id: String) -> Npc:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == npc_id and npc.is_visible_in_tree():
			await _go_to(npc)
			return npc
	return null


func test_1_without_quest_there_is_nothing_to_press() -> void:
	assert_true(_branch(1).visible, "Die Äste liegen da")
	assert_false(await _is_offered_at(1), "ohne Aufgabe kein [E]")


func test_2_only_the_current_step_is_offered() -> void:
	await _go_to_npc("npc_rueegg")
	assert_true(Server.request_accept_quest(PLAYER_ID, QUEST_ID).ok)
	assert_false(await _is_offered_at(3), "Ast 3 ist noch nicht dran")
	assert_eq(_step(), 0)


func test_3_saw_is_needed_and_sold_in_the_village_shop() -> void:
	assert_eq(Server.get_state(PLAYER_ID).inventory.count("saege"), 0)
	var text: String = await _press_e_at(1)
	assert_eq(_step(), 0, "ohne Säge kein Fortschritt")
	assert_eq(text, "Werkzeug benötigt: Säge")
	await _go_to_npc("npc_imhof")
	assert_true(Server.request_buy(PLAYER_ID, "dorfladen", "saege", 1).ok, "Startgeld reicht für die Säge")


func test_4_cleared_branch_disappears() -> void:
	var text: String = await _press_e_at(1)
	assert_eq(_step(), 1)
	assert_eq(text, "Erledigt: Äste beim Waldrand wegräumen")
	await wait_seconds(TaskSpot.CLEAR_SECONDS + 0.2)
	assert_false(_branch(1).visible, "weggeräumt ist weg")
	assert_true(_branch(2).visible, "der nächste liegt noch da")
	assert_false(await _is_offered_at(1))
	assert_eq(Server.get_state(PLAYER_ID).inventory.count("saege"), 1, "die Säge wird nicht verbraucht")


func test_5_path_stays_clean_until_the_waiting_time_is_over() -> void:
	for number: int in [2, 3, 4]:
		await _press_e_at(number)
	var rueegg: Npc = await _go_to_npc("npc_rueegg")
	Server.request_talk(PLAYER_ID, rueegg)
	var quests: QuestLog = Server.get_state(PLAYER_ID).quest_log
	assert_false(quests.is_active(QUEST_ID), "abgeschlossen")
	assert_gt(quests.seconds_until_ready(QUEST_ID), 0, "Der Weg ist noch sauber")
	assert_false(Server.request_accept_quest(PLAYER_ID, QUEST_ID).ok, "darum gibt es die Aufgabe noch nicht wieder")
	await wait_seconds(TaskSpot.CLEAR_SECONDS + 0.2)
	for number: int in [1, 2, 3, 4]:
		assert_false(_branch(number).visible, "Ast %d bleibt weg" % number)
	var saved: Dictionary = quests.to_dict()
	var ready_at: Dictionary = saved["ready_at"]
	ready_at[QUEST_ID] = ServerTime.now() - 1
	quests.load_from_dict(saved)
	Client.quests_changed.emit()
	await wait_seconds(TaskSpot.CLEAR_SECONDS + 0.2)
	assert_true(_branch(1).visible, "Nach der Wartezeit liegt wieder etwas da")
	assert_true(Server.request_accept_quest(PLAYER_ID, QUEST_ID).ok)
