# Lenkt das Kanu unter der eigenen Figur; player.gd ruft «paddle» in jedem Physik-Schritt auf. Vorwärts/rückwärts paddeln,
# links/rechts drehen. Als zweite Person fährt man mit: Der Ort folgt dem Kanu. Zahlen: data/balancing/boats.tres.
class_name BoatControl
extends RefCounted

const LOOK_AHEAD: float = 2.2

var canoe: Canoe
var is_driver: bool = true
var speed: float = 0.0
## Seit so vielen Sekunden läuft die Runde (für die Anzeige).
var lap_seconds: float = 0.0
## Nächste Boje laut Server, −1 = noch nicht gestartet.
var next_buoy: int = -1

var _player: Player
var _config: BoatConfig = GameData.boats
var _turn: float = 0.0


func _init(player: Player, boat: Canoe) -> void:
	_player = player
	canoe = boat


func show_entry(entry: Dictionary) -> void:
	is_driver = entry["driver"] == Client.my_id()
	if int(entry["next"]) != next_buoy and int(entry["next"]) <= 1:
		lap_seconds = 0.0
	next_buoy = int(entry["next"])


func paddle(delta: float, can_steer: bool) -> void:
	lap_seconds += delta
	if not is_driver:
		_player.velocity = Vector3.ZERO
		_player.global_position = canoe.global_position
		_player.get_visual().rotation.y = canoe.global_rotation.y
		return
	var stick: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back") if can_steer else Vector2.ZERO
	var top: float = _config.speed * (_config.pair_factor if canoe.has_two() else 1.0)
	var wanted: float = -stick.y * (top if stick.y < 0.0 else _config.back_speed)
	speed = move_toward(speed, wanted, (_config.acceleration if absf(stick.y) > 0.1 else _config.drag) * delta)
	_turn = lerpf(_turn, -stick.x * deg_to_rad(_config.turn_deg), 1.0 - exp(-_config.turn_smoothing * delta))
	_player.get_visual().rotation.y += _turn * delta
	var forward: Vector3 = Basis(Vector3.UP, _player.get_visual().rotation.y) * Vector3.FORWARD
	if _is_shallow(forward):
		speed = 0.0
	_player.velocity = forward * speed
	_player.move_and_slide()
	if _player.is_on_wall():
		speed *= 0.5
	var world: GameWorld = GameWorld.of(_player)
	var level: float = world.water_level_at(_player.global_position) if world != null else -INF
	if is_finite(level):
		_player.global_position.y = level


# Am Ufer ist Schluss. Liegt das Kanu schon im Flachen, darf es ins Tiefere.
func _is_shallow(forward: Vector3) -> bool:
	var world: GameWorld = GameWorld.of(_player)
	if world == null or absf(speed) < 0.02:
		return false
	var here: Vector3 = world.ground_position(_player.global_position)
	var ahead: Vector3 = world.ground_position(_player.global_position + forward * signf(speed) * LOOK_AHEAD)
	return world.water_depth_at(ahead) < _config.min_depth and world.water_depth_at(ahead) <= world.water_depth_at(here)
