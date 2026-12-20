# Lagerplanungs-Tafel beim Pfadiheim: Hier wählt man eine Lagervorlage, plant das Programm, prüft das
# Material und startet das Lager (Fenster CampPanel). Der Server prüft, ob man wirklich hier steht.
class_name CampBoard
extends StaticBody3D

const GROUP: StringName = &"camp_boards"


func _ready() -> void:
	add_to_group(GROUP)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.camp_requested.emit()
