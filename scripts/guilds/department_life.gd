# Vereinsleben einer Abteilung auf dem Server (Konzept 5.4–5.6): Kleingruppen, Kalender, Abstimmungen,
# Einkauf aus der Kasse und die zweite Zustimmung (Vier-Augen-Prinzip). Gehört zum DepartmentRegistry.
# Fristen und Grenzen: data/balancing/guilds.tres. Rechte: data/guilds/roles/*.tres.
#
# Grundsätze: Wer nicht abstimmt, wird nicht gezählt. Nichts verfällt, weil jemand länger nicht da ist.
class_name DepartmentLife
extends RefCounted

const POLL_FREE: String = "free"
const POLL_BUILD: String = "build"
const POLL_DISSOLVE: String = "dissolve"
const CONSENT_SPEND: String = "spend"
const CONSENT_REMOVE: String = "remove"
const RUNNING: int = -1
const YES: int = 0
const BOOK_ENTRIES: int = 60
## Fortschritt eines Gruppenziels wird in so vielen Schritten verschickt (nicht bei jedem gelaufenen Meter).
const GOAL_STEPS: int = 20

var _registry: DepartmentRegistry
var _server: Node


func _init(registry: DepartmentRegistry, server: Node) -> void:
	_registry = registry
	_server = server


# --------------------------------------------------------------------------------------------
# Kleingruppen
# --------------------------------------------------------------------------------------------

## settings: {name, term (Fähnli …), symbol, color} – Symbol und Farbe aus den Logo-Bausteinen.
func request_found_subgroup(player_id: int, settings: Dictionary) -> RequestResult:
	var department: Department = _department(player_id)
	if department == null or not _can(player_id, department, "can_lead_subgroup"):
		return _fail(player_id, _tr("Kleingruppen gründen die Leitungen."))
	var account_id: String = _registry._account(player_id)
	if not department.subgroup_of(account_id).is_empty():
		return _fail(player_id, _tr("Du bist schon in einer Kleingruppe."))
	if department.subgroups.size() >= _config().max_subgroups:
		return _fail(player_id, _tr("Mehr als %d Kleingruppen gehen nicht.") % _config().max_subgroups)
	var name: String = str(settings.get("name", "")).strip_edges()
	var problem: String = TextFilter.name_problem(name, _config().name_min_length, _config().name_max_length)
	for other: Dictionary in department.subgroups.values():
		if String(other["name"]).to_lower() == name.to_lower():
			problem = _tr("Diesen Namen gibt es schon.")
	var parts: LogoParts = GameData.logo_parts
	if problem.is_empty() and (not str(settings.get("term", "")) in _config().subgroup_terms
			or not DepartmentRegistry._index_ok(settings.get("symbol"), parts.symbols.size())
			or not DepartmentRegistry._index_ok(settings.get("color"), parts.colors.size())):
		problem = _tr("Bitte Art, Symbol und Farbe wählen.")
	if not problem.is_empty():
		return _fail(player_id, problem)
	var subgroup: Dictionary = {"name": name, "term": String(settings["term"]), "symbol": int(settings["symbol"]),
		"color": int(settings["color"]), "lead": account_id, "members": [account_id], "goal": {}, "chest": {}, "weekday": -1, "book": []}
	department.subgroups[Uuid.v4()] = subgroup
	_write_book(subgroup, _tr("Gegründet von %s.") % department.member_name(account_id))
	_registry._log(department, _tr("%s hat die Kleingruppe %s gegründet.") % [department.member_name(account_id), title_of(subgroup)])
	_registry._changed(department)
	return RequestResult.success()


func request_join_subgroup(player_id: int, subgroup_id: String) -> RequestResult:
	var department: Department = _department(player_id)
	if department == null or not department.subgroups.has(subgroup_id):
		return RequestResult.failure(_tr("Diese Kleingruppe gibt es nicht."))
	var account_id: String = _registry._account(player_id)
	if not department.subgroup_of(account_id).is_empty():
		return _fail(player_id, _tr("Du bist schon in einer Kleingruppe."))
	var subgroup: Dictionary = department.subgroups[subgroup_id]
	if (subgroup["members"] as Array).size() >= _config().max_subgroup_members:
		return _fail(player_id, _tr("Diese Kleingruppe ist voll."))
	subgroup["members"].append(account_id)
	if String(subgroup["lead"]).is_empty() and _can(player_id, department, "can_lead_subgroup"):
		subgroup["lead"] = account_id
	_write_book(subgroup, _tr("%s ist neu dabei.") % department.member_name(account_id))
	_registry._changed(department)
	return RequestResult.success()


func request_leave_subgroup(player_id: int) -> RequestResult:
	var department: Department = _department(player_id)
	var account_id: String = _registry._account(player_id)
	if department == null or department.subgroup_of(account_id).is_empty():
		return RequestResult.failure(_tr("Du bist in keiner Kleingruppe."))
	_leave_subgroup(department, account_id)
	_registry._changed(department)
	return RequestResult.success()


func request_dissolve_subgroup(player_id: int, subgroup_id: String) -> RequestResult:
	var department: Department = _department(player_id)
	if department == null or not _may_lead(player_id, department, subgroup_id):
		return _fail(player_id, _tr("Das darf nur die Leitung der Kleingruppe."))
	_registry._log(department, _tr("Die Kleingruppe %s ist aufgelöst. Ihre Kiste liegt im Materiallager.") % title_of(department.subgroups[subgroup_id]))
	_drop_subgroup(department, subgroup_id)
	_registry._changed(department)
	return RequestResult.success()


## Gemeinsames Ziel wählen. Ein laufendes Ziel wird dabei ersetzt.
func request_goal(player_id: int, subgroup_id: String, goal_id: String) -> RequestResult:
	var department: Department = _department(player_id)
	if department == null or not _may_lead(player_id, department, subgroup_id):
		return _fail(player_id, _tr("Das darf nur die Leitung der Kleingruppe."))
	var goal: SubgroupGoal = GameData.get_goal(goal_id)
	if goal == null:
		return RequestResult.failure(_tr("Dieses Ziel gibt es nicht."))
	department.subgroups[subgroup_id]["goal"] = {"id": goal_id, "progress": 0, "helpers": []}
	_registry._changed(department)
	return RequestResult.success()


## Tag der Kleingruppe in Spielzeit (0 = Montag … 6, −1 = keiner).
func request_weekday(player_id: int, subgroup_id: String, weekday: int) -> RequestResult:
	var department: Department = _department(player_id)
	if department == null or not _may_lead(player_id, department, subgroup_id):
		return _fail(player_id, _tr("Das darf nur die Leitung der Kleingruppe."))
	if weekday < -1 or weekday > 6:
		return RequestResult.failure(_tr("Diesen Tag gibt es nicht."))
	department.subgroups[subgroup_id]["weekday"] = weekday
	_registry._changed(department)
	return RequestResult.success()


## Gruppenkiste: positive Menge hineinlegen, negative herausnehmen. Sie steht beim Materiallager.
func request_chest(player_id: int, item_id: String, amount: int) -> RequestResult:
	var department: Department = _department(player_id)
	var subgroup_id: String = department.subgroup_of(_registry._account(player_id)) if department != null else ""
	if subgroup_id.is_empty():
		return RequestResult.failure(_tr("Du bist in keiner Kleingruppe."))
	if not _registry.is_at_storage(player_id, department):
		return _fail(player_id, _tr("Die Gruppenkiste steht beim Materiallager."))
	var inventory: Inventory = _server.get_state(player_id).inventory
	var chest: Dictionary = department.subgroups[subgroup_id]["chest"]
	var item: ItemData = GameData.get_item(item_id)
	if item == null or amount == 0:
		return RequestResult.failure(_tr("So viel hast du nicht dabei."))
	if amount > 0:
		if not inventory.has(item_id, amount):
			return _fail(player_id, _tr("So viel hast du nicht dabei."))
		if item.is_personal:
			return _server.refuse_personal(player_id, item)
		inventory.remove(item_id, amount)
	else:
		if int(chest.get(item_id, 0)) < -amount:
			return _fail(player_id, _tr("So viel liegt nicht in der Kiste."))
		if not inventory.add(item_id, -amount):
			return _fail(player_id, _tr("Kein Platz im Rucksack."))
	department.subgroups[subgroup_id]["chest"] = HomeService.changed_store(chest, {item_id: amount})
	_registry._changed(department)
	return RequestResult.success()


## Alles, was Mitglieder tun, zählt fürs laufende Ziel ihrer Kleingruppe (aufgerufen von Server.count_stats).
func record_stats(player_id: int, amounts: Dictionary) -> void:
	var department: Department = _department(player_id)
	if department == null or department.subgroups.is_empty():
		return
	var account_id: String = _registry._account(player_id)
	var subgroup_id: String = department.subgroup_of(account_id)
	if subgroup_id.is_empty():
		return
	var subgroup: Dictionary = department.subgroups[subgroup_id]
	var running: Dictionary = subgroup["goal"]
	var goal: SubgroupGoal = GameData.get_goal(String(running.get("id", "")))
	if goal == null or int(amounts.get(goal.stat, 0)) <= 0:
		return
	var before: int = int(running["progress"])
	running["progress"] = before + int(amounts[goal.stat])
	if not account_id in running["helpers"]:
		running["helpers"].append(account_id)
	if int(running["progress"]) >= goal.amount:
		_reach_goal(department, subgroup, goal)
	elif before > 0 and floori(before * GOAL_STEPS / float(goal.amount)) == floori(int(running["progress"]) * GOAL_STEPS / float(goal.amount)):
		return
	# Ohne neue Versionsnummer: Sonst würde jedes Sammeln die Einstellungen der Leitung als veraltet abweisen.
	_registry.changed.emit(department.id)


func _reach_goal(department: Department, subgroup: Dictionary, goal: SubgroupGoal) -> void:
	var names: PackedStringArray = (subgroup["goal"]["helpers"] as Array).filter(department.has_member).map(department.member_name)
	subgroup["goal"] = {}
	department.cash += goal.cash_reward
	_write_book(subgroup, _tr("Ziel «%s» erreicht – mit %s.") % [_tr(goal.display_name), ", ".join(names)])
	var text: String = _tr("%s hat das Ziel «%s» erreicht. %d Batzen für die Vereinskasse!") % [title_of(subgroup), _tr(goal.display_name), goal.cash_reward]
	_registry._chronicle(department, text, DepartmentRegistry.CHRONICLE_MILESTONE)
	tell(department, text)


## Anwesende Mitglieder der eigenen Kleingruppe (Chat), mit der Person selbst.
func online_subgroup(player_id: int) -> Array[int]:
	var result: Array[int] = [player_id]
	var department: Department = _department(player_id)
	var subgroup_id: String = department.subgroup_of(_registry._account(player_id)) if department != null else ""
	if not subgroup_id.is_empty():
		for other: int in _server.get_player_ids():
			if other != player_id and _registry._account(other) in department.subgroups[subgroup_id]["members"]:
				result.append(other)
	return result


static func title_of(subgroup: Dictionary) -> String:
	return "%s %s" % [TranslationServer.translate(String(subgroup["term"])), subgroup["name"]]


func _may_lead(player_id: int, department: Department, subgroup_id: String) -> bool:
	return department.subgroups.has(subgroup_id) and (_can(player_id, department, "can_manage_subgroups")
		or department.subgroups[subgroup_id]["lead"] == _registry._account(player_id))


func _leave_subgroup(department: Department, account_id: String) -> void:
	var subgroup_id: String = department.subgroup_of(account_id)
	if subgroup_id.is_empty():
		return
	var subgroup: Dictionary = department.subgroups[subgroup_id]
	subgroup["members"].erase(account_id)
	if (subgroup["members"] as Array).is_empty():
		_drop_subgroup(department, subgroup_id)
		return
	if subgroup["lead"] == account_id:
		subgroup["lead"] = ""
		for other: String in subgroup["members"]:  # wer am längsten dabei ist und leiten darf
			var role: RoleData = GameData.get_role(department.role_of(other))
			if role != null and role.can_lead_subgroup:
				subgroup["lead"] = other
				break


func _drop_subgroup(department: Department, subgroup_id: String) -> void:
	department.storage = HomeService.changed_store(department.storage, department.subgroups[subgroup_id]["chest"])
	department.subgroups.erase(subgroup_id)


func _write_book(subgroup: Dictionary, text: String) -> void:
	subgroup["book"].append({"time": _registry.now(), "text": text})
	while (subgroup["book"] as Array).size() > BOOK_ENTRIES:
		subgroup["book"].pop_front()


# --------------------------------------------------------------------------------------------
# Kalender (echte Zeit)
# --------------------------------------------------------------------------------------------

## Termin eintragen. Ohne das Recht dazu wird es ein Vorschlag, den eine berechtigte Person annimmt.
func request_event(player_id: int, title: String, at: int) -> RequestResult:
	var department: Department = _department(player_id)
	if department == null:
		return RequestResult.failure(_tr("Du bist in keiner Abteilung."))
	var clean: String = title.strip_edges()
	var problem: String = _text_problem(clean)
	if problem.is_empty() and (at <= _registry.now() or at > _registry.now() + _config().max_events_ahead_days * 86400):
		problem = _tr("Termine gehen von jetzt an bis in %d Tagen.") % _config().max_events_ahead_days
	if problem.is_empty() and department.events.size() >= _config().max_events:
		problem = _tr("Der Kalender ist voll. Streicht zuerst einen Termin.")
	if not problem.is_empty():
		return _fail(player_id, problem)
	var account_id: String = _registry._account(player_id)
	var proposed: bool = not _can(player_id, department, "can_add_events")
	department.events.append({"id": Uuid.v4(), "title": clean, "at": at, "by": account_id,
		"by_name": department.member_name(account_id), "proposed": proposed, "going": [account_id], "reminded": false})
	department.events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["at"]) < int(b["at"]))
	_registry._log(department, (_tr("%s schlägt einen Termin vor: %s.") if proposed else _tr("%s hat einen Termin eingetragen: %s."))
		% [department.member_name(account_id), clean])
	_registry._changed(department)
	return RequestResult.success()


func request_answer_event(player_id: int, event_id: String, accept: bool) -> RequestResult:
	var department: Department = _department(player_id)
	var event: Dictionary = _find(department.events, event_id) if department != null else {}
	if event.is_empty() or not event["proposed"]:
		return RequestResult.failure(_tr("Diesen Vorschlag gibt es nicht mehr."))
	if not _can(player_id, department, "can_add_events"):
		return _fail(player_id, _tr("Vorschläge nimmt eine Leitung oder die Materialverantwortung an."))
	if accept:
		event["proposed"] = false
	else:
		department.events.erase(event)
	_registry._changed(department)
	return RequestResult.success()


func request_going(player_id: int, event_id: String, going: bool) -> RequestResult:
	var department: Department = _department(player_id)
	var event: Dictionary = _find(department.events, event_id) if department != null else {}
	if event.is_empty():
		return RequestResult.failure(_tr("Diesen Termin gibt es nicht mehr."))
	var account_id: String = _registry._account(player_id)
	event["going"].erase(account_id)
	if going:
		event["going"].append(account_id)
	_registry._changed(department)
	return RequestResult.success()


func request_remove_event(player_id: int, event_id: String) -> RequestResult:
	var department: Department = _department(player_id)
	var event: Dictionary = _find(department.events, event_id) if department != null else {}
	if event.is_empty():
		return RequestResult.failure(_tr("Diesen Termin gibt es nicht mehr."))
	if event["by"] != _registry._account(player_id) and not _is_leader(player_id, department):
		return _fail(player_id, _tr("Streichen kann den Termin, wer ihn eingetragen hat, oder eine Leitung."))
	department.events.erase(event)
	_registry._log(department, _tr("Termin gestrichen: %s.") % event["title"])
	_registry._changed(department)
	return RequestResult.success()


# --------------------------------------------------------------------------------------------
# Abstimmungen
# --------------------------------------------------------------------------------------------

## Freie Frage. Ohne eigene Antworten gilt Ja/Nein.
func request_poll(player_id: int, topic: String, options: Array) -> RequestResult:
	var department: Department = _department(player_id)
	if department == null:
		return RequestResult.failure(_tr("Du bist in keiner Abteilung."))
	var clean: String = topic.strip_edges()
	var answers: Array[String] = []
	for option: Variant in options:
		if option is String and not (option as String).strip_edges().is_empty():
			answers.append((option as String).strip_edges())
	var problem: String = _text_problem(clean)
	for answer: String in answers:
		if problem.is_empty():
			problem = _text_problem(answer)
	if problem.is_empty() and (answers.size() == 1 or answers.size() > 4):
		problem = _tr("Bitte zwei bis vier Antworten angeben (oder keine für Ja/Nein).")
	if problem.is_empty() and not _running_poll(department, POLL_FREE, clean).is_empty():
		problem = _tr("Zu diesem Thema läuft schon eine Abstimmung.")
	if not problem.is_empty():
		return _fail(player_id, problem)
	return _open_poll(player_id, department, POLL_FREE, clean, answers if not answers.is_empty() else _yes_no(), {})


## Mitglieder schlagen einen Bau vor. Bei Ja darf jedes Mitglied ihn einmal für die Abteilung beginnen.
func request_build_poll(player_id: int, building_id: String) -> RequestResult:
	var department: Department = _department(player_id)
	var building: BuildingData = GameData.get_building(building_id)
	if department == null or not can_propose(building):
		return RequestResult.failure(_tr("Das kann man nicht vorschlagen."))
	var running: Dictionary = _running_poll(department, POLL_BUILD, building.display_name)
	if not running.is_empty():
		return request_poll_vote(player_id, running["id"], YES)  # zweiter Vorschlag zum selben Bau = Ja-Stimme
	var result: RequestResult = _open_poll(player_id, department, POLL_BUILD, building.display_name, _yes_no(), {"building": building_id})
	return request_poll_vote(player_id, department.polls.back()["id"], YES) if result.ok else result


static func can_propose(building: BuildingData) -> bool:
	return building != null and (building.is_free() or building.is_for_home()) and building.is_for_players() and not building.is_camp_site \
		and not building is HomePlotData and not building is HomeElementData


## Abteilung auflösen: Mehrheit ALLER aktiven Mitglieder nötig.
func request_dissolve_poll(player_id: int) -> RequestResult:
	var department: Department = _department(player_id)
	if department == null or not _is_leader(player_id, department):
		return _fail(player_id, _tr("Das darf nur die Leitung."))
	var problem: String = _dissolve_problem(department)
	if not problem.is_empty():
		return _fail(player_id, problem)
	if not _running_poll(department, POLL_DISSOLVE, _tr("Abteilung auflösen")).is_empty():
		return _fail(player_id, _tr("Zu diesem Thema läuft schon eine Abstimmung."))
	return _open_poll(player_id, department, POLL_DISSOLVE, _tr("Abteilung auflösen"), _yes_no(), {})


func request_poll_vote(player_id: int, poll_id: String, option: int) -> RequestResult:
	var department: Department = _department(player_id)
	var poll: Dictionary = _find(department.polls, poll_id) if department != null else {}
	if poll.is_empty() or int(poll["result"]) != RUNNING:
		return RequestResult.failure(_tr("Diese Abstimmung ist vorbei."))
	var account_id: String = _registry._account(player_id)
	if not account_id in poll["voters"]:
		return _fail(player_id, _tr("Abstimmen kann, wer beim Start der Abstimmung dabei war."))
	if option < 0 or option >= (poll["options"] as Array).size():
		return RequestResult.failure(_tr("Diese Antwort gibt es nicht."))
	poll["votes"][account_id] = option
	if (poll["votes"] as Dictionary).size() >= (poll["voters"] as Array).size():
		_finish_poll(department, poll)
	_registry._changed(department)
	return RequestResult.success()


## Hat die Abteilung diesen Bau beschlossen?
func may_build(department: Department, building_id: String) -> bool:
	return int(department.approved_builds.get(building_id, 0)) > 0


## Ein beschlossener Bau ist begonnen.
func use_approval(department_id: String, building_id: String) -> void:
	var department: Department = _registry.get_department(department_id)
	if department == null or not may_build(department, building_id):
		return
	department.approved_builds[building_id] = int(department.approved_builds[building_id]) - 1
	if department.approved_builds[building_id] <= 0:
		department.approved_builds.erase(building_id)
	_registry._changed(department)


static func count_votes(poll: Dictionary) -> Array[int]:
	var counts: Array[int] = []
	counts.resize((poll["options"] as Array).size())
	for option: Variant in (poll["votes"] as Dictionary).values():
		counts[int(option)] += 1
	return counts


func _open_poll(player_id: int, department: Department, kind: String, topic: String, options: Array, data: Dictionary) -> RequestResult:
	var open_polls: int = department.polls.filter(func(poll: Dictionary) -> bool: return int(poll["result"]) == RUNNING).size()
	if open_polls >= _config().max_open_polls:
		return _fail(player_id, _tr("Es laufen schon %d Abstimmungen.") % open_polls)
	var account_id: String = _registry._account(player_id)
	department.polls.append({"id": Uuid.v4(), "kind": kind, "topic": topic, "options": options,
		"voters": department.active_members(_registry.now(), _config().inactive_days), "votes": {}, "by": account_id,
		"by_name": department.member_name(account_id), "ends_at": _registry.now() + _config().vote_days * 86400, "result": RUNNING, "data": data})
	var text: String = _tr("%s hat eine Abstimmung gestartet: %s") % [department.member_name(account_id), topic]
	_registry._log(department, text)
	tell(department, text)
	_registry._changed(department)
	return RequestResult.success()


# Gleichstand oder keine Stimmen: bei Ja/Nein-Beschlüssen Nein, bei freien Fragen «unentschieden» (= Anzahl Antworten).
func _finish_poll(department: Department, poll: Dictionary) -> void:
	var counts: Array[int] = count_votes(poll)
	var best: int = counts.max()
	var result: int = counts.find(best) if best > 0 and counts.count(best) == 1 else counts.size()
	match String(poll["kind"]):
		POLL_BUILD:
			result = YES if result == YES else 1
			if result == YES:
				var building_id: String = poll["data"]["building"]
				department.approved_builds[building_id] = int(department.approved_builds.get(building_id, 0)) + 1
		POLL_DISSOLVE:
			result = YES if counts[YES] * 2 > (poll["voters"] as Array).size() and _dissolve_problem(department).is_empty() else 1
	poll["result"] = result
	poll["ended_at"] = _registry.now()
	var answer: String = String(poll["options"][result]) if result < counts.size() else _tr("unentschieden")
	var text: String = _tr("Abstimmung «%s»: %s.") % [poll["topic"], answer]
	_registry._log(department, text)
	tell(department, text)
	if poll["kind"] == POLL_DISSOLVE and result == YES:
		_dissolve(department)


func _dissolve_problem(department: Department) -> String:
	if HomeService.plot_of(_server.get_tree(), Permissions.department_owner(department.id)) != null:
		return _tr("Gebt zuerst das Pfadiheim auf.")
	if not department.storage.is_empty() or department.subgroups.values().any(func(subgroup: Dictionary) -> bool: return not subgroup["chest"].is_empty()):
		return _tr("Leert zuerst das Materiallager und die Gruppenkisten.")
	var now: int = _registry.now()
	if department.active_members(now, _config().inactive_days).size() == 1 \
			and department.active_members(now, _config().dormant_days).size() > 1:
		return _tr("Allein kannst du die Abteilung erst auflösen, wenn alle anderen %d Tage nicht da waren.") % _config().dormant_days
	return ""


# Nichts wird gelöscht: Die Datei bleibt mit Chronik und Protokoll liegen. Bauten gehören danach allen.
func _dissolve(department: Department) -> void:
	var container: Node = _server.get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	if container != null:
		for instance: Node in container.get_children():
			if String(instance.get_meta(&"owner", "")) == Permissions.department_owner(department.id):
				instance.set_meta(&"owner", Permissions.OWNER_WORLD)
				_server.building_changed.emit(instance)
	department.members.clear()
	department.join_requests.clear()
	department.subgroups.clear()
	department.events.clear()
	department.consents.clear()
	department.election = {}
	department.plot_id = ""
	department.dissolved = true


func _running_poll(department: Department, kind: String, topic: String) -> Dictionary:
	for poll: Dictionary in department.polls:
		if int(poll["result"]) == RUNNING and poll["kind"] == kind and String(poll["topic"]).to_lower() == topic.to_lower():
			return poll
	return {}


func _yes_no() -> Array:
	return [_tr("Ja"), _tr("Nein")]


# --------------------------------------------------------------------------------------------
# Kasse und zweite Zustimmung
# --------------------------------------------------------------------------------------------

## Material aus einem Laden bestellen: Die Kasse bezahlt, die Ware liegt danach im Materiallager.
func request_spend(player_id: int, item_id: String, amount: int) -> RequestResult:
	var department: Department = _department(player_id)
	if department == null or not _can(player_id, department, "can_spend"):
		return _fail(player_id, _tr("Aus der Kasse einkaufen dürfen Abteilungs- und Stufenleitung und die Materialverantwortung."))
	var item: ItemData = GameData.get_item(item_id)
	if not item in items_to_buy() or amount <= 0 or amount > 99:
		return RequestResult.failure(_tr("Das kann man nicht bestellen."))
	var cost: int = item.buy_price * amount
	if cost > department.cash:
		return _fail(player_id, _tr("Das kostet %d Batzen, in der Kasse sind %d.") % [cost, department.cash])
	var account_id: String = _registry._account(player_id)
	var budget: int = GameData.get_role(department.role_of(account_id)).weekly_budget
	var week: int = floori(_registry.now() / (7.0 * 86400.0))
	var spent: Dictionary = department.spent.get(account_id, {})
	var used: int = int(spent.get("amount", 0)) if int(spent.get("week", -1)) == week else 0
	var data: Dictionary = {"item": item_id, "amount": amount}
	if used + cost <= budget:
		department.spent[account_id] = {"week": week, "amount": used + cost}
		_buy(department, data, department.member_name(account_id))
		_registry._changed(department)
		return RequestResult.success()
	return _ask_consent(player_id, department, CONSENT_SPEND, _tr("%d × %s für %d Batzen kaufen") % [amount, _tr(item.display_name), cost], data)


## Alles, was es in einem Laden zu kaufen gibt.
static func items_to_buy() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for shop: ShopData in GameData.get_all_shops():
		for item: ItemData in shop.items_for_sale:
			if item.buy_price > 0 and not item in result:
				result.append(item)
	result.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.display_name < b.display_name)
	return result


func needs_consent_to_remove(department: Department) -> bool:
	var since: int = _registry.now() - _config().removal_window_days * 86400
	department.removals = department.removals.filter(func(time: Variant) -> bool: return int(time) > since)
	return not department.removals.is_empty()


func propose_removal(player_id: int, department: Department, account_id: String, reason: String) -> RequestResult:
	return _ask_consent(player_id, department, CONSENT_REMOVE,
		_tr("%s entfernen. Begründung: %s") % [department.member_name(account_id), reason], {"account": account_id, "reason": reason})


## Zustimmen oder ablehnen. Die Person, die gefragt hat, darf zurückziehen – und nach der Wartefrist selbst bestätigen,
## wenn sonst niemand Aktives zustimmen könnte.
func request_consent(player_id: int, consent_id: String, accept: bool) -> RequestResult:
	var department: Department = _department(player_id)
	var consent: Dictionary = _find(department.consents, consent_id) if department != null else {}
	if consent.is_empty():
		return RequestResult.failure(_tr("Das ist schon erledigt."))
	var account_id: String = _registry._account(player_id)
	var problem: String = consent_problem(department, consent, account_id, _registry.now()) \
		if accept or consent["by"] != account_id else ""
	if not problem.is_empty():
		return _fail(player_id, problem)
	department.consents.erase(consent)
	var name: String = department.member_name(account_id)
	if not accept:
		_registry._log(department, _tr("%s hat abgelehnt: %s.") % [name, consent["text"]])
	elif consent["kind"] == CONSENT_SPEND:
		var item: ItemData = GameData.get_item(consent["data"]["item"])
		if item == null or item.buy_price * int(consent["data"]["amount"]) > department.cash:
			_registry._changed(department)
			return _fail(player_id, _tr("Dafür reicht die Kasse nicht mehr."))
		_buy(department, consent["data"], "%s, %s" % [consent["by_name"], name])
	elif department.has_member(consent["data"]["account"]):
		_registry.remove_member(department, consent["data"]["account"], consent["data"]["reason"])
		return RequestResult.success()
	_registry._changed(department)
	return RequestResult.success()


## "" = diese Person darf jetzt zustimmen, sonst der Grund. Auch für die Anzeige.
static func consent_problem(department: Department, consent: Dictionary, account_id: String, now: int) -> String:
	if not _may_consent(department, consent, account_id):
		return TranslationServer.translate("Dafür braucht es eine Leitung.")
	if consent["by"] != account_id:
		return ""
	var config: GuildConfig = GameData.guilds
	for other: String in department.active_members(now, config.inactive_days):
		if other != account_id and _may_consent(department, consent, other):
			return TranslationServer.translate("Das muss jemand anderes bestätigen.")
	if now - int(consent["at"]) < config.consent_wait_hours * 3600:
		return TranslationServer.translate("Sonst ist niemand da, der zustimmen kann. Bestätige es nach %d Stunden selbst.") % config.consent_wait_hours
	return ""


# Einkauf: jede Leitung oder wer einkaufen darf. Entfernen: Bei einem Vorschlag entscheidet, wer entfernen darf; sonst jede Leitung.
static func _may_consent(department: Department, consent: Dictionary, account_id: String) -> bool:
	var role: RoleData = GameData.get_role(department.role_of(account_id))
	if role == null:
		return false
	if consent["kind"] == CONSENT_SPEND:
		return role.is_leader or role.can_spend
	if account_id == consent["data"]["account"]:
		return false
	var asked_by: RoleData = GameData.get_role(department.role_of(consent["by"]))
	return role.is_leader if asked_by != null and asked_by.can_remove_members else role.can_remove_members


func _ask_consent(player_id: int, department: Department, kind: String, text: String, data: Dictionary) -> RequestResult:
	for consent: Dictionary in department.consents:
		if consent["text"] == text:
			return _fail(player_id, _tr("Das wartet schon auf eine Zustimmung."))
	var account_id: String = _registry._account(player_id)
	department.consents.append({"id": Uuid.v4(), "kind": kind, "by": account_id, "by_name": department.member_name(account_id),
		"at": _registry.now(), "text": text, "data": data})
	_server._notify(player_id, _tr("Das braucht eine zweite Zustimmung (Seite «Abstimmungen»)."))
	_registry._changed(department)
	return RequestResult.success()


func _buy(department: Department, data: Dictionary, names: String) -> void:
	var item: ItemData = GameData.get_item(data["item"])
	var amount: int = int(data["amount"])
	department.cash -= item.buy_price * amount
	department.storage[item.id] = int(department.storage.get(item.id, 0)) + amount
	_registry._log(department, _tr("Aus der Kasse gekauft: %d × %s für %d Batzen (%s).") % [amount, _tr(item.display_name), item.buy_price * amount, names])


# --------------------------------------------------------------------------------------------
# Zeit und Abschied
# --------------------------------------------------------------------------------------------

## Jede Minute: erinnern, abgelaufene Abstimmungen auswerten, Vergangenes wegräumen. true = etwas geändert.
func tick(department: Department) -> bool:
	var now: int = _registry.now()
	var something: bool = false
	for event: Dictionary in department.events.duplicate():
		if now > int(event["at"]) + _config().event_keep_hours * 3600 or event["proposed"] and now > int(event["at"]):
			department.events.erase(event)
			something = true
		elif not event["reminded"] and not event["proposed"] and now >= int(event["at"]) - _config().event_reminder_minutes * 60:
			event["reminded"] = true
			something = true
			if now <= int(event["at"]):
				tell(department, _tr("Gleich in der Abteilung: %s") % event["title"])
	for poll: Dictionary in department.polls.duplicate():
		if int(poll["result"]) == RUNNING and now >= int(poll["ends_at"]):
			_finish_poll(department, poll)
			something = true
		elif int(poll["result"]) != RUNNING and now > int(poll.get("ended_at", 0)) + _config().poll_keep_days * 86400:
			department.polls.erase(poll)
			something = true
	return something


## Jemand ist ausgetreten oder entfernt worden.
func forget_member(department: Department, account_id: String) -> void:
	_leave_subgroup(department, account_id)
	for event: Dictionary in department.events:
		event["going"].erase(account_id)
	for poll: Dictionary in department.polls.duplicate():
		if int(poll["result"]) != RUNNING:
			continue
		poll["voters"].erase(account_id)
		poll["votes"].erase(account_id)
		if (poll["votes"] as Dictionary).size() >= (poll["voters"] as Array).size():
			_finish_poll(department, poll)
	department.consents = department.consents.filter(func(consent: Dictionary) -> bool:
		return consent["by"] != account_id and consent["data"].get("account", "") != account_id)
	department.spent.erase(account_id)


# --------------------------------------------------------------------------------------------
# Hilfen
# --------------------------------------------------------------------------------------------

func _config() -> GuildConfig:
	return GameData.guilds


func _department(player_id: int) -> Department:
	return _registry._own_department(player_id)


func _can(player_id: int, department: Department, permission: String) -> bool:
	return _registry._can(player_id, department, permission)


func _is_leader(player_id: int, department: Department) -> bool:
	return _can(player_id, department, "is_leader")


func _text_problem(text: String) -> String:
	if text.length() < 2 or text.length() > _config().poll_text_max_length:
		return _tr("Der Text braucht 2 bis %d Zeichen.") % _config().poll_text_max_length
	return TextFilter.text_problem(text)


static func _find(entries: Array, id: String) -> Dictionary:
	for entry: Dictionary in entries:
		if entry["id"] == id:
			return entry
	return {}


# Kurze Meldung an alle anwesenden Mitglieder.
func tell(department: Department, text: String) -> void:
	for player_id: int in _server.get_player_ids():
		if department.has_member(_registry._account(player_id)):
			_server._notify(player_id, text)


func _fail(player_id: int, text: String) -> RequestResult:
	return _registry._fail(player_id, text)


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
