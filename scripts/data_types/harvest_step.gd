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
## Bewegung der Figur ohne Werkzeug (FigureMoves). Mit Werkzeug gilt ItemData.work_move.
@export var hand_move: StringName = &"gather"
## Bewegung mit Werkzeug, falls sie hier anders ist als sonst (stehender Baum: «fell»). Leer = ItemData.work_move.
@export var tool_move: StringName = &""
## Optional: Sicherheitshinweis beim ersten Mal (ID aus data/safety_hints/, z. B. «pilze»).
@export var safety_hint_id: String = ""
## Fähigkeit und Stufe, die es dafür braucht (Konzept 8.2, SkillData.id). Leer = von Anfang an möglich.
@export var required_skill: String = ""
@export_range(1, 10) var required_level: int = 1


## So viele Schläge braucht jemand mit diesem Rucksack.
func hits_for(inventory: Inventory) -> int:
	return hits_with_tool if best_tool(inventory) != null else hits_by_hand


## Das erste passende Werkzeug in diesem Rucksack (null = von Hand).
func best_tool(inventory: Inventory) -> ItemData:
	for tool: ItemData in tools:
		if inventory.count(tool.id) > 0:
			return tool
	return null


## Braucht der Schritt mehrere Schläge? Dann darf man die Taste gedrückt halten.
func is_hard_work() -> bool:
	return hits_by_hand > 1
