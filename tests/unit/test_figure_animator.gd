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
	assert_eq(_animator.get_current(), FigureAnimator.JOG, "trabt, auch leicht bergauf")
	_animator.update_animation(Vector3(0, 0, 1.3))
	assert_eq(_animator.get_current(), FigureAnimator.WALK, "geht")
	_animator.update_animation(Vector3(player_config.sprint_speed, 0, 0))
	assert_eq(_animator.get_current(), FigureAnimator.RUN, "rennt")
	_animator.update_animation(Vector3(0, player_config.jump_velocity, 0))
	assert_eq(_animator.get_current(), FigureAnimator.JUMP, "springt")


## Ein ganzer Sprung: Die Bewegung hält auch im höchsten Punkt an, wo das senkrechte Tempo null ist.
func test_one_move_from_take_off_to_landing() -> void:
	for running: float in [0.0, 4.0]:
		var seen: Array[StringName] = _jump(running, 0.0)
		var wanted: Array[StringName] = [FigureAnimator.JUMP, FigureAnimator.LAND, FigureAnimator.IDLE]
		if running > 0.0:
			wanted = [FigureAnimator.LEAP, FigureAnimator.JOG]
		assert_eq(seen, wanted, "mit %.0f m/s" % running)
	assert_eq(_jump(4.0, 0.35), [FigureAnimator.LEAP, FigureAnimator.JOG] as Array[StringName], "einen Hang hinunter")


# Springt mit 5 m/s ab und gibt zurück, welche Bewegungen der Reihe nach liefen. slope: Gefälle danach.
func _jump(running: float, slope: float) -> Array[StringName]:
	var step: float = 1.0 / 60.0
	var vertical: float = 5.0
	var place := Vector3.ZERO
	var seen: Array[StringName] = []
	for i: int in 110:
		place += Vector3(0, vertical, -running) * step
		vertical -= 9.8 * step
		if place.y <= slope * place.z:  # auf dem Boden
			place.y = slope * place.z
			vertical = 0.0
		_visual.global_position = place
		_animator._physics_process(step)
		(_visual.get_node("Model/AnimationPlayer") as AnimationPlayer).advance(step)
		if i > 10 and (seen.is_empty() or seen.back() != _animator.get_current()):
			seen.append(_animator.get_current())
	return seen


func test_loops_and_skeleton() -> void:
	var player := _visual.get_node("Model/AnimationPlayer") as AnimationPlayer
	for animation: StringName in [FigureAnimator.IDLE, FigureAnimator.WALK, FigureAnimator.JOG, FigureAnimator.RUN]:
		assert_eq(player.get_animation(animation).loop_mode, Animation.LOOP_LINEAR, "%s läuft endlos" % animation)
	var skeleton := _visual.find_child("Skeleton3D", true, false) as Skeleton3D
	for bone: String in ["Hips", "Head", "LeftHand", "RightFoot"]:
		assert_gte(skeleton.find_bone(bone), 0, "Knochen %s heisst wie im Humanoid-Profil" % bone)


func test_neckerchief_is_paintable() -> void:
	var cloth := _visual.get_node(PlayerVisual.SKELETON_PATH).get_node(PlayerVisual.TIE_MESH) as MeshInstance3D
	var texture := func() -> Texture2D: return (cloth.material_override as ShaderMaterial).get_shader_parameter(&"tie_texture")
	assert_eq(texture.call(), TiePattern.texture_of(PlayerVisual.get_plain_tie()), "am Anfang einfarbig")
	var pattern: Dictionary = TiePattern.plain(Color.BLUE)
	(_visual as PlayerVisual).tie_pattern = pattern
	assert_eq(texture.call(), TiePattern.texture_of(pattern))
	(_visual as PlayerVisual).tie_pattern = {}


func test_action_with_tool_until_time_is_up() -> void:
	var model := _visual.get_node("Model") as Node3D
	_animator.perform(FigureMoves.CHOP, GameData.get_item("beil"), 1.0)
	_animator.update_animation(Vector3.ZERO)
	assert_eq(_animator.get_current(), FigureMoves.CHOP, "hackt")
	assert_not_null(model.find_child("HeldRightHand", true, false), "Beil in der Hand")
	_animator._physics_process(1.1)
	assert_false(_animator.is_performing(), "fertig")
	assert_eq(_animator.get_current(), FigureAnimator.IDLE)
	assert_null(model.find_child("HeldRightHand", true, false), "Beil weggesteckt")


func test_walking_ends_an_action_but_not_climbing() -> void:
	_animator.perform(FigureMoves.WAVE)
	_animator.update_animation(Vector3(0, 0, -4))
	assert_eq(_animator.get_current(), FigureAnimator.JOG, "Weggehen bricht das Winken ab")
	_animator.perform(FigureMoves.CLIMB, null, 1.0)
	_animator.update_animation(Vector3(0.5, 2.0, 0))
	assert_eq(_animator.get_current(), FigureMoves.CLIMB)


func test_rest_move_replaces_standing() -> void:
	_animator.rest_move = FigureMoves.SIT_GROUND
	_animator.update_animation(Vector3.ZERO)
	assert_eq(_animator.get_current(), FigureMoves.SIT_GROUND)


func test_step_goes_on_when_the_gait_changes() -> void:
	var player := _visual.get_node("Model/AnimationPlayer") as AnimationPlayer
	_animator.update_animation(Vector3(0, 0, -4.0))
	player.seek(player.current_animation_length * 0.4)
	_animator.update_animation(Vector3(0, 0, -7.0))
	assert_eq(_animator.get_current(), FigureAnimator.RUN)
	assert_almost_eq(player.current_animation_position / player.current_animation_length, 0.4, 0.02, "gleicher Fuss vorn")


func test_does_not_flicker_between_gaits() -> void:
	_animator.update_animation(Vector3(0, 0, -_animator.run_from - 0.1))
	_animator.update_animation(Vector3(0, 0, -_animator.run_from + 0.1))
	assert_eq(_animator.get_current(), FigureAnimator.RUN, "knapp langsamer: rennt weiter")
	_animator.update_animation(Vector3(0, 0, -_animator.run_from + 0.5))
	assert_eq(_animator.get_current(), FigureAnimator.JOG)


## Der Fuss am Boden muss genau so schnell nach hinten wandern, wie die Figur vorwärts kommt – für jede Figur.
func test_feet_do_not_slide() -> void:
	for figure: String in ["player", "npc_eule", "npc_zbinden_kid", "npc_rueegg"]:
		var model: Node3D = (load("res://assets/models/characters/%s.glb" % figure) as PackedScene).instantiate()
		var animator := FigureAnimator.new()
		animator.model = model
		var body := Node3D.new()
		body.add_child(model)
		body.add_child(animator)
		add_child_autofree(body)
		animator.set_physics_process(false)
		var player := model.get_node("AnimationPlayer") as AnimationPlayer
		var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
		var foot: int = skeleton.find_bone("RightFoot")
		for gait: StringName in FigureAnimator.GAITS:
			player.play(gait)
			var length: float = player.current_animation_length
			var from: float = 0.3 if gait == FigureAnimator.WALK else 0.09  # hier steht der ganze Fuss auf
			player.seek((from - 0.04) * length, true)
			var before: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(foot).origin
			player.seek(from * length, true)
			var after: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(foot).origin
			assert_almost_eq(after.z - before.z, animator.stride_of(gait) * 0.04, animator.stride_of(gait) * 0.012, "%s %s" % [figure, gait])


## Wer still steht und nicht im Bild ist, kostet nichts – bis sich etwas ändert.
func test_still_figures_out_of_sight_stop_their_animation() -> void:
	var player := _visual.get_node("Model/AnimationPlayer") as AnimationPlayer
	_animator.set_watched(false)
	_animator._physics_process(0.1)
	assert_true(player.active, "zuerst schwingt alles aus")
	for i: int in 30:
		_animator._physics_process(0.1)
	assert_false(player.active, "steht still, niemand schaut hin")
	_animator.set_watched(true)
	assert_true(player.active, "kommt ins Bild")
	for i: int in 30:
		_animator._physics_process(0.1)
	assert_true(player.active, "steht still, aber im Bild")
	_animator.set_watched(false)
	for i: int in 30:
		_animator._physics_process(0.1)
	_animator.perform(FigureMoves.WAVE)
	_animator._physics_process(0.1)
	assert_true(player.active, "winkt")
	_animator.stop_action()
	for i: int in 30:
		_animator._physics_process(0.1)
	assert_false(player.active)
	_visual.position.x += 0.1
	_animator._physics_process(0.1)
	assert_true(player.active, "bewegt sich")
	assert_ne(_animator.get_current(), FigureAnimator.IDLE)
