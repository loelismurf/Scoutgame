# Chat und Moderation (Block D): Kanäle, Wortfilter (Sternchen), Datenfilter (blockiert), Spam-Schutz,
# Wiederholungen, Einstieg nur mit Schnellchat, Emotes, Stummschalten, Blockieren, Melden, Chatsperre.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID
const NEAR: int = 2
const FAR: int = 3

var _main: Node
var _player: Player
var _figures: Dictionary = {}
var _delivered: Array = []  # [Empfänger, Eintrag]
var _reports: Array[Dictionary] = []


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	Server.chat.delivered.connect(func(recipients: Array[int], entry: Dictionary) -> void:
		_delivered.append([recipients, entry]))
	Server.chat.reported.connect(func(report: Dictionary) -> void: _reports.append(report))
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	Server.chat.clear()
	Server.chat.now_override = 100000
	Server.chat.restore_moderation({})
	Server.groups.clear()
	Server.departments.clear()
	_delivered.clear()
	_reports.clear()
	_setup(ME, _player, "Fuchs")
	for player_id: int in [NEAR, FAR]:
		if not _figures.has(player_id):
			var figure := Node3D.new()
			_main.add_child(figure)
			_figures[player_id] = figure
		_setup(player_id, _figures[player_id], ["", "", "Dachs", "Eule"][player_id])
	_player.global_position = Vector3(0, 1, 8)
	(_figures[NEAR] as Node3D).global_position = Vector3(5, 1, 8)
	(_figures[FAR] as Node3D).global_position = Vector3(0, 1, 120)
	await wait_physics_frames(2)


func after_each() -> void:
	Server.chat.now_override = -1


func _setup(player_id: int, figure: Node3D, pfadiname: String) -> void:
	Server.register_player(player_id, figure)
	var state: PlayerState = Server.get_state(player_id)
	state.account_id = "acc_%d" % player_id
	state.pfadiname = pfadiname
	state.muted.clear()
	state.blocked.clear()
	state.quest_log.load_from_dict({"completed": [GameData.chat.free_chat_after_quest]})


func _last() -> Array:
	return _delivered.back() if not _delivered.is_empty() else [[], {}]


func test_local_channel_reaches_only_nearby_players() -> void:
	assert_true(Server.chat.request_send(ME, "local", "Hallo zusammen").ok)
	var recipients: Array = _last()[0]
	assert_true(ME in recipients and NEAR in recipients)
	assert_false(FAR in recipients, "Wer weit weg ist, liest nicht mit")
	assert_eq(_last()[1]["text"], "Hallo zusammen")
	assert_eq(_last()[1]["name"], "Fuchs")


func test_group_and_department_channels() -> void:
	assert_false(Server.chat.request_send(ME, "group", "Hallo").ok, "Ohne Gruppe liest niemand mit")
	Server.groups.request_invite(ME, NEAR)
	Server.groups.request_answer(NEAR, true)
	assert_true(Server.chat.request_send(ME, "group", "Treffen beim Heim").ok)
	assert_eq((_last()[0] as Array).size(), 2)
	assert_false(Server.chat.request_send(ME, "world", "Hallo alle").ok, "Es gibt keinen Welt-Chat")


func test_word_filter_censors_and_data_filter_blocks() -> void:
	var bad: String = GameData.blocked_words.words[0]
	assert_true(Server.chat.request_send(ME, "local", "du bist %s ok" % bad).ok)
	assert_false((_last()[1]["text"] as String).contains(bad), "Gesperrtes Wort durch Sternchen ersetzt")
	assert_string_contains(_last()[1]["text"], "*")
	var count: int = _delivered.size()
	assert_false(Server.chat.request_send(ME, "local", "ruf mich an 079 123 45 67").ok)
	assert_false(Server.chat.request_send(ME, "local", "schreib mir an a@b.ch").ok)
	assert_false(Server.chat.request_send(ME, "local", "x".repeat(GameData.chat.max_length + 1)).ok, "Zu lang")
	assert_eq(_delivered.size(), count, "Nichts davon wurde verteilt")


func test_spread_letters_are_censored_too() -> void:
	var bad: String = GameData.blocked_words.words[0]
	var spread: String = " ".join(bad.split(""))
	var censored: String = TextFilter.censor("hey %s du" % spread)
	assert_false(censored.contains(spread))
	assert_true(censored.begins_with("hey ") and censored.ends_with(" du"), "Der Rest bleibt stehen")
	assert_eq(TextFilter.censor("Wir marschieren los"), "Wir marschieren los", "Harmlose Wörter bleiben")


func test_spam_protection_and_repeats() -> void:
	for index: int in GameData.chat.burst_count:
		assert_true(Server.chat.request_send(ME, "local", "Nachricht %d" % index).ok)
	assert_false(Server.chat.request_send(ME, "local", "noch eine").ok, "Zu viele in kurzer Zeit")
	Server.chat.now_override += int(GameData.chat.burst_seconds * 1000.0) + 1
	assert_true(Server.chat.request_send(ME, "local", "wieder da").ok)
	assert_true(Server.chat.request_send(ME, "local", "wieder da").ok)
	assert_eq(_last()[1]["repeat"], 2, "Wiederholung wird zusammengefasst")


func test_new_players_only_have_quick_chat() -> void:
	Server.get_state(ME).quest_log.load_from_dict({})
	assert_false(Server.chat.request_send(ME, "local", "Hallo").ok, "Vor dem Einstieg kein freier Chat")
	assert_true(Server.chat.request_quick(ME, "local", 0).ok)
	assert_eq(_last()[1]["kind"], ChatService.KIND_QUICK)
	assert_true(Server.chat.request_emote(ME, "winken").ok)
	assert_eq(ChatBox.describe(_last()[1]), "Fuchs winkt.")
	assert_false(Server.chat.request_emote(ME, "gibts_nicht").ok)


func test_mute_and_block() -> void:
	assert_true(Server.chat.request_mute(NEAR, ME, true).ok)
	Server.chat.request_send(ME, "local", "Hallo")
	assert_false(NEAR in _last()[0], "Stummgeschaltet: liest nicht mehr mit")
	assert_true(Server.chat.request_mute(NEAR, ME, false).ok)
	assert_true(Server.chat.request_block(ME, NEAR, true).ok)
	Server.chat.request_send(NEAR, "local", "Hallo")
	assert_false(ME in _last()[0], "Blockiert: ich sehe nichts mehr")
	Server.chat.request_send(ME, "local", "Hallo?")
	assert_false(NEAR in _last()[0], "… und die blockierte Person auch nicht von mir")
	assert_false(Server.groups.request_invite(NEAR, ME).ok, "Keine Einladungen")
	assert_eq(Server.chat.safety_view(ME)["blocked"], [NEAR])
	var saved: Dictionary = Server.get_state(ME).to_dict()
	assert_eq(saved["blocked"], ["acc_2"], "Blockieren wird gespeichert")


func test_report_contains_context() -> void:
	Server.chat.request_send(NEAR, "local", "eine Nachricht")
	assert_false(Server.chat.request_report(ME, NEAR, "gibts nicht").ok, "Nur Gründe aus der Liste")
	assert_true(Server.chat.request_report(ME, NEAR, GameData.chat.report_reasons[0]).ok)
	assert_eq(_reports.size(), 1)
	assert_eq(_reports[0]["reported"], "acc_2")
	assert_eq((_reports[0]["context"] as Array).back()["text"], "eine Nachricht")


func test_chat_ban_blocks_free_chat_but_not_quick_chat() -> void:
	Server.chat.ban_chat("acc_1", 2.0)
	assert_false(Server.chat.request_send(ME, "local", "Hallo").ok)
	assert_true(Server.chat.request_quick(ME, "local", 1).ok)
	Server.chat.ban_chat("acc_1", 0.0)
	assert_true(Server.chat.request_send(ME, "local", "Hallo").ok)


func test_chat_box_shows_messages() -> void:
	var box: ChatBox = (_main.get_node("HUD") as Hud).get_chat_box()
	Server.chat.request_send(ME, "local", "Wer kommt mit?")
	await wait_process_frames(1)
	assert_string_contains(box.get_lines()[-1], "Fuchs: Wer kommt mit?")
	var bubble: Label3D = _player.get_node_or_null("ChatBubble")
	assert_not_null(bubble, "Sprechblase über der Figur")
	box.open()
	assert_true(box.is_open)
	box.close()
