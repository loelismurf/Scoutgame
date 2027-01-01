# Ein Scherz, den jemand an sich trägt (E-174): Kuhglocke, Zettel oder Schnauz. Hängt an einem Knochen der Figur und macht jede
# Bewegung mit. Eine Glocke bimmelt beim Gehen. Was es gibt, steht in data/pranks/; anhängen und abnehmen macht PrankWorld.
class_name PrankWear
extends BoneAttachment3D

const BACK_SLOT: StringName = &"ruecken"
## So weit ragt ein Rucksack hinter den Rücken hinaus (Meter).
const PACK_DEPTH: float = 0.12
## Ein Schritt weiter als das: Die Figur wurde versetzt, nicht bewegt.
const JUMP: float = 2.0

var _entry: Dictionary = {}
var _prank: PrankData
var _last_place: Vector3
var _walked: float = 0.0


## entry: {prank, note} aus PrankService.world_view. null = diesen Streich gibt es nicht.
static func put_on(visual: PlayerVisual, entry: Dictionary) -> PrankWear:
	var prank: PrankData = GameData.get_prank(entry["prank"])
	if prank == null or prank.prop == null:
		return null
	var skeleton := visual.get_node(PlayerVisual.SKELETON_PATH) as Skeleton3D
	var wear := PrankWear.new()
	wear.name = "PrankWear"
	wear._entry = entry
	wear._prank = prank
	wear.bone_name = prank.bone
	skeleton.add_child(wear)
	var prop: Node3D = prank.prop.instantiate()
	# Die Sache ist für eine aufrecht stehende Figur gebaut, der Knochen hat seine eigene Lage.
	prop.transform = skeleton.get_bone_global_rest(skeleton.find_bone(prank.bone)).affine_inverse()
	if prank.is_on_back and visual.look != null and not visual.look.garments.get(BACK_SLOT, "").is_empty():
		prop.transform = prop.transform.translated_local(Vector3(0.0, 0.0, PACK_DEPTH))
	wear.add_child(prop)
	var label := prop.find_child("Text", true, false) as Label3D
	var note: int = entry.get("note", -1)
	if label != null and note >= 0 and note < prank.notes.size():
		label.text = wear.tr(prank.notes[note])
	return wear


func shows(entry: Dictionary) -> bool:
	return entry == _entry


func take_off() -> void:
	queue_free()


func _ready() -> void:
	WorldPosition.follow(self)
	_last_place = global_position
	set_physics_process(not _prank.sound.is_empty())


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_last_place = WorldPosition.shifted(_last_place, by)


func _physics_process(_delta: float) -> void:
	var moved: float = Vector2(global_position.x - _last_place.x, global_position.z - _last_place.z).length()
	_last_place = global_position
	if moved > JUMP:
		return
	_walked += moved
	if _walked >= GameData.pranks.ring_every:
		_walked = 0.0
		Sounds.play_at(_prank.sound, global_position)
