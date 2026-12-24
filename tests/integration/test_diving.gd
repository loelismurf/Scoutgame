# Schwimmen und Tauchen in der echten Welt: Birkensee, Tasten, Atemanzeige, Glocke und Leben im See.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const LAKE_CENTER := Vector3(210, 0, 95)

var _main: Node
var _world: GameWorld
var _player: Player
var _animator: FigureAnimator


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	_animator = _player.get_node("Visual/Animator")
	await wait_physics_frames(5)


func after_each() -> void:
	for action: StringName in [&"dive", &"jump", &"move_forward"]:
		Input.action_release(action)
	_player.get_swimmer().breath = _player.config.breath_seconds


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _put(position: Vector3, depth: float) -> void:
	var level: float = _world.streamer.sampler.lake_level_at(position.x, position.z)
	_player.restore_transform(Vector3(position.x, level - depth, position.z), 0.0)


func test_floats_at_the_surface() -> void:
	_put(LAKE_CENTER, 0.5)
	await wait_physics_frames(150)
	assert_true(_player.is_swimming())
	assert_false(_player.is_diving())
	assert_almost_eq(_world.water_depth_at(_player.global_position), _player.config.float_depth, 0.1)
	assert_eq(_animator.get_current(), FigureMoves.TREAD, "tritt Wasser")
	Input.action_press(&"move_forward")
	await wait_physics_frames(40)
	assert_eq(_animator.get_current(), FigureMoves.SWIM, "schwimmt")


func test_dives_with_breath_and_comes_up_without() -> void:
	var display := _main.get_node("HUD").find_child("BreathDisplay", true, false) as BreathDisplay
	_put(LAKE_CENTER, _player.config.float_depth)
	await wait_physics_frames(5)
	Input.action_press(&"dive")
	await wait_physics_frames(90)
	assert_true(_player.is_diving())
	assert_gt(_world.water_depth_at(_player.global_position), 3.0)
	assert_eq(_animator.get_current(), FigureMoves.DIVE)
	assert_lt(_player.get_swimmer().breath_share(), 1.0, "der Atem nimmt ab")
	assert_true(display.visible, "die Blasen zeigen es")
	_player.get_swimmer().breath = 0.05
	await wait_physics_frames(200)
	assert_false(_player.is_diving(), "ohne Luft steigt die Figur auf, auch mit gedrückter Taste")
	assert_almost_eq(_world.water_depth_at(_player.global_position), _player.config.float_depth, 0.15)


func test_walks_out_at_the_shore() -> void:
	_player.restore_transform(_world.ground_position(Vector3(135, 0, 98)) + Vector3.UP * 0.1, 0.0)
	await wait_physics_frames(10)
	assert_false(_player.is_swimming())
	assert_lt(_world.water_depth_at(_player.global_position), 0.0, "an Land")


func test_bell_can_be_reached_and_used() -> void:
	var quest: QuestData = GameData.get_quest("side_seeglocke")
	var renter := _main.find_child("BoatRenter", true, false) as Node3D
	_player.restore_transform(renter.global_position + Vector3(0, 0.1, 1.4), 0.0)
	await wait_physics_frames(3)
	assert_true(Server.request_accept_quest(1, quest.id).ok, "der Bootsverleiher erzählt von der Glocke")
	var bell := _main.find_child("Seeglocke", true, false) as Node3D
	assert_gt(_world.water_depth_at(bell.global_position), 9.0, "sie liegt tief")
	_put(bell.global_position + Vector3(1.4, 0, 0), _world.water_depth_at(bell.global_position) - 0.6)
	Input.action_press(&"dive")
	await wait_physics_frames(20)
	(bell.get_node("Interactable") as Interactable).interact(_player)
	assert_eq(Client.get_state().quest_log.get_step(quest.id), 1, "Inschrift gelesen")


func test_lake_is_alive_only_when_near() -> void:
	var life := _main.find_child("LakeLife", true, false) as LakeLife
	_put(LAKE_CENTER, 1.0)
	await wait_seconds(1.2)
	assert_not_null(life.current_lake())
	assert_gt(life.fish_count(), 20)
	assert_gt(life.weed_count(), 100)
	_player.restore_transform(_world.ground_position(Vector3(-100, 0, 0)), 0.0)
	await wait_seconds(1.0)
	assert_null(life.current_lake(), "weit weg: keine Fische")


func test_other_figures_swim_too() -> void:
	var visual: Node3D = (load("res://scenes/player/player_visual.tscn") as PackedScene).instantiate()
	add_child_autofree(visual)
	var level: float = _world.streamer.sampler.lake_level_at(LAKE_CENTER.x, LAKE_CENTER.z)
	visual.global_position = Vector3(LAKE_CENTER.x, level - 4.0, LAKE_CENTER.z)
	await wait_physics_frames(5)
	assert_eq((visual.get_node("Animator") as FigureAnimator).get_current(), FigureMoves.DIVE, "Mitspieler sieht man tauchen")
