# Ein Ort zum Ausruhen (Sitzbank, Baumstamm am Feuer). Rasten gibt Energie zurück (data/needs/energy.tres,
# rest_amount) – die Anfrage geht an den Server, der prüft, ob man wirklich hier sitzt.
class_name RestSpot
extends StaticBody3D

const GROUP: StringName = &"rest_spots"

## Überschrift der Meldung.
@export var title: String = "Pause"
## Text der Meldung.
@export_multiline var message: String = "Du setzt dich kurz hin und schaust ins Tal."


func _ready() -> void:
	add_to_group(GROUP)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.message_requested.emit(title, message)
		Client.rest(self)
