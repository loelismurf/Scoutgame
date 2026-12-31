# Gruppenquests (Block D): Spielgruppen (einladen, annehmen, verlassen), geteilte Einzelaktionen,
# Teamwork-Bonus, Koop-Mission Seilbrücke zu zweit und solo mit NPC-Begleitung.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID
const FRIEND: int = 2
const OTHER: int = 3

var _main: Node
var _player: Player
var _figures: Dictionary = {}
var _bridge: RopeBridge
var _companions: CompanionManager


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_bridge = _main.get_node("World/RopeBridgeTannbach")
	_companions = _main.get_node("World/Companions")
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	Server.groups.clear()
	_companions.release(ME)
	_bridge._built_until = 0.0
	_bridge._holder = {}
	_bridge._set_built(false)
	_setup(ME, _player, "Fuchs")
	for player_id: int in [FRIEND, OTHER]:
		if not _figures.has(player_id):
			var figure := Node3D.new()
			_main.add_child(figure)
			_figures[player_id] = figure
		_setup(player_id, _figures[player_id], ["", "", "Dachs", "Eule"][player_id])
	await _place(ME, Vector3(10, 0, 12))
	await _place(FRIEND, Vector3(12, 0, 12))
	await _place(OTHER, Vector3(14, 0, 12))


func _setup(player_id: int, figure: Node3D, pfadiname: String) -> void:
	Server.register_player(player_id, figure)
	var state: PlayerState = Server.get_state(player_id)
	state.account_id = "acc_%d" % player_id
	state.pfadiname = pfadiname
	state.needs.load_from_dict({})
	state.quest_log.load_from_dict({"completed": ["side_knotenkunde"]})  # Voraussetzung der Seilbrücke
	for item_id: String in ["holz", "seil"]:
		state.inventory.remove(item_id, state.inventory.count(item_id))


func _place(player_id: int, position: Vector3) -> void:
	var world: GameWorld = _main.get_node("World")
	var ground: Vector3 = world.ground_position(position, 0.2)
	if player_id == ME:
		_player.global_position = ground
		_player.velocity = Vector3.ZERO
		_player.reset_physics_interpolation()
	else:
		(_figures[player_id] as Node3D).global_position = ground
	await wait_physics_frames(3)


func _group_up(members: Array[int]) -> void:
	for member: int in members:
		if member != ME:
			assert_true(Server.groups.request_invite(ME, member).ok)
			assert_true(Server.groups.request_answer(member, true).ok)


func _prepare_builder(player_id: int) -> void:
	var state: PlayerState = Server.get_state(player_id)
	state.inventory.add("seil", 4)
	state.inventory.add("holz", 6)
	if state.progression.get_stat("knot:mastwurf") == 0:
		state.progression.add_stat("knot:mastwurf")
	state.quest_log.accept(GameData.get_quest("side_seilbruecke"))


func test_group_invite_answer_and_leave() -> void:
	assert_false(Server.groups.request_answer(FRIEND, true).ok, "Ohne Einladung gibt es nichts anzunehmen")
	assert_true(Server.groups.request_invite(ME, FRIEND).ok)
	assert_eq(Server.groups.invite_from(FRIEND), ME)
	assert_true(Server.groups.request_answer(FRIEND, true).ok)
	assert_eq(Server.groups.members_of(ME), [ME, FRIEND] as Array[int])
	assert_false(Server.groups.request_invite(OTHER, FRIEND).ok, "Schon in einer Gruppe")
	assert_true(Server.groups.request_invite(FRIEND, OTHER).ok, "Mitglieder dürfen auch einladen")
	assert_true(Server.groups.request_answer(OTHER, false).ok)
	assert_eq(Server.groups.members_of(ME).size(), 2, "Abgelehnt: Gruppe bleibt gleich")
	assert_eq(Server.groups.view_for(FRIEND)["members"].size(), 2)
	assert_true(Server.groups.request_leave(FRIEND).ok)
	assert_false(Server.groups.is_grouped(ME), "Allein ist keine Gruppe")


# Eine alte Einladung darf einen nicht aus der eigenen Gruppe werfen, wenn die andere inzwischen voll ist.
func test_full_group_does_not_cost_the_own_group() -> void:
	assert_true(Server.groups.request_invite(ME, FRIEND).ok)
	assert_true(Server.groups.request_invite(FRIEND, OTHER).ok)
	assert_true(Server.groups.request_answer(OTHER, true).ok)
	var others: Array[int] = [ME]
	for player_id: int in range(20, 20 + GameData.groups.max_size - 1):
		others.append(player_id)
	Server.groups._groups[99] = others
	for player_id: int in others:
		Server.groups._group_of[player_id] = 99
	assert_false(Server.groups.request_answer(FRIEND, true).ok, "Die Gruppe ist inzwischen voll")
	assert_eq(Server.groups.members_of(FRIEND).size(), 2, "Dachs ist noch bei Eule")


# Beide laden sich gegenseitig ein: Wer danach noch die zweite Einladung annimmt, bleibt einfach dabei.
func test_answering_an_invite_from_the_own_group_changes_nothing() -> void:
	assert_true(Server.groups.request_invite(ME, FRIEND).ok)
	assert_true(Server.groups.request_invite(FRIEND, ME).ok)
	assert_true(Server.groups.request_answer(ME, true).ok)
	watch_signals(Server)
	assert_true(Server.groups.request_answer(FRIEND, true).ok)
	assert_signal_not_emitted(Server, "player_notified", "niemand verlässt die Gruppe")
	assert_eq(Server.groups.members_of(ME).size(), 2)


func test_invite_needs_nearby_player() -> void:
	await _place(OTHER, Vector3(10, 0, 80))
	assert_false(Server.groups.request_invite(ME, OTHER).ok)
	Server.remove_player(OTHER)
	assert_false(Server.groups.request_invite(ME, OTHER).ok, "Wer weg ist, kann nicht eingeladen werden")


func test_teamwork_bonus_grows_with_group_size() -> void:
	assert_eq(Server.groups.teamwork_bonus(ME), 0.0, "Allein: kein Bonus")
	_group_up([ME, FRIEND] as Array[int])
	assert_almost_eq(Server.groups.teamwork_bonus(ME), 0.10, 0.001)
	_group_up([ME, OTHER] as Array[int])
	assert_almost_eq(Server.groups.teamwork_bonus(ME), 0.15, 0.001)
	await _place(OTHER, Vector3(10, 0, 90))
	assert_almost_eq(Server.groups.teamwork_bonus(ME), 0.10, 0.001, "Nur Anwesende zählen")


func test_shared_actions_count_only_for_group_quests() -> void:
	_group_up([ME, FRIEND] as Array[int])
	var friend_log: QuestLog = Server.get_state(FRIEND).quest_log
	friend_log.accept(GameData.get_quest("side_seilbruecke"))
	friend_log._active["side_seilbruecke"]["step"] = 1  # bereit für «Erzähl Luca»
	var shared := QuestEvent.new(QuestEvent.NPC_TALKED, "npc_eule")
	shared.group_only = true
	Server.share_with_group(ME, QuestEvent.new(QuestEvent.NPC_TALKED, "npc_luca"))
	assert_true(friend_log.is_completed("side_seilbruecke"), "Gruppenquest: Ansprechen zählt für alle in der Nähe")
	var solo: QuestLog = QuestLog.new()
	solo.load_from_dict({"active": {"side_knotenkunde": {"step": 3, "progress": 0}}})  # nur noch «Zeig der Eule»
	solo.handle_event(shared, Server.get_state(FRIEND).inventory)
	assert_true(solo.is_active("side_knotenkunde"), "Solo-Quest: geteilte Aktion zählt nicht")


func test_bridge_needs_a_holder_and_the_knot() -> void:
	await _place(ME, _bridge.west_position())
	Server.get_state(ME).inventory.add("seil", 4)
	Server.get_state(ME).inventory.add("holz", 6)
	assert_false(_bridge.request_tie(ME).ok, "Ohne Mastwurf geht es nicht")
	_prepare_builder(ME)
	assert_false(_bridge.request_tie(ME).ok, "Ohne jemanden am Ostufer geht es nicht")
	assert_false(_bridge.is_built())


func test_bridge_with_two_players() -> void:
	_group_up([ME, FRIEND] as Array[int])
	_prepare_builder(ME)
	Server.get_state(FRIEND).quest_log.accept(GameData.get_quest("side_seilbruecke"))
	await _place(FRIEND, _bridge.east_position())
	await _place(ME, _bridge.west_position())
	assert_false(_bridge.request_hold(ME).ok, "Halten nur am Ostufer")
	assert_true(_bridge.request_hold(FRIEND).ok)
	assert_true(_bridge.request_tie(ME).ok)
	assert_true(_bridge.is_built())
	assert_eq(Server.get_state(ME).inventory.count("seil"), 0, "Material verbraucht")
	var pieces: int = _bridge.get_node("Deck").find_children("*", "MeshInstance3D", false, false).size()
	assert_gt(pieces, 20, "Bretter und Seile reichen über den Bach")
	for player_id: int in [ME, FRIEND]:
		var log: QuestLog = Server.get_state(player_id).quest_log
		assert_eq(log.get_step("side_seilbruecke"), 1, "Beide haben die Brücke gebaut")
		assert_eq(Server.get_state(player_id).progression.get_stat("coop_missions"), 1)
	assert_false(_bridge.request_tie(ME).ok, "Steht schon")


func test_bridge_solo_with_companion() -> void:
	_prepare_builder(ME)
	var luca: Npc = _find_home_npc("npc_luca")
	await _place(ME, luca.global_position + Vector3(1.5, 0, 0))
	assert_true(_companions.request_come(ME, "npc_luca").ok)
	assert_not_null(_companions.companion_of(ME))
	assert_false(luca.visible, "Luca ist jetzt unterwegs, nicht mehr an ihrem Platz")
	assert_false(_companions.request_come(FRIEND, "npc_luca").ok, "Luca begleitet schon jemanden")
	await _place(ME, _bridge.west_position())
	assert_true(_bridge.request_tie(ME).ok, "Begleitung wird ans Ostufer geschickt")
	assert_false(_bridge.is_built(), "Noch nicht dort")
	_companions.companion_of(ME).global_position = _bridge.east_position()  # Gehzeit abkürzen
	assert_true(_bridge.request_tie(ME).ok)
	assert_true(_bridge.is_built())
	assert_eq(Server.get_state(ME).quest_log.get_step("side_seilbruecke"), 1)
	assert_true(_companions.request_dismiss(ME).ok)
	assert_null(_companions.companion_of(ME))
	assert_true(luca.visible, "Zurück an ihrem Platz")


func test_bridge_is_removed_after_a_while() -> void:
	_bridge._built_until = _bridge._clock + 0.01
	_bridge._set_built(true)
	await wait_physics_frames(3)
	assert_false(_bridge.is_built(), "Leave no trace: die Übungsbrücke wird wieder abgebaut")


func test_leaving_player_releases_group_and_companion() -> void:
	_group_up([ME, FRIEND] as Array[int])
	var ayla: Npc = _find_home_npc("npc_ayla")
	await _place(FRIEND, ayla.global_position + Vector3(1.5, 0, 0))
	assert_true(_companions.request_come(FRIEND, "npc_ayla").ok)
	Server.remove_player(FRIEND)
	assert_false(Server.groups.is_grouped(ME))
	assert_eq(_companions.owner_of("npc_ayla"), -1)
	assert_true(ayla.visible)


func _find_home_npc(npc_id: String) -> Npc:
	for npc: Npc in get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == npc_id and not npc.name.begins_with("Companion_"):
			return npc
	return null
