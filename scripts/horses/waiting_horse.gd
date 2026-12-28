# Ein Pferd, das draussen steht und auf jemanden wartet. Wer etwas mit ihm zu tun hat, kann aufsteigen oder es pflegen.
# Alle anderen können es nur streicheln, und das soll man bei fremden Pferden nicht ungefragt (HorseManners).
class_name WaitingHorse
extends Node3D

const GROUP: StringName = &"waiting_horses"
const WORLD_LAYER: int = 1
const BODY_RADIUS: float = 0.33
const REACH: float = 1.7
const EAT_CHANCE: float = 0.6
const SNORT_CHANCE: float = 0.25

var horse_id: String = ""
var visual: HorseVisual

var _interactable: Interactable
var _label: Label3D
var _time_left: float = 3.0


static func create(entry: Dictionary) -> WaitingHorse:
	var horse := WaitingHorse.new()
	horse.horse_id = entry["id"]
	horse.name = "Pferd_" + horse.horse_id.left(8)
	horse.visual = HorseVisual.create(entry["look"])
	horse.add_child(horse.visual)
	horse.add_child(make_body(horse.visual.breed.size))
	horse._add_interactable()
	horse._label = Label3D.new()
	horse._label.position.y = 2.45 * horse.visual.breed.size
	horse._label.pixel_size = 0.006
	horse._label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	horse._label.modulate = Color(1, 0.97, 0.88)
	horse._label.outline_modulate = Color(0.1, 0.07, 0.04)
	horse._label.font_size = 40
	horse._label.outline_size = 10
	horse._label.visibility_range_end = 25.0
	horse.add_child(horse._label)
	horse.refresh(entry)
	return horse


## Körper eines stehenden Pferdes: liegende Kapsel, damit niemand hindurchgeht.
static func make_body(size: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS * size
	capsule.height = 1.9 * size
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.rotation.x = PI * 0.5
	shape.position = Vector3(0.0, 1.05, -0.05) * size
	body.add_child(shape)
	return body


func _ready() -> void:
	add_to_group(GROUP)


func refresh(entry: Dictionary) -> void:
	visual.show_horse(entry["look"])
	_label.text = entry["name"]
	var place: WorldPosition = WorldPosition.from_list(entry["position"])
	position = place.scene()  # HorseWorld steht im Nullpunkt der Szene
	WorldPosition.pin(self, place)
	rotation.y = entry["yaw"]
	refresh_rights()


## Aufsteigen darf nur, wem das Pferd gehört, wer es gemietet hat oder daran beteiligt ist.
func refresh_rights() -> void:
	_interactable.prompt_text = tr("Auf %s aufsteigen") % _label.text if _is_mine() else tr("%s streicheln") % _label.text


func _is_mine() -> bool:
	return Client.get_horse(horse_id) != null


func _use() -> void:
	if _is_mine():
		Client.horse("mount", [horse_id])
	elif HorseManners.check(self):
		Sounds.play_at(&"horse_snort", global_position + Vector3.UP * 1.5)


func _add_interactable() -> void:
	_interactable = Interactable.new()
	_interactable.name = "Interactable"
	_interactable.position.y = 1.0
	_interactable.user_move = &""
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	(shape.shape as SphereShape3D).radius = REACH
	_interactable.add_child(shape)
	_interactable.interacted.connect(func(_user: Node3D) -> void: _use())
	add_child(_interactable)


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = randf_range(4.0, 9.0)
		visual.play(HorseVisual.EAT if randf() < EAT_CHANCE and visual.get_current() == HorseVisual.IDLE else HorseVisual.IDLE)
		if randf() < SNORT_CHANCE:
			Sounds.play_at(&"horse_snort", global_position + Vector3.UP * 1.5)
