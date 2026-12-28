# Zieltyp «interact»: Ein bestimmtes Objekt benutzen. Das Objekt braucht im Inspektor beim
# Interactable dieselbe interaction_id.
class_name InteractObjective
extends QuestObjective

@export var interaction_id: String = ""
## Optional: Dieses Werkzeug muss im Rucksack sein (z. B. eine Säge für Äste). Fehlt es, zählt das
## Benutzen nicht, und der Server sagt, was fehlt («Werkzeug benötigt: Säge»).
@export var required_tool: ItemData
## Optional: Diesen Gegenstand bekommt man dabei (z. B. das Halstuch aus der Truhe).
@export var grant_item: ItemData
@export_range(1, 99) var grant_amount: int = 1


func update_progress(progress: int, event: QuestEvent, inventory: Inventory) -> int:
	if event.type == QuestEvent.OBJECT_INTERACTED and event.target_id == interaction_id \
			and not is_missing_tool(inventory):
		return 1
	return progress


## true, wenn ein Werkzeug verlangt ist und es nicht im Rucksack liegt.
func is_missing_tool(inventory: Inventory) -> bool:
	return required_tool != null and inventory.best_tool(required_tool) == null


func on_completed(inventory: Inventory) -> void:
	if grant_item != null:
		inventory.add_or_overflow(grant_item.id, grant_amount)  # ein voller Rucksack darf die Geschichte nicht aufhalten


## Zeigt, was man bekommen hat – sonst landet z. B. das Lagerbuch still im Rucksack.
func get_completion_notice() -> String:
	if grant_item == null:
		return ""
	return "+" + tr("%d × %s") % [grant_amount, grant_item.display_name]


func get_type_name() -> String:
	return "interact"
