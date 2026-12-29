# Lager eines Spielers (server-autoritativ, Teil von PlayerState): Planung, laufendes Lager, Lagerchronik.
# Phasen: "" (kein Lager) → planning → running → teardown → "" (+ Eintrag in der Chronik).
class_name CampState
extends RefCounted

signal changed

const PLANNING: String = "planning"
const RUNNING: String = "running"
const TEARDOWN: String = "teardown"
## Platzhalter für «man selbst» in der Ämtli-Verteilung (sonst steht dort ein NPC-Name).
const ME: String = "@ich"
## Mitte der früheren Lagerfelder (für alte Spielstände).
const OLD_FIELDS := Vector2(23.5, 47.0)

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

## Ämtli (Block E): Ämtli-ID → wer es macht (ME oder ein NPC-Name aus camp_rules.npc_participants).
var duties: Dictionary = {}
## Eigene Ämtli, die in diesem Lager schon erledigt sind.
var duties_done: Array[String] = []
## Lagerbeitrag pro Person in Batzen (Lagerbudget).
var contribution: int = 0
## Beim Lagerstart festgehaltenes Budget (CampBudget.calculate) – für den Abschluss.
var budget: Dictionary = {}

## Lagerplatz: {id, x, y, z, turn}, frei gewählt. Leer = noch keiner gesetzt (CampGround).
var place: Dictionary = {}
## Taufplatz, wenn am letzten Abend getauft wird (CampBaptism): wie place. Leer = keiner.
var baptism_place: Dictionary = {}
## Eigene Lagerbauten, gemessen ab der Mitte des Lagerplatzes: {id, building, x, y, z, turn}
var builds: Array[Dictionary] = []
## Lagerkiste: Material aus dem Abbau, das nicht in den Rucksack passte (Gegenstand-ID → Menge).
var depot: Dictionary = {}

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


## Der Gastgeber, wenn das ein offenes Lager ist (E-146), sonst null.
func host() -> CampHostData:
	var current: CampTemplate = template()
	return GameData.get_camp_host(current.host_id) if current != null else null


## Die Aufgabe, mit der dieses Lager zu Ende geht.
func teardown_quest() -> String:
	var its_host: CampHostData = host()
	return its_host.closing_quest if its_host != null else GameData.camp_rules.teardown_quest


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
## Ämtli und Lagerbeitrag starten mit den Werten aus data/ (camp_rules, duties).
func start_planning(template: CampTemplate) -> void:
	template_id = template.id
	template_data = template.to_dict() if template.source != CampTemplate.SOURCE_DATA else {}
	phase = PLANNING
	program.clear()
	block_index = 0
	duties.clear()
	duties_done.clear()
	for duty: CampDutyData in GameData.get_camp_duties():
		duties[duty.id] = ME if duty.default_assignee.is_empty() else duty.default_assignee
	contribution = GameData.camp_rules.contribution_default
	budget = {}
	place = {}
	changed.emit()


## Bei einem offenen Lager mitmachen: Das Programm steht fest, Ämtli und Beitrag gibt es nicht, und es geht sofort los.
func join(template: CampTemplate) -> void:
	start_planning(template)
	duties.clear()
	contribution = 0
	program = template.suggested_program.duplicate(true)
	phase = RUNNING
	changed.emit()


## Ämtli, die man selbst übernommen hat.
func own_duties() -> Array[String]:
	var result: Array[String] = []
	for duty_id: String in duties:
		if duties[duty_id] == ME:
			result.append(duty_id)
	return result


## Wie viele Ämtli eine Person hat.
func duty_count(assignee: String) -> int:
	return duties.values().count(assignee)


## Was an der Ämtli-Verteilung noch fehlt (leer = gültig).
func duties_problem(rules: CampRules) -> String:
	if own_duties().size() < rules.min_own_duties:
		return tr("Übernimm selbst mindestens %d Ämtli.") % rules.min_own_duties
	return ""


func set_duty(duty_id: String, assignee: String) -> void:
	duties[duty_id] = assignee
	changed.emit()


func mark_duty_done(duty_id: String) -> void:
	if not duty_id in duties_done:
		duties_done.append(duty_id)
		changed.emit()


func set_contribution(amount: int) -> void:
	contribution = amount
	changed.emit()


func set_budget(result: Dictionary) -> void:
	budget = result.duplicate(true)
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


func has_place() -> bool:
	return not place.is_empty()


func set_place(new_place: Dictionary) -> void:
	place = new_place
	changed.emit()


func set_baptism_place(new_place: Dictionary) -> void:
	baptism_place = new_place
	changed.emit()


func add_build(build: Dictionary) -> void:
	builds.append(build)
	changed.emit()


func remove_build(object_id: String) -> void:
	builds = builds.filter(func(build: Dictionary) -> bool: return build["id"] != object_id)
	changed.emit()


## Material in die Lagerkiste legen (negative Menge = herausnehmen).
func store(item_id: String, amount: int) -> void:
	depot[item_id] = int(depot.get(item_id, 0)) + amount
	if int(depot[item_id]) <= 0:
		depot.erase(item_id)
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
	duties.clear()
	duties_done.clear()
	contribution = 0
	budget = {}
	place = {}
	baptism_place = {}
	builds.clear()


func to_dict() -> Dictionary:
	return {"template_id": template_id, "phase": phase, "program": program.duplicate(true),
		"block_index": block_index, "chronicle": chronicle.duplicate(true), "template_data": template_data.duplicate(true),
		"duties": duties.duplicate(), "duties_done": duties_done.duplicate(), "contribution": contribution, "budget": budget.duplicate(true),
		"place": place.duplicate(), "baptism_place": baptism_place.duplicate(), "builds": builds.duplicate(true), "depot": depot.duplicate(),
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
	duties.clear()
	var saved_duties: Variant = data.get("duties", {})
	if saved_duties is Dictionary:
		for duty_id: Variant in saved_duties:
			duties[String(duty_id)] = String(saved_duties[duty_id])
	duties_done.clear()
	for duty_id: Variant in data.get("duties_done", []):
		duties_done.append(String(duty_id))
	contribution = int(data.get("contribution", 0))
	budget = data.get("budget", {}) if data.get("budget") is Dictionary else {}
	place = _read_place(data.get("place"))
	baptism_place = _read_place(data.get("baptism_place"))
	builds.clear()
	for build: Variant in data.get("builds", []):
		if build is Dictionary:
			builds.append({"id": String(build.get("id", "")), "building": String(build.get("building", "")),
				"x": float(build.get("x", 0.0)), "y": float(build.get("y", 0.0)), "z": float(build.get("z", 0.0)),
				"turn": float(build.get("turn", 0.0))})
	depot = {}
	var saved_depot: Dictionary = data.get("depot", {}) if data.get("depot") is Dictionary else {}
	for item_id: Variant in saved_depot:
		depot[String(item_id)] = int(saved_depot[item_id])
	if place.is_empty():
		_leave_old_field()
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


# Spielstand aus der Zeit der festen Lagerfelder: Ein laufendes Lager steht danach auf der Zeltwiese im Tannental, das Material
# der alten Lagerbauten wartet bei Luca.
func _leave_old_field() -> void:
	if not phase in [RUNNING, TEARDOWN]:
		return
	if phase == TEARDOWN or block_index > 0 or not builds.is_empty():
		place = {"id": Uuid.v4(), "x": OLD_FIELDS.x, "y": 0.0, "z": OLD_FIELDS.y, "turn": 0.0}
	for build: Dictionary in builds:
		var plan: BuildingData = GameData.get_building(build["building"])
		if plan != null:
			for cost: ItemAmount in plan.costs:
				depot[cost.item.id] = int(depot.get(cost.item.id, 0)) + cost.amount
	builds.clear()


func _register_offers() -> void:
	for offer: Dictionary in ecamp_offers:
		GameData.register_camp_template(CampTemplate.from_dict(offer, GameData.camp_mapping))


# Eine gespeicherte Stelle {id, x, y, z, turn} (leer = keine).
static func _read_place(saved: Variant) -> Dictionary:
	if not saved is Dictionary or (saved as Dictionary).is_empty():
		return {}
	var result: Dictionary = {"id": String(saved.get("id", ""))}
	for key: String in ["x", "y", "z", "turn"]:
		result[key] = float(saved.get(key, 0.0))
	return result
