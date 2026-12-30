# Ein Arbeitsschritt beim Abbauen: «Baum fällen», «Stamm zerlegen», «Stein ausgraben».
# Man schlägt mehrmals zu; erst der letzte Schlag gibt das Material. Mit passendem Werkzeug im Rucksack braucht es weniger
# Schläge, mit einer besseren Ausführung noch weniger (ItemData.work_power). Einen grossen Baum fällt man nur mit Werkzeug (needs_tool).
class_name HarvestStep
extends Resource

## Text im Hinweis, z. B. «Baum fällen».
@export var prompt_text: String = ""
## Was man bekommt.
@export var item: ItemData
## Wie viel, wenn der Schritt fertig ist (Bäume: bei Grösse 1, siehe HarvestData.size_power).
@export_range(0, 99) var amount: int = 1
## Werkzeuge, die helfen (Grundausführung). Eines davon oder eine bessere Ausführung im Rucksack genügt.
@export var tools: Array[ItemData] = []
## Geht es nur mit einem dieser Werkzeuge?
@export var needs_tool: bool = false
@export_range(1, 100) var hits_by_hand: int = 1
@export_range(1, 100) var hits_with_tool: int = 1
## Bewegung der Figur ohne Werkzeug (FigureMoves). Mit Werkzeug gilt ItemData.work_move.
@export var hand_move: StringName = &"gather"
## Steht das, woran man arbeitet, aufrecht (Baum)? Dann gilt ItemData.standing_move.
@export var is_standing: bool = false
## So weit neigt es sich bei einem Schlag (Grad).
@export_range(0.0, 60.0, 0.5, "suffix:°") var sway: float = 2.0
## Nur beim Abbrechen von Hand: Dieser zersplitterte Stummel bleibt stehen, und das Bäumchen knickt darüber um. Leer = es verschwindet.
@export var snapped_stump: PackedScene
## So hoch über dem Boden bricht es (bei Baumgrösse 1, wie das Modell des Stummels).
@export_range(0.1, 5.0, 0.05, "suffix:m") var snap_height: float = 1.15
## Werkzeug, das am Platz bereitliegt: Die Figur nimmt es dafür in die Hand, im Rucksack braucht sie es nicht (data/work_tools/).
@export var hand_tool: ItemData
## Optional: Sicherheitshinweis beim ersten Mal (ID aus data/safety_hints/, z. B. «pilze»).
@export var safety_hint_id: String = ""
## Fähigkeit und Stufe, die es dafür braucht (Konzept 8.2, SkillData.id). Leer = von Anfang an möglich.
@export var required_skill: String = ""
@export_range(1, 10) var required_level: int = 1


## So viele gute Schläge braucht es mit diesem Werkzeug (null = von Hand).
func hits_for(tool: ItemData) -> float:
	return hits_with_tool / tool.work_power if tool != null else float(hits_by_hand)


## Alle passenden Werkzeuge in diesem Rucksack, von jeder Art das beste.
func tools_in(inventory: Inventory) -> Array[ItemData]:
	var result: Array[ItemData] = []
	for kind: ItemData in tools:
		var tool: ItemData = inventory.best_tool(kind)
		if tool != null:
			result.append(tool)
	return result


## Womit gearbeitet wird: das gewünschte Werkzeug, wenn es passt und dabei ist, sonst das beste (null = von Hand).
func pick_tool(inventory: Inventory, wanted_id: String = "") -> ItemData:
	var best: ItemData = null
	for tool: ItemData in tools_in(inventory):
		if tool.id == wanted_id:
			return tool
		if best == null or tool.level() > best.level():
			best = tool
	return best


## «Beil oder Säge» – für Hinweise, was fehlt.
func tool_names() -> String:
	var names: Array = tools.map(func(tool: ItemData) -> String: return TranslationServer.translate(tool.display_name))
	return (" %s " % TranslationServer.translate("oder")).join(PackedStringArray(names))


## Braucht der Schritt mehrere Schläge? Dann darf man die Taste gedrückt halten.
func is_hard_work() -> bool:
	return hits_by_hand > 1
