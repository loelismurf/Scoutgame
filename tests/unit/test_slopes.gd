# Bergauf rennen: Die Figur läuft langsamer und bleibt am Boden, statt wie im Sprung zu schweben.
extends GutTest

const PLAYER: PackedScene = preload("res://scenes/player/player.tscn")

var _player: Player


func after_each() -> void:
	for action: StringName in [&"move_forward", &"sprint", &"jump"]:
		Input.action_release(action)


# Rennt einen Hang mit dieser Steigung (Grad) hinauf. Gibt [Tempo am Hang, gezeigte Bewegungen] zurück.
func _run_up(degrees: float) -> Array:
	var root := Node3D.new()
	add_child_autofree(root)
	var hill := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, 80)
	shape.shape = box
	hill.add_child(shape)
	hill.rotation_degrees.x = degrees
	hill.position = hill.basis * Vector3(0, -0.5, 0)
	root.add_child(hill)
	_player = PLAYER.instantiate() as Player
	root.add_child(_player)
	_player.global_position = Vector3(0, 0.3, 0)
	await wait_physics_frames(20)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await wait_physics_frames(40)
	var seen: Array[StringName] = []
	var from: Vector3 = _player.global_position
	for i: int in 40:
		await wait_physics_frames(1)
		var move: StringName = (_player.get_node("Visual/Animator") as FigureAnimator).get_current()
		if move not in seen:
			seen.append(move)
	return [_player.global_position.distance_to(from), seen]


func test_running_uphill_stays_on_the_ground_and_gets_slower() -> void:
	var flat: Array = await _run_up(0.0)
	assert_eq(flat[1], [FigureAnimator.RUN] as Array[StringName], "auf der Ebene rennt sie")
	for degrees: float in [28.0, 38.0]:
		var steep: Array = await _run_up(degrees)
		assert_gt(_player.global_position.y, 1.0, "sie kommt bei %.0f° hinauf" % degrees)
		for move: StringName in steep[1]:
			assert_has(FigureAnimator.GAITS, move, "bei %.0f° läuft sie, sie springt nicht" % degrees)
		assert_lt(steep[0], flat[0] * 0.85, "bei %.0f° ist sie langsamer" % degrees)


func test_jumping_on_a_slope_is_still_a_jump() -> void:
	await _run_up(30.0)
	Input.action_press(&"jump")
	var jumped: bool = false
	for i: int in 25:
		await wait_physics_frames(1)
		jumped = jumped or (_player.get_node("Visual/Animator") as FigureAnimator).get_current() == FigureAnimator.LEAP
	assert_true(jumped, "ein echter Sprung sieht weiter wie ein Sprung aus")
