# Zieltyp «build»: Ein bestimmtes Gebäude bauen.
class_name BuildObjective
extends QuestObjective

@export var building: BuildingData


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.BUILDING_BUILT and event.target_id == building.id:
		return 1
	return progress


func get_type_name() -> String:
	return "build"
