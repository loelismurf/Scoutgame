# Tests für das Interaktionssystem (Interactable + Interactor).
#
# Baut für jeden Test eine kleine Mini-Welt ohne Grafik: eine «Figur» mit Interactor und
# ein paar Interactables an festen Positionen. Danach wird geprüft, welches Ziel gewählt wird.
extends GutTest

var _user: Node3D
var _facing: Node3D
var _interactor: Interactor


func before_each() -> void:
	_user = Node3D.new()
	_facing = Node3D.new()  # Blickrichtung: -Z (Godot-Standard «vorne»)
	_user.add_child(_facing)

	_interactor = Interactor.new()
	_interactor.collision_layer = 0
	_interactor.collision_mask = Interactable.INTERACTABLE_LAYER
	_interactor.facing_node = _facing
	_interactor.add_child(_make_sphere(2.0))
	_user.add_child(_interactor)
	add_child_autofree(_user)


func test_chest_lid_opens_and_closes() -> void:
	var chest: Node3D = (load("res://scenes/interactables/task_chest.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(chest)
	var mover: ChestLid = chest.get_node("LidMover") as ChestLid
	mover.move_seconds = 0.05
	mover.open_seconds = 0.2
	(chest.get_node("Interactable") as Interactable).interact(_user)
	# Auf den Zustand warten statt auf eine feste Zeit: Auf einem ausgelasteten PC dauert die Bewegung länger.
	var is_open: Callable = func() -> bool: return absf(mover.lid.rotation.x - deg_to_rad(mover.open_angle)) < 0.01
	var is_closed: Callable = func() -> bool: return absf(mover.lid.rotation.x) < 0.01
	assert_true(await wait_until(is_open, 3.0), "Deckel ist offen")
	assert_true(await wait_until(is_closed, 3.0), "Deckel ist wieder zu")


func test_nothing_in_range_means_no_target() -> void:
	await wait_physics_frames(3)
	assert_null(_interactor.current_target)


func test_finds_target_in_range() -> void:
	var sign_object := _spawn_interactable(Vector3(0, 0, -1.5))
	await wait_physics_frames(3)
	assert_eq(_interactor.current_target, sign_object)


func test_ignores_target_out_of_range() -> void:
	_spawn_interactable(Vector3(0, 0, -10))
	await wait_physics_frames(3)
	assert_null(_interactor.current_target)


func test_prefers_nearest_target() -> void:
	_spawn_interactable(Vector3(1.5, 0, -1.5))
	var near := _spawn_interactable(Vector3(0, 0, -0.8))
	await wait_physics_frames(3)
	assert_eq(_interactor.current_target, near)


func test_prefers_target_in_front_over_slightly_closer_one_behind() -> void:
	# Hinten 1,0 m entfernt (zählt als 2,0 m), vorne 1,5 m → vorne gewinnt.
	_spawn_interactable(Vector3(0, 0, 1.0))
	var in_front := _spawn_interactable(Vector3(0, 0, -1.5))
	await wait_physics_frames(3)
	assert_eq(_interactor.current_target, in_front)


func test_disabled_target_is_ignored() -> void:
	var target := _spawn_interactable(Vector3(0, 0, -1))
	target.enabled = false
	await wait_physics_frames(3)
	assert_null(_interactor.current_target)


func test_try_interact_emits_signal_with_user() -> void:
	var target := _spawn_interactable(Vector3(0, 0, -1))
	watch_signals(target)
	await wait_physics_frames(3)
	_interactor.try_interact()
	assert_signal_emitted_with_parameters(target, "interacted", [_user])


func test_disabled_interactable_does_not_emit() -> void:
	var target := _spawn_interactable(Vector3(0, 0, -1))
	watch_signals(target)
	target.enabled = false
	target.interact(_user)
	assert_signal_not_emitted(target, "interacted")


func _spawn_interactable(at: Vector3) -> Interactable:
	var target := Interactable.new()
	target.add_child(_make_sphere(0.5))
	target.position = at
	add_child_autofree(target)
	return target


func _make_sphere(radius: float) -> CollisionShape3D:
	var shape := SphereShape3D.new()
	shape.radius = radius
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"  # Interactor sucht sein Kind unter diesem Namen
	collision.shape = shape
	return collision
