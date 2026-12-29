# Lager auf dem Server (Lager-Durchstich, Konzept 10.8): die 7 Schritte
#   1. Lager auswählen   2. Programm festlegen   3. Material vorbereiten   4. Lager starten
#   5. Aktivität durchführen (Block → Mission)   6. Lager abschliessen   7. Fortschritt speichern
# Wer noch keinen Pfadinamen hat, wird zwischen Schritt 5 und 6 getauft (CampBaptism, E-144).
# Offene Lager (E-146) beginnen bei Schritt 5: Ein Gastgeber hat alles vorbereitet, man macht nur mit (request_join).
# Alle Anfragen kommen über Server.camps (Client → handle_action → hier). Geplant wird an der
# Lagerplanungs-Tafel (CampBoard); wo das Lager steht, wählt man danach frei (CampGround, CampSite).
# Block E: Ist der Lagerplaner (eCamp, Server.ecamp) erreichbar, bietet die Tafel auch die eigenen
# eCamp-Lager an, und die Planung wird beim Lagerstart dort gespeichert. Dazu kommen Ämtli (wer macht Küche,
# Feuer, Material, Sanität) und das Lagerbudget (CampBudget): Es muss aufgehen, der Überschuss geht am
# Schluss in die Vereinskasse.
class_name CampService
extends RefCounted

## Lagerplatz und Lagerbauten
var ground: CampGround
## Die Taufe am letzten Abend
var baptism: CampBaptism

var _server: Node


func _init(server: Node) -> void:
	_server = server
	ground = CampGround.new(server)
	baptism = CampBaptism.new(server, ground)


func _state(player_id: int) -> PlayerState:
	return _server.get_state(player_id)


# --- 1. Lager auswählen -----------------------------------------------------------------------

func request_select(player_id: int, template_id: String) -> RequestResult:
	var state: PlayerState = _state(player_id)
	var template: CampTemplate = GameData.get_camp_template(template_id)
	if state == null or template == null or not template.host_id.is_empty():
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


# --- Ämtli und Lagerbudget (Block E) ---------------------------------------------------------

## Ein Ämtli verteilen: assignee = CampState.ME (selbst) oder ein NPC aus camp_rules.npc_participants.
func request_duty(player_id: int, duty_id: String, assignee: String) -> RequestResult:
	var state: PlayerState = _state(player_id)
	var rules: CampRules = GameData.camp_rules
	if _planning_template(state) == null:
		return RequestResult.failure("Es wird gerade kein Lager geplant.")
	if GameData.get_camp_duty(duty_id) == null:
		return RequestResult.failure("Dieses Ämtli gibt es nicht.")
	if assignee != CampState.ME and not assignee in rules.npc_participants:
		return RequestResult.failure("Diese Person ist nicht im Lager.")
	if not _at_board(player_id):
		return _server._fail(player_id, "Lager plant man an der Lagerplanungs-Tafel.")
	if state.camp.duties.get(duty_id, "") != assignee and state.camp.duty_count(assignee) >= rules.max_duties_per_person:
		return _server._fail(player_id, tr("Mehr als %d Ämtli pro Person sind zu viel.") % rules.max_duties_per_person)
	state.camp.set_duty(duty_id, assignee)
	return RequestResult.success()


## Lagerbeitrag pro Person festlegen (Grenzen und Schrittweite aus camp_rules).
func request_contribution(player_id: int, amount: int) -> RequestResult:
	var state: PlayerState = _state(player_id)
	if _planning_template(state) == null:
		return RequestResult.failure("Es wird gerade kein Lager geplant.")
	if not CampBudget.is_valid_contribution(amount, GameData.camp_rules):
		return RequestResult.failure("Dieser Lagerbeitrag geht nicht.")
	if not _at_board(player_id):
		return _server._fail(player_id, "Lager plant man an der Lagerplanungs-Tafel.")
	state.camp.set_contribution(amount)
	return RequestResult.success()


## Budget der aktuellen Planung (für Fenster und Start).
static func current_budget(state: PlayerState) -> Dictionary:
	return CampBudget.calculate(state.camp.template(), state.camp.program, state.camp.contribution, GameData.camp_rules)


## Was am Lagerstart noch fehlt (leer = es kann losgehen): Programm, Ämtli, Budget, Material, Beitrag.
static func start_problem(state: PlayerState) -> String:
	var rules: CampRules = GameData.camp_rules
	var problem: String = state.camp.program_problem(rules)
	if problem.is_empty():
		problem = state.camp.duties_problem(rules)
	if problem.is_empty() and int(current_budget(state)["balance"]) < 0:
		problem = TranslationServer.translate("Das Lagerbudget geht nicht auf – erhöhe den Lagerbeitrag oder plane günstiger.")
	if problem.is_empty() and not missing_material(state).is_empty():
		problem = TranslationServer.translate("Es fehlt noch Material – schau in die Materialliste.")
	if problem.is_empty() and state.progression.batzen < state.camp.contribution:
		problem = TranslationServer.translate("Für deinen Lagerbeitrag fehlen dir Batzen.")
	return problem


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
	var problem: String = start_problem(state)
	if not problem.is_empty():
		return _server._fail(player_id, problem)
	# Lagerkasse: eigenen Beitrag zahlen, Lebensmittel zurückbekommen (man hat sie selbst eingekauft).
	var budget: Dictionary = current_budget(state)
	state.progression.spend_batzen(state.camp.contribution)
	state.camp.set_budget(budget)
	if int(budget["food"]) > 0:
		_server.grant_batzen(player_id, int(budget["food"]))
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
		tr("Motto: «%s». Wo es steht, entscheidest du: Such einen Platz und wähle im Baumenü «Lagerplatz». Erster Programmpunkt: %s.") % [
			template.motto, _block_title(template, state.camp.current_block())])
	_server.count_stat(player_id, "camps_planned")
	_accept(player_id, GameData.camp_rules.site_quest)  # Programm und Ämtli beginnen, sobald das Lager steht
	return RequestResult.success()


# Eigene Ämtli werden Aufgaben im Tagebuch; was NPCs machen, kommt als Meldung.
func _start_duties(player_id: int) -> void:
	var state: PlayerState = _state(player_id)
	for duty: CampDutyData in GameData.get_camp_duties():
		var assignee: String = String(state.camp.duties.get(duty.id, ""))
		if assignee == CampState.ME:
			_accept(player_id, duty.quest_id)
		elif not assignee.is_empty():
			_server._notify(player_id, tr(duty.npc_message) % assignee)


# --- Offene Lager (E-146) ---------------------------------------------------------------------

## Warum man bei den Lagern dieses Gastgebers gerade nicht mitmachen kann (leer = man kann). Gilt für Server und Fenster.
static func join_problem(state: PlayerState, host: CampHostData, has_department: bool) -> String:
	if state.camp.is_active():
		return "Du hast schon ein Lager. Schliess es zuerst ab."
	if not host.required_quest.is_empty() and not state.quest_log.is_completed(host.required_quest):
		return host.too_early
	if host.only_without_department and has_department:
		return host.has_department
	return ""


## Bei einem offenen Lager mitmachen. Es beginnt sofort.
func request_join(player_id: int, template_id: String) -> RequestResult:
	var state: PlayerState = _state(player_id)
	var template: CampTemplate = GameData.get_camp_template(template_id)
	var host: CampHostData = GameData.get_camp_host(template.host_id) if template != null else null
	if state == null or host == null:
		return RequestResult.failure("Dieses Lager gibt es nicht.")
	if not _is_at_host(player_id, host):
		return _server._fail(player_id, "Anmelden kannst du dich an der Lagertafel im Dorf.")
	var problem: String = join_problem(state, host, _server.departments.of_account(state.account_id) != null)
	if not problem.is_empty():
		return _server._fail(player_id, problem)
	state.camp.join(template)
	ground.open(player_id)
	_server.player_message.emit(player_id, template.title,
		tr("Motto: «%s». Die anderen sind schon auf dem Lagerplatz und warten auf dich. Erster Programmpunkt: %s.") % [
			template.motto, _block_title(template, state.camp.current_block())])
	_start_current_block(player_id)
	return RequestResult.success()


## Ein offenes Lager vorzeitig verlassen. Das geht jederzeit und kostet nichts; mitmachen darf man wieder.
func request_quit(player_id: int) -> RequestResult:
	var state: PlayerState = _state(player_id)
	if state == null or state.camp.host() == null:
		return RequestResult.failure("Du bist gerade in keinem offenen Lager.")
	leave(player_id)
	for block: Dictionary in state.camp.program:
		state.quest_log.drop(state.camp.template().mission_id(block["activity"]))
	state.quest_log.drop(GameData.camp_rules.baptism_quest)
	state.quest_log.drop(state.camp.teardown_quest())
	_server._notify(player_id, "Du bist nach Hause gegangen. Beim nächsten Lager bist du wieder willkommen.")
	state.camp.cancel()
	return RequestResult.success()


# An der Lagertafel des Gastgebers oder bei der Person, die seine Lager leitet?
func _is_at_host(player_id: int, host: CampHostData) -> bool:
	for board: CampBoard in _server.get_tree().get_nodes_in_group(CampBoard.HOST_GROUP):
		if board.host_id == host.id and _server._is_near(player_id, board.global_position, GameData.rules.max_use_distance):
			return true
	for npc: Npc in _server.get_tree().get_nodes_in_group(Npc.GROUP):
		if npc.data.id == host.leader_npc and _server._is_near(player_id, npc.global_position, GameData.rules.max_use_distance):
			return true
	return false


# --- 5. Aktivität durchführen -----------------------------------------------------------------

## Vom Server aufgerufen, wenn eine Quest erledigt ist: nächster Block, Abbau oder Abschluss.
func on_quest_completed(player_id: int, quest: QuestData) -> void:
	var state: PlayerState = _state(player_id)
	if state == null or quest.category != "camp" or not state.camp.is_active():
		return
	if quest.id == GameData.camp_rules.site_quest:
		if state.camp.phase == CampState.RUNNING:
			_start_duties(player_id)
			_start_current_block(player_id)
		return
	for duty_id: String in state.camp.own_duties():
		var duty: CampDutyData = GameData.get_camp_duty(duty_id)
		if duty != null and duty.quest_id == quest.id:
			state.camp.mark_duty_done(duty_id)
			return
	var template: CampTemplate = state.camp.template()
	if template == null:
		return
	if state.camp.phase == CampState.RUNNING and quest.id == GameData.camp_rules.baptism_quest:
		_end_program(player_id, "Was für eine Nacht! Jetzt wird abgebaut.")
	elif state.camp.phase == CampState.RUNNING and quest.id == template.mission_id(
			state.camp.current_block().get("activity", "")):
		state.camp.advance_block()
		if not state.camp.current_block().is_empty():
			_start_current_block(player_id)
		elif baptism.is_due(state):
			baptism.start(player_id)
		else:
			_end_program(player_id, "Letzter Programmpunkt geschafft – jetzt wird abgebaut.")
	elif state.camp.phase == CampState.TEARDOWN and quest.id == state.camp.teardown_quest():
		if state.camp.builds.is_empty():
			_finish(player_id, template)
		else:
			_start_teardown(player_id)  # es steht noch etwas: Ein Lager endet erst, wenn alles abgebaut ist


# Das Programm ist vorbei: Jetzt kommt der Abbau.
func _end_program(player_id: int, message: String) -> void:
	_state(player_id).camp.set_phase(CampState.TEARDOWN)
	_start_teardown(player_id)
	_server._notify(player_id, message)


## Die Person geht: Was von ihrem Lager in der Welt steht, wird eingepackt. Der Lagerzustand bleibt.
func leave(player_id: int) -> void:
	ground.leave(player_id)
	baptism.leave(player_id)


## Nach dem Laden: Läuft ein Lager, muss seine Mission im Tagebuch stehen (Schritt 7).
func resume(player_id: int) -> void:
	var state: PlayerState = _state(player_id)
	if state == null:
		return
	var template: CampTemplate = state.camp.template()
	if state.camp.phase == CampState.RUNNING and not state.camp.has_place():
		_accept(player_id, GameData.camp_rules.site_quest)
		return
	ground.settle(player_id)
	baptism.settle(player_id)
	if state.camp.phase == CampState.RUNNING and template != null:
		if not state.camp.current_block().is_empty():
			_start_current_block(player_id)
		elif baptism.is_due(state):
			baptism.start(player_id)
		else:
			_end_program(player_id, "Letzter Programmpunkt geschafft – jetzt wird abgebaut.")
		# Eigene Ämtli wieder eintragen, falls sie fehlen (schon erledigte bleiben erledigt).
		for duty_id: String in state.camp.own_duties():
			var duty: CampDutyData = GameData.get_camp_duty(duty_id)
			if duty != null and not duty_id in state.camp.duties_done:
				_accept(player_id, duty.quest_id)
	elif state.camp.phase == CampState.TEARDOWN:
		_start_teardown(player_id)


# Abbau: Die Aufgabe weiss gleich, wie viele Lagerbauten noch stehen.
func _start_teardown(player_id: int) -> void:
	_accept(player_id, _state(player_id).camp.teardown_quest())
	ground.report(player_id)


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
	var host: CampHostData = state.camp.host()
	var titles: Array[String] = []
	for block: Dictionary in state.camp.sorted_program():
		titles.append(_block_title(template, block))
	leave(player_id)
	# Nicht erledigte Ämtli fallen weg (keine Strafe) – das Lager ist vorbei.
	for duty_id: String in state.camp.own_duties():
		var duty: CampDutyData = GameData.get_camp_duty(duty_id)
		if duty != null:
			state.quest_log.drop(duty.quest_id)
	var balance: int = int(state.camp.budget.get("balance", 0))
	var duty_names: Array[String] = []
	for duty: CampDutyData in GameData.get_camp_duties():
		var assignee: String = String(state.camp.duties.get(duty.id, ""))
		if not assignee.is_empty():
			duty_names.append("%s: %s%s" % [tr(duty.display_name),
				_server.display_name_of(player_id) if assignee == CampState.ME else assignee,
				" ✓" if duty.id in state.camp.duties_done else ""])
	var clock: WorldClock = _server.get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	var entry: Dictionary = {"template": template.id, "title": template.title, "motto": template.motto,
		"game_day": clock.day() if clock != null else 0, "activities": titles,
		"participants": (host.participants if host != null else rules.npc_participants).duplicate(), "duties": duty_names}
	if host == null:
		entry["surplus"] = balance
	state.camp.finish(entry)
	if host != null:  # offenes Lager: keine Lagerkasse, und es gehört zu keiner Abteilung
		_server.grant_xp(player_id, host.completion_xp, host.completion_skills)
		_server.grant_batzen(player_id, host.completion_batzen)
	else:
		_settle_budget(player_id, template, balance)
		if not state.account_id.is_empty():
			_server.departments.record_camp(state.account_id, template.title, template.motto)
		_server.grant_xp(player_id, rules.completion_xp, rules.completion_skills)
		_server.grant_batzen(player_id, rules.completion_batzen)
	_server.count_stat(player_id, "camps_done")
	_server.count_stat(player_id, "camp:" + template.id)
	_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.CAMP_FINISHED, template.id))
	_server._notify(player_id, tr("Lager abgeschlossen: %s") % template.title)
	_server.player_message.emit(player_id, "Lager abgeschlossen",
		tr("Das %s ist vorbei. Es steht jetzt in deiner Lagerchronik (Lagerplanungs-Tafel).") % template.title)


# Überschuss in die Vereinskasse (sonst bleibt er bei der Falkennest); faires Budget gibt einen Bonus.
func _settle_budget(player_id: int, template: CampTemplate, balance: int) -> void:
	var rules: CampRules = GameData.camp_rules
	var state: PlayerState = _state(player_id)
	var department: Department = _server.departments.of_account(state.account_id) \
		if not state.account_id.is_empty() else null
	if balance > 0 and department != null:
		_server.departments.add_cash(department, balance, TranslationServer.translate(
			"Überschuss aus dem %s: %d Batzen in die Vereinskasse.") % [template.title, balance])
		_server._notify(player_id, tr("%d Batzen Überschuss gehen in die Vereinskasse.") % balance)
	elif balance > 0:
		_server._notify(player_id, tr("%d Batzen Überschuss bleiben in der Kasse der Falkennest.") % balance)
	if CampBudget.is_fair(balance, rules):
		_server.grant_xp(player_id, rules.fair_budget_xp, rules.fair_budget_skills)
		_server._notify(player_id, "Faires Lagerbudget: nicht mehr Beitrag als nötig. Bonus!")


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
