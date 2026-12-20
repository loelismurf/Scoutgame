# Zieltyp «go_to»: Einen Ort erreichen. Der Ort ist eine QuestLocation in der Welt
# (scripts/world/quest_location.gd) mit derselben location_id.
class_name GoToObjective
extends QuestObjective

@export var location_id: String = ""
## Kompass-Rätsel: Diese Richtung (0° = Norden, 90° = Osten) ist auf dem Kompass eingestellt – das Band oben
## zeigt dort eine Marke. −1 = keine Peilung.
@export_range(-1, 359, 1, "suffix:°") var compass_bearing: int = -1


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.LOCATION_REACHED and event.target_id == location_id:
		return 1
	return progress


func get_type_name() -> String:
	return "go_to"
