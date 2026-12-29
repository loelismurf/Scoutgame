# Feuerwache (E-130): Wer Feuer macht, passt auf, wird beim Weggehen gewarnt und kann die Wache übergeben.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/fire_watch"
const ME: int = Server.LOCAL_PLAYER_ID
const GUEST: int = 77

var _main: Node
var _player: Player
var _fire: Campfire


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_fire = _main.get_node("World/Interactables/Feuerschale")
	Server.get_state(ME).quest_log.load_from_dict({"completed": ["main_1_5"]})  # vorher ist sie verwittert
	await _stand(1.4)


func after_each() -> void:
	_main.free()
	Server.reset()
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


# So viele Meter neben das Feuer stehen.
func _stand(distance: float) -> void:
	var world := _main.get_node("World") as GameWorld
	_player.restore_transform(world.ground_position(_fire.global_position + Vector3(0, 0, distance), 0.1), 0.0)
	await wait_physics_frames(3)


func _light() -> void:
	_fire._on_interactable_interacted(_player)
	assert_true(_fire.is_lit, "das Feuer brennt")


func test_leaving_the_fire_warns_and_then_it_goes_out() -> void:
	watch_signals(Server)
	_light()
	assert_eq(Client.fire_at(_fire)["keeper"], ME)
	Server.fires.tick(1.0)
	assert_signal_not_emitted(Server, "player_message")
	await _stand(FireWatch.CONFIG.warn_distance + 4.0)
	Server.fires.tick(1.0)
	Server.fires.tick(1.0)
	assert_signal_emit_count(Server, "player_message", 1, "eine Warnung genügt")
	assert_true(_fire.is_lit, "noch brennt es")
	await _stand(1.4)
	Server.fires.tick(1.0)
	await _stand(FireWatch.CONFIG.warn_distance + 4.0)
	Server.fires.tick(1.0)
	assert_signal_emit_count(Server, "player_message", 2, "wer zurückkommt und wieder geht, wird wieder gewarnt")
	Server.fires.tick(FireWatch.CONFIG.lost_seconds)
	assert_false(_fire.is_lit, "jemand hat es gelöscht")


func test_dousing_ends_the_watch() -> void:
	_light()
	Client.fire_watch("douse", _fire)
	assert_false(_fire.is_lit)
	assert_true(Client.fire_at(_fire).is_empty())
	watch_signals(Server)
	await _stand(FireWatch.CONFIG.warn_distance + 4.0)
	Server.fires.tick(1.0)
	assert_signal_not_emitted(Server, "player_message")


func test_a_figure_takes_over_and_stays() -> void:
	_light()
	var npc: Npc = _main.get_node("World/Interactables/Eule")
	npc.visible = true
	npc.global_position = _fire.global_position + Vector3(2.5, 0, 0)
	assert_true(_fire.side_actions().any(func(action: Dictionary) -> bool: return "Eule" in action["text"]), "steht zur Auswahl")
	Client.fire_watch("npc", _fire, npc)
	assert_true(npc.is_held)
	assert_eq(Client.fire_at(_fire)["name"], npc.data.display_name)
	var place: Vector3 = npc.global_position
	watch_signals(Server)
	await _stand(FireWatch.CONFIG.warn_distance + 4.0)
	await wait_physics_frames(20)
	Server.fires.tick(1.0)
	assert_signal_not_emitted(Server, "player_message", "jetzt darf man gehen")
	assert_almost_eq(npc.global_position, place, Vector3.ONE * 0.05, "die Figur bleibt beim Feuer")
	Server.talks.begin(ME, npc)
	Server.talks.end(ME)
	assert_true(npc.is_held, "auch nach einem Gespräch")
	Server.fires.tick(FireWatch.CONFIG.npc_seconds)
	assert_false(_fire.is_lit, "irgendwann löscht sie es")
	assert_false(npc.is_held, "und geht weiter")


func test_a_friend_has_to_agree() -> void:
	var sync: PlayerSync = _main.get_node("PlayerSync")
	sync.server_add_player(GUEST, "Dachs", "")
	sync.server_teleport(GUEST, WorldPosition.of(_fire.global_position + Vector3(-2, 0.2, 0)), 0.0)
	_light()
	Client.fire_watch("ask", _fire, GUEST)
	assert_false(Server.asks.view_of(GUEST).is_empty(), "wird gefragt")
	assert_eq(Client.fire_at(_fire)["keeper"], ME, "noch passe ich auf")
	Server.asks.request_answer(GUEST, false)
	assert_eq(Client.fire_at(_fire)["keeper"], ME, "abgelehnt")
	assert_false(Server.fires.request_ask_player(ME, _fire, GUEST).ok, "nicht gleich nochmals fragen")
	Server.asks.tick(AskService.CONFIG.pause_seconds)
	assert_true(Server.fires.request_ask_player(ME, _fire, GUEST).ok)
	assert_true(Server.asks.request_answer(GUEST, true).ok)
	assert_eq(Client.fire_at(_fire)["keeper"], GUEST)
	assert_false(Server.fires.request_douse(ME, _fire).ok, "jetzt entscheidet die neue Wache")
	sync.server_remove_player(GUEST)
	assert_false(_fire.is_lit, "ist die Wache weg, geht das Feuer aus")


func test_asks_run_out_and_the_card_answers() -> void:
	watch_signals(Server)

	var sync: PlayerSync = _main.get_node("PlayerSync")
	sync.server_add_player(GUEST, "Dachs", "")
	var answers: Array[bool] = []
	assert_true(Server.asks.open(GUEST, ME, "Kommst du?", func() -> void: answers.append(true)).ok)
	var card: AskCard = _main.find_children("*", "AskCard", true, false)[0]
	assert_true(card.visible, "die Karte erscheint")
	var key := InputEventAction.new()
	key.action = AskCard.YES_ACTION
	key.pressed = true
	Input.parse_input_event(key)
	await wait_process_frames(3)
	assert_eq(answers, [true] as Array[bool])
	assert_false(card.visible)
	Server.asks.tick(AskService.CONFIG.pause_seconds)
	Server.asks.open(GUEST, ME, "Kommst du?", func() -> void: answers.append(true))
	Server.asks.tick(AskService.CONFIG.answer_seconds)
	assert_false(card.visible, "ohne Antwort verfällt die Anfrage")
	assert_eq(answers.size(), 1)


# Der Baumstamm daneben wärmt nur, wenn es wirklich brennt.
func test_resting_warms_only_at_a_burning_fire() -> void:
	var log_seat := _main.get_node("World/Interactables/RestLogFeuer") as RestSpot
	assert_false(log_seat.has_fire())
	assert_eq(log_seat.current_message(), log_seat.message_without_fire, "kalte Feuerstelle: keine Wärme")
	_light()
	assert_eq(log_seat.current_message(), log_seat.message, "jetzt wärmt sie")
