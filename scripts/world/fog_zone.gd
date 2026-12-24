# Ein Ort mit eigenem Nebel (Nebeltal): Je näher die Kamera der Mitte kommt, desto dichter wird es. Den Nebel selbst stellt
# SkyController ein, denn es gibt nur einen für die ganze Welt. Von aussen sieht man das Nebelmeer (die Fläche darunter).
class_name FogZone
extends Node3D

const GROUP: StringName = &"fog_zones"

## Bis hierhin reicht der Nebel (Meter von der Mitte); innerhalb der Hälfte ist er am dichtesten.
@export var radius: float = 90.0
## Höhe über der Mitte, ab der man aus dem Nebel herausschaut.
@export var height: float = 14.0
## Dichte in der Mitte (Vergleich: klare Luft etwa 0.002).
@export var density: float = 0.035
## Ist diese Aufgabe erledigt, wird der Nebel dünner («Nebeltal geöffnet») …
@export var thins_after_quest: String = ""
## … auf diesen Anteil.
@export_range(0.0, 1.0, 0.05) var thin_share: float = 0.25


func _ready() -> void:
	add_to_group(GROUP)
	Client.quests_changed.connect(_update_sheet)
	_update_sheet()


## Zusätzliche Nebeldichte an diesem Ort.
func density_at(point: Vector3) -> float:
	var offset: Vector3 = point - global_position
	var near: float = 1.0 - smoothstep(radius * 0.5, radius, Vector2(offset.x, offset.z).length())
	var low: float = 1.0 - smoothstep(height, height + 8.0, offset.y)
	return density * near * low * _share()


func _share() -> float:
	var state: PlayerState = Client.get_state()
	var is_thin: bool = state != null and not thins_after_quest.is_empty() and state.quest_log.is_completed(thins_after_quest)
	return thin_share if is_thin else 1.0


func _update_sheet() -> void:
	for sheet: Node in find_children("*", "MeshInstance3D", false, false):
		(sheet as MeshInstance3D).set_instance_shader_parameter(&"amount", _share())
