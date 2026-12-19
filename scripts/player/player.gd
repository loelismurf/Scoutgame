# Spielerfigur: Gehen, Rennen und Springen relativ zur Kamera, plus Auslösen von Interaktionen.
#
# Zusammenspiel:
# - Alle Zahlenwerte kommen aus einer PlayerConfig-Ressource (data/balancing/player.tres).
# - Die Kamera (CameraRig, Kind-Node) bestimmt, wo «vorne» ist.
# - Der Interactor (Kind-Node) findet Objekte in Reichweite; diese Datei drückt nur «den Knopf».
#
# Multiplayer (Block B): Die Bewegung bleibt Sache des Clients, der Server prüft nur Plausibilität
# (siehe Technik-Kapitel 9.6). Inventar, Quests usw. laufen dagegen später als Anfrage an den Server.
class_name Player
extends CharacterBody3D

## Werte für Bewegung, Sprung und Interaktion.
@export var config: PlayerConfig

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


func _ready() -> void:
	assert(config != null, "Player: Im Inspektor ist keine PlayerConfig zugewiesen.")
	_respawn_position = global_position
	_interactor.set_radius(config.interaction_radius)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_interactor.try_interact()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_update_jump_timers(delta)
	_apply_gravity(delta)
	_try_jump()
	_move_horizontally(delta)
	move_and_slide()
	_check_fall_reset()


## Blickrichtung der Figur (waagrecht). Godot-Konvention: «vorne» ist -Z.
func get_facing_direction() -> Vector3:
	return -_visual.global_basis.z


func _update_jump_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = config.coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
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
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0


func _move_horizontally(delta: float) -> void:
	# Eingabe als 2D-Vektor: x = links/rechts, y = vor/zurück. Gamepad-Sticks liefern Zwischenwerte.
	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = _camera_rig.get_move_direction(input_vector)

	var speed: float = config.sprint_speed if Input.is_action_pressed("sprint") else config.walk_speed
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
