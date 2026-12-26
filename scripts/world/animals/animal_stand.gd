# Ein Tier, das an seinem Platz steht: die Kuh am Melkplatz, das Schaf beim Scheren, das Pferd beim Putzen, das
# ausgerissene Ferkel. Es frisst, schaut und ruft, geht aber nirgends hin. Frei laufende Tiere macht AnimalHerd.
#
# Bei einem Sammelpunkt oder einer Arbeitsstelle steht dieser Knoten neben «Visual» bzw. «Model». Nur in der Nähe
# läuft die Bewegung, weiter weg wird das Tier ausgeblendet.
class_name AnimalStand
extends Node3D

const BLEND_SECONDS: float = 0.4

@export var data: AnimalData
## Grösse gegenüber dem ausgewachsenen Tier (Ferkel, Kalb).
@export_range(0.2, 1.5, 0.05) var animal_size: float = 1.0
## Was es tut und wie oft (Gewicht). Leer = wie die frei laufenden Tiere dieser Art.
@export var pastimes: Dictionary[StringName, float] = {&"idle": 2.0, &"eat": 2.0}

var _player: AnimationPlayer
var _time_left: float = 0.0


func _ready() -> void:
	add_to_group(PhotoSubjects.GROUP)
	var model := data.model.instantiate() as Node3D
	model.scale = Vector3.ONE * animal_size
	add_child(model)
	_player = model.get_node("AnimationPlayer") as AnimationPlayer
	for mesh: Node in model.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).visibility_range_end = Animal.MODEL_VIEW_DISTANCE
	if data.body_radius > 0.0:
		add_child(Animal.make_body(data, animal_size))
	var notifier := VisibleOnScreenEnabler3D.new()
	notifier.aabb = AABB(Vector3(-1.5, 0.0, -1.5), Vector3(3.0, 2.5, 3.0))
	add_child(notifier)
	notifier.enable_node_path = notifier.get_path_to(self)
	var interactable := get_parent().get_node_or_null("Interactable") as Interactable
	if interactable != null:
		interactable.interacted.connect(func(_user: Node3D) -> void: call_out())
	_next_pastime()
	_player.advance(randf() * 3.0)


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_next_pastime()


## Kurz rufen (wenn man es gemolken, geputzt oder erwischt hat).
func call_out() -> void:
	_player.play(Animal.CALL, BLEND_SECONDS)
	_player.queue(Animal.IDLE)
	_time_left = _player.get_animation(Animal.CALL).length + 1.0


func _next_pastime() -> void:
	if randf() < data.call_chance:
		call_out()
		return
	var choice: Dictionary[StringName, float] = data.pastimes if pastimes.is_empty() else pastimes
	_player.play(Animal.pick_pastime(choice, randf()), BLEND_SECONDS)
	_time_left = randf_range(data.pause_seconds.x, data.pause_seconds.y)
