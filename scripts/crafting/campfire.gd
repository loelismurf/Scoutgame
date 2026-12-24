# Feuerstelle: Brennt sie nicht, zündet man sie an. Brennt sie, kocht man darauf (Station «feuerstelle»);
# das Kochfenster hat dafür zusätzlich den Knopf «Feuer löschen».
#
# Licht, Flamme und Anzünden kommen von der Laterne (lantern.gd). Ob es brennt, ist reine Darstellung:
# Der Server prüft beim Kochen nur, ob man neben der Feuerstelle steht.
class_name Campfire
extends "res://scripts/interaction/lantern.gd"

@onready var _station: CraftingStation = $Station


func _on_interactable_interacted(user: Node3D) -> void:
	if is_lit:
		Events.crafting_requested.emit(_station.station_id, tr("Kochen am Feuer"), self)
	else:
		super(user)


## Knopf im Kochfenster (siehe CraftingPanel.show_station).
func side_action_text() -> String:
	return prompt_when_lit


func do_side_action() -> void:
	is_lit = false
	_apply_state()


func _apply_state() -> void:
	super()
	if is_lit:
		_interactable.prompt_text = "Kochen"
