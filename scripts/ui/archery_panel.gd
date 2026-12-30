# Bogenschiessen: Die Kamera schaut über die Schulter auf die Scheibe, die Maus zielt, Taste halten spannt, loslassen schiesst.
# Nach allen Pfeilen geht die Runde an den Server, der die Punkte zählt. Werte: data/balancing/leisure.tres (LeisureConfig).
class_name ArcheryPanel
extends MenuPanel

const ARROW: PackedScene = preload("res://assets/models/items/pfeil.glb")
const CAMERA_PLACE: Vector3 = Vector3(0.55, 1.72, 1.5)
const CAMERA_FOV: float = 13.0
const FLIGHT_SECONDS: float = 0.32
const FLIGHT_ARC: float = 0.35
## So weit steckt die Spitze vor der Mitte des Pfeils.
const ARROW_HALF: float = 0.31
const PAUSE_SECONDS: float = 0.7
## Weiter neben der Mitte zielt man nicht (Meter).
const AIM_LIMIT: float = 1.1
const STICK_SPEED: float = 0.7
const NO_FINGER: int = -1
const WIDTH: float = 520.0
const WIDTH_TOUCH: float = 400.0
const SIGHT_COLOR: Color = Color(1.0, 0.95, 0.4)

var hits: PackedVector2Array = PackedVector2Array()

var _range: ArcheryRange
var _player: Player
var _aim: ArcheryAim
var _aim_point: Vector2 = Vector2.ZERO
var _pause: float = 0.0
var _camera: Camera3D
var _sight: MeshInstance3D
var _arrows: Array[Node3D] = []
var _status: Label
var _score: Label
var _again: Button
# Mit Touch: Der Knopf zum Spannen und der Finger, der zielt.
var _bow_button: TouchButton
var _aim_finger: int = NO_FINGER


func _ready() -> void:
	panel_width = WIDTH
	super()
	set_title("Bogenschiessen")
	_status = make_label("", 16)
	add_content(_status)
	_score = make_label("", 20)
	add_content(_score)
	_again = Button.new()
	_again.text = "Nochmals"
	_again.pressed.connect(_start_round)
	add_content(_again)
	_bow_button = TouchButton.create(&"interact", tr("Spannen"), TouchControls.CONFIG.interact_size, TouchControls.CONFIG)
	_bow_button.top_level = true  # liegt neben dem Fenster in der Ecke, unter dem rechten Daumen
	_bow_button.hide()
	add_child(_bow_button)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_leave())


func open_range(archery_range: ArcheryRange, player: Player) -> void:
	_leave()
	_place_window()
	_range = archery_range
	_player = player
	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_range.add_child(_camera)
	_camera.look_at_from_position(_range.to_global(CAMERA_PLACE), _range.bullseye.global_position)
	_camera.make_current()
	_sight = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.045
	ring.outer_radius = 0.055
	ring.rings = 24
	ring.ring_segments = 6
	_sight.mesh = ring
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = SIGHT_COLOR
	material.no_depth_test = true
	_sight.material_override = material
	_sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_range.add_child(_sight)
	_player.restore_transform(_range.global_position, _range.global_rotation.y)
	_start_round()


## Ist die Runde fertig geschossen?
func is_round_over() -> bool:
	return hits.size() >= GameData.leisure.arrows


## Schiesst einen Pfeil auf diese Stelle der Scheibe (Meter von der Mitte; auch für Tests).
func shoot(hit: Vector2) -> void:
	hits.append(hit)
	_pause = PAUSE_SECONDS
	Sounds.play_at(&"bow_release", _player.global_position + Vector3.UP * 1.4)
	_player.perform(FigureMoves.BOW_SHOT, GameData.leisure.bow)
	_fly(hit)
	_update_text()
	if is_round_over():
		Client.archery(hits)
		_again.show()


func _start_round() -> void:
	hits.clear()
	for arrow: Node3D in _arrows:
		arrow.queue_free()
	_arrows.clear()
	_aim = ArcheryAim.new(Accessibility.leisure())
	_pause = PAUSE_SECONDS
	_again.hide()
	_update_text()


func _leave() -> void:
	if _player == null:
		return
	_player.stop_performing()
	_player = null
	for node: Node in [_camera, _sight] + _arrows:
		if is_instance_valid(node):
			node.queue_free()
	_arrows.clear()
	var rig_camera := get_tree().get_first_node_in_group(Player.LOCAL_GROUP).get_node("CameraRig/SpringArm3D/Camera3D") as Camera3D
	rig_camera.make_current()


func _input(event: InputEvent) -> void:
	if _player == null or not is_visible_in_tree() or is_round_over():
		return
	if InputMode.is_touch and _aim_with_finger(event):
		return
	var is_shot_key: bool = event.is_action("interact")
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		is_shot_key = not get_global_rect().has_point((event as InputEventMouseButton).position)
	elif event is InputEventMouseMotion:
		var mouse: Vector2 = (event as InputEventMouseMotion).position
		_aim_point = _range.offset_of_ray(_camera.project_ray_origin(mouse), _camera.project_ray_normal(mouse)).limit_length(AIM_LIMIT)
	if not is_shot_key or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	# Mit umgeschalteten Haltetasten: einmal drücken spannt, nochmals drücken schiesst.
	var is_release: bool = event.is_pressed() and _aim.held >= 0.0 if Accessibility.toggle_holds else event.is_released()
	if event.is_pressed() and _pause <= 0.0 and _aim.held < 0.0:
		_aim.held = 0.0
		Sounds.play_at(&"bow_draw", _player.global_position + Vector3.UP * 1.4)
	elif is_release and _aim.held >= 0.0:
		var hit: Vector2 = _aim.hit_for(_aim_point)
		_aim.held = -1.0
		shoot(hit)


# Der Finger soll die Scheibe nicht verdecken: Er wischt irgendwo, und das Visier wandert mit. Gespannt wird mit dem Knopf, der
# wie die Taste die Aktion «interact» schickt. Meldet, ob das Ereignis von einem Finger kommt.
func _aim_with_finger(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed:
			_aim_finger = NO_FINGER if touch.index == _aim_finger else _aim_finger
		elif _aim_finger == NO_FINGER and not get_global_rect().has_point(touch.position) and not _bow_button.get_global_rect().has_point(touch.position):
			_aim_finger = touch.index
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _aim_finger:
		var way: Vector2 = (event as InputEventScreenDrag).relative * TouchControls.CONFIG.aim_meters_per_px
		_aim_point = (_aim_point + Vector2(way.x, -way.y)).limit_length(AIM_LIMIT)
	return event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse


# Mit Touch klein oben links: Unten in der Mitte verdeckte das Fenster die Scheibe, und unten links wischt der Daumen.
func _place_window() -> void:
	panel_width = WIDTH_TOUCH if InputMode.is_touch else WIDTH
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if InputMode.is_touch else Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN if InputMode.is_touch else Control.SIZE_SHRINK_END
	_fit_height()


func _place_bow_button() -> void:
	_bow_button.visible = InputMode.is_touch and not is_round_over()
	if _bow_button.visible:
		_bow_button.place(TouchControls.make_places(TouchControls.safe_area(get_parent() as Control))[TouchControls.BIG_PLACE])


func _process(delta: float) -> void:
	if _player == null or not is_visible_in_tree():
		return
	_place_bow_button()
	_aim.advance(delta)
	_pause = maxf(_pause - delta, 0.0)
	var stick: Vector2 = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	_aim_point = (_aim_point + stick * STICK_SPEED * delta).limit_length(AIM_LIMIT)
	_sight.visible = not is_round_over()
	_sight.global_position = _range.point_on_target(_aim_point + _aim.sway() * (1.0 if _aim.held >= 0.0 else 0.4)) + _range.bullseye.global_basis.z * 0.03
	_sight.global_basis = _range.bullseye.global_basis * Basis(Vector3.RIGHT, PI * 0.5) * Basis().scaled(Vector3.ONE * lerpf(2.2, 1.0, _aim.power()))
	if _pause <= 0.0 and not is_round_over():
		_player.keep_performing(FigureMoves.BOW_AIM, GameData.leisure.bow)


func _fly(hit: Vector2) -> void:
	var arrow := ARROW.instantiate() as Node3D
	_range.add_child(arrow)
	_arrows.append(arrow)
	var start: Vector3 = _range.to_global(Vector3(0.1, 1.45, -0.7))
	var target: Vector3 = _range.point_on_target(hit)
	var is_on_target: bool = GameData.leisure.points_for(hit) > 0
	if not is_on_target:  # vorbei: Der Pfeil fliegt weiter ins Gras
		target = target - _range.bullseye.global_basis.z * 5.0
		target.y = _range.global_position.y + 0.05
	var direction: Vector3 = (target - start).normalized()
	var end: Vector3 = target - direction * ARROW_HALF
	var fly := func(share: float) -> void:
		var place: Vector3 = start.lerp(end, share) + Vector3.UP * FLIGHT_ARC * 4.0 * share * (1.0 - share)
		var ahead: Vector3 = start.lerp(end, share + 0.05) + Vector3.UP * FLIGHT_ARC * 4.0 * (share + 0.05) * (0.95 - share)
		arrow.look_at_from_position(place, ahead)
	fly.call(0.0)
	var tween: Tween = arrow.create_tween()
	tween.tween_method(fly, 0.0, 1.0, FLIGHT_SECONDS)
	if is_on_target:
		tween.tween_callback(func() -> void: Sounds.play_at(&"arrow_hit", target))


func _update_text() -> void:
	var config: LeisureConfig = GameData.leisure
	var parts: PackedStringArray = []
	for hit: Vector2 in hits:
		parts.append(str(config.points_for(hit)))
	_score.text = tr("Punkte: %d") % config.points_of_round(hits) + ("   (%s)" % " · ".join(parts) if not parts.is_empty() else "")
	var state: PlayerState = Client.get_state()
	if is_round_over():
		_status.text = tr("Runde fertig. Deine beste Runde: %d Punkte.") % maxi(state.progression.get_stat("archery_best"), config.points_of_round(hits))
	elif InputMode.is_touch:
		_status.text = tr("Pfeil %d von %d. Wische, um zu zielen. Halte «Spannen», bis der Ring klein ist, und lass los.") % [hits.size() + 1, config.arrows]
	else:
		_status.text = tr("Pfeil %d von %d. Ziele mit der Maus, halte die linke Maustaste oder [%s], bis der Ring klein ist, und lass los.") \
			% [hits.size() + 1, config.arrows, InputNames.first_key("interact")]
