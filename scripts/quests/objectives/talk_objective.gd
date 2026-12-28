# Zieltyp «talk»: Mit einer bestimmten Figur sprechen.
class_name TalkObjective
extends QuestObjective

## Mit wem sprechen (NpcData.id).
@export var npc_id: String = ""


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.NPC_TALKED and event.target_id == npc_id:
		return 1
	return progress


func involves(id: String) -> bool:
	return id == npc_id


func get_type_name() -> String:
	return "talk"
