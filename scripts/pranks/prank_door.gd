# Haustür, an der man Streiche spielen kann (E-174). Szene: scenes/pranks/prank_door.tscn.
# Ursprung = am Boden vor der Mitte der Tür, −Z zeigt vom Haus weg. In Lindwil hängt sie am Haus (Zonen-Szenen), im offenen Land
# stellt Settlement sie zu jedem Wohnhaus (VillageHouse.is_home).
# Benutzen öffnet nur das Fenster (PrankPanel). Was an der Tür gerade zu sehen ist, sagt der Server (PrankService).
class_name PrankDoor
extends Interactable

const PRANK_DOORS: StringName = &"prank_doors"
## So weit vor der Tür steht, wer herauskommt.
const STEP_OUT: float = 0.95

## Höhe der Schwelle vor dieser Tür. Was vor der Tür liegt oder an ihr klebt, ist ab der Schwelle gebaut.
@export var step_height: float = 0.1

var _prop: Node3D = null
var _shown: String = ""


func _ready() -> void:
	super._ready()
	add_to_group(PRANK_DOORS)
	interacted.connect(func(_user: Node3D) -> void: Events.prank_requested.emit(self))
	if Network.has_local_player():
		Client.prank_world_changed.connect(_refresh)
		_refresh.call_deferred()


## Hier steht, wer aus dem Haus kommt.
func step_place() -> Vector3:
	return global_position - global_basis.z.normalized() * STEP_OUT


## Blickrichtung aus dem Haus hinaus.
func yaw() -> float:
	return global_rotation.y


## Was gerade an dieser Tür zu sehen ist (PrankData.id), leer = nichts.
func shown_prank() -> String:
	return _shown


func _refresh() -> void:
	if not is_inside_tree():
		return
	var doors: Dictionary = Client.get_prank_world().get("doors", {})
	var prank_id: String = doors.get(String(Client.path_of(self)), "")
	if prank_id == _shown:
		return
	_shown = prank_id
	if _prop != null:
		_prop.queue_free()
		_prop = null
	var prank: PrankData = GameData.get_prank(prank_id)
	if prank != null and prank.prop != null:
		_prop = prank.prop.instantiate()
		_prop.position.y = step_height
		add_child(_prop)
		_prop.reset_physics_interpolation()
