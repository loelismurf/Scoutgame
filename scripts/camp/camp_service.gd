# Lager auf dem Server (Lager-Durchstich, Konzept 10.8): die 7 Schritte
#   1. Lager auswählen   2. Programm festlegen   3. Material vorbereiten   4. Lager starten
#   5. Aktivität durchführen (Block → Mission)   6. Lager abschliessen   7. Fortschritt speichern
# Alle Anfragen kommen über Server.camps (Client → handle_action → hier). Geplant wird an der
# Lagerplanungs-Tafel (CampBoard); das Lager selbst findet auf der Lagerwiese statt (CampSite).
# Block E: Ist der Lagerplaner (eCamp, Server.ecamp) erreichbar, bietet die Tafel auch die eigenen
# eCamp-Lager an, und die Planung wird beim Lagerstart dort gespeichert.
class_name CampService
extends RefCounted

var _server: Node


func _init(server: Node) -> void:
	_server = server


func _state(player_id: int) -> PlayerState:
	return _server.get_state(player_id)


# --- 1. Lager auswählen -----------------------------------------------------------------------

func request_select(player_id: int, template_id: String) -> RequestResult:
	var state: PlayerState = _state(player_id)
	var template: CampTemplate = GameData.get_camp_template(template_id)
	if state == null or template == null:
		return RequestResult.failure("Diese Lagervorlage gibt es nicht.")
	if template.source == CampTemplate.SOURCE_ECAMP and not state.camp.has_offer(template_id):
		return RequestResult.failure("Dieses Lager gehört nicht zu deinem Lagerplaner.")
	if not _at_board(player_id):
		return _server._fail(player_id, "Lager plant man an der Lagerplanungs-Tafel.")
	if state.camp.phase == CampState.RUNNING or state.camp.phase == CampState.TEARDOWN:
		return _server._fail(player_id, "Dein Lager läuft schon.")
	state.camp.start_planning(template)
	return RequestResult.success()


# --- 2. Programm festlegen --------------------------------------------------------------------

## Aktivität in einen Block setzen (activity_id leer = Block leeren).
func request_set_block(player_id: int, activity_id: String, day: int, slot: int) -> RequestResult:
	var state: PlayerState = _state(player_id)
	var template: CampTemplate = _planning_template(state)
	if template == null:
		return RequestResult.failure("Es wird gerade kein Lager geplant.")
	if not _at_board(player_id):
		return _server._fail(player_id, "Lager plant man an der Lagerplanungs-Tafel.")
	if day < 1 or day > template.days or slot < 0 or slot >= GameData.camp_rules.slot_names.size():
		return RequestResult.failure("Diesen Block gibt es nicht.")
	if not activity_id.is_empty() and template.get_activity(activity_id).is_empty():
		return RequestResult.failure("Diese Aktivität gibt es im Lager nicht.")
	state.camp.set_block(activity_id, day, slot)
	return RequestResult.success()


## Den Programmvorschlag der Vorlage übernehmen.
func request_suggest(player_id: int) -> RequestResult:
	var state: PlayerState = _state(player_id)
	var template: CampTemplate = _planning_template(state)
	if template == null or not _at_board(player_id):
		return RequestResult.failure("Es wird gerade kein Lager geplant.")
	state.camp.set_program(template.suggested_program)
	return RequestResult.success()


func request_cancel(player_id: int) -> RequestResult:
	var state: PlayerState = _state(player_id)
	if state == null or state.camp.phase != CampState.PLANNING:
		return RequestResult.failure("Nur eine Planung kann man verwerfen.")
	state.camp.cancel()
	return RequestResult.success()


# --- 3. Material vorbereiten ------------------------------------------------------------------

## Was fürs geplante Programm fehlt: Gegenstand-ID → fehlende Menge.
static func missing_material(state: PlayerState) -> Dictionary:
	var missing: Dictionary = {}
	var template: CampTemplate = state.camp.template()
	if template == null:
		return missing
	var needed: Dictionary = template.material_for(state.camp.program)
	for item_id: String in needed:
		var lacking: int = int(needed[item_id]) - state.inventory.count(item_id)
		if lacking > 0:
			missing[item_id] = lacking
	return missing


# --- 4. Lager starten -------------------------------------------------------------------------

func request_start(player_id: int) -> RequestResult:
	var state: PlayerState = _state(player_id)
	var template: CampTemplate = _planning_template(state)
	if template == null or not _at_board(player_id):
		return RequestResult.failure("Es wird gerade kein Lager geplant.")
	var problem: String = state.camp.program_problem(GameData.camp_rules)
	if not problem.is_empty():
		return _server._fail(player_id, problem)
	if not missing_material(state).is_empty():
		return _server._fail(player_id, "Es fehlt noch Material – schau in die Materialliste.")
	# Lebensmittel gehen in die Lagerküche; Werkzeug und Baumaterial bleiben im Rucksack.
	var needed: Dictionary = template.material_for(state.camp.program)
	for item_id: String in needed:
		var item: ItemData = GameData.get_item(item_id)
		if item != null and item.category in GameData.camp_rules.consumed_categories:
			state.inventory.remove(item_id, int(needed[item_id]))
	state.camp.block_index = 0
	state.camp.set_phase(CampState.RUNNING)
	if _server.ecamp.is_ready():
		_server.ecamp.save_plan(player_id)  # läuft im Hintergrund; das Lager wartet nicht darauf
	_server._notify(player_id, tr("Das %s beginnt!") % template.title)
	_server.player_message.emit(player_id, template.title,
		tr("Motto: «%s». Das Lager findet auf der %s statt. Erster Programmpunkt: %s.") % [
			template.motto, template.location, _block_title(template, state.camp.current_block())])
	_start_current_block(player_id)
	return RequestResult.success()


# --- 5. Aktivität durchführen -----------------------------------------------------------------

## Vom Server aufgerufen, wenn eine Quest erledigt ist: nächster Block, Abbau oder Abschluss.
func on_quest_completed(player_id: int, quest: QuestData) -> void:
	var state: PlayerState = _state(player_id)
	if state == null or quest.category != "camp" or not state.camp.is_active():
		return
	var template: CampTemplate = state.camp.template()
	if template == null:
		return
	if state.camp.phase == CampState.RUNNING and quest.id == template.mission_id(
			state.camp.current_block().get("activity", "")):
		state.camp.advance_block()
		if state.camp.current_block().is_empty():
			state.camp.set_phase(CampState.TEARDOWN)
			_accept(player_id, GameData.camp_rules.teardown_quest)
			_server._notify(player_id, "Letzter Programmpunkt geschafft – jetzt wird abgebaut.")
		else:
			_start_current_block(player_id)
	elif state.camp.phase == CampState.TEARDOWN and quest.id == GameData.camp_rules.teardown_quest:
		_finish(player_id, template)


## Nach dem Laden: Läuft ein Lager, muss seine Mission im Tagebuch stehen (Schritt 7).
func resume(player_id: int) -> void:
	var state: PlayerState = _state(player_id)
	if state == null:
		return
	var template: CampTemplate = state.camp.template()
	if state.camp.phase == CampState.RUNNING and template != null:
		_start_current_block(player_id)
	elif state.camp.phase == CampState.TEARDOWN:
		_accept(player_id, GameData.camp_rules.teardown_quest)


func _start_current_block(player_id: int) -> void:
	var state: PlayerState = _state(player_id)
	var template: CampTemplate = state.camp.template()
	var block: Dictionary = state.camp.current_block()
	if block.is_empty():
		return
	var rules: CampRules = GameData.camp_rules
	_server._notify(player_id, tr("Lagertag %d, %s: %s") % [block["day"], rules.slot_names[block["slot"]],
		_block_title(template, block)])
	_accept(player_id, template.mission_id(block["activity"]))


func _accept(player_id: int, quest_id: String) -> void:
	var state: PlayerState = _state(player_id)
	var quest: QuestData = GameData.get_quest(quest_id)
	if quest != null and not state.quest_log.is_active(quest_id) and state.quest_log.accept(quest):
		_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.INVENTORY_CHANGED))


# --- Lagerplaner (eCamp, Block E) -------------------------------------------------------------

## action = «refresh»: eigene eCamp-Lager an der Tafel anbieten · «save»: Planung im Lagerplaner speichern.
## Beides läuft im Hintergrund; das Ergebnis kommt über den Lagerzustand bzw. eine Meldung.
func request_ecamp(player_id: int, action: String) -> RequestResult:
	var state: PlayerState = _state(player_id)
	if state == null:
		return RequestResult.failure("Unbekannter Spieler.")
	if not _at_board(player_id):
		return _server._fail(player_id, "Den Lagerplaner gibt es an der Lagerplanungs-Tafel.")
	match action:
		"refresh":
			_server.ecamp.refresh_offers(player_id)
			return RequestResult.success()
		"save":
			if state.camp.template() == null or state.camp.program.is_empty():
				return _server._fail(player_id, "Plane zuerst ein Programm.")
			if not _server.ecamp.is_ready():
				return _server._fail(player_id, "Der Lagerplaner ist gerade nicht erreichbar.")
			_server.ecamp.save_plan(player_id)
			return RequestResult.success()
	return RequestResult.failure("Ungültige Anfrage.")


# --- 6. Lager abschliessen --------------------------------------------------------------------

func _finish(player_id: int, template: CampTemplate) -> void:
	var state: PlayerState = _state(player_id)
	var rules: CampRules = GameData.camp_rules
	var titles: Array[String] = []
	for block: Dictionary in state.camp.sorted_program():
		titles.append(_block_title(template, block))
	var clock: WorldClock = _server.get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	state.camp.finish({"template": template.id, "title": template.title, "motto": template.motto,
		"game_day": clock.day() if clock != null else 0, "activities": titles,
		"participants": rules.npc_participants.duplicate()})
	_server.grant_xp(player_id, rules.completion_xp, rules.completion_skills)
	_server.grant_batzen(player_id, rules.completion_batzen)
	_server.count_stat(player_id, "camps_done")
	_server.count_stat(player_id, "camp:" + template.id)
	_server._notify(player_id, tr("Lager abgeschlossen: %s") % template.title)
	_server.player_message.emit(player_id, "Lager abgeschlossen",
		tr("Das %s ist vorbei. Es steht jetzt in deiner Lagerchronik (Lagerplanungs-Tafel).") % template.title)


# --- Hilfen -----------------------------------------------------------------------------------

func _planning_template(state: PlayerState) -> CampTemplate:
	if state == null or state.camp.phase != CampState.PLANNING:
		return null
	return state.camp.template()


func _at_board(player_id: int) -> bool:
	return _server._is_near_group(player_id, CampBoard.GROUP)


static func _block_title(template: CampTemplate, block: Dictionary) -> String:
	if template == null or block.is_empty():
		return ""
	return String(template.get_activity(block["activity"]).get("title", block["activity"]))
