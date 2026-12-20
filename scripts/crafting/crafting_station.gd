# Eine Werkstation (Werkbank, später Feuerstelle, Nähtisch …).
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

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	add_to_group(GROUP)
	_interactable.prompt_text = tr("%s benutzen") % display_name
	_interactable.interacted.connect(_on_interacted)


func _on_interacted(_user: Node3D) -> void:
	Events.crafting_requested.emit(station_id, display_name)
