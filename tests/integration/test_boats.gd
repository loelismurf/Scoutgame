# Kanu (E-105): mieten, paddeln, zu zweit, Rundkurs, aussteigen und zurückgeben, Zähler, Ufer.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID
const FRIEND: int = 7

var _main: Node
var _player: Player
var _friend: Node3D
var _state: PlayerState
var _dock: BoatDock
var _boats: BoatService


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_dock = _main.get_node("World/Interactables/KanuSpiegelsee")
	_boats = Server.boats
	_friend = Node3D.new()
	_friend.set_script(preload("res://tests/integration/helpers/still_figure.gd"))
	_main.add_child(_friend)
	await wait_physics_frames(5)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func before_each() -> void:
	_boats.clear()
	Server.register_player(FRIEND, _friend)
	_state = Server.get_state(ME)
	_state.account_id = "acc_me"
	Server.get_state(FRIEND).account_id = "acc_friend"
	_state.progression.batzen = 100
	Server.teleport_player(ME, WorldPosition.of(_dock.global_position + Vector3(0, 0.2, 1)), 0.0)
	await wait_physics_frames(3)


func after_each() -> void:
	for action: String in ["move_forward", "move_left"]:
		Input.action_release(action)


func _rent() -> Dictionary:
	assert_true(_boats.request_rent(ME, "spiegelsee").ok)
	return _boats._boats.values()[0]


func test_every_dock_lies_on_a_lake() -> void:
	var world: GameWorld = _main.get_node("World")
	for dock: BoatDock in get_tree().get_nodes_in_group(BoatDock.GROUP):
		assert_gt(world.water_depth_at(world.ground_position(dock.launch_position())), GameData.boats.min_depth, dock.dock_id + ": Startplatz")
		assert_eq(dock.course.size(), 6)
		for buoy: Vector2 in dock.course:
			assert_gt(world.water_depth_at(world.ground_position(Vector3(buoy.x, 0, buoy.y))), 1.0, "%s: Boje bei %s" % [dock.dock_id, buoy])
		assert_lt(dock.step_off_position().distance_to(dock.launch_position()), GameData.boats.return_reach)
	assert_eq(get_tree().get_nodes_in_group(BoatDock.GROUP).size(), 2)


func test_rent_paddle_and_return() -> void:
	Server.teleport_player(ME, WorldPosition.of(_dock.global_position + Vector3(40, 0, 0)), 0.0)
	assert_false(_boats.request_rent(ME, "spiegelsee").ok, "nur beim Verleih")
	Server.teleport_player(ME, WorldPosition.of(_dock.global_position), 0.0)
	Client.boat("rent", ["spiegelsee"])
	await wait_physics_frames(3)
	assert_true(_player.is_boating())
	assert_eq(_state.progression.batzen, 100 - GameData.boats.rent_price)
	assert_false(_boats.request_rent(ME, "spiegelsee").ok, "schon im Kanu")
	assert_false(Server.horses.request_mount(ME, "x").ok)
	var start: Vector3 = _player.global_position
	Input.action_press("move_forward")
	await wait_physics_frames(90)
	Input.action_release("move_forward")
	var way: Vector3 = _player.global_position - start
	assert_lt(way.x, -1.5, "nach Westen auf den See hinaus")
	assert_almost_eq(_player.global_position.y, start.y, 0.01, "auf dem Wasser")
	assert_false(_player.is_swimming())
	Client.boat("leave")
	await wait_physics_frames(3)
	assert_false(_player.is_boating())
	assert_true(_boats.world_view().is_empty(), "beim Steg zurückgegeben")
	assert_lt(_player.global_position.distance_to(_dock.step_off_position()), 1.5)


func test_does_not_run_ashore() -> void:
	var boat: Dictionary = _rent()
	_player.restore_transform((boat["position"] as WorldPosition).scene(), -PI * 0.5)  # Richtung Ufer, neben dem Steg
	_player.global_position += Vector3(6, 0, 7)
	Input.action_press("move_forward")
	await wait_physics_frames(420)
	var world: GameWorld = _main.get_node("World")
	assert_gt(world.water_depth_at(world.ground_position(_player.global_position)), 0.0, "bleibt im Wasser")


func test_two_people_and_handing_over() -> void:
	_state.progression.batzen = 100
	var boat: Dictionary = _rent()
	var id: String = _boats.boat_of(ME)
	_friend.global_position = (boat["position"] as WorldPosition).scene() + Vector3(30, 0, 0)
	assert_false(_boats.request_board(FRIEND, id).ok, "zu weit weg")
	_friend.global_position = (boat["position"] as WorldPosition).scene() + Vector3(2, 0, 0)
	assert_true(_boats.request_board(FRIEND, id).ok)
	assert_eq(boat["passenger"], FRIEND)
	assert_gt(_boats.speed_limit(FRIEND), 0.0)
	_player.global_position = Vector3(-385, 0, -128)
	assert_true(_boats.request_leave(ME).ok)
	assert_eq(boat["driver"], FRIEND, "die zweite Person übernimmt")
	_boats.force_leave(FRIEND)
	assert_eq(_boats.world_view().size(), 1, "auf dem See bleibt es liegen")
	_friend.global_position = (boat["position"] as WorldPosition).scene()
	assert_false(_boats.request_board(FRIEND, id).ok, "leer gehört es der mietenden Person")
	_boats.tick(GameData.boats.idle_minutes * 60.0 + 1.0)
	assert_true(_boats.world_view().is_empty(), "treibt zurück")


func test_course_lap() -> void:
	_rent()
	var round_quest: QuestData = GameData.get_quest("side_kanurunde")
	assert_eq((round_quest.objectives[0] as MinigameObjective).minigame_id, BoatService.EVENT_LAP)
	var visit: Callable = func(index: int) -> void:
		_player.global_position = Vector3(_dock.course[index].x, _dock.launch_position().y, _dock.course[index].y)
		_boats.tick(10.0)
	visit.call(1)
	assert_eq(Client.get_own_boat()["next"], -1, "Boje 1 zuerst")
	for index: int in 6:
		visit.call(index)
	assert_eq(_state.progression.get_stat(BoatService.STAT_LAPS), 0)
	visit.call(0)
	assert_eq(_state.progression.get_stat(BoatService.STAT_LAPS), 1)
	assert_eq(_state.progression.get_stat(BoatService.STAT_BEST), 60)
	assert_eq(Client.get_own_boat()["next"], 1, "die nächste Runde läuft schon")


func test_metres_count_as_paddling() -> void:
	_rent()
	Server.activity.forget(ME)
	var before: float = _state.progression.get_stat("canoe_m")  # frühere Tests sind schon gepaddelt
	Server.activity.observe(ME, 1.0)
	_player.global_position += Vector3(-3, 0, 0)
	Server.activity.observe(ME, 1.0)
	Server.activity.flush(ME)
	assert_eq(_state.progression.get_stat("canoe_m") - before, 3)


func test_client_rejects_nonsense() -> void:
	assert_false(Client._run_action(ME, &"boat", ["rent", [5]]).ok)
	assert_false(Client._run_action(ME, &"boat", ["fly", []]).ok)
	assert_false(Client._run_action(ME, &"boat", ["leave", []]).ok)
