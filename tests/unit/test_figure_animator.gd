# Spielfigur aus Blender: Skelett, färbbares Halstuch und Wahl der Bewegung (scripts/player/figure_animator.gd).
extends GutTest

const VISUAL: PackedScene = preload("res://scenes/player/player_visual.tscn")

var _visual: Node3D
var _animator: FigureAnimator


func before_each() -> void:
	_visual = VISUAL.instantiate() as Node3D
	add_child_autofree(_visual)
	_animator = _visual.get_node("Animator") as FigureAnimator
	_animator.set_physics_process(false)  # Tempo gibt der Test vor


func test_animation_follows_speed() -> void:
	var player_config: PlayerConfig = load("res://data/balancing/player.tres") as PlayerConfig
	_animator.update_animation(Vector3.ZERO)
	assert_eq(_animator.get_current(), FigureAnimator.IDLE, "steht")
	_animator.update_animation(Vector3(0, 0.8, -player_config.walk_speed))
	assert_eq(_animator.get_current(), FigureAnimator.WALK, "geht, auch leicht bergauf")
	_animator.update_animation(Vector3(player_config.sprint_speed, 0, 0))
	assert_eq(_animator.get_current(), FigureAnimator.RUN, "rennt")
	_animator.update_animation(Vector3(0, player_config.jump_velocity, 0))
	assert_eq(_animator.get_current(), FigureAnimator.JUMP, "springt")


func test_loops_and_skeleton() -> void:
	var player := _visual.get_node("Model/AnimationPlayer") as AnimationPlayer
	for animation: StringName in [FigureAnimator.IDLE, FigureAnimator.WALK, FigureAnimator.RUN]:
		assert_eq(player.get_animation(animation).loop_mode, Animation.LOOP_LINEAR, "%s läuft endlos" % animation)
	var skeleton := _visual.find_child("Skeleton3D", true, false) as Skeleton3D
	for bone: String in ["Hips", "Head", "LeftHand", "RightFoot"]:
		assert_gte(skeleton.find_bone(bone), 0, "Knochen %s heisst wie im Humanoid-Profil" % bone)


func test_neckerchief_is_paintable() -> void:
	var cloth := _visual.get_node(NeckerchiefPainter.CLOTH_PATH) as PaletteMesh
	assert_not_null(cloth, "Halstuch ist ein PaletteMesh")
	assert_eq(cloth.swatch, NeckerchiefPainter.DEFAULT_SWATCH)
