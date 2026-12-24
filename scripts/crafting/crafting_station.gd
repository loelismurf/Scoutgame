# Eine Werkstation (Werkbank, Feuerstelle, Nähtisch, Backofen).
# Benutzen öffnet das Herstellungsfenster mit allen Rezepten dieser Station (über Events).
# Der Server prüft beim Herstellen selbst, ob eine passende Station in der Nähe ist.
class_name CraftingStation
extends StaticBody3D

## Gruppe, über die der Server alle Stationen findet.
const GROUP: StringName = &"crafting_stations"

## Muss zur station_id der Rezepte passen (data/recipes/).
@export var station_id: String = "werkbank"
## Titel des Herstellungsfensters.
@export var display_name: String = "Werkbank"

# Fehlt bei Stationen, die zu etwas anderem gehören (Feuerstelle, Möbel im Heim): Dieses andere öffnet das Fenster.
@onready var _interactable: Interactable = get_node_or_null(^"Interactable")


func _ready() -> void:
	add_to_group(GROUP)
	if _interactable == null:
		return
	_interactable.prompt_text = tr("%s benutzen") % display_name
	_interactable.interacted.connect(_on_interacted)


func _on_interacted(_user: Node3D) -> void:
	Events.crafting_requested.emit(station_id, display_name, null)
