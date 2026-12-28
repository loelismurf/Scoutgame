# Zieltyp «pfadiname»: Bei einer Figur (meist der Eule) den eigenen Pfadinamen wählen.
# Das Dialogfenster zeigt dann die Namen aus data/story/pfadinamen.tres zur Auswahl.
class_name PfadinameObjective
extends QuestObjective

## Bei welcher Figur gewählt wird (NpcData.id).
@export var npc_id: String = ""


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.PFADINAME_CHOSEN:
		return 1
	return progress


func involves(id: String) -> bool:
	return id == npc_id


func get_type_name() -> String:
	return "pfadiname"
