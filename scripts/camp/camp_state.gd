# Lager eines Spielers (server-autoritativ, Teil von PlayerState): Planung, laufendes Lager, Lagerchronik.
# Phasen: "" (kein Lager) → planning → running → teardown → "" (+ Eintrag in der Chronik).
class_name CampState
extends RefCounted

signal changed

const PLANNING: String = "planning"
const RUNNING: String = "running"
const TEARDOWN: String = "teardown"

var template_id: String = ""
var phase: String = ""
## Geplante Blöcke: {activity, day, slot}
var program: Array[Dictionary] = []
## Wie viele Blöcke im laufenden Lager schon geschafft sind.
var block_index: int = 0
## Abgeschlossene Lager (Lagerchronik): {template, title, motto, game_day, activities, participants}
var chronicle: Array[Dictionary] = []


func is_active() -> bool:
	return not phase.is_empty()


## Programm nach Tag und Block sortiert.
func sorted_program() -> Array[Dictionary]:
	var sorted: Array[Dictionary] = program.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["day"] * 10 + a["slot"] < b["day"] * 10 + b["slot"])
	return sorted


func block_at(day: int, slot: int) -> Dictionary:
	for block: Dictionary in program:
		if block["day"] == day and block["slot"] == slot:
			return block
	return {}


## Den laufenden Block (oder leer, wenn alle geschafft sind).
func current_block() -> Dictionary:
	var sorted: Array[Dictionary] = sorted_program()
	return sorted[block_index] if phase == RUNNING and block_index < sorted.size() else {}


## Was am Programm noch fehlt (leer = gültig).
func program_problem(rules: CampRules) -> String:
	if program.size() < rules.min_blocks:
		return tr("Plane mindestens %d Programmblöcke.") % rules.min_blocks
	var days_used: Dictionary = {}
	for block: Dictionary in program:
		days_used[block["day"]] = true
	if days_used.size() < rules.min_days_used:
		return tr("Verteile das Programm auf mindestens %d Lagertage.") % rules.min_days_used
	return ""


func start_planning(new_template_id: String) -> void:
	template_id = new_template_id
	phase = PLANNING
	program.clear()
	block_index = 0
	changed.emit()


func set_block(activity_id: String, day: int, slot: int) -> void:
	for index: int in range(program.size() - 1, -1, -1):
		if program[index]["day"] == day and program[index]["slot"] == slot \
				or program[index]["activity"] == activity_id:
			program.remove_at(index)
	if not activity_id.is_empty():
		program.append({"activity": activity_id, "day": day, "slot": slot})
	changed.emit()


func set_program(blocks: Array[Dictionary]) -> void:
	program = blocks.duplicate(true)
	changed.emit()


func set_phase(new_phase: String) -> void:
	phase = new_phase
	changed.emit()


func advance_block() -> void:
	block_index += 1
	changed.emit()


## Lager abgeschlossen: Eintrag in die Chronik, zurück auf «kein Lager».
func finish(entry: Dictionary) -> void:
	chronicle.append(entry)
	template_id = ""
	phase = ""
	program.clear()
	block_index = 0
	changed.emit()


func cancel() -> void:
	template_id = ""
	phase = ""
	program.clear()
	block_index = 0
	changed.emit()


func to_dict() -> Dictionary:
	return {"template_id": template_id, "phase": phase, "program": program.duplicate(true),
		"block_index": block_index, "chronicle": chronicle.duplicate(true)}


func load_from_dict(data: Dictionary) -> void:
	template_id = String(data.get("template_id", ""))
	phase = String(data.get("phase", ""))
	program.clear()
	for block: Variant in data.get("program", []):
		if block is Dictionary:
			program.append({"activity": String(block.get("activity", "")), "day": int(block.get("day", 1)),
				"slot": int(block.get("slot", 0))})
	block_index = int(data.get("block_index", 0))
	chronicle.clear()
	for entry: Variant in data.get("chronicle", []):
		if entry is Dictionary:
			chronicle.append(entry)
	changed.emit()
