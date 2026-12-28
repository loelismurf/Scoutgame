# Reiten im laufenden Spiel: Stall in Lindwil, kaufen, satteln, aufsteigen, Gangarten, springen, absteigen, pfeifen.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID

var _main: Node
var _player: Player
var _state: PlayerState
var _stable: HorseStable
var _clock: WorldClock


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_clock = _main.get_node("World/Clock")
	_clock.paused = true
	_clock.set_time(2, 10.0)
	_stable = _main.get_node("World/Interactables/Reitstall")
	await wait_physics_frames(10)


func after_all() -> void:
	_release_all()
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	_state = Server.get_state(ME)
	_state.account_id = "test-konto"
	_state.progression.batzen = 5000
	await _stand_at_stable()


func after_each() -> void:
	_release_all()
	Server.horses.force_dismount(ME)
	for record: HorseRecord in Server.horses.records_of(_state.account_id):
		Server.horses._remove(record)
	_state.tack.clear()
	await wait_physics_frames(2)


func _release_all() -> void:
	for action: String in ["move_forward", "move_back", "move_left", "move_right", "sprint", "dive", "jump"]:
		Input.action_release(action)


func _stand_at_stable() -> void:
	_player.global_position = _stable.global_position + _stable.global_basis * Vector3(3.4, 0.2, 4.0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(10)


func _press(action: String) -> void:
	Input.action_press(action)
	await wait_physics_frames(2)
	Input.action_release(action)
	await wait_physics_frames(2)


# Ein eigenes, gesatteltes Pferd, bereit zum Aufsteigen.
func _own_horse() -> HorseRecord:
	assert_true(Server.horses.request_buy(ME, "lindwil/sale/0").ok, "gekauft")
	var record: HorseRecord = Server.horses.records_of(_state.account_id)[0]
	for tack_id: String in ["sattel_schule", "trense_schule"]:
		assert_true(Server.horses.request_buy_tack(ME, tack_id).ok, tack_id)
		assert_true(Server.horses.request_equip(ME, record.id, tack_id).ok, tack_id)
	return record


# Freie, lange Strecke: die Dorfstrasse nach Süden.
func _ride_on_the_road() -> void:
	_player.global_position = (_main.get_node("World") as GameWorld).ground_position(Vector3(0.5, 0, 40), 0.1)
	_player.get_visual().rotation.y = PI
	_player.reset_physics_interpolation()
	await wait_physics_frames(3)


func test_stable_stands_in_lindwil_with_horses() -> void:
	assert_eq(_stable.stable_id, "lindwil")
	assert_eq(Server.horses.stable_near(ME), "lindwil")
	assert_eq(_stable.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is HorseVisual).size(),
		GameData.riding.visible_horses + GameData.riding.for_rent, "Weide und Boxen")
	watch_signals(Events)
	(_stable.get_node("Stallmeister/Interactable") as Interactable).interact(_player)
	assert_signal_emitted(Events, "stable_requested")
	var hud := _main.get_node("HUD") as Hud
	assert_true(hud.get_open_panel() is StablePanel, "Fenster des Stalls offen")
	hud.close_panel()


func test_strange_horses_are_not_petted_unasked() -> void:
	HorseManners.forget()
	assert_true((load("res://data/animals/animal_horse.tres") as AnimalData).needs_permission, "fragt vor dem Streicheln (Animal.pet)")
	var horse := Node3D.new()
	_stable.add_sibling(horse)
	horse.global_position = _stable.global_position + Vector3(20, 0, 0)
	watch_signals(Events)
	assert_false(HorseManners.check(horse))
	assert_signal_emitted_with_parameters(Events, "message_requested", [HorseManners.TITLE, HorseManners.WARNING])
	var panel: StablePanel = _main.find_children("*", "StablePanel", true, false)[0]
	panel.open_stable(_stable)
	panel.refresh()
	(panel.find_child("AskPetting", true, false) as Button).pressed.emit()
	assert_null(panel.find_child("AskPetting", true, false), "gefragt")
	assert_true(HorseManners.check(horse))
	assert_signal_emit_count(Events, "message_requested", 1, "mit Erlaubnis keine Warnung")
	horse.position.x += GameData.riding.petting_reach * 2.0
	assert_false(HorseManners.is_allowed_at(horse), "gilt nur in diesem Dorf")
	HorseManners.forget()
	horse.queue_free()


func test_mount_ride_and_dismount() -> void:
	var record: HorseRecord = _own_horse()
	assert_false(_player.is_riding())
	assert_true(Server.horses.request_mount(ME, record.id).ok)
	await wait_physics_frames(3)
	assert_true(_player.is_riding(), "sitzt im Sattel")
	assert_not_null(RiderFigure.of(_player.get_visual()), "Pferd unter der Figur")
	await _ride_on_the_road()
	var start: Vector3 = _player.global_position
	Input.action_press("move_forward")
	await wait_physics_frames(60)
	assert_almost_eq(_player.get_riding().speed, record.gait_speed(HorseRecord.SCHRITT), 0.1, "Schritt")
	assert_gt(_player.global_position.distance_to(start), 0.8, "kommt vorwärts")
	assert_gt(_player.global_position.z, start.z, "in Blickrichtung")
	for gait: int in [HorseRecord.TRAB, HorseRecord.GALOPP, HorseRecord.RENNGALOPP]:
		await _press("sprint")
		await wait_physics_frames(75)
		assert_eq(_player.get_riding().gait, gait, GameData.riding.gait_names[gait])
		assert_almost_eq(_player.get_riding().speed, record.gait_speed(gait), 0.4, GameData.riding.gait_names[gait])
		assert_eq(_player.get_riding().figure.horse.get_current(), HorseVisual.GAITS[gait])
	assert_lt(_player.get_riding().stamina, 1.0, "Galopp macht müde")
	var floor_height: float = _player.global_position.y
	Input.action_press("jump")
	await wait_physics_frames(14)
	Input.action_release("jump")
	assert_false(_player.is_on_floor(), "springt")
	assert_eq(_player.get_riding().figure.horse.get_current(), HorseVisual.LEAP)
	assert_gt(_player.global_position.y, floor_height + 0.4)
	Input.action_release("move_forward")
	Input.action_press("move_back")
	await wait_physics_frames(150)
	Input.action_release("move_back")
	assert_lt(_player.get_riding().speed, 0.1, "steht oder geht rückwärts")
	assert_true(Server.horses.request_dismount(ME).ok)
	await wait_physics_frames(3)
	assert_false(_player.is_riding())
	assert_null(RiderFigure.of(_player.get_visual()))
	assert_eq(get_tree().get_nodes_in_group(WaitingHorse.GROUP).size(), 1, "das Pferd wartet")
	assert_lt(record.food, 1.0, "Reiten macht hungrig")


func test_without_saddle_and_reins_only_slowly() -> void:
	assert_true(Server.horses.request_buy(ME, "lindwil/sale/0").ok)
	var record: HorseRecord = Server.horses.records_of(_state.account_id)[0]
	assert_eq(record.max_gait(), HorseRecord.SCHRITT, "nur Halfter")
	assert_true(Server.horses.request_mount(ME, record.id).ok)
	await _ride_on_the_road()
	Input.action_press("move_forward")
	await wait_physics_frames(10)
	await _press("sprint")
	await wait_physics_frames(60)
	assert_lt(_player.get_riding().speed, 2.5)


func test_steering_turns_the_horse() -> void:
	var record: HorseRecord = _own_horse()
	Server.horses.request_mount(ME, record.id)
	await _ride_on_the_road()
	var yaw: float = _player.get_visual().rotation.y
	Input.action_press("move_forward")
	Input.action_press("move_left")
	await wait_physics_frames(40)
	assert_gt(angle_difference(yaw, _player.get_visual().rotation.y), 0.4, "nach links")


func test_horse_comes_when_called_and_goes_home() -> void:
	var record: HorseRecord = _own_horse()
	assert_true(Server.horses.request_call(ME, _player.global_position + Vector3(2, 0, 0)).ok, "aus dem Stall")
	await wait_physics_frames(2)
	assert_eq(get_tree().get_nodes_in_group(WaitingHorse.GROUP).size(), 1)
	_player.global_position += Vector3(0, 0, 900)
	assert_false(Server.horses.request_call(ME, _player.global_position).ok, "zu weit weg")
	await _stand_at_stable()
	assert_true(Server.horses.request_stable(ME, record.id).ok)
	await wait_physics_frames(2)
	assert_eq(get_tree().get_nodes_in_group(WaitingHorse.GROUP).size(), 0, "wieder im Stall")
