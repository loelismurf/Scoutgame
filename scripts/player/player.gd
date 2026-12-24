# Spielerfigur: Gehen, Rennen, Springen und Klettern relativ zur Kamera, plus Auslösen von Interaktionen.
#
# Zusammenspiel:
# - Alle Zahlenwerte kommen aus einer PlayerConfig-Ressource (data/balancing/player.tres).
# - Die Kamera (CameraRig, Kind-Node) bestimmt, wo «vorne» ist.
# - Der Interactor (Kind-Node) findet Objekte in Reichweite; diese Datei drückt nur «den Knopf».
#
# Multiplayer: Die Bewegung bleibt Sache des eigenen Programms, der Server prüft nur Plausibilität
# (PlayerSync, MovementCheck). Inventar, Quests usw. laufen als Anfrage über den Client-Autoload.
class_name Player
extends CharacterBody3D

## Werte für Bewegung, Sprung und Interaktion.
@export var config: PlayerConfig
## Gruppe der eigenen Figur (genau eine pro Programm).
const LOCAL_GROUP: StringName = &"local_player"
## Weiter als so viele Meter von der Leiter weg? Dann wurde die Figur versetzt – Klettern abbrechen.
const CLIMB_BREAK_DISTANCE: float = 1.0

## Kennung beim Server. Solo und Host: immer 1 (Server.LOCAL_PLAYER_ID).
@export var player_id: int = 1

@onready var _visual: Node3D = $Visual
@onready var _camera_rig: CameraRig = $CameraRig
@onready var _interactor: Interactor = $Interactor

# Schwerkraft aus den Projekteinstellungen (Physik → 3D), damit alle Körper gleich fallen.
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
# Hierhin wird die Figur nach einem Sturz über den Weltrand zurückgesetzt.
var _respawn_position: Vector3
# Restzeit, in der nach dem Verlassen einer Kante noch gesprungen werden darf.
var _coyote_timer: float = 0.0
# Restzeit, in der ein etwas zu früh gedrückter Sprung noch zählt.
var _jump_buffer_timer: float = 0.0
# Bei offenem Menü (Rucksack, Dialog …) reagiert die Figur nicht auf Bewegungstasten.
var _controls_enabled: bool = true
# Restliche Punkte beim Klettern (leer = die Figur klettert nicht) und wo sie zuletzt geklettert ist.
var _climb_points: Array[Vector3] = []
var _climb_position: Vector3
# Zeit bis zum nächsten Schlag bei Arbeiten, die man mit gedrückter Taste wiederholt (Baum fällen …).
var _repeat_timer: float = 0.0
# «Benutzen» wurde im Spiel gedrückt und ist noch unten.
var _holding_interact: bool = false


func _ready() -> void:
	assert(config != null, "Player: Im Inspektor ist keine PlayerConfig zugewiesen.")
	_respawn_position = global_position
	_interactor.set_radius(config.interaction_radius)
	add_to_group(LOCAL_GROUP)
	# Als Client entscheidet der entfernte Server – der lokale Server-Autoload bleibt leer.
	Network.ensure_started()
	if Network.is_server():
		Server.register_player(player_id, self)
	Events.menu_toggled.connect(func(is_open: bool) -> void: _controls_enabled = not is_open)


func _exit_tree() -> void:
	if Server.get_player_node(player_id) == self:
		Server.unregister_player(player_id)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _controls_enabled and not is_building():
		_holding_interact = true
		_use_target()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dismantle") and _controls_enabled and not is_building():
		var building: Node3D = get_dismantle_target()
		if building != null:
			Client.dismantle(building)
			get_viewport().set_input_as_handled()


## Gebäude, das die Figur gerade anschaut und abbauen darf (oder null).
func get_dismantle_target() -> Node3D:
	if _interactor.current_target == null:
		return null
	var building: Node3D = BuildRules.find_building(_interactor.current_target)
	return building if Client.may_modify(building) else null


func _physics_process(delta: float) -> void:
	_repeat_interaction(delta)
	_update_jump_timers(delta)
	if is_climbing():
		_climb(delta)
		return
	_apply_gravity(delta)
	_try_jump()
	_move_horizontally(delta)
	move_and_slide()
	_check_fall_reset()


## Klettert die Punkte der Reihe nach ab (Leiter, siehe scripts/building/ladder.gd). Springen = loslassen.
func climb_along(points: Array[Vector3]) -> void:
	if is_climbing() or points.is_empty():
		return
	_climb_points = points.duplicate()
	_climb_position = global_position
	velocity = Vector3.ZERO


func is_climbing() -> bool:
	return not _climb_points.is_empty()


# Beim Klettern bewegt sich die Figur ohne Schwerkraft und ohne Kollision genau auf der Leiter.
func _climb(delta: float) -> void:
	var let_go: bool = _jump_buffer_timer > 0.0
	if let_go or global_position.distance_to(_climb_position) > CLIMB_BREAK_DISTANCE:
		_climb_points.clear()
		_jump_buffer_timer = 0.0
		return
	var target: Vector3 = _climb_points[0]
	var to_target: Vector3 = target - global_position
	to_target.y = 0.0
	if to_target.length_squared() > 0.0001:
		_turn_towards(to_target.normalized(), delta)
	global_position = global_position.move_toward(target, config.climb_speed * delta)
	_climb_position = global_position
	if global_position.is_equal_approx(target):
		_climb_points.remove_at(0)


# Benutzt das aktuelle Ziel. Arbeiten mit Schlägen haben eine kurze Pause – schneller drücken hilft nicht.
func _use_target() -> void:
	var target: Interactable = _interactor.current_target
	if target == null:
		return
	if target.repeat_seconds > 0.0:
		if _repeat_timer > 0.0:
			return
		_repeat_timer = target.repeat_seconds
	_interactor.try_interact()


func _repeat_interaction(delta: float) -> void:
	_repeat_timer = maxf(_repeat_timer - delta, 0.0)
	_holding_interact = _holding_interact and Input.is_action_pressed("interact")
	if _holding_interact and _controls_enabled and not is_building() and _repeat_timer <= 0.0 \
			and _interactor.current_target != null and _interactor.current_target.repeat_seconds > 0.0:
		_use_target()


## Ist gerade die Bauvorschau aktiv? (Dann ist «Benutzen» gesperrt.)
func is_building() -> bool:
	var placer := get_node_or_null("BuildPlacer") as BuildPlacer
	return placer != null and placer.is_active()


## Drehung der Figur um die Hochachse (für den Spielstand).
func get_yaw() -> float:
	return _visual.rotation.y


## Figur an eine gespeicherte Stelle setzen (Laden eines Spielstands). Die Kamera springt mit.
func restore_transform(position: Vector3, yaw: float) -> void:
	global_position = position
	velocity = Vector3.ZERO
	_climb_points.clear()
	_visual.rotation.y = yaw
	reset_physics_interpolation()
	_camera_rig.snap_to_target(yaw)


## Blickrichtung der Figur (waagrecht). Godot-Konvention: «vorne» ist -Z.
func get_facing_direction() -> Vector3:
	return -_visual.global_basis.z


func _update_jump_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = config.coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump") and _controls_enabled:
		_jump_buffer_timer = config.jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta


func _try_jump() -> void:
	# Gesprungen wird, wenn «Springen» kürzlich gedrückt wurde UND die Figur (fast) am Boden ist.
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = config.jump_velocity
		_report_rain_jump()
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0


func _move_horizontally(delta: float) -> void:
	# Eingabe als 2D-Vektor: x = links/rechts, y = vor/zurück. Gamepad-Sticks liefern Zwischenwerte.
	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if not _controls_enabled:
		input_vector = Vector2.ZERO
	var direction: Vector3 = _camera_rig.get_move_direction(input_vector)

	var sprinting: bool = Input.is_action_pressed("sprint") and _controls_enabled
	var speed: float = config.sprint_speed if sprinting else config.walk_speed
	speed *= _energy_speed_factor()
	var target_velocity: Vector3 = direction * speed

	var acceleration: float = config.air_acceleration
	if is_on_floor():
		acceleration = config.ground_acceleration if direction != Vector3.ZERO else config.ground_deceleration

	# Nur die waagrechte Geschwindigkeit anpassen; die senkrechte gehört Schwerkraft und Sprung.
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(target_velocity, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if direction.length_squared() > 0.0001:
		_turn_towards(direction, delta)


func _turn_towards(direction: Vector3, delta: float) -> void:
	# Winkel, bei dem die -Z-Achse der Figur in Laufrichtung zeigt.
	var target_yaw: float = atan2(-direction.x, -direction.z)
	# 1 - exp(...) macht die Drehung unabhängig von der Bildrate gleich weich.
	var weight: float = 1.0 - exp(-config.turn_speed * delta)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, weight)


func _check_fall_reset() -> void:
	if global_position.y < config.fall_reset_height:
		global_position = _respawn_position
		velocity = Vector3.ZERO
		# Sonst würde die Physik-Interpolation die Figur sichtbar durch die Welt «fliegen» lassen.
		reset_physics_interpolation()


# Bei wenig Energie geht und rennt man etwas langsamer (data/needs/energy.tres, low_speed_factor).
func _energy_speed_factor() -> float:
	var state: PlayerState = Client.get_state()
	return state.needs.speed_factor() if state != null else 1.0


# Springen im Regen zählt für ein geheimes Abzeichen. Gemeldet wird nur bei Regen (spart Anfragen).
func _report_rain_jump() -> void:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock != null and clock.weather() != null and clock.weather().rain > 0.0:
		Client.rain_jump()
