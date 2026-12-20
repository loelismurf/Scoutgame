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
## Kopie der Vorlage, wenn sie nicht mit dem Spiel ausgeliefert wird (eCamp, Export) – so läuft ein Lager
## auch nach einem Neustart ohne Lagerplaner weiter.
var template_data: Dictionary = {}

## Lagerplaner (eCamp, Block E): Wo diese Planung gespeichert ist – und zu welcher Vorlage sie gehört.
var ecamp_camp_id: String = ""
var ecamp_template_id: String = ""
## Vom Server gemeldet: Ist der Lagerplaner erreichbar? Und welche Lager hat der Spieler dort?
var ecamp_online: bool = false
## Lager des Spielers aus dem Lagerplaner, im Vorlagen-Format (CampTemplate.to_dict / CampMapper).
var ecamp_offers: Array[Dictionary] = []


func is_active() -> bool:
	return not phase.is_empty()


## Die Vorlage des aktuellen Lagers (ausgeliefert, exportiert oder aus eCamp) oder null.
func template() -> CampTemplate:
	if template_id.is_empty():
		return null
	var known: CampTemplate = GameData.get_camp_template(template_id)
	if known == null and not template_data.is_empty():
		known = CampTemplate.from_dict(template_data, GameData.camp_mapping)
		GameData.register_camp_template(known)
	return known


## Vorlagen, die dieser Spieler an der Tafel wählen kann: ausgelieferte, exportierte und seine eCamp-Lager.
func available_templates() -> Array[CampTemplate]:
	var result: Array[CampTemplate] = GameData.get_offline_camp_templates()
	for offer: Dictionary in ecamp_offers:
		var template: CampTemplate = GameData.get_camp_template(String(offer.get("id", "")))
		if template != null:
			result.append(template)
	return result


func has_offer(offer_template_id: String) -> bool:
	return ecamp_offers.any(func(offer: Dictionary) -> bool: return offer.get("id", "") == offer_template_id)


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


## Planung beginnen. Für Vorlagen, die nicht mit dem Spiel kommen, wird eine Kopie mitgespeichert.
func start_planning(template: CampTemplate) -> void:
	template_id = template.id
	template_data = template.to_dict() if template.source != CampTemplate.SOURCE_DATA else {}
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


## Vom Server: Lagerplaner erreichbar? Und die Lager des Spielers dort (werden als Vorlagen bekannt gemacht).
func set_ecamp_view(online: bool, offers: Array[Dictionary]) -> void:
	ecamp_online = online
	ecamp_offers = offers.duplicate(true)
	_register_offers()
	changed.emit()


## Vom Server: Planung wurde im Lagerplaner gespeichert.
func set_ecamp_camp(camp_id: String, for_template_id: String) -> void:
	ecamp_camp_id = camp_id
	ecamp_template_id = for_template_id
	changed.emit()


## Lager abgeschlossen: Eintrag in die Chronik, zurück auf «kein Lager».
func finish(entry: Dictionary) -> void:
	chronicle.append(entry)
	_clear_plan()
	changed.emit()


func cancel() -> void:
	_clear_plan()
	changed.emit()


func _clear_plan() -> void:
	template_id = ""
	template_data = {}
	phase = ""
	program.clear()
	block_index = 0


func to_dict() -> Dictionary:
	return {"template_id": template_id, "phase": phase, "program": program.duplicate(true),
		"block_index": block_index, "chronicle": chronicle.duplicate(true), "template_data": template_data.duplicate(true),
		"ecamp": {"camp_id": ecamp_camp_id, "template_id": ecamp_template_id, "online": ecamp_online,
			"offers": ecamp_offers.duplicate(true)}}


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
	template_data = data.get("template_data", {}) if data.get("template_data") is Dictionary else {}
	var ecamp: Dictionary = data.get("ecamp", {}) if data.get("ecamp") is Dictionary else {}
	ecamp_camp_id = String(ecamp.get("camp_id", ""))
	ecamp_template_id = String(ecamp.get("template_id", ""))
	ecamp_online = bool(ecamp.get("online", false))
	ecamp_offers.clear()
	for offer: Variant in ecamp.get("offers", []):
		if offer is Dictionary:
			ecamp_offers.append(offer)
	# Vorlagen bekannt machen, bevor das Tagebuch die Missionen daraus sucht (PlayerState lädt das Lager zuerst).
	_register_offers()
	template()
	changed.emit()


func _register_offers() -> void:
	for offer: Dictionary in ecamp_offers:
		GameData.register_camp_template(CampTemplate.from_dict(offer, GameData.camp_mapping))
