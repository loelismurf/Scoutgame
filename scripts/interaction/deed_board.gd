# Das Gute-Tat-Brett in der Welt (Konzept 6.5). Jeder Spieler sieht hier seine eigenen Zettel –
# der Server führt sie (PlayerState.deed_board) und füllt sie täglich auf.
class_name DeedBoard
extends StaticBody3D

const GROUP: StringName = &"deed_boards"


func _ready() -> void:
	add_to_group(GROUP)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Client.use_board(self)
