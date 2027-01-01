# Third-Person-Kamera: folgt der Figur, wird mit Maus, rechtem Gamepad-Stick oder Finger (LookArea) gedreht.
#
# Aufbau (siehe scenes/player/player.tscn):
#   CameraRig (dieses Skript)  – folgt der Figur, dreht sich um die Hochachse (links/rechts)
#     └ SpringArm3D            – neigt sich (hoch/runter) und verkürzt sich vor Wänden
#         └ Camera3D           – sitzt am Ende des Arms
#
# Der SpringArm3D verhindert, dass die Kamera in Wände oder Hügel taucht: Trifft er etwas,
# rückt die Kamera näher an die Figur.
#
# Alle Zahlenwerte kommen aus data/balancing/camera.tres; Empfindlichkeit und Umkehren stellt man im Spiel ein (Controls).
class_name CameraRig
extends Node3D

## Werte für Abstand, Winkel und Empfindlichkeit.
@export var config: CameraConfig
## Der Node, dem die Kamera folgt (normalerweise die Spielerfigur).
@export var target: Node3D

## So viele Grad ist der Blick gerade weiter als sonst (Tempogefühl, ChaseFeel).
var extra_fov: float = 0.0:
	set(value):
		extra_fov = value
		_camera.fov = _usual_fov + value

@onready var _spring_arm: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D
@onready var _usual_fov: float = _camera.fov

# Drehung um die Hochachse (links/rechts) und Neigung (hoch/runter), beide im Bogenmass.
var _yaw: float = 0.0
var _pitch: float = 0.0
# Gewünschter Kameraabstand; der SpringArm zieht weich dorthin nach.
var _distance: float = 0.0
# Direkt nach dem Einfangen der Maus meldet das System oft einen grossen «Sprung».
# Diese erste Bewegung wird ignoriert, damit die Kamera nicht herumschnellt.
var _skip_next_mouse_motion: bool = false
# Bei offenem Menü braucht man die Maus für Knöpfe – dann dreht sich die Kamera nicht.
var _menu_open: bool = false
# Umsehen ohne zu gehen: Der Mauszeiger ist frei. Mit gedrückter rechter Maustaste dreht sich die Kamera.
var _free_look: bool = false
var _drag_start: Vector2 = Vector2.ZERO
## Beim Tauchen liegt die Figur waagrecht: Die Kamera schaut dann auf eine tiefere Stelle.
var is_low: bool = false
# Höhe des Punktes, auf den die Kamera schaut; zieht weich zwischen height und diving_height.
var _height: float = 0.0
# Beim Reiten: Die Kamera ist höher, weiter weg und schwenkt von selbst hinter das Pferd (null = zu Fuss).
var _rider: Node3D = null
# Sekunden, seit jemand die Kamera selbst gedreht hat.
var _untouched: float = 0.0
# Seitliche Verschiebung (Schulterblick im Baumodus); _shoulder zieht weich zu _shoulder_target.
var _shoulder: float = 0.0
var _shoulder_target: float = 0.0


func _ready() -> void:
	assert(config != null, "CameraRig: Im Inspektor ist keine CameraConfig zugewiesen.")
	assert(target != null, "CameraRig: Im Inspektor ist kein Ziel (target) zugewiesen.")
	# Das Rig bewegt sich selbst und soll sich NICHT mit der Figur mitdrehen.
	top_level = true
	# Das Rig wird in _process bewegt, nicht in der Physik – also nicht zusätzlich interpolieren.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	_yaw = target.global_rotation.y
	_pitch = deg_to_rad(config.start_pitch_deg)
	_distance = config.distance
	_height = config.height
	_spring_arm.spring_length = _distance
	global_position = _get_target_point()
	_apply_rotation()
	_capture_mouse()
	Events.menu_toggled.connect(_on_menu_toggled)
	Events.build_mode_changed.connect(_on_build_mode_changed)
	Events.free_look_changed.connect(_on_free_look_changed)
	Events.map_toggled.connect(_on_map_toggled)
	Events.cutscene_toggled.connect(func(is_running: bool) -> void: _menu_open = is_running)
	InputMode.changed.connect(_on_input_mode_changed)


func _unhandled_input(event: InputEvent) -> void:
	if _menu_open:
		return
	var mouse_captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseMotion and mouse_captured:
		if _skip_next_mouse_motion:
			_skip_next_mouse_motion = false
			return
		var motion := event as InputEventMouseMotion
		_rotate_by(motion.relative * deg_to_rad(config.mouse_sensitivity * Controls.mouse_factor))
	elif _free_look and event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		_drag_view(event.is_pressed())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() and not mouse_captured and not _free_look and not InputMode.is_touch:
		# Klick ins Spielfenster fängt die Maus wieder ein.
		_capture_mouse()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("camera_zoom_in"):
		_change_distance(-config.zoom_step)
	elif event.is_action_pressed("camera_zoom_out"):
		_change_distance(config.zoom_step)


func _process(delta: float) -> void:
	var stick: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick != Vector2.ZERO and not _menu_open:
		_rotate_by(stick * deg_to_rad(config.gamepad_sensitivity * Controls.gamepad_factor) * delta)

	_trail_rider(delta)
	_apply_rotation()
	var height: float = config.diving_height if is_low else config.height if _rider == null else GameData.riding.camera_height
	_height = lerpf(_height, height, _smooth_weight(config.zoom_smoothing * 0.3, delta))
	var distance: float = _distance if _rider == null else _distance + GameData.riding.camera_extra_distance
	_spring_arm.spring_length = lerpf(
		_spring_arm.spring_length, distance, _smooth_weight(config.zoom_smoothing, delta))
	_shoulder = lerpf(_shoulder, _shoulder_target, _smooth_weight(config.zoom_smoothing, delta))
	_spring_arm.position.x = _shoulder
	global_position = global_position.lerp(
		_get_target_point(), _smooth_weight(config.follow_smoothing, delta))


## Einer reitenden Figur folgen (ihr Visual, das die Richtung vorgibt) – oder wieder normal (null).
func follow_rider(rider: Node3D) -> void:
	_rider = rider
	_untouched = 0.0


# Wer die Kamera nicht selbst dreht, sieht nach kurzer Zeit wieder dorthin, wohin das Pferd läuft.
func _trail_rider(delta: float) -> void:
	_untouched += delta
	if _rider != null and _untouched > GameData.riding.camera_pause_seconds:
		_yaw = lerp_angle(_yaw, _rider.global_rotation.y, _smooth_weight(GameData.riding.camera_turn_speed, delta))


## Springt sofort hinter die Figur (nach dem Laden eines Spielstands), Blick in Richtung «yaw».
func snap_to_target(yaw: float) -> void:
	_yaw = yaw
	_apply_rotation()
	global_position = target.global_position + Vector3.UP * config.height


## Wandelt die Stick-/Tasten-Eingabe in eine Laufrichtung in der Welt um.
## «Vorwärts» heisst: in die Richtung, in die die Kamera schaut (ohne Neigung).
func get_move_direction(input_vector: Vector2) -> Vector3:
	var yaw_only := Basis(Vector3.UP, _yaw)
	return yaw_only * Vector3(input_vector.x, 0.0, input_vector.y)


## Dreht die Kamera um so viele Grad nach rechts und unten (Touch).
func turn(degrees: Vector2) -> void:
	if not _menu_open:
		_rotate_by(Vector2(deg_to_rad(degrees.x), deg_to_rad(degrees.y)))


## Rückt die Kamera so viele Meter weiter weg, negativ näher heran (Touch).
func zoom(meters: float) -> void:
	if not _menu_open:
		_change_distance(meters)


func _on_menu_toggled(is_open: bool) -> void:
	_menu_open = is_open
	if is_open or _free_look:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_capture_mouse()


# Mit offener Karte ist die Maus frei wie beim Umsehen, und die Figur rückt neben die Karte.
func _on_map_toggled(is_open: bool) -> void:
	_on_free_look_changed(is_open)
	_shoulder_target = config.map_shoulder_offset if is_open else 0.0


func _on_free_look_changed(is_active: bool) -> void:
	_free_look = is_active
	if is_active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not _menu_open:
		_capture_mouse()


# Solange die rechte Maustaste gedrückt ist, dreht die Maus die Kamera; danach steht der Zeiger wieder am alten Ort.
func _drag_view(is_pressed: bool) -> void:
	if is_pressed:
		_drag_start = get_viewport().get_mouse_position()
		_capture_mouse()
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().warp_mouse(_drag_start)


func _on_build_mode_changed(is_active: bool) -> void:
	look_past_figure(is_active)


## Schulterblick: Die Kamera rückt zur Seite, damit man sieht, was vor der Figur ist (Bauen, Angeln).
func look_past_figure(is_active: bool) -> void:
	_shoulder_target = config.build_shoulder_offset if is_active else 0.0


# Wer von den Fingern zur Maus wechselt, bekommt sie wieder eingefangen – ausser ein Fenster braucht den Zeiger.
func _on_input_mode_changed() -> void:
	if InputMode.is_touch:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not _menu_open and not _free_look:
		_capture_mouse()


func _capture_mouse() -> void:
	if InputMode.is_touch:  # Finger brauchen keinen gefangenen Zeiger, und Knöpfe reagieren sonst nicht
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_skip_next_mouse_motion = true


func _rotate_by(amount: Vector2) -> void:
	_untouched = 0.0
	var pitch_sign: float = -1.0 if Controls.invert_y else 1.0
	_yaw -= amount.x
	_pitch -= amount.y * pitch_sign
	_pitch = clampf(_pitch, deg_to_rad(config.min_pitch_deg), deg_to_rad(config.max_pitch_deg))


func _change_distance(step: float) -> void:
	_distance = clampf(_distance + step, config.min_distance, config.max_distance)


func _apply_rotation() -> void:
	rotation = Vector3(0.0, _yaw, 0.0)
	_spring_arm.rotation.x = _pitch


func _get_target_point() -> Vector3:
	# Die interpolierte Position ist auch bei hohen Bildraten ruckelfrei.
	return target.get_global_transform_interpolated().origin + Vector3.UP * _height


# Gewicht für weiches Nachziehen, unabhängig von der Bildrate.
func _smooth_weight(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)
