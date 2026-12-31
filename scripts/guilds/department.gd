# Eine Spielerabteilung (Konzept 5): Name, Logo, Krawattenfarben, Mitglieder mit Rollen, Materiallager,
# Lagerplatz, Protokoll und Chronik. Gehört dem Server (DepartmentRegistry); Clients bekommen eine Kopie.
# Gespeichert als departments/<id>.json (Persistenzmodell). Jede Änderung erhöht «version».
class_name Department
extends RefCounted

const ROLE_LEADER: String = "abteilungsleitung"
const ROLE_MEMBER: String = "mitglied"

var id: String = ""
var name: String = ""
var description: String = ""
## {shape, pattern, symbol, colors: [3 × Farbindex]}
var logo: Dictionary = {"shape": 0, "pattern": 0, "symbol": 0, "colors": [0, 1, 2]}
## Fahne auf dem Lagerplatz: 2 Farbindizes aus LogoParts.colors (Name von früher, als sie auch für die Krawatte galten)
var tie_colors: Array = [0, 1]
## Höchstens zwei Krawattenmuster (TiePattern): «members» für alle, «leaders» für Leitende. Leer = Leitende tragen dieselbe.
var ties: Dictionary = {"members": {}, "leaders": {}}
var focus: String = ""
## Offen (direkt beitreten) oder auf Anfrage
var open: bool = true
var founded_at: int = 0
var founder_name: String = ""
## Konto-ID → {name, role, joined_at, last_seen}
var members: Dictionary = {}
## Konto-ID → {name, asked_at}
var join_requests: Dictionary = {}
## Gegenstand-ID → Menge
var storage: Dictionary = {}
## Konto-ID → {day, count} (Entnahmen heute)
var withdrawals: Dictionary = {}
## Gewählter Platz auf dem Abteilungsgelände (leer = noch keiner)
var plot_id: String = ""
## Laufende Leitungswahl: {started_at, ends_at, voters: [Konto-IDs], votes: {Wähler: Kandidat}} oder leer
var election: Dictionary = {}
## Für alle Mitglieder sichtbar: [{time, text}]
var log: Array = []
## Erinnerungen: [{time, text, kind}] (Gründung, Lager, Bauten, Meilensteine …), automatisch geschrieben
var chronicle: Array = []
## Zähler für die Chronik: {camps, buildings}
var stats: Dictionary = {}
## Vereinskasse in Batzen (Überschuss aus dem Lagerbudget, Ziele der Kleingruppen). Ausgeben: DepartmentLife.
var cash: int = 0
## Kleingruppen (DepartmentLife): ID → {name, term, symbol, color, lead, members, goal, chest, weekday, book}
var subgroups: Dictionary = {}
## Termine: [{id, title, at, by, by_name, proposed, going, reminded}] (at: echte Zeit, Unix-Sekunden)
var events: Array = []
## Abstimmungen: [{id, kind, topic, options, voters, votes, by, ends_at, result, data}] (result −1 = läuft noch)
var polls: Array = []
## Wartet auf eine zweite Zustimmung: [{id, kind, by, by_name, at, text, data}]
var consents: Array = []
## Von der Abteilung beschlossene Bauten, die jedes Mitglied beginnen darf: Bauplan-ID → Anzahl
var approved_builds: Dictionary = {}
## Konto-ID → {week, amount}: Ausgaben ohne zweite Zustimmung
var spent: Dictionary = {}
## Wann Mitglieder entfernt wurden (für das Vier-Augen-Prinzip)
var removals: Array = []
## Aufgelöst: niemand ist mehr dabei, der Name ist frei. Die Datei bleibt liegen.
var dissolved: bool = false
## Seit wann niemand mehr Mitglied ist (Unix-Sekunden, 0 = es gibt Mitglieder). Nach «empty_delete_days» wird die Abteilung gelöscht.
var empty_since: int = 0
var version: int = 0
## Was die Mitglieder zusammen entdeckt haben. Nicht in to_dict: Gespeichert und verschickt wird es getrennt (SaveSession, ExplorationService).
var explored: ExploredMap = ExploredMap.new()


func has_member(account_id: String) -> bool:
	return members.has(account_id)


func role_of(account_id: String) -> String:
	return String(members.get(account_id, {}).get("role", ""))


func member_name(account_id: String) -> String:
	return String(members.get(account_id, {}).get("name", "?"))


## Aktiv = in den letzten «days» Tagen eingeloggt.
func is_active_member(account_id: String, now: int, days: int) -> bool:
	return has_member(account_id) and now - int(members[account_id].get("last_seen", 0)) <= days * 86400


func active_members(now: int, days: int) -> Array[String]:
	var result: Array[String] = []
	for account_id: String in members:
		if is_active_member(account_id, now, days):
			result.append(account_id)
	return result


func leaders() -> Array[String]:
	var result: Array[String] = []
	for account_id: String in members:
		var role: RoleData = GameData.get_role(role_of(account_id))
		if role != null and role.is_leader:
			result.append(account_id)
	return result


## Krawattenmuster dieses Mitglieds.
func tie_of(account_id: String) -> Dictionary:
	var role: RoleData = GameData.get_role(role_of(account_id))
	if role != null and role.is_leader and not (ties["leaders"] as Dictionary).is_empty():
		return ties["leaders"]
	return ties["members"]


## Muster aus den zwei Farben der Fahne: So sehen die Krawatten von Abteilungen aus, die noch keine gestaltet haben.
static func ties_from_colors(colors: Array) -> Dictionary:
	var pattern: Dictionary = TiePattern.plain(GameData.logo_parts.color_at(colors[0]))
	pattern["stripes"].append({"color": GameData.logo_parts.color_at(colors[1]).to_html(false), "width": 2})
	return {"members": pattern, "leaders": {}}


## Prüft beide Muster von aussen. Ergibt {} wenn etwas nicht stimmt.
static func checked_ties(data: Variant) -> Dictionary:
	if not data is Dictionary:
		return {}
	var members: Dictionary = TiePattern.checked((data as Dictionary).get("members"))
	var wanted: Variant = (data as Dictionary).get("leaders", {})
	var leaders: Dictionary = TiePattern.checked(wanted)
	if members.is_empty() or (leaders.is_empty() and wanted != {}):
		return {}
	return {"members": members, "leaders": leaders}


func head() -> String:
	for account_id: String in members:
		if role_of(account_id) == ROLE_LEADER:
			return account_id
	return ""


## Ruhend: alle Mitglieder länger als «dormant_days» weg (oder niemand mehr dabei).
func is_dormant(now: int, dormant_days: int) -> bool:
	return active_members(now, dormant_days).is_empty()


## ID der Kleingruppe eines Mitglieds oder "".
func subgroup_of(account_id: String) -> String:
	for subgroup_id: String in subgroups:
		if account_id in subgroups[subgroup_id]["members"]:
			return subgroup_id
	return ""


## Eintrag in die Chronik (kind: siehe DepartmentRegistry.CHRONICLE_…).
func add_chronicle(now: int, text: String, kind: String, max_entries: int) -> void:
	chronicle.append({"time": now, "text": text, "kind": kind})
	while chronicle.size() > max_entries:
		chronicle.pop_front()


func count(stat: String) -> int:
	stats[stat] = int(stats.get(stat, 0)) + 1
	return int(stats[stat])


func add_log(now: int, text: String, max_entries: int) -> void:
	log.append({"time": now, "text": text})
	while log.size() > max_entries:
		log.pop_front()


func to_dict() -> Dictionary:
	return {"id": id, "name": name, "description": description, "logo": logo.duplicate(true),
		"tie_colors": tie_colors.duplicate(), "ties": ties.duplicate(true), "focus": focus, "open": open, "founded_at": founded_at,
		"founder_name": founder_name, "members": members.duplicate(true), "join_requests": join_requests.duplicate(true),
		"storage": storage.duplicate(), "withdrawals": withdrawals.duplicate(true), "plot_id": plot_id,
		"election": election.duplicate(true), "log": log.duplicate(true), "chronicle": chronicle.duplicate(true),
		"cash": cash, "stats": stats.duplicate(), "version": version, "subgroups": subgroups.duplicate(true),
		"events": events.duplicate(true), "polls": polls.duplicate(true), "consents": consents.duplicate(true),
		"approved_builds": approved_builds.duplicate(), "spent": spent.duplicate(true), "removals": removals.duplicate(),
		"dissolved": dissolved, "empty_since": empty_since}


static func from_dict(data: Dictionary) -> Department:
	var department := Department.new()
	department.id = String(data.get("id", ""))
	department.name = String(data.get("name", ""))
	department.description = String(data.get("description", ""))
	department.logo = data.get("logo", department.logo)
	department.tie_colors = data.get("tie_colors", department.tie_colors)
	department.ties = checked_ties(data.get("ties"))
	if department.ties.is_empty():
		department.ties = ties_from_colors(department.tie_colors)
	department.focus = String(data.get("focus", ""))
	department.open = bool(data.get("open", true))
	department.founded_at = int(data.get("founded_at", 0))
	department.founder_name = String(data.get("founder_name", ""))
	department.members = data.get("members", {})
	department.join_requests = data.get("join_requests", {})
	for item_id: String in data.get("storage", {}):
		department.storage[item_id] = int(data["storage"][item_id])
	department.withdrawals = data.get("withdrawals", {})
	department.plot_id = String(data.get("plot_id", ""))
	department.election = data.get("election", {})
	department.log = data.get("log", [])
	department.chronicle = data.get("chronicle", [])
	department.cash = int(data.get("cash", 0))
	for stat: String in data.get("stats", {}):
		department.stats[stat] = int(data["stats"][stat])
	department.subgroups = data.get("subgroups", {})
	department.events = data.get("events", [])
	department.polls = data.get("polls", [])
	department.consents = data.get("consents", [])
	department.approved_builds = data.get("approved_builds", {})
	department.spent = data.get("spent", {})
	department.removals = data.get("removals", [])
	department.dissolved = bool(data.get("dissolved", false))
	department.empty_since = int(data.get("empty_since", 0))
	department.version = int(data.get("version", 0))
	return department
