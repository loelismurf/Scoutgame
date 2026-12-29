# Lagertafel. Beim Pfadiheim plant man dort ein eigenes Lager: Vorlage wählen, Programm, Material, Start (Fenster CampPanel).
# In einem Dorf mit Gastgeber (host_id, z. B. Fuchsenrüti) zeigt sie dessen offene Lager, bei denen man mitmachen kann
# (Fenster OpenCampPanel). Der Server prüft, ob man wirklich hier steht.
class_name CampBoard
extends StaticBody3D

const GROUP: StringName = &"camp_boards"
## Tafeln mit offenen Lagern
const HOST_GROUP: StringName = &"open_camp_boards"

## Gastgeber der offenen Lager an dieser Tafel (CampHostData.id). Leer = hier plant man eigene Lager.
@export var host_id: String = ""


func _ready() -> void:
	add_to_group(GROUP if host_id.is_empty() else HOST_GROUP)
	if not host_id.is_empty():
		($Title as Label3D).text = "Offene Lager"
		($Interactable as Interactable).prompt_text = "Offene Lager ansehen"


func _on_interactable_interacted(user: Node3D) -> void:
	if not user is Player:
		return
	if host_id.is_empty():
		Events.camp_requested.emit()
	else:
		Events.open_camps_requested.emit(host_id)
