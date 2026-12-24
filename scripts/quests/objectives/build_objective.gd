# Zieltyp «build»: Ein bestimmtes Gebäude bauen.
class_name BuildObjective
extends QuestObjective

@export var building: BuildingData
## Zählt nur auf dem eigenen Lagerfeld (Lagerbauten).
@export var in_camp: bool = false


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.BUILDING_BUILT and event.target_id == building.id \
			and (event.in_camp or not in_camp):
		return 1
	return progress


func get_type_name() -> String:
	return "build"
