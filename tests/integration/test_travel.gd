# Reisebefehle im Chat (E-131): /haus, /lindwil und /besuch mit Zustimmung.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/travel"
const ME: int = Server.LOCAL_PLAYER_ID
const GUEST: int = 77
const FAR_AWAY: Vector3 = Vector3(-60, 0, -40)

var _main: Node
var _player: Player
var _world: GameWorld
var _sync: PlayerSync


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_world = _main.get_node("World")
	_sync = _main.get_node("PlayerSync")
	Server.get_state(ME).quest_log.load_from_dict({"completed": ["main_1_1"]})
	_stand_far_away()
	await wait_physics_frames(3)


func after_each() -> void:
	_main.free()
	Server.reset()
	Server.travel.now_override = -1
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _stand_far_away() -> void:
	_player.restore_transform(_world.ground_position(FAR_AWAY, 0.1), 0.0)


# Steht die Figur bei dieser Stelle (x, z)?
func _is_at(place: Vector2, reach: float = 3.0) -> bool:
	return Vector2(_player.global_position.x, _player.global_position.z).distance_to(place) <= reach


func test_village_and_home_and_the_pause_between() -> void:
	var config: TravelConfig = TravelService.CONFIG
	Server.travel.now_override = 1_000_000
	ChatCommands.run("/lindwil")
	assert_true(_is_at(config.village_place), "auf dem Dorfplatz")
	assert_almost_eq(_player.global_position.y, _world.ground_position(_player.global_position).y, 0.3, "auf dem Boden")
	ChatCommands.run("/haus")
	assert_true(_is_at(config.village_place), "nicht gleich wieder")
	Server.travel.now_override += int(config.pause_seconds * 1000.0)
	ChatCommands.run("/HAUS")
	assert_true(_is_at(config.first_home_place), "ohne eigenes Haus zu Tante Vreni")
	await wait_physics_frames(20)
	assert_true(_is_at(config.first_home_place, 1.0), "steht frei, nicht in einer Wand")


func test_not_at_the_start_and_not_with_a_burning_fire() -> void:
	var quests: QuestLog = Server.get_state(ME).quest_log
	quests.load_from_dict({})
	assert_false(Server.travel.request_village(ME).ok, "den ersten Weg geht man selbst")
	quests.load_from_dict({"completed": ["main_1_1", "main_1_5"]})
	var fire: Campfire = _main.get_node("World/Interactables/Feuerschale")
	Server.fires.light(ME, fire)
	assert_false(Server.travel.request_village(ME).ok, "die Feuerwache bleibt beim Feuer")
	Server.fires.clear()
	assert_true(Server.travel.request_village(ME).ok)


func test_a_visit_needs_a_yes() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	var place: Vector3 = _world.ground_position(Vector3(4, 0, 100), 0.1)
	_sync.server_teleport(GUEST, WorldPosition.of(place), 0.0)
	await wait_physics_frames(3)
	ChatCommands.run("/besuch Luchs")
	assert_true(Server.asks.view_of(GUEST).is_empty(), "niemand mit diesem Namen")
	ChatCommands.run("/besuch dach")
	assert_false(Server.asks.view_of(GUEST).is_empty(), "der Anfang des Namens genügt")
	assert_false(_is_at(Vector2(place.x, place.z), 20.0), "erst nach dem Ja")
	Server.asks.request_answer(GUEST, false)
	assert_false(_is_at(Vector2(place.x, place.z), 20.0))
	Server.asks.tick(AskService.CONFIG.pause_seconds)
	assert_true(Server.travel.request_visit(ME, "Dachs").ok)
	Server.asks.request_answer(GUEST, true)
	assert_true(_is_at(Vector2(place.x, place.z), TravelService.CONFIG.visit_distance + 0.5), "gleich daneben")


func test_blocked_people_cannot_be_asked() -> void:
	_sync.server_add_player(GUEST, "Dachs", "")
	await wait_physics_frames(3)
	var guest: PlayerState = Server.get_state(GUEST)
	guest.account_id = "acc_dachs"
	guest.blocked.append(Server.get_state(ME).account_id)
	assert_false(Server.travel.request_visit(ME, "Dachs").ok, "Dachs hat mich blockiert")
	guest.blocked.clear()
	Server.get_state(ME).blocked.append(guest.account_id)
	assert_false(Server.travel.request_visit(ME, "Dachs").ok, "ich habe Dachs blockiert")
	assert_true(Server.asks.view_of(GUEST).is_empty(), "Dachs merkt nichts davon")


func test_commands_in_the_chat_box() -> void:
	var chat: ChatBox = (_main.get_node("HUD") as Hud).get_chat_box()
	chat.open()
	chat._on_submitted("Hallo")
	assert_true("Schnellchat" in chat.get_lines()[-1], "freier Chat geht noch nicht")
	chat.open()
	chat._on_submitted("/hilfe")
	assert_eq(chat.get_lines().size(), ChatCommands.COMMANDS.size() + 1, "jeder Befehl eine Zeile")
	assert_true(chat.get_lines()[-1].contains("/hilfe"))
	chat.open()
	chat._on_submitted("/fliegen")
	assert_true("/hilfe" in chat.get_lines()[-1])
	chat.open()
	chat._on_submitted("/dorf")
	assert_true(_is_at(TravelService.CONFIG.village_place), "Befehle gehen auch vor dem freien Chat")
	assert_false(chat.is_open)
