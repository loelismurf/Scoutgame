# Zieltyp «visit_village»: Dörfer im offenen Land besuchen. Welche, ist egal – das Spiel erfindet sie selbst
# (Settlement). Den Weg zeigt der Dorf-Wegweiser (VillageGuide, Taste N).
class_name VisitVillageObjective
extends QuestObjective

## So viele Dörfer.
@export_range(1, 20) var amount: int = 1


func get_required_amount() -> int:
	return amount


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.VILLAGE_VISITED:
		return mini(progress + 1, amount)
	return progress


func get_type_name() -> String:
	return "visit_village"
