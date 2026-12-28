# Zieltyp «deliver»: Gegenstände bei einer Figur abgeben. Erfüllt, sobald man mit der Figur spricht
# und genug davon im Rucksack hat; die Gegenstände werden dann abgezogen.
class_name DeliverObjective
extends QuestObjective

@export var item: ItemData
@export_range(1, 999) var amount: int = 1
## Bei welcher Figur abgeben (NpcData.id).
@export var npc_id: String = ""


func update_progress(progress: int, event: QuestEvent, inventory: Inventory) -> int:
	if event.type == QuestEvent.NPC_TALKED and event.target_id == npc_id \
			and inventory.has(item.id, amount):
		return 1
	return progress


func on_completed(inventory: Inventory) -> void:
	inventory.remove(item.id, amount)


func involves(id: String) -> bool:
	return id == npc_id


func get_type_name() -> String:
	return "deliver"
