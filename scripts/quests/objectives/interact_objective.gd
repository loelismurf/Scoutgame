# Zieltyp «interact»: Ein bestimmtes Objekt benutzen. Das Objekt braucht im Inspektor beim
# Interactable dieselbe interaction_id.
class_name InteractObjective
extends QuestObjective

@export var interaction_id: String = ""


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.OBJECT_INTERACTED and event.target_id == interaction_id:
		return 1
	return progress


func get_type_name() -> String:
	return "interact"
