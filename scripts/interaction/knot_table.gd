# Knotentafel in der Welt: Hier übt man die Knoten der Knotenkunde (Fenster KnotPanel).
# Ob man wirklich hier steht, prüft der Server beim Knüpfen (Server.request_tie_knot).
class_name KnotTable
extends StaticBody3D

const GROUP: StringName = &"knot_tables"


func _ready() -> void:
	add_to_group(GROUP)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.knots_requested.emit()
