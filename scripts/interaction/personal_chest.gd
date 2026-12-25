# Truhe in der Welt: öffnet das Fenster mit der persönlichen Truhe (ChestPanel).
# Jede Person sieht darin nur ihre eigenen Sachen. Ob man wirklich hier steht, prüft der Server (ChestService).
class_name PersonalChest
extends StaticBody3D


func _ready() -> void:
	add_to_group(ChestService.GROUP)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.chest_requested.emit()
