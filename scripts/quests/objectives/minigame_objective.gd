# Zieltyp «minigame»: Ein Minispiel erfolgreich abschliessen, z. B. «knot:mastwurf» (bestimmter Knoten)
# oder «knot:*» (irgendein Knoten). «lesson:eh_*» = irgendein Kurs in Erster Hilfe. Zählt mit «amount» mehrere Male.
class_name MinigameObjective
extends QuestObjective

## Welches Minispiel: «knot:<id>», «knot:*» …
@export var minigame_id: String = ""
@export_range(1, 99) var amount: int = 1


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type != QuestEvent.MINIGAME_DONE:
		return progress
	var matches: bool = event.target_id == minigame_id
	if minigame_id.ends_with("*"):
		matches = event.target_id.begins_with(minigame_id.trim_suffix("*"))
	return progress + 1 if matches else progress


func get_required_amount() -> int:
	return amount


func get_type_name() -> String:
	return "minigame"
