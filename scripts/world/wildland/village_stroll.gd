# Lässt eine Person im Dorf um den Platz spazieren: ein Stück gehen, stehen bleiben, weitergehen.
# Wo sie gerade ist, folgt allein aus der Spieluhr – alle Mitspieler sehen sie am selben Ort (wie beim Tagesplan, Npc).
# Spricht jemand mit ihr, bleibt sie stehen und geht danach etwas schneller weiter (Npc.own_minutes).
class_name VillageStroll
extends Node

## So viele Halte hat die Runde.
const STOPS: int = 6
const WALK_SPEED: float = 1.2
## So lange bleibt sie an jedem Halt stehen (Sekunden).
const PAUSE: Vector2 = Vector2(7.0, 26.0)

var _npc: Npc
var _points: PackedVector3Array = []
var _pauses: PackedFloat32Array = []
var _round: float = 0.0
var _yaw_offset: float = 0.0


func setup(npc: Npc, radius: float, start: float, seed_value: int) -> void:
	_npc = npc
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for index: int in STOPS:
		var angle: float = start + index * TAU / STOPS
		_points.append(Vector3(cos(angle), 0.0, sin(angle)) * radius * rng.randf_range(0.9, 1.05))
		_pauses.append(rng.randf_range(PAUSE.x, PAUSE.y))
	for index: int in STOPS:
		_round += _pauses[index] + _points[index].distance_to(_points[(index + 1) % STOPS]) / WALK_SPEED
	_yaw_offset = rng.randf_range(-0.7, 0.7)
	_npc.position = _points[0]


func _physics_process(_delta: float) -> void:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock != null and not _npc.is_held:
		show_at(_npc.own_minutes(clock) * clock.real_seconds_per_game_minute())


## Stellt die Person dorthin, wo sie nach so vielen Sekunden ist.
func show_at(seconds: float) -> void:
	var left: float = fposmod(seconds, _round)
	for index: int in STOPS:
		var here: Vector3 = _points[index]
		var next: Vector3 = _points[(index + 1) % STOPS]
		if left < _pauses[index]:
			_place(here, atan2(-here.x, -here.z) + _yaw_offset, false)  # schaut zur Dorfmitte
			return
		left -= _pauses[index]
		var needed: float = here.distance_to(next) / WALK_SPEED
		if left < needed:
			_place(here.lerp(next, left / needed), atan2(next.x - here.x, next.z - here.z), true)
			return
		left -= needed


func _place(where: Vector3, yaw: float, walking: bool) -> void:
	_npc.position = where
	_npc.rotation.y = lerp_angle(_npc.rotation.y, yaw, 0.12)
	_npc.is_walking = walking
