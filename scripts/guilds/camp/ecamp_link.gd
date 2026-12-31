# Verbindung Spielserver ↔ Lagerplaner (eCamp-Fork) – Block E, Entscheidung E-036. Erreichbar als
# Server.ecamp. Nur der Spielserver spricht mit eCamp, und zwar nur über die Spiel-Brücke.
#
#   ┌────────────┐ ENet ┌─────────────────────────────┐ HTTP, 127.0.0.1 ┌─────────────┐ Docker-Netz ┌───────┐
#   │ Godot-     │─────►│ Spielserver                 │────────────────►│ camp-bridge │────────────►│ eCamp │
#   │ Client     │      │ CampService → EcampLink     │  mit Schlüssel  │ (schneller  │             │ + DB  │
#   └────────────┘      │   EcampStack (Docker)       │                 │  Zugang)    │             └───────┘
#                       │   EcampClient (HTTP)        │                 └─────────────┘
#                       └─────────────────────────────┘
#
# Läuft der Spielserver selbst in Docker (NAS, server/nas/), startet er nichts: Die Brücke ist dann ein Nachbar im selben
# Docker-Netz, ihre Adresse und ihr Schlüssel stehen in Umgebungsvariablen (BRIDGE_URL_VARIABLE).
#
# Was der Lagerplaner im Spiel tut (spielerisch, nicht jede eCamp-Funktion):
#   - refresh_offers: Lager, die ein Spieler im Lagerplaner hat, werden an der Tafel als Vorlagen angeboten
#   - save_plan:      die Planung im Spiel wird als eCamp-Lager gespeichert (Programm, Kategorien, Material)
# Ist eCamp nicht da (kein Docker, Solo-Spiel), geht alles mit den Lagervorlagen weiter – nichts bricht ab.
class_name EcampLink
extends Node

enum Status { OFF, STARTING, READY, FAILED }

## Der Lagerplaner ist bereit, gestartet oder ausgefallen.
signal status_changed(status: Status)

const CONFIG_PATH: String = "res://data/balancing/ecamp.tres"
## Kommandozeile: Lagerplaner erzwingen bzw. abschalten (z. B. «-- --solo --ecamp»).
const FLAG_ON: String = "--ecamp"
const FLAG_OFF: String = "--no-ecamp"
## Umgebungsvariablen: Die Brücke läuft schon und gehört nicht diesem Programm (server/nas/docker-compose.yml).
const BRIDGE_URL_VARIABLE: String = "SCOUTGAME_BRIDGE_URL"
const BRIDGE_KEY_VARIABLE: String = "SCOUTGAME_BRIDGE_KEY"

var config: EcampConfig
var status: Status = Status.OFF
## Grund für FAILED (für Meldungen an Spieler und im Serverprotokoll).
var status_text: String = ""
var client: EcampClient
var stack: EcampStack
# Spieler-IDs, für die gerade ein Speichern läuft (nicht doppelt starten).
var _saving: Dictionary = {}


func _ready() -> void:
	config = load(CONFIG_PATH) as EcampConfig
	assert(config != null, "EcampLink: %s fehlt." % CONFIG_PATH)
	client = EcampClient.new()
	client.name = "EcampClient"
	add_child(client)
	stack = EcampStack.new()
	stack.name = "EcampStack"
	stack.setup(config)
	add_child(stack)


func is_ready() -> bool:
	return status == Status.READY


## Beim Spielstart (scripts/main/main.gd): je nach Spielart und Kommandozeile die Dienste starten.
func autostart(mode: Network.Mode, arguments: PackedStringArray) -> void:
	if FLAG_OFF in arguments or status != Status.OFF:
		return
	var wanted: bool = FLAG_ON in arguments
	match mode:
		Network.Mode.SOLO:
			wanted = wanted or config.autostart_solo
		Network.Mode.HOST:
			wanted = wanted or config.autostart_host
		Network.Mode.DEDICATED:
			wanted = wanted or config.autostart_dedicated
		_:
			wanted = false  # ein Client startet nie Dienste
	if wanted:
		start()


## Dienste starten (falls nötig) und warten, bis die Brücke antwortet.
func start() -> void:
	if status == Status.STARTING or status == Status.READY:
		return
	var outside_url: String = OS.get_environment(BRIDGE_URL_VARIABLE)
	if not outside_url.is_empty():
		_wait_for_outside_bridge(outside_url, OS.get_environment(BRIDGE_KEY_VARIABLE))
		return
	_set_status(Status.STARTING, "")
	var env: Dictionary = stack.ensure_env()
	if env.is_empty() or String(env.get("BRIDGE_KEY", "")).is_empty():
		_set_status(Status.FAILED, "server/.env fehlt oder ist unvollständig.")
		return
	client.setup("http://%s:%s" % [config.bridge_host, env.get("BRIDGE_PORT", "3180")], env["BRIDGE_KEY"], config)
	if await client.health():
		_set_status(Status.READY, "")  # läuft schon (z. B. vom letzten Serverstart)
		return
	print("Lagerplaner: starte Docker-Dienste (eCamp + Brücke) …")
	stack.compose_up()
	var result: Array = await stack.finished
	if not result[0]:
		_set_status(Status.FAILED, "Docker-Dienste starten nicht: %s" % result[1])
		return
	var deadline: float = Time.get_ticks_msec() / 1000.0 + config.start_timeout_seconds
	while Time.get_ticks_msec() / 1000.0 < deadline:
		if await client.health():
			_set_status(Status.READY, "")
			return
		await get_tree().create_timer(config.health_interval_seconds).timeout
	_set_status(Status.FAILED, "eCamp antwortet nach %d s nicht." % config.start_timeout_seconds)


# Die Brücke startet jemand anderes. Auf einem NAS richtet eCamp beim ersten Mal minutenlang seine Datenbank ein, und es kann später
# als das Spiel starten. Darum hört das Warten nie auf; nach start_timeout_seconds steht nur einmal eine Meldung im Protokoll.
func _wait_for_outside_bridge(url: String, key: String) -> void:
	_set_status(Status.STARTING, "")
	client.setup(url, key, config)
	print("Lagerplaner: warte auf eCamp (%s) …" % url)
	var deadline: float = Time.get_ticks_msec() / 1000.0 + config.start_timeout_seconds
	while not await client.health():
		if status == Status.STARTING and Time.get_ticks_msec() / 1000.0 > deadline:
			_set_status(Status.FAILED, "eCamp antwortet nach %d s noch nicht, ich versuche es weiter." % config.start_timeout_seconds)
		await get_tree().create_timer(config.health_interval_seconds).timeout
	_set_status(Status.READY, "")


func _set_status(new_status: Status, text: String) -> void:
	status = new_status
	status_text = text
	match new_status:
		Status.READY:
			print("Lagerplaner: eCamp ist bereit.")
		Status.FAILED:
			push_warning("Lagerplaner: %s Es geht mit den Lagervorlagen weiter." % text)
	status_changed.emit(new_status)


# --------------------------------------------------------------------------------------------
# Für Spieler (aufgerufen von CampService; laufen asynchron, Ergebnis landet im CampState)
# --------------------------------------------------------------------------------------------

## Die Lager eines Spielers aus dem Lagerplaner holen und an der Tafel anbieten.
func refresh_offers(player_id: int) -> void:
	var state: PlayerState = Server.get_state(player_id)
	if state == null:
		return
	if not is_ready():
		state.camp.set_ecamp_view(false, [])
		return
	var account: Dictionary = await client.account(state.account_id, Server.display_name_of(player_id))
	if account.is_empty():
		state = _still(player_id)
		if state != null:
			state.camp.set_ecamp_view(false, [])
		return
	var offers: Array[Dictionary] = []
	for camp: Dictionary in await client.list_camps(account["user"]):
		if offers.size() >= config.max_offers:
			break
		var snapshot: Dictionary = await client.snapshot(String(camp.get("id", "")))
		if snapshot.is_empty() or (config.hide_prototypes and snapshot["camp"].get("isPrototype", false)):
			continue
		var template: Dictionary = CampMapper.snapshot_to_template(snapshot, GameData.camp_rules, config)
		if not (template["activities"] as Array).is_empty():
			offers.append(template)
	state = _still(player_id)
	if state != null:
		state.camp.set_ecamp_view(true, offers)


## Die aktuelle Planung eines Spielers als eCamp-Lager speichern (oder ein früher gespeichertes
## Lager derselben Vorlage aktualisieren).
func save_plan(player_id: int) -> void:
	var state: PlayerState = Server.get_state(player_id)
	if state == null or _saving.has(player_id):
		return
	if not is_ready():
		Server._notify(player_id, "Der Lagerplaner ist gerade nicht erreichbar – gespielt wird mit der Vorlage.")
		return
	var template: CampTemplate = state.camp.template()
	if template == null or state.camp.program.is_empty():
		return
	_saving[player_id] = true
	var plan: Dictionary = build_plan(template, state.camp.sorted_program())
	var account: Dictionary = await client.account(state.account_id, Server.display_name_of(player_id))
	var result: Dictionary = {"ok": false, "error": "Anmeldung im Lagerplaner fehlgeschlagen."}
	if not account.is_empty():
		var existing: Dictionary = {}
		if not state.camp.ecamp_camp_id.is_empty() and state.camp.ecamp_template_id == template.id:
			existing = await client.snapshot(state.camp.ecamp_camp_id)
		result = await client.write_camp(account["token"], plan, GameData.camp_rules, existing)
	_saving.erase(player_id)
	state = _still(player_id)
	if state == null:
		return
	if result["ok"]:
		state.camp.set_ecamp_camp(String(result["camp_id"]), template.id)
		Server._notify(player_id, "Im Lagerplaner (eCamp) gespeichert.")
	else:
		Server._notify(player_id, "Speichern im Lagerplaner fehlgeschlagen: %s" % result["error"])


## Planung → Bausteine für EcampClient.write_camp (nur geplante Blöcke und ihr Material).
func build_plan(template: CampTemplate, program: Array[Dictionary]) -> Dictionary:
	var used_categories: Dictionary = {}
	var blocks: Array = []
	for block: Dictionary in program:
		var activity: Dictionary = template.get_activity(block["activity"])
		if activity.is_empty():
			continue
		used_categories[activity["category"]] = true
		blocks.append({"title": activity["title"], "location": template.location, "category": activity["category"],
			"day": block["day"], "slot": block["slot"], "material": template.material_for([block])})
	var categories: Array = []
	for short: String in used_categories:
		categories.append({"short": short, "name": template.categories.get(short, short),
			"color": GameData.camp_mapping.color_for(short)})
	return {"camp": CampMapper.camp_payload(template.title, template.motto, template.location, template.days, config),
		"days": template.days, "categories": categories, "blocks": blocks}


# Zustand nach einer Wartezeit: Der Spieler kann inzwischen gegangen sein.
func _still(player_id: int) -> PlayerState:
	return Server.get_state(player_id)


func _exit_tree() -> void:
	if config != null and config.stop_on_exit and stack != null and stack.started_by_us:
		stack.compose_stop()
