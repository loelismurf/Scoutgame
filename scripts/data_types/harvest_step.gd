# Ein Arbeitsschritt beim Abbauen: «Baum fällen», «Stamm zerlegen», «Stein abklopfen».
# Man schlägt mehrmals zu; erst der letzte Schlag gibt das Material. Mit passendem Werkzeug im Rucksack
# braucht es weniger Schläge, von Hand geht es aber immer (wie in Minecraft).
class_name HarvestStep
extends Resource

## Text im Hinweis, z. B. «Baum fällen».
@export var prompt_text: String = ""
## Was man bekommt.
@export var item: ItemData
## Wie viel, wenn der Schritt fertig ist.
@export_range(0, 99) var amount: int = 1
## Werkzeuge, die helfen. Eines davon im Rucksack genügt.
@export var tools: Array[ItemData] = []
@export_range(1, 100) var hits_by_hand: int = 1
@export_range(1, 100) var hits_with_tool: int = 1


## So viele Schläge braucht jemand mit diesem Rucksack.
func hits_for(inventory: Inventory) -> int:
	for tool: ItemData in tools:
		if inventory.count(tool.id) > 0:
			return hits_with_tool
	return hits_by_hand


## Braucht der Schritt mehrere Schläge? Dann darf man die Taste gedrückt halten.
func is_hard_work() -> bool:
	return hits_by_hand > 1
