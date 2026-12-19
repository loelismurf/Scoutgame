# Zieltyp «craft»: Eine Menge eines Gegenstands herstellen.
class_name CraftObjective
extends QuestObjective

@export var item: ItemData
@export_range(1, 999) var amount: int = 1


func get_required_amount() -> int:
	return amount


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.ITEM_CRAFTED and event.target_id == item.id:
		return mini(progress + event.amount, amount)
	return progress


func get_type_name() -> String:
	return "craft"
