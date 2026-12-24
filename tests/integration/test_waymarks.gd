# Wegmarken und Waldorte: Bachsteg, Hochsitz mit Leiter, Aussichtskanzel und Wegweiser.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const BRIDGE := Vector3(47.8, 0, -75)
const HIGH_SEAT := Vector3(-203, 0, -69)
const VIEWPOINT := Vector3(27, 0, -6)

var _main: Node
var _player: Player
var _world: GameWorld


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_world = _main.get_node("World")
	await wait_physics_frames(10)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _stand_at(position: Vector3, lift: float = 0.2) -> void:
	_player.restore_transform(_world.ground_position(position, lift), 0.0)
	await wait_physics_frames(20)


# Läuft mit gedrückter Vorwärts-Taste zu einem Punkt (nur waagrecht gemessen).
func _walk_to(target: Vector3) -> bool:
	var rig: CameraRig = _player.get_node("CameraRig")
	var arrived: bool = false
	for frame: int in 300:
		var way: Vector3 = target - _player.global_position
		way.y = 0.0
		if way.length() < 0.25:
			arrived = true
			break
		rig.snap_to_target(atan2(-way.x, -way.z))
		Input.action_press("move_forward")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	return arrived


func test_footbridge_crosses_the_stream() -> void:
	await _stand_at(BRIDGE + Vector3(-6.5, 0, 0))
	assert_true(await _walk_to(BRIDGE), "bis zur Mitte des Stegs")
	assert_gt(_player.global_position.y, _world.ground_position(BRIDGE).y + 1.5, "über dem Wasser")
	assert_true(await _walk_to(BRIDGE + Vector3(6.5, 0, 0)), "drüben angekommen")


func test_high_seat_can_be_climbed() -> void:
	await _stand_at(HIGH_SEAT + Vector3(3, 0, 3))
	var ladder: Ladder = _main.get_node("World").find_child("Leiter", true, false) as Ladder
	assert_not_null(ladder)
	_player.climb_along(ladder.path_points(false))
	for frame: int in 400:
		if not _player.is_climbing():
			break
		await get_tree().physics_frame
	await wait_physics_frames(20)
	assert_almost_eq(_player.global_position.y - _world.ground_position(HIGH_SEAT).y, 3.0, 0.25, "steht auf der Plattform")


func test_viewpoint_is_reached_from_the_path() -> void:
	await _stand_at(Vector3(24.8, 0, -11.2))
	assert_true(await _walk_to(Vector3(25.8, 0, -8.4)), "durch den Zugang")
	assert_true(await _walk_to(VIEWPOINT), "auf die Kanzel")
	assert_false(await _walk_to(VIEWPOINT + Vector3(0, 0, 5)), "das Geländer hält")


func test_trail_sign_points_to_its_places() -> void:
	assert_almost_eq(TrailSign.yaw_towards(Vector2.ZERO, Vector2(10, 0)), 0.0, 0.001, "Osten = +X")
	assert_almost_eq(TrailSign.yaw_towards(Vector2.ZERO, Vector2(0, -10)), PI / 2, 0.001, "Norden")
	var sign_node: TrailSign = _main.get_node("World/Wegmarken/WegweiserWegkreuz") as TrailSign
	var arm: Node3D = sign_node.get_child(-1) as Node3D
	var way: Vector3 = Vector3(-150, 0, -55) - sign_node.global_position
	way.y = 0.0
	assert_gt(arm.global_basis.x.dot(way.normalized()), 0.99, "der unterste Pfeil zeigt zum Fuchsenwald")
