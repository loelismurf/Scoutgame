# Ein Ort, an dem Tiere einer Art leben (Weide, Waldrand, See). Die Tiere entstehen erst, wenn jemand in die Nähe kommt,
# und verschwinden wieder, wenn die Spielfigur weit weg ist oder ihre Tageszeit vorbei ist. Der Knoten selbst ist die
# Mitte, «radius» der Umkreis. Auf dem reinen Server gibt es nur den Ort (er prüft damit Fotos), keine Tiere.
# Der Zufall ist pro Herde fest (Name des Knotens), damit sie immer gleich anfängt.
class_name AnimalHerd
extends Node3D

const GROUP: StringName = &"animal_herds"
const CHECK_SECONDS: float = 0.25
## Näher werden Tiere nicht plötzlich weggenommen, auch wenn ihre Tageszeit vorbei ist.
const KEEP_NEAR: float = 25.0

@export var data: AnimalData
@export_range(1, 20) var count: int = 3
@export var radius: float = 10.0
## Grösse gegenüber dem ausgewachsenen Tier: 1 = normal, 0.5 = Jungtiere.
@export_range(0.2, 1.5, 0.05) var animal_size: float = 1.0
## Ab dieser Entfernung sind die Tiere da (Meter).
@export var appear_distance: float = 90.0

var _check_timer: float = 0.0
var _last_human: Vector3 = Vector3.INF


func _ready() -> void:
	add_to_group(GROUP)
	WorldPosition.follow(self)
	_check_timer = randf() * CHECK_SECONDS
	set_process(not LaunchMode.is_pure_server)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_last_human = WorldPosition.shifted(_last_human, by)


func _process(delta: float) -> void:
	_check_timer -= delta
	if _check_timer <= 0.0:
		update_now(CHECK_SECONDS - _check_timer)
		_check_timer = CHECK_SECONDS


func animals() -> Array[Animal]:
	var result: Array[Animal] = []
	for child: Node in get_children():
		if child is Animal and not child.is_queued_for_deletion():
			result.append(child as Animal)
	return result


## Sofort prüfen, ob Tiere da sein sollen, und ihnen sagen, wo die Spielfigur ist (Tests, Bildertour).
func update_now(seconds: float = CHECK_SECONDS) -> void:
	var human: Node3D = get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	if human == null:
		return
	var distance: float = global_position.distance_to(human.global_position)
	var present: Array[Animal] = animals()
	if present.is_empty():
		if distance < appear_distance and is_their_time():
			_appear()
	elif distance > appear_distance * 1.2 or (distance > radius + KEEP_NEAR and not is_their_time()):
		for animal: Animal in present:
			animal.queue_free()
		return
	var speed: float = human.global_position.distance_to(_last_human) / maxf(seconds, 0.01) if _last_human.is_finite() else 0.0
	_last_human = human.global_position
	for animal: Animal in present:
		animal.notice_human(human.global_position, speed)


func is_their_time() -> bool:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	return clock == null or HourRange.contains(data.from_hour, data.to_hour, clock.hour())


func _appear() -> void:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	if world == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(name))
	for i: int in count:
		var animal := Animal.new()
		animal.name = "%s%d" % [data.id.to_pascal_case(), i + 1]
		animal.size = animal_size
		animal.setup(data, world, global_position, radius, rng)
		add_child(animal)
