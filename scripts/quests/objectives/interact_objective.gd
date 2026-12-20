# Zieltyp «interact»: Ein bestimmtes Objekt benutzen. Das Objekt braucht im Inspektor beim
# Interactable dieselbe interaction_id.
class_name InteractObjective
extends QuestObjective

@export var interaction_id: String = ""
## Optional: Diesen Gegenstand bekommt man dabei (z. B. das Halstuch aus der Truhe).
@export var grant_item: ItemData
@export_range(1, 99) var grant_amount: int = 1


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.OBJECT_INTERACTED and event.target_id == interaction_id:
		return 1
	return progress


func on_completed(inventory: Inventory) -> void:
	if grant_item != null:
		inventory.add(grant_item.id, grant_amount)


## Zeigt, was man bekommen hat – sonst landet z. B. das Lagerbuch still im Rucksack.
func get_completion_notice() -> String:
	if grant_item == null:
		return ""
	return "+" + tr("%d × %s") % [grant_amount, grant_item.display_name]


func get_type_name() -> String:
	return "interact"
