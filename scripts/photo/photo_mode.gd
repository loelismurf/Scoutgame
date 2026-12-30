# Fotomodus (Taste O): eigene Kamera, die sich im Umkreis der Figur frei bewegt. Hängt in scenes/main/main.tscn.
#
# Die Figur steht so lange still, die Welt läuft weiter. Bilder landen im Album auf diesem Computer (PhotoAlbum).
# Tiere im Bild meldet das Spiel dem Server (Client.photo), er zählt sie und führt Aufgaben nach.
class_name PhotoMode
extends CanvasLayer

const FLASH_SECONDS: float = 0.35
const PITCH_LIMIT: float = 1.45
const NEAR_LABEL: float = 130.0

@export var player: Player

var is_active: bool = false

var _camera: Camera3D
var _before: Camera3D
var _yaw: float = 0.0
var _pitch: float = 0.0
var _overlay: Control
var _hint: Label
var _news: Label
var _flash: ColorRect
var _touch: PhotoTouch
var _is_busy: bool = false


func _ready() -> void:
	layer = 5
	visible = false
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_finder)
	add_child(_overlay)
	_hint = _make_label(Control.PRESET_BOTTOM_WIDE, -64.0, -14.0)
	_news = _make_label(Control.PRESET_TOP_WIDE, 24.0, 64.0)
	_touch = PhotoTouch.new()
	_touch.hide()
	_overlay.add_child(_touch)
	_touch.turned.connect(func(degrees: Vector2) -> void:
		_turn(degrees * deg_to_rad(1.0) * _camera.fov / GameData.photo.max_fov))
	_touch.pinched.connect(func(pixels: float) -> void: _zoom(pixels / TouchControls.CONFIG.zoom_px_per_meter * GameData.photo.fov_step))
	InputMode.changed.connect(_update_controls)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	Events.photo_mode_requested.connect(start)
	Events.menu_toggled.connect(func(is_open: bool) -> void:
		if is_open:
			stop())


func _make_label(preset: Control.LayoutPreset, top: float, bottom: float) -> Label:
	var label := Label.new()
	label.set_anchors_preset(preset)
	label.offset_top = top
	label.offset_bottom = bottom
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05))
	_overlay.add_child(label)
	return label


func start() -> void:
	if is_active or player == null or player.is_building():
		return
	is_active = true
	_before = get_viewport().get_camera_3d()
	_camera = Camera3D.new()
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player.get_parent().add_child(_camera)
	_camera.global_transform = _before.global_transform
	_camera.fov = clampf(_before.fov, GameData.photo.min_fov, GameData.photo.max_fov)
	_camera.far = _before.far
	_yaw = _camera.global_rotation.y
	_pitch = _camera.global_rotation.x
	_camera.make_current()
	Events.cutscene_toggled.emit(true)
	player.set_interaction(false)
	_news.text = ""
	_update_controls()
	visible = true


# Mit Touch zeigen Knöpfe, was geht; sonst eine Zeile mit den Tasten.
func _update_controls() -> void:
	if not is_active:
		return
	_touch.visible = InputMode.is_touch
	_hint.visible = not InputMode.is_touch
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if InputMode.is_touch else Input.MOUSE_MODE_CAPTURED
	_hint.text = tr("Klick: Foto  ·  Mausrad: Zoom  ·  %s: bewegen  ·  %s / %s: höher, tiefer  ·  %s: Figur zeigen oder verstecken  ·  Esc: fertig") % [
		InputNames.walk_keys(), InputNames.first_key("jump"), InputNames.first_key("dive"), InputNames.first_key("interact")]


func stop() -> void:
	if not is_active:
		return
	is_active = false
	visible = false
	_touch.hide()  # lässt Stick und Knöpfe los
	player.get_visual().visible = true
	if is_instance_valid(_before):
		_before.make_current()
	_camera.queue_free()
	Events.cutscene_toggled.emit(false)
	player.set_interaction(true)


func _input(event: InputEvent) -> void:
	if not is_active:
		return
	if InputMode.is_touch and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		return  # Finger gehören den Knöpfen (PhotoTouch); sie schicken Aktionen, die hier wieder ankommen
	if event is InputEventMouseMotion:
		var turn: float = deg_to_rad(player.get_camera_rig().config.mouse_sensitivity * Controls.mouse_factor) * _camera.fov / GameData.photo.max_fov
		_turn((event as InputEventMouseMotion).relative * turn)
	elif event.is_action_pressed("release_mouse") or event.is_action_pressed("toggle_photo"):
		stop()
	elif event.is_action_pressed("camera_zoom_in"):
		_zoom(-GameData.photo.fov_step)
	elif event.is_action_pressed("camera_zoom_out"):
		_zoom(GameData.photo.fov_step)
	elif event.is_action_pressed("interact"):
		player.get_visual().visible = not player.get_visual().visible
	elif event.is_action_pressed("build_confirm") or event.is_action_pressed("ui_accept") and not event.is_action_pressed("jump"):
		take_photo()
	get_viewport().set_input_as_handled()  # solange man fotografiert, reagiert sonst nichts


func _turn(amount: Vector2) -> void:
	_yaw -= amount.x
	_pitch = clampf(_pitch - amount.y * (-1.0 if Controls.invert_y else 1.0), -PITCH_LIMIT, PITCH_LIMIT)


func _zoom(step: float) -> void:
	_camera.fov = clampf(_camera.fov + step, GameData.photo.min_fov, GameData.photo.max_fov)


func _process(delta: float) -> void:
	if not is_active:
		return
	var stick: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_turn(stick * deg_to_rad(player.get_camera_rig().config.gamepad_sensitivity * Controls.gamepad_factor) * delta)
	_camera.global_rotation = Vector3(_pitch, _yaw, 0.0)
	var walk: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish: Vector3 = Basis(Vector3.UP, _yaw) * Vector3(walk.x, 0.0, walk.y)
	wish.y = Input.get_axis("dive", "jump")
	move_camera(wish * GameData.photo.move_speed * delta)


## Verschiebt die Kamera, aber nie zu weit weg, in den Boden oder durch eine Wand.
func move_camera(way: Vector3) -> void:
	var middle: Vector3 = player.global_position + Vector3.UP * 1.2
	var from: Vector3 = _camera.global_position
	var goal: Vector3 = middle + (from + way - middle).limit_length(maxf(GameData.photo.reach, minf(from.distance_to(middle), GameData.photo.reach * 2.0)))
	var world: GameWorld = GameWorld.of(self)
	if world != null and not StoryInstances.is_instance_position(goal):
		goal.y = maxf(goal.y, world.ground_position(goal).y + GameData.photo.ground_gap)
	if goal.distance_to(from) > 0.0005:
		var ray := PhysicsRayQueryParameters3D.create(from, goal + (goal - from).normalized() * 0.25, PhotoSubjects.WORLD_LAYER)
		ray.exclude = [player.get_rid()]
		if not _camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return
	_camera.global_position = goal


func take_photo() -> void:
	if _is_busy or not is_active:
		return
	if PhotoAlbum.is_full():
		_news.text = tr("Das Album ist voll. Lösch zuerst ein paar Bilder.")
		return
	_is_busy = true
	var animals: Array[String] = PhotoSubjects.find(_camera)
	_overlay.modulate.a = 0.0  # nicht ausblenden: Sonst liesse der Stick los, während der Daumen darauf liegt
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	_overlay.modulate.a = 1.0
	_is_busy = false
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	var caption: Dictionary = {"place": place_name(player.global_position), "day": clock.day() + 1 if clock != null else 1,
		"time": "%02d:%02d" % [floori(clock.hour()), floori(fmod(clock.hour(), 1.0) * 60.0)] if clock != null else "", "animals": animals}
	if image == null or PhotoAlbum.add(image, caption).is_empty():
		_news.text = tr("Das Bild konnte nicht gespeichert werden.")
		return
	Sounds.play(&"camera")
	_flash.color.a = 0.8
	create_tween().tween_property(_flash, "color:a", 0.0, FLASH_SECONDS)
	if animals.is_empty():
		_news.text = tr("Im Album gespeichert.")
	else:
		_news.text = tr("Im Album gespeichert: %s!") % ", ".join(animals.map(func(id: String) -> String: return tr(GameData.get_animal(id).display_name)))
		Client.photo(animals)


## Name des nächsten Orts auf der Karte, für die Beschriftung.
static func place_name(position: Vector3) -> String:
	var best: String = ""
	var best_distance: float = NEAR_LABEL
	for label: String in GameData.map.labels:
		var distance: float = Vector2(position.x, position.z).distance_to(GameData.map.label_place(label))
		if distance < best_distance:
			best = label
			best_distance = distance
	return best


# Hilfslinien: Drittel und Ecken, wie im Sucher einer Kamera.
func _draw_finder() -> void:
	var area: Vector2 = _overlay.size
	var line := Color(1, 1, 1, 0.22)
	for part: float in [1.0 / 3.0, 2.0 / 3.0]:
		_overlay.draw_line(Vector2(area.x * part, 0), Vector2(area.x * part, area.y), line, 1.0)
		_overlay.draw_line(Vector2(0, area.y * part), Vector2(area.x, area.y * part), line, 1.0)
