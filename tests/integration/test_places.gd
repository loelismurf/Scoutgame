# Orte aus Auftrag 7d: Bootssteg, Schlucht mit Brückenruine, Alp Sonnenegg, Bahnhof mit Zug und das Bergpanorama.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const JETTY_START := Vector3(149, 0, 98)
const GORGE_FLOOR := Vector3(69.9, 0, -302)
const GORGE_RIM := Vector3(53, 0, -302)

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


func test_jetty_leads_over_the_water() -> void:
	await _stand_at(JETTY_START)
	assert_true(await _walk_to(JETTY_START + Vector3(12.0, 0, 0)), "bis auf den Kopf des Stegs")
	assert_almost_eq(_player.global_position.y, -2.65, 0.15, "auf der Lauffläche, über dem Wasser (−3.2)")


func test_gorge_walls_hold_and_the_stream_leads_out() -> void:
	await _stand_at(GORGE_FLOOR + Vector3(2.5, 0, 0))
	assert_gt(_world.ground_position(GORGE_RIM).y - _player.global_position.y, 4.0, "tief unten")
	assert_false(await _walk_to(GORGE_FLOOR + Vector3(9, 0, 0)), "die Felswand hält")
	await _stand_at(GORGE_FLOOR + Vector3(2.0, 0, 0))
	assert_true(await _walk_to(Vector3(70, 0, -290)), "bachabwärts")
	assert_true(await _walk_to(Vector3(69, 0, -276)), "weiter bachabwärts")
	assert_true(await _walk_to(Vector3(58, 0, -268)), "unten kommt man wieder hinaus")


func test_alp_yard_is_flat_and_reached_from_the_path() -> void:
	await _stand_at(Vector3(-63, 0, -303))
	assert_true(await _walk_to(Vector3(-62, 0, -314)), "durch die Lücke im Zaun")
	assert_true(await _walk_to(Vector3(-61, 0, -326)), "auf den Hofplatz")
	assert_almost_eq(_player.global_position.y, 36.0, 0.2)


func test_station_waiting_hall_is_open() -> void:
	await _stand_at(Vector3(3, 0, 204))
	assert_true(await _walk_to(Vector3(3, 0, 198.8)), "in die Wartehalle")
	assert_false(await _walk_to(Vector3(3, 0, 194)), "die Rückwand ist zu")


func test_train_stands_on_the_siding() -> void:
	await _stand_at(Vector3(2, 0, 221))
	assert_false(await _walk_to(Vector3(2, 0, 213)), "der Zug ist fest")


func test_panorama_follows_the_camera_and_gets_dark_at_night() -> void:
	var panorama: MountainPanorama = _world.get_node("Panorama") as MountainPanorama
	var camera: Camera3D = get_viewport().get_camera_3d()
	await wait_process_frames(2)
	assert_almost_eq(panorama.global_position.x, camera.global_position.x, 0.5)
	assert_lt(panorama.radius, camera.far, "innerhalb der Sichtweite")
	panorama.update_look(Color.WHITE, 1.0, 0.0018)
	var day: Color = (panorama.material_override as ShaderMaterial).get_shader_parameter(&"light_color")
	panorama.update_look(Color.BLACK, 0.0, 0.0018)
	var night: Color = (panorama.material_override as ShaderMaterial).get_shader_parameter(&"light_color")
	assert_gt(day.v, night.v + 0.5, "nachts dunkel")
