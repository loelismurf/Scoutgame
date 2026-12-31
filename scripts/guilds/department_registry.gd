# Alle Spielerabteilungen auf dem Server (Konzept 5.2, 5.5): Gründen, Beitreten, Rollen, Materiallager,
# Lagerplatz, Wahlen und die Regeln für inaktive oder kleine Abteilungen. Server-autoritativ: Jede
# Änderung kommt als Anfrage (Client → handle_action → Server.departments.request_*).
#
# Zeit: echte Zeit in Sekunden (Unix). «Aktiv» = in den letzten 30 Tagen eingeloggt (guilds.tres).
# Nichts wird wegen Abwesenheit gelöscht – eine Abteilung ohne aktive Mitglieder ruht nur. Erst wenn 90 Tage lang
# niemand mehr Mitglied ist, löscht sie der Server (E-172).
class_name DepartmentRegistry
extends RefCounted

## Eine Abteilung hat sich geändert (Speichern und Weitergeben an die Clients).
signal changed(department_id: String)
## Eine Abteilung gibt es nicht mehr (SaveSession entfernt ihre Datei). Danach folgt «changed».
signal deleted(department_id: String)

const STORAGE_GROUP: StringName = &"department_storages"
## Arten von Chronik-Einträgen (für das Symbol im Abteilungsfenster)
const CHRONICLE_FOUNDING: String = "gruendung"
const CHRONICLE_LEADERSHIP: String = "leitung"
const CHRONICLE_PLOT: String = "lagerplatz"
const CHRONICLE_CAMP: String = "lager"
const CHRONICLE_BUILDING: String = "bau"
const CHRONICLE_MILESTONE: String = "meilenstein"

## Für Tests: feste «jetzt»-Zeit (Sekunden). −1 = Systemzeit.
var now_override: int = -1

## Kleingruppen, Kalender, Abstimmungen und Kasse
var life: DepartmentLife

var _server: Node
var _departments: Dictionary = {}


func _init(server: Node) -> void:
	_server = server
	life = DepartmentLife.new(self, server)


func now() -> int:
	return now_override if now_override >= 0 else int(Time.get_unix_time_from_system())


func config() -> GuildConfig:
	return GameData.guilds


func get_department(department_id: String) -> Department:
	return _departments.get(department_id) as Department


func get_all() -> Array[Department]:
	var result: Array[Department] = []
	for department: Department in _departments.values():
		result.append(department)
	return result


## Die Abteilung eines Kontos (oder null). Jede Person ist in höchstens einer Abteilung.
func of_account(account_id: String) -> Department:
	for department: Department in _departments.values():
		if department.has_member(account_id):
			return department
	return null


## Verzeichnis: alle nicht ruhenden Abteilungen.
func directory() -> Array[Department]:
	var result: Array[Department] = []
	for department: Department in _departments.values():
		if not department.dissolved and not department.is_dormant(now(), config().dormant_days):
			result.append(department)
	return result


## Was alle sehen dürfen (Verzeichnis, Lagerplätze, Krawatten der anwesenden Spieler) – ohne
## Protokoll, Lager und Anfragen.
func public_view() -> Dictionary:
	var listing: Array[Dictionary] = []
	for department: Department in directory():
		listing.append(summary_of(department))
	var plots: Dictionary = {}
	for department: Department in _departments.values():
		if not department.plot_id.is_empty():
			plots[department.plot_id] = summary_of(department)
	var ties: Dictionary = {}
	for player_id: int in _server.get_player_ids():
		var department: Department = of_account(_account(player_id))
		if department != null:
			ties[player_id] = department.tie_of(_account(player_id)).duplicate(true)
	return {"directory": listing, "plots": plots, "ties": ties}


static func summary_of(department: Department) -> Dictionary:
	return {"id": department.id, "name": department.name, "description": department.description,
		"logo": department.logo.duplicate(true), "tie_colors": department.tie_colors.duplicate(),
		"focus": department.focus, "open": department.open, "members": department.members.size(),
		"plot_id": department.plot_id}


func clear() -> void:
	_departments.clear()


## Gespeicherte Abteilungen übernehmen (SaveSession beim Laden).
func restore(data: Dictionary) -> void:
	var department: Department = Department.from_dict(data)
	if not department.id.is_empty():
		_departments[department.id] = department


# --------------------------------------------------------------------------------------------
# Einloggen und Zeit
# --------------------------------------------------------------------------------------------

## Ein Konto war eben aktiv (beim Anmelden): «zuletzt gesehen» setzen, ruhende Abteilung wecken.
func touch(account_id: String) -> void:
	var department: Department = of_account(account_id)
	if department == null:
		return
	var was_dormant: bool = department.is_dormant(now(), config().dormant_days)
	department.members[account_id]["last_seen"] = now()
	if was_dormant:
		_log(department, TranslationServer.translate("%s ist zurück – die Abteilung ist wieder aktiv.") % department.member_name(account_id))
	_apply_rules(department)
	_changed(department)


## Regelmässig (Server-Takt): Wahlen auswerten, Regeln für inaktive Leitung anwenden, leere Abteilungen nach der Frist löschen.
func tick() -> void:
	for department: Department in _departments.values():
		var emptiness_changed: bool = _note_emptiness(department)
		if department.empty_since > 0 and now() - department.empty_since >= config().empty_delete_days * 86400:
			_delete(department)
			continue
		var rules_changed: bool = _apply_rules(department)
		var storage_moved: bool = move_storage_to_home(department)
		if life.tick(department) or rules_changed or storage_moved or emptiness_changed:
			_changed(department)


# Merkt sich, seit wann niemand mehr Mitglied ist. Aufgelöste Abteilungen zählen nicht: Sie belegen nichts, und ihre Chronik bleibt liegen.
# Gibt true zurück, wenn sich etwas geändert hat.
func _note_emptiness(department: Department) -> bool:
	var is_empty: bool = department.members.is_empty() and not department.dissolved
	if is_empty == (department.empty_since > 0):
		return false
	department.empty_since = now() if is_empty else 0
	return true


# Löscht die Abteilung samt Pfadiheim und Bauten. Material, Kasse und Chronik gehen mit; Name und Plätze sind wieder frei.
func _delete(department: Department) -> void:
	_server.homes.remove_all_of(Permissions.department_owner(department.id))
	_departments.erase(department.id)
	print("Abteilung «%s» gelöscht: seit %d Tagen ohne Mitglied." % [department.name, config().empty_delete_days])
	deleted.emit(department.id)
	changed.emit(department.id)


# Gibt true zurück, wenn sich etwas geändert hat.
func _apply_rules(department: Department) -> bool:
	var cfg: GuildConfig = config()
	var changed_something: bool = false
	if not department.election.is_empty():
		var votes: Dictionary = department.election.get("votes", {})
		var voters: Array = department.election.get("voters", [])
		if now() >= int(department.election.get("ends_at", 0)) or votes.size() >= voters.size():
			_finish_election(department)
			changed_something = true
	var active: Array[String] = department.active_members(now(), cfg.inactive_days)
	var head: String = department.head()
	# Nur noch ein aktives Mitglied: Es wird nach der Frist automatisch Abteilungsleitung.
	if active.size() == 1 and head != active[0] and (head.is_empty()
			or not department.is_active_member(head, now(), cfg.inactive_days)):
		_make_head(department, active[0],
			TranslationServer.translate("%s ist als einziges aktives Mitglied jetzt Abteilungsleitung.") % department.member_name(active[0]))
		changed_something = true
	return changed_something


func _finish_election(department: Department) -> void:
	var counts: Dictionary = {}
	for voter: String in department.election.get("votes", {}):
		var candidate: String = department.election["votes"][voter]
		if department.has_member(candidate):
			counts[candidate] = int(counts.get(candidate, 0)) + 1
	var winner: String = ""
	for candidate: String in counts:
		if winner.is_empty() or counts[candidate] > counts[winner] or counts[candidate] == counts[winner] \
				and int(department.members[candidate]["joined_at"]) < int(department.members[winner]["joined_at"]):
			winner = candidate  # bei Gleichstand: längere Mitgliedschaft
	department.election = {}
	if winner.is_empty():
		_log(department, TranslationServer.translate("Die Leitungswahl ist ohne Stimmen zu Ende gegangen."))
		return
	_make_head(department, winner, TranslationServer.translate("%s ist zur Abteilungsleitung gewählt.") % department.member_name(winner))


func _make_head(department: Department, account_id: String, text: String) -> void:
	var old_head: String = department.head()
	if not old_head.is_empty() and old_head != account_id:
		department.members[old_head]["role"] = Department.ROLE_MEMBER  # keine Strafe: normales Mitglied
	department.members[account_id]["role"] = Department.ROLE_LEADER
	_log(department, text)
	_chronicle(department, text, CHRONICLE_LEADERSHIP)


# --------------------------------------------------------------------------------------------
# Gründen und Beitreten
# --------------------------------------------------------------------------------------------

## settings: {name, description, logo {shape, pattern, symbol, colors}, tie_colors (Fahne), ties {members, leaders}, focus, open}
## Ohne «ties» entstehen die Krawatten aus den Farben der Fahne.
func request_found(player_id: int, settings: Dictionary) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	if state == null or state.account_id.is_empty():
		return RequestResult.failure(TranslationServer.translate("Unbekannter Spieler."))
	if state.progression.get_stat("story_chapter") < config().found_after_chapter:
		return _fail(player_id, TranslationServer.translate("Eine Abteilung gründen kannst du nach Kapitel %d der Geschichte.") % config().found_after_chapter)
	if of_account(state.account_id) != null:
		return _fail(player_id, TranslationServer.translate("Du bist schon in einer Abteilung."))
	var name: String = str(settings.get("name", "")).strip_edges()
	var problem: String = TextFilter.name_problem(name, config().name_min_length, config().name_max_length)
	if problem.is_empty() and is_name_taken(name):
		problem = TranslationServer.translate("Diesen Namen gibt es schon.")
	if problem.is_empty():
		problem = _settings_problem(settings)
	if not problem.is_empty():
		return _fail(player_id, problem)
	var department := Department.new()
	department.id = Uuid.v4()
	department.name = name
	_apply_settings(department, settings)
	department.founded_at = now()
	department.founder_name = _server.display_name_of(player_id)
	department.members[state.account_id] = {"name": department.founder_name, "role": Department.ROLE_LEADER,
		"joined_at": now(), "last_seen": now()}
	_departments[department.id] = department
	var text: String = TranslationServer.translate("Gegründet von %s.") % department.founder_name
	_chronicle(department, text, CHRONICLE_FOUNDING)
	_log(department, text)
	_server._notify(player_id, TranslationServer.translate("Abteilung «%s» gegründet!") % name)
	_changed(department)
	return RequestResult.success()


func is_name_taken(name: String) -> bool:
	for department: Department in _departments.values():
		if not department.dissolved and department.name.to_lower() == name.strip_edges().to_lower():
			return true
	return false


func request_join(player_id: int, department_id: String) -> RequestResult:
	var state: PlayerState = _server.get_state(player_id)
	var department: Department = get_department(department_id)
	if state == null or department == null:
		return RequestResult.failure(TranslationServer.translate("Diese Abteilung gibt es nicht."))
	if department.dissolved:
		return RequestResult.failure(TranslationServer.translate("Diese Abteilung gibt es nicht."))
	if of_account(state.account_id) != null:
		return _fail(player_id, TranslationServer.translate("Du bist schon in einer Abteilung. Jede Person ist in genau einer."))
	if department.is_dormant(now(), config().dormant_days):
		return _fail(player_id, TranslationServer.translate("Diese Abteilung ruht gerade und nimmt niemanden auf."))
	if department.members.size() >= config().max_members:
		return _fail(player_id, TranslationServer.translate("Diese Abteilung ist voll."))
	var name: String = _server.display_name_of(player_id)
	if department.open:
		_add_member(department, state.account_id, name)
		_server._notify(player_id, TranslationServer.translate("Willkommen in der Abteilung %s!") % department.name)
	else:
		department.join_requests[state.account_id] = {"name": name, "asked_at": now()}
		_log(department, TranslationServer.translate("%s möchte beitreten.") % name)
		_server._notify(player_id, TranslationServer.translate("Anfrage an %s geschickt.") % department.name)
	_changed(department)
	return RequestResult.success()


## Beitrittsanfrage annehmen (accept = true) oder ablehnen.
func request_answer_join(player_id: int, account_id: String, accept: bool) -> RequestResult:
	var department: Department = _own_department(player_id)
	if department == null or not _can(player_id, department, "can_accept_members"):
		return _fail(player_id, TranslationServer.translate("Das darf nur die Leitung."))
	if not department.join_requests.has(account_id):
		return RequestResult.failure(TranslationServer.translate("Diese Anfrage gibt es nicht mehr."))
	var name: String = String(department.join_requests[account_id].get("name", "?"))
	department.join_requests.erase(account_id)
	if accept:
		if of_account(account_id) != null or department.members.size() >= config().max_members:
			_changed(department)
			return _fail(player_id, TranslationServer.translate("%s kann nicht mehr aufgenommen werden.") % name)
		_add_member(department, account_id, name)
	else:
		_log(department, TranslationServer.translate("Anfrage von %s abgelehnt.") % name)
	_changed(department)
	return RequestResult.success()


func _add_member(department: Department, account_id: String, name: String) -> void:
	department.members[account_id] = {"name": name, "role": Department.ROLE_MEMBER, "joined_at": now(),
		"last_seen": now()}
	department.join_requests.erase(account_id)
	_log(department, TranslationServer.translate("%s ist beigetreten.") % name)
	# Meilenstein: neue Höchstzahl an Mitgliedern (wer austritt und wiederkommt, zählt nicht doppelt)
	var size: int = department.members.size()
	if size > int(department.stats.get("members_max", 0)):
		department.stats["members_max"] = size
		if size in config().member_milestones:
			_chronicle(department, TranslationServer.translate("Die Abteilung hat jetzt %d Mitglieder!") % size, CHRONICLE_MILESTONE)


## Austreten: jederzeit möglich. Gespendetes Material bleibt bei der Abteilung.
func request_leave(player_id: int) -> RequestResult:
	var department: Department = _own_department(player_id)
	if department == null:
		return RequestResult.failure(TranslationServer.translate("Du bist in keiner Abteilung."))
	var account_id: String = _account(player_id)
	_log(department, TranslationServer.translate("%s ist ausgetreten.") % department.member_name(account_id))
	department.members.erase(account_id)
	life.forget_member(department, account_id)
	_forget_voter(department, account_id)
	_changed(department)
	return RequestResult.success()


## Mitglied entfernen: nur die Abteilungsleitung, mit Begründung (im Protokoll für alle sichtbar).
func request_remove(player_id: int, account_id: String, reason: String) -> RequestResult:
	var department: Department = _own_department(player_id)
	if department == null or not (_can(player_id, department, "can_remove_members") or _can(player_id, department, "can_propose_removal")):
		return _fail(player_id, TranslationServer.translate("Das darf nur die Abteilungsleitung."))
	if account_id == _account(player_id) or not department.has_member(account_id):
		return RequestResult.failure(TranslationServer.translate("Dieses Mitglied kannst du nicht entfernen."))
	if reason.strip_edges().length() < 5 or not TextFilter.text_problem(reason).is_empty():
		return _fail(player_id, TranslationServer.translate("Bitte eine freundliche Begründung angeben."))
	if department.role_of(account_id) == Department.ROLE_LEADER:
		return _fail(player_id, TranslationServer.translate("Die Abteilungsleitung kann man nicht entfernen, nur neu wählen."))
	if not _can(player_id, department, "can_remove_members") or life.needs_consent_to_remove(department):
		return life.propose_removal(player_id, department, account_id, reason.strip_edges())
	remove_member(department, account_id, reason.strip_edges())
	return RequestResult.success()


## Entfernen ausführen (geprüft ist schon alles: hier oder mit der zweiten Zustimmung in DepartmentLife).
func remove_member(department: Department, account_id: String, reason: String) -> void:
	_log(department, TranslationServer.translate("%s wurde entfernt. Begründung: %s") % [department.member_name(account_id), reason])
	department.members.erase(account_id)
	department.removals.append(now())
	life.forget_member(department, account_id)
	_forget_voter(department, account_id)
	_changed(department)


# Wer nicht mehr dabei ist, wählt auch nicht mehr mit. Haben alle anderen schon abgestimmt, ist die Wahl damit zu Ende.
func _forget_voter(department: Department, account_id: String) -> void:
	department.election.get("voters", []).erase(account_id)
	department.election.get("votes", {}).erase(account_id)
	_apply_rules(department)


# --------------------------------------------------------------------------------------------
# Rollen und Einstellungen (mit Versionsnummer gegen gleichzeitige Änderungen)
# --------------------------------------------------------------------------------------------

func request_set_role(player_id: int, seen_version: int, account_id: String, role_id: String) -> RequestResult:
	var department: Department = _own_department(player_id)
	if department == null or not _can(player_id, department, "can_assign_roles"):
		return _fail(player_id, TranslationServer.translate("Rollen vergibt die Abteilungsleitung."))
	if seen_version != department.version:
		return _fail(player_id, TranslationServer.translate("Die Abteilung wurde inzwischen geändert – bitte prüfen."))
	var role: RoleData = GameData.get_role(role_id)
	if role == null or not department.has_member(account_id) or account_id == _account(player_id):
		return RequestResult.failure(TranslationServer.translate("Diese Rolle kann nicht vergeben werden."))
	if role_id == Department.ROLE_LEADER:
		return _fail(player_id, TranslationServer.translate("Die Abteilungsleitung wird gewählt, nicht vergeben."))
	department.members[account_id]["role"] = role_id
	_log(department, TranslationServer.translate("%s ist jetzt %s.") % [department.member_name(account_id), role.display_name])
	_changed(department)
	return RequestResult.success()


func request_update_settings(player_id: int, seen_version: int, settings: Dictionary) -> RequestResult:
	var department: Department = _own_department(player_id)
	if department == null or not _can(player_id, department, "can_edit_settings"):
		return _fail(player_id, TranslationServer.translate("Das darf nur die Leitung."))
	if seen_version != department.version:
		return _fail(player_id, TranslationServer.translate("Die Abteilung wurde inzwischen geändert – bitte prüfen."))
	var merged: Dictionary = {"description": department.description, "logo": department.logo,
		"tie_colors": department.tie_colors, "ties": department.ties, "focus": department.focus, "open": department.open}
	merged.merge(settings, true)
	var problem: String = _settings_problem(merged)
	if not problem.is_empty():
		return _fail(player_id, problem)
	_apply_settings(department, merged)
	_log(department, TranslationServer.translate("%s hat die Einstellungen geändert.") % _server.display_name_of(player_id))
	_changed(department)
	return RequestResult.success()


func _settings_problem(settings: Dictionary) -> String:
	var parts: LogoParts = GameData.logo_parts
	if not settings.get("description", "") is String or not settings.get("focus", "") is String or not settings.get("open", true) is bool:
		return TranslationServer.translate("Ungültige Anfrage.")
	var description: String = settings.get("description", "")
	if description.length() > config().description_max_length:
		return TranslationServer.translate("Die Beschreibung ist zu lang.")
	var problem: String = TextFilter.text_problem(description)
	if not problem.is_empty():
		return problem
	var logo: Variant = settings.get("logo", {})
	if not logo is Dictionary or not _index_ok(logo.get("shape"), parts.shapes.size()) \
			or not _index_ok(logo.get("pattern"), parts.patterns.size()) \
			or not _index_ok(logo.get("symbol"), parts.symbols.size()):
		return TranslationServer.translate("Das Logo ist unvollständig.")
	var colors: Variant = logo.get("colors", [])
	var ties: Variant = settings.get("tie_colors", [])
	if not colors is Array or colors.size() != 3 or not ties is Array or ties.size() != 2:
		return TranslationServer.translate("Bitte 3 Logofarben und 2 Farben für die Fahne wählen.")
	for index: Variant in colors + ties:
		if not _index_ok(index, parts.colors.size()):
			return TranslationServer.translate("Diese Farbe gibt es nicht.")
	if settings.has("ties") and Department.checked_ties(settings["ties"]).is_empty():
		return TranslationServer.translate("Das Muster der Krawatte ist unvollständig.")
	if not String(settings.get("focus", "")) in parts.focuses:
		return TranslationServer.translate("Bitte einen Schwerpunkt wählen.")
	return ""


static func _index_ok(value: Variant, size: int) -> bool:
	return (value is int or value is float) and int(value) >= 0 and int(value) < size


func _apply_settings(department: Department, settings: Dictionary) -> void:
	var logo: Dictionary = settings["logo"]
	department.description = String(settings.get("description", "")).strip_edges()
	department.logo = {"shape": int(logo["shape"]), "pattern": int(logo["pattern"]), "symbol": int(logo["symbol"]),
		"colors": (logo["colors"] as Array).map(func(value: Variant) -> int: return int(value))}
	department.tie_colors = (settings["tie_colors"] as Array).map(func(value: Variant) -> int: return int(value))
	department.ties = Department.checked_ties(settings["ties"]) if settings.has("ties") else Department.ties_from_colors(department.tie_colors)
	department.focus = String(settings["focus"])
	department.open = bool(settings.get("open", true))


# --------------------------------------------------------------------------------------------
# Materiallager und Materiallagerplatz
# --------------------------------------------------------------------------------------------

## Steht die Person bei einem Materiallager oder bei der Vereinskiste ihrer Abteilung?
func is_at_storage(player_id: int, department: Department) -> bool:
	for node: Node in _server.get_tree().get_nodes_in_group(STORAGE_GROUP):
		if node is DepartmentStorage and not (node as DepartmentStorage).serves(department):
			continue
		if node is Node3D and _server._is_near(player_id, (node as Node3D).global_position, GameData.rules.max_use_distance):
			return true
	return false


func request_deposit(player_id: int, item_id: String, amount: int) -> RequestResult:
	var department: Department = _own_department(player_id)
	var state: PlayerState = _server.get_state(player_id)
	if department == null:
		return RequestResult.failure(TranslationServer.translate("Du bist in keiner Abteilung."))
	if not is_at_storage(player_id, department):
		return _fail(player_id, TranslationServer.translate("Geh zum Materiallager auf der Abteilungswiese oder, wenn ihr ein Pfadiheim habt, zur Vereinskiste am Gartentor."))
	var item: ItemData = GameData.get_item(item_id)
	if item == null or amount <= 0 or not state.inventory.has(item_id, amount):
		return _fail(player_id, TranslationServer.translate("So viel hast du nicht dabei."))
	if item.is_personal:
		return _server.refuse_personal(player_id, item)
	state.inventory.remove(item_id, amount)
	department.storage[item_id] = int(department.storage.get(item_id, 0)) + amount
	_log(department, TranslationServer.translate("%s lagert %d %s ein.") % [_server.display_name_of(player_id), amount, item.display_name])
	_changed(department)
	return RequestResult.success()


func request_withdraw(player_id: int, item_id: String, amount: int) -> RequestResult:
	var department: Department = _own_department(player_id)
	var state: PlayerState = _server.get_state(player_id)
	if department == null:
		return RequestResult.failure(TranslationServer.translate("Du bist in keiner Abteilung."))
	if not is_at_storage(player_id, department):
		return _fail(player_id, TranslationServer.translate("Geh zum Materiallager auf der Abteilungswiese oder, wenn ihr ein Pfadiheim habt, zur Vereinskiste am Gartentor."))
	var item: ItemData = GameData.get_item(item_id)
	if item == null or amount <= 0 or int(department.storage.get(item_id, 0)) < amount:
		return _fail(player_id, TranslationServer.translate("So viel liegt nicht im Lager."))
	var account_id: String = _account(player_id)
	var role: RoleData = GameData.get_role(department.role_of(account_id))
	var today: int = floori(now() / 86400.0)
	var taken: Dictionary = department.withdrawals.get(account_id, {})
	var taken_today: int = int(taken.get("count", 0)) if int(taken.get("day", -1)) == today else 0
	if (role == null or not role.unlimited_withdraw) and taken_today + amount > config().withdraw_daily_limit:
		return _fail(player_id, TranslationServer.translate("Heute kannst du noch %d Sachen entnehmen (Tageslimit).") % maxi(config().withdraw_daily_limit - taken_today, 0))
	if not state.inventory.add(item_id, amount):
		return _fail(player_id, TranslationServer.translate("Kein Platz im Rucksack."))
	department.storage[item_id] = int(department.storage[item_id]) - amount
	if department.storage[item_id] <= 0:
		department.storage.erase(item_id)
	department.withdrawals[account_id] = {"day": today, "count": taken_today + amount}
	_log(department, TranslationServer.translate("%s entnimmt %d %s.") % [_server.display_name_of(player_id), amount, item.display_name])
	_changed(department)
	return RequestResult.success()


func request_choose_plot(player_id: int, plot_id: String) -> RequestResult:
	var department: Department = _own_department(player_id)
	if department == null or not _can(player_id, department, "can_choose_plot"):
		return _fail(player_id, TranslationServer.translate("Den Materiallagerplatz wählt die Leitung."))
	if not config().plots.has(plot_id):
		return RequestResult.failure(TranslationServer.translate("Diesen Platz gibt es nicht."))
	if home_of(department) != null:
		return _fail(player_id, TranslationServer.translate("Euer Materiallagerplatz ist beim Pfadiheim."))
	var owner: Department = owner_of_plot(plot_id)
	if owner != null and owner != department:
		return _fail(player_id, TranslationServer.translate("Dieser Platz gehört schon der Abteilung %s.") % owner.name)
	for building: Node3D in _buildings_on(plot_id):
		if String(building.get_meta(&"owner", "")) != Permissions.department_owner(department.id):
			return _fail(player_id, TranslationServer.translate("Auf diesem Platz stehen noch Bauten einer anderen Abteilung."))
	department.plot_id = plot_id
	var text: String = TranslationServer.translate("Materiallagerplatz gewählt: %s.") % tr_plot(plot_id)
	_log(department, text)
	_chronicle(department, text, CHRONICLE_PLOT)
	_changed(department)
	return RequestResult.success()


## Das Pfadiheim einer Abteilung oder null.
func home_of(department: Department) -> HomePlot:
	return HomeService.plot_of(_server.get_tree(), Permissions.department_owner(department.id))


## Mit dem Pfadiheim zieht der Materiallagerplatz dorthin um: Der Platz auf der Abteilungswiese wird frei. Das Material
## liegt im Materiallager der Abteilung und kommt darum von selbst mit. Bauten auf der Wiese bleiben stehen, bis man sie abbaut.
## Gibt true zurück, wenn sich etwas geändert hat. Läuft beim Abstecken und im Server-Takt (für ältere Spielstände).
func move_storage_to_home(department: Department) -> bool:
	if department.plot_id.is_empty() or home_of(department) == null:
		return false
	var text: String = TranslationServer.translate("Der Materiallagerplatz ist jetzt beim Pfadiheim. %s ist wieder frei.") % tr_plot(department.plot_id)
	if not _buildings_on(department.plot_id).is_empty():
		text += " " + TranslationServer.translate("Baut dort eure alten Bauten ab, wenn ihr das Material braucht.")
	department.plot_id = ""
	_log(department, text)
	_chronicle(department, text, CHRONICLE_PLOT)
	life.tell(department, text)
	return true


# Was auf einem Platz der Abteilungswiese steht.
func _buildings_on(plot_id: String) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var container: Node = _server.get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	for zone: BuildZone in _server.get_tree().get_nodes_in_group(BuildZone.GROUP):
		if container == null or zone.plot_id != plot_id:
			continue
		for building: Node in container.get_children():
			if building is Node3D and not building.is_queued_for_deletion() and zone.contains_point((building as Node3D).global_position):
				result.append(building)
	return result


# --------------------------------------------------------------------------------------------
# Vereinskasse (Block E)
# --------------------------------------------------------------------------------------------

## Ein Mitglied zahlt eigene Batzen ein: bei der Vereinskiste, beim Materiallager oder am Pfadiheim.
func request_donate(player_id: int, amount: int) -> RequestResult:
	var department: Department = _own_department(player_id)
	var state: PlayerState = _server.get_state(player_id)
	if department == null:
		return RequestResult.failure(TranslationServer.translate("Du bist in keiner Abteilung."))
	if amount <= 0 or state.progression.batzen < amount:
		return _fail(player_id, TranslationServer.translate("So viele Batzen hast du nicht."))
	if not is_at_storage(player_id, department) and not _is_at_home(player_id, department):
		return _fail(player_id, TranslationServer.translate("Einzahlen kannst du bei der Vereinskiste oder am Pfadiheim."))
	state.progression.spend_batzen(amount)
	add_cash(department, amount, TranslationServer.translate("%s zahlt %d Batzen in die Vereinskasse ein.") % [_server.display_name_of(player_id), amount])
	return RequestResult.success()


func _is_at_home(player_id: int, department: Department) -> bool:
	var figure: Node3D = _server.get_player_node(player_id)
	var plot: HomePlot = HomePlot.at(_server.get_tree(), figure.global_position, GameData.home_config.build_reach) if figure != null else null
	return plot != null and plot.owner_text() == Permissions.department_owner(department.id)


## Batzen ausgeben, die der Aufrufer schon geprüft hat (HomeService).
func take_cash(department: Department, amount: int, text: String) -> void:
	department.cash -= amount
	_log(department, text)
	_changed(department)


## Batzen in die Vereinskasse legen (z. B. Überschuss aus dem Lagerbudget). Steht im Protokoll.
func add_cash(department: Department, amount: int, text: String) -> void:
	if department == null or amount <= 0:
		return
	department.cash += amount
	_log(department, text)
	_changed(department)


# --------------------------------------------------------------------------------------------
# Chronik (Block E): automatische Erinnerungen – Lager, Bauten, Meilensteine
# --------------------------------------------------------------------------------------------

## Ein Mitglied hat ein Lager abgeschlossen (CampService).
func record_camp(account_id: String, title: String, motto: String) -> void:
	var department: Department = of_account(account_id)
	if department == null:
		return
	var number: int = department.count("camps")
	_chronicle(department, TranslationServer.translate("Lager «%s» (%s) – geleitet von %s.") % [title, motto,
		department.member_name(account_id)], CHRONICLE_CAMP)
	if number in config().camp_milestones:
		_chronicle(department, TranslationServer.translate("Schon das %d. Lager der Abteilung!") % number, CHRONICLE_MILESTONE)
	_changed(department)


## Ein Bau der Abteilung ist fertig (ProjectService): mit allen, die mitgeholfen haben.
func record_building(department_id: String, building_name: String, helper_names: Array[String]) -> void:
	var department: Department = get_department(department_id)
	if department == null:
		return
	department.count("buildings")
	_chronicle(department, TranslationServer.translate("%s fertig gebaut – mit %s.") % [building_name,
		", ".join(helper_names)], CHRONICLE_BUILDING)
	_changed(department)


## Pfadiheim: Umzug, Ausbau oder ein fertiger Raum (HomeService) – steht in Protokoll und Chronik.
func record_home(department_id: String, text: String, member_name: String) -> void:
	var department: Department = get_department(department_id)
	if department == null:
		return
	_chronicle(department, text, CHRONICLE_BUILDING)
	_log(department, "%s (%s)" % [text, member_name])
	_changed(department)


func log_home_work(department: Department, text: String) -> void:
	_log(department, text)
	_changed(department)


## Material fürs Pfadiheim: positive Mengen einlagern, negative herausnehmen. Den Bedarf prüft HomeService.
func change_storage(department: Department, changes: Dictionary) -> void:
	department.storage = HomeService.changed_store(department.storage, changes)
	_changed(department)


func _chronicle(department: Department, text: String, kind: String) -> void:
	department.add_chronicle(now(), text, kind, config().chronicle_max_entries)


func owner_of_plot(plot_id: String) -> Department:
	for department: Department in _departments.values():
		if department.plot_id == plot_id:
			return department
	return null


func tr_plot(plot_id: String) -> String:
	return TranslationServer.translate(String(config().plots.get(plot_id, plot_id)))


# --------------------------------------------------------------------------------------------
# Leitungswahl
# --------------------------------------------------------------------------------------------

## Wahl starten, wenn die Abteilungsleitung inaktiv ist (oder fehlt).
func request_start_election(player_id: int) -> RequestResult:
	var department: Department = _own_department(player_id)
	if department == null:
		return RequestResult.failure(TranslationServer.translate("Du bist in keiner Abteilung."))
	var cfg: GuildConfig = config()
	var account_id: String = _account(player_id)
	var head: String = department.head()
	if not department.election.is_empty():
		return _fail(player_id, TranslationServer.translate("Es läuft schon eine Wahl."))
	if not head.is_empty() and department.is_active_member(head, now(), cfg.inactive_days):
		return _fail(player_id, TranslationServer.translate("Die Abteilungsleitung ist aktiv – eine Wahl ist nicht nötig."))
	var active_leaders: Array[String] = department.leaders().filter(func(leader: String) -> bool:
		return leader != head and department.is_active_member(leader, now(), cfg.inactive_days))
	var voters: Array[String] = []
	if not active_leaders.is_empty():
		if not account_id in active_leaders:
			return _fail(player_id, TranslationServer.translate("Die Wahl starten die aktiven Leitenden."))
		voters = active_leaders
	else:
		var joined: int = int(department.members[account_id].get("joined_at", now()))
		if now() - joined < cfg.election_min_membership_days * 86400:
			return _fail(player_id, TranslationServer.translate("Eine Wahl starten kann, wer seit %d Tagen dabei ist.") % cfg.election_min_membership_days)
		voters = department.active_members(now(), cfg.inactive_days)
	department.election = {"started_at": now(), "ends_at": now() + cfg.vote_days * 86400, "voters": voters,
		"votes": {}}
	_log(department, TranslationServer.translate("%s hat eine Leitungswahl gestartet (%d Tage).") % [department.member_name(account_id), cfg.vote_days])
	_changed(department)
	return RequestResult.success()


func request_vote(player_id: int, candidate: String) -> RequestResult:
	var department: Department = _own_department(player_id)
	if department == null or department.election.is_empty():
		return RequestResult.failure(TranslationServer.translate("Es läuft keine Wahl."))
	var account_id: String = _account(player_id)
	if not account_id in department.election.get("voters", []):
		return _fail(player_id, TranslationServer.translate("Bei dieser Wahl stimmen die aktiven Leitenden ab."))
	if not department.is_active_member(candidate, now(), config().inactive_days):
		return _fail(player_id, TranslationServer.translate("Wählbar sind aktive Mitglieder."))
	department.election["votes"][account_id] = candidate
	_apply_rules(department)
	_changed(department)
	return RequestResult.success()


# --------------------------------------------------------------------------------------------
# Hilfen
# --------------------------------------------------------------------------------------------

func _account(player_id: int) -> String:
	var state: PlayerState = _server.get_state(player_id)
	return state.account_id if state != null else ""


func _own_department(player_id: int) -> Department:
	var account_id: String = _account(player_id)
	return of_account(account_id) if not account_id.is_empty() else null


func _can(player_id: int, department: Department, permission: String) -> bool:
	var role: RoleData = GameData.get_role(department.role_of(_account(player_id)))
	return role != null and bool(role.get(permission))


func _fail(player_id: int, text: String) -> RequestResult:
	return _server._fail(player_id, text)


func _log(department: Department, text: String) -> void:
	department.add_log(now(), text, config().log_max_entries)


func _changed(department: Department) -> void:
	department.version += 1
	changed.emit(department.id)
