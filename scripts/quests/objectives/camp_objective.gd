# Zieltyp «camp»: ein ganzes Lager erleben, vom ersten Programmpunkt bis zum Abschied. Eigene und offene Lager zählen.
class_name CampObjective
extends QuestObjective


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	return 1 if event.type == QuestEvent.CAMP_FINISHED else progress


func get_type_name() -> String:
	return "camp"
