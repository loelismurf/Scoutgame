# Ein Ort zum Ausruhen (z. B. Sitzbank). Im Prototyp zeigt er nur eine Meldung;
# mit dem Energie-System (Block C) wird man sich hier erholen.
extends StaticBody3D

## Überschrift der Meldung.
@export var title: String = "Pause"
## Text der Meldung.
@export_multiline var message: String = "Du setzt dich kurz hin und schaust ins Tal."


func _on_interactable_interacted(_user: Node3D) -> void:
	Events.message_requested.emit(title, message)
