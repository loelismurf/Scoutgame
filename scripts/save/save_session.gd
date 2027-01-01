# Speichern und Laden des Spielstands (Persistenzmodell, documentation/architecture/persistenz.md).
# Läuft auf dem Server – im Solo-Spiel also im selben Programm. Hängt in scenes/main/main.tscn.
#
# Ablauf:
#   Start    → letzten Stand laden, Journal danach erneut anwenden, gleich wieder speichern.
#   Spielen  → jede Änderung an Rucksack, Quests oder Gebäuden wird SOFORT als Journal-Buchung
#              (mit Transaktions-ID) geschrieben – am Ende des Bildes, auch wenn mehrere Signale kommen.
#   Alle 60 s und beim Beenden → ganzer Stand (inkl. Position, Sammelpunkte), Journal ins Archiv.
#
# Höchstens verloren gehen bei einem Absturz: Position, Nachwachszeiten und auf der Karte Entdecktes der letzten 60 Sekunden.
#
# Das Speichern alle 60 s schreibt in einem eigenen Thread, sonst steht das Bild 10 bis 30 ms still (E-123). Gesammelt wird der Stand
# vorher, in einem Zug. Solange der Thread schreibt, gehören ihm die Dateien: Buchungen warten so lange (flush_journal), und wer selbst
# lesen oder schreiben will, ruft zuerst finish_saving().
#
# Mitspieler: Konten stehen in accounts.json (AccountBook), der Stand jeder Person in players/. Wer sich anmeldet, sieht im Startmenü
# sein Profil, ohne in der Welt zu sein (read_profile, choose_look). PlayerSync ruft load_player beim Kommen und
# save_player beim Gehen auf; alle 60 s werden alle Anwesenden gespeichert. Nach einem Absturz bekommen beim
# nächsten Start auch die Dateien der Mitspieler ihre Buchungen aus dem Journal (_save_absent_players).
#
# Beschädigte Dateien: SaveStore liefert die neuste heile Kopie, hier kommen die Buchungen seither dazu
# (_entries_for). Fehlt von Welt oder Konten jede Kopie, wird nichts gespeichert und niemand hereingelassen.
class_name SaveSession
extends Node

const DEFAULT_ROOT: String = "user://server_data"
## Hier speichert die Server-exe, wenn niemand etwas anderes sagt (auf Windows in %APPDATA%). Gleich wie in server/run_server.ps1.
const SERVER_FOLDER: String = "Scoutgame Server"
const CONFIG_PATH: String = "res://data/balancing/save.tres"
const SAVE_DIR_FLAG: String = "--save-dir="
const ACCOUNTS_FILE: String = "accounts.json"
const MODERATION_FILE: String = "moderation.json"
const CHAT_LOG_DIR: String = "chat"

## Für Tests: anderer Speicherordner (leer = Standard).
static var root_override: String = ""
## Für Tests, die nichts mit Speichern zu tun haben: ganz ausschalten.
static var enabled: bool = true

## Die lokale Spielerfigur (Position wird gespeichert).
@export var player: Player

## Konten der Mitspieler.
var accounts: AccountBook = AccountBook.new()

# Land eines neuen Abenteuers, gewürfelt beim ersten Fragen danach (land_of_save) und beim Laden übernommen.
static var _new_land: LandKey = null

var _store: SaveStore = null
var _config: SaveConfig
var _local_account_id: String = ""
# Ausweis des Servers, erst angelegt, wenn er gebraucht wird (nie im Solo-Spiel).
var _identity: ServerIdentity = null
# Zweite Kopie auf einem anderen Gerät, null = nicht gewünscht.
var _mirror: BackupMirror = null
# Einladungscode. null im Solo-Spiel: Dort kann niemand beitreten.
var _access: ServerAccess = null
# Konten, deren Spielstand von einer neueren Version stammt – werden nicht überschrieben.
var _blocked_accounts: Dictionary = {}
# Transaktions-ID der letzten Buchung, die im Speicher angewendet ist.
var _last_transaction_id: String = ""
# Änderungen, die am Ende des Bildes als EINE Buchung ins Journal gehen.
var _dirty_players: Dictionary = {}
var _pending_buildings: Array[Dictionary] = []
var _pending_removed: Array[String] = []
var _dirty_departments: Dictionary = {}
# In dieser Sitzung gelöschte Abteilungen (ID → true): Ihre Dateien verschwinden beim nächsten vollen Speichern.
var _deleted_departments: Dictionary = {}
var _dirty_horses: Dictionary[String, bool] = {}
var _changed_buildings: Dictionary = {}
var _flush_queued: bool = false
# Schreibt gerade den ganzen Stand (null = nicht).
var _writer: Thread = null
var _restoring: bool = false
# Gesperrt, wenn der Stand von einer neueren Spielversion stammt (sonst ginge er verloren).
var _saving_blocked: bool = false
# Falsch, wenn Buchungen von Mitspielern noch nicht in ihren Dateien stehen – dann bleibt das Journal liegen.
var _journal_applied: bool = true
var _autosave_timer: Timer


func _ready() -> void:
	# Gespeichert wird nur dort, wo entschieden wird. Ein Client hat keinen eigenen Spielstand
	# (sonst würde er den Solo-Spielstand auf diesem Rechner überschreiben).
	Network.ensure_started()
	if not enabled or not Network.is_server():
		return
	_config = load(CONFIG_PATH) as SaveConfig
	assert(_config != null, "SaveSession: %s fehlt." % CONFIG_PATH)
	_store = SaveStore.new(choose_root())
	var mirror_target: String = BackupMirror.wanted_target(OS.get_cmdline_user_args())
	load_game()
	if not mirror_target.is_empty() and not _saving_blocked:
		_mirror = BackupMirror.new(_store, mirror_target, _config.mirror_minutes, _config.backup_days)
		_mirror.start()
	Server.inventory_changed.connect(_on_player_changed)
	Server.quests_changed.connect(_on_player_changed)
	Server.progression_changed.connect(_on_player_changed)
	Server.needs_changed.connect(_on_player_changed)
	Server.building_spawned.connect(_on_building_spawned)
	Server.building_removed.connect(_on_building_removed)
	Server.department_changed.connect(_on_department_changed)
	Server.departments.deleted.connect(_on_department_deleted)
	Server.building_changed.connect(_on_building_changed)
	Server.horses.record_changed.connect(_on_horse_changed)
	Server.chat.safety_changed.connect(_on_player_changed)
	Server.chat.logged.connect(_on_chat_logged)
	Server.chat.reported.connect(_on_chat_reported)
	Server.chat.moderation_changed.connect(_on_moderation_changed)
	_prune_chat_logs()
	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = maxf(_config.autosave_seconds, 1.0)
	_autosave_timer.timeout.connect(save_in_background)
	add_child(_autosave_timer)
	_autosave_timer.start()


func _exit_tree() -> void:
	if Network.desk.save_session == self:
		Network.desk.save_session = null
	# SaveSession ist das letzte Kind der Hauptszene und verlässt den Baum zuerst –
	# Figur und Welt sind hier noch vorhanden.
	if _store != null:
		finish_saving()  # auch wenn nichts mehr gespeichert werden darf: Der Thread muss fertig sein
		save_game()
		if _mirror != null:  # den letzten Stand auch noch aufs andere Gerät
			_mirror.finish()
			_mirror.start()
			_mirror.finish()
		_store.clear_running()


func get_root() -> String:
	return _store.root if _store != null else ""


func get_local_account_id() -> String:
	return _local_account_id


## Darf jemand beitreten? Nicht, wenn nichts gespeichert wird: Was er hier erlebt, wäre nachher weg.
func accepts_players() -> bool:
	return not _saving_blocked


## Für den Absturz-Test: ab jetzt nichts mehr speichern (wie ein abgestürztes Spiel).
func simulate_crash() -> void:
	finish_saving()
	_store = null
	if _autosave_timer != null:
		_autosave_timer.stop()


# --------------------------------------------------------------------------------------------
# Laden
# --------------------------------------------------------------------------------------------

func load_game() -> void:
	_restoring = true
	var world_raw: Dictionary = _store.read_json("world.json")
	var game_world: GameWorld = GameWorld.of(self)
	if game_world != null:
		game_world.set_land(_land_in(world_raw, game_world.streamer.world_data.wildland))
	_new_land = null
	if SaveMigrations.is_too_new(world_raw):
		_block_too_new()
		_restoring = false
		return
	var accounts_raw: Dictionary = _store.read_json(ACCOUNTS_FILE)
	var identity_raw: Dictionary = _store.read_json(ServerIdentity.FILE)
	if _store.lost.has("world.json") or _store.lost.has(ACCOUNTS_FILE) or _store.lost.has(ServerIdentity.FILE):
		_block_damaged()
		_restoring = false
		return
	var world: Dictionary = SaveMigrations.migrate(world_raw)
	_local_account_id = String(world.get("local_player_id", ""))
	if _local_account_id.is_empty():
		_local_account_id = Uuid.v4()  # erster Start: neue Spieler-ID (vom Server erzeugt)

	accounts.load_from_dict(accounts_raw)
	accounts.changed.connect(_on_accounts_changed)
	var accounts_changed: bool = _store.recovered.has(ACCOUNTS_FILE)
	for entry: Dictionary in _entries_for(ACCOUNTS_FILE, accounts_raw):
		accounts_changed = accounts.apply(entry) or accounts_changed
	var player_data: Dictionary = _read_player(_local_account_id)
	if player_data.get("too_new", false):
		_block_too_new()
		_restoring = false
		return
	if player_data.get("lost", false):
		_block_damaged()
		_restoring = false
		return

	var journal: Array[Dictionary] = _store.read_journal()
	var buildings: Dictionary = {}  # object_id → Daten
	_merge_buildings(buildings, world.get("buildings", []))
	var departments: Dictionary = {}
	var explored_by_clubs: Dictionary = {}
	for file_path: String in _store.list_json("departments"):
		var department_data: Dictionary = _store.read_json(file_path)
		var department_id: String = file_path.get_file().get_basename()
		if _store.recovered.has(file_path) or _store.lost.has(file_path):
			for entry: Dictionary in _entries_for(file_path, department_data):
				var newer: Variant = (entry.get("departments", {}) as Dictionary).get(department_id)
				if newer is Dictionary:
					department_data = newer
		explored_by_clubs[department_id] = department_data.get("explored")
		if department_data.has("id"):
			departments[department_data["id"]] = department_data
	var horses: Dictionary = {}  # Pferde-ID → Daten
	for horse: Dictionary in world.get("horses", []):
		horses[horse.get("id", "")] = horse
	for entry: Dictionary in _entries_for("world.json", world):
		for horse_id: String in entry.get("horses", {}):
			if entry["horses"][horse_id] == null:
				horses.erase(horse_id)  # verkauft oder zurückgegeben
			else:
				horses[horse_id] = entry["horses"][horse_id]
		departments.merge(entry.get("departments", {}), true)
		_merge_buildings(buildings, entry.get("buildings_added", []))
		_merge_buildings(buildings, entry.get("buildings_changed", []))  # neuer Stand ersetzt den alten
		for object_id: Variant in entry.get("buildings_removed", []):
			buildings.erase(object_id)
	for department_id: String in departments.keys():
		if departments[department_id] == null:  # gelöscht, und danach nicht mehr voll gespeichert
			departments.erase(department_id)
			_deleted_departments[department_id] = true
	if not journal.is_empty():
		_last_transaction_id = String(journal.back()["tx"])
	else:
		_last_transaction_id = String(world.get("last_transaction_id", ""))

	Server.chat.restore_moderation(_store.read_json(MODERATION_FILE).get("accounts", {}))
	Server.departments.clear()
	for department_data: Dictionary in departments.values():
		Server.departments.restore(department_data)
		var department: Department = Server.departments.get_department(department_data["id"])
		if department != null:  # steht nur in der Datei, nicht im Journal
			department.explored.load_from_dict(explored_by_clubs.get(department.id))
	Server.horses.clear()
	for horse: Dictionary in horses.values():
		Server.horses.restore(horse)
	Server.restore_player(Server.LOCAL_PLAYER_ID, _local_account_id, player_data.get("state", {}))
	_restore_explored(Server.LOCAL_PLAYER_ID, player_data)
	for building: Dictionary in buildings.values():
		Server.restore_building(building)
	_restore_gather_points(world.get("gather_points", {}))
	if Server.harvest_field() != null:
		Server.harvest_field().restore(world.get("harvested", {}))
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock != null and world.has("clock_minutes"):
		clock.total_minutes = float(world["clock_minutes"])
	if player != null and player_data.has("position"):
		player.restore_at(player_data["position"], player_data["rotation_y"])
	elif player != null and arrival_point() != null:
		player.restore_transform(arrival_point().global_position, arrival_point().global_rotation.y)  # neues Abenteuer
	_restoring = false
	_report_recovered()
	if game_world != null and not world_raw.is_empty() and (not _has_land_book(world_raw) or _store.recovered.has("world.json")):
		_fill_land_book(game_world)
	_journal_applied = _save_absent_players(journal)
	if accounts_changed:
		_journal_applied = _write_accounts() and _journal_applied
	_identity = ServerIdentity.from_dict(identity_raw) if not identity_raw.is_empty() else null
	if _identity != null and _store.recovered.has(ServerIdentity.FILE):
		_store.write_json(ServerIdentity.FILE, _identity.to_dict())
	if Network.is_online():
		get_identity()  # jetzt schon: Das Erzeugen dauert einen Moment und soll niemanden beim Spielen stören
		open_access(OS.get_cmdline_user_args())
		Network.desk.save_session = self  # ab jetzt kann man sich anmelden
	if _store.recovered.has(MODERATION_FILE):
		_on_moderation_changed()
	# Wiederhergestellten Stand gleich speichern und das abgearbeitete Journal archivieren.
	save_game()


## Welches Land zum Spielstand auf diesem Gerät gehört. Ein neues Abenteuer bekommt ein eigenes, noch nie gesehenes; Spielstände von
## vor E-126 behalten das alte. Die Welt fragt beim Aufbauen danach; wer beitritt, bekommt es später vom Server.
static func land_of_save(wildland: WildlandData) -> LandKey:
	if not Network.is_server():
		return LandKey.new()
	if not enabled:
		var land := LandKey.new()
		land.renew_book(wildland)
		return land
	if not has_saved_game():
		return _land_in({}, wildland)
	var json := JSON.new()  # meldet Fehler nicht selbst: Ist die Datei beschädigt, findet load_game eine heile Kopie
	json.parse(FileAccess.get_file_as_string(choose_root().path_join("world.json")))
	return _land_in(json.data if json.data is Dictionary else {"land": {}}, wildland)


static func _land_in(world: Dictionary, wildland: WildlandData) -> LandKey:
	var land: LandKey = LandKey.first()
	if world.has("land"):
		land = LandKey.from_dict(world["land"])
	elif world.is_empty():
		if _new_land == null:  # Tests (eigener Ordner) brauchen immer dasselbe Land
			_new_land = LandKey.random() if root_override.is_empty() else LandKey.new()
		land = _new_land
	land.renew_book(wildland)
	return land


static func _has_land_book(world: Dictionary) -> bool:
	return world.get("land") is Dictionary and world["land"].has("book")


# Für Abenteuer von vor E-135 (und wenn world.json aus einer älteren Kopie stammt): Alles, was auf irgendeiner Karte schon aufgedeckt
# ist, kommt nachträglich ins Landbuch.
func _fill_land_book(world: GameWorld) -> void:
	var land: LandKey = world.streamer.land
	if land.book == null or world.streamer.sampler == null:
		return
	for relative: String in _store.list_json("players") + _store.list_json("departments"):
		var explored := ExploredMap.new()
		explored.load_from_dict(_store.peek_json(relative).get("explored"))
		for block: Vector2i in explored.known_blocks():
			land.book.remember_block(block, world.streamer.sampler.planner)


## Hier beginnen neue Spielerinnen und Spieler: am Bahnhof. null, wenn nichts gespeichert wird (Tests) – dann gilt der Startplatz.
func arrival_point() -> Node3D:
	return get_tree().get_first_node_in_group(GameWorld.ARRIVAL_GROUP) as Node3D if _store != null else null


static func _merge_buildings(buildings: Dictionary, entries: Array) -> void:
	for building: Variant in entries:
		if building is Dictionary:
			buildings[building.get("object_id", "")] = building


# Gespeicherter Stand eines Kontos, Journal danach schon angewendet:
# { "state": {…}, "position": WorldPosition, "rotation_y": float } – Position nur, wenn gespeichert.
# { "too_new": true }, wenn die Datei von einer neueren Spielversion stammt.
# { "lost": true }, wenn sie beschädigt ist und weder Kopien noch Journal etwas hergeben.
func _read_player(account_id: String) -> Dictionary:
	var relative: String = "players/%s.json" % account_id
	var raw: Dictionary = _store.read_json(relative)
	if SaveMigrations.is_too_new(raw):
		return {"too_new": true}
	var data: Dictionary = SaveMigrations.migrate(raw)
	var state: Dictionary = data.get("state", {})
	for entry: Dictionary in _entries_for(relative, data):
		var players: Dictionary = entry.get("players", {})
		if players.has(account_id):
			state = players[account_id]
	if state.is_empty() and _store.lost.has(relative):
		return {"lost": true}
	var result: Dictionary = {"state": state}
	if data.has("explored"):
		result["explored"] = data["explored"]
	var saved_position: WorldPosition = WorldPosition.from_list(data.get("position"))
	if saved_position != null:
		result["position"] = saved_position
		result["rotation_y"] = float(data.get("rotation_y", 0.0))
	return result


# Buchungen, die in einer Datei noch fehlen. Normalerweise nur die im aktuellen Journal; stammt der Inhalt aus
# einer älteren Kopie, auch die inzwischen archivierten.
func _entries_for(relative: String, data: Dictionary) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if _store.recovered.has(relative) or _store.lost.has(relative):
		entries = _store.read_archive(String(data.get("saved_at", "")))
	entries.append_array(_store.read_journal())
	return _entries_after(entries, String(data.get("last_transaction_id", "")))


func _restore_explored(player_id: int, saved: Dictionary) -> void:
	var world: GameWorld = GameWorld.of(self)
	var planner: WildPlanner = world.streamer.sampler.planner if world != null and world.streamer.sampler != null else null
	Server.exploration.restore(player_id, saved.get("explored"), not saved.get("state", {}).is_empty(), planner)


# Nach einem Absturz: Buchungen von Mitspielern in ihre Dateien übernehmen. Sie sind beim Start nicht da, und das
# Journal wandert gleich ins Archiv. Gibt false zurück, wenn etwas nicht geschrieben werden konnte.
func _save_absent_players(journal: Array[Dictionary]) -> bool:
	var account_ids: Dictionary[String, bool] = {}
	for entry: Dictionary in journal:
		for account_id: String in entry.get("players", {}):
			if account_id != _local_account_id:
				account_ids[account_id] = true
	var ok: bool = true
	for account_id: String in account_ids:
		var saved: Dictionary = _read_player(account_id)
		if saved.get("too_new", false) or saved.get("lost", false):
			ok = false
			continue
		ok = _write_absent_player(account_id, saved) and ok
	return ok


# saved: so, wie _read_player es liefert.
func _write_absent_player(account_id: String, saved: Dictionary) -> bool:
	var data: Dictionary = _player_file(account_id, saved["state"], Time.get_datetime_string_from_system(true))
	if saved.has("position"):
		data["position"] = (saved["position"] as WorldPosition).to_list()
		data["rotation_y"] = saved["rotation_y"]
	if saved.has("explored"):
		data["explored"] = saved["explored"]
	return _store.write_json(_player_path(account_id), data)


func _report_recovered() -> void:
	if _store.recovered.is_empty():
		return
	Events.message_requested.emit.call_deferred("Spielstand gerettet",
		"Ein Teil deines Spielstands war beschädigt. Er wurde aus einer Kopie wiederhergestellt.")


# Buchungen NACH der Buchung «last_tx». Ist sie nicht im Journal, sind alle Buchungen neuer.
func _entries_after(journal: Array[Dictionary], last_tx: String) -> Array[Dictionary]:
	if last_tx.is_empty():
		return journal
	for i: int in journal.size():
		if journal[i].get("tx", "") == last_tx:
			return journal.slice(i + 1)
	return journal


func _restore_gather_points(saved: Dictionary) -> void:
	var scene_root: Node = get_parent()
	for point_path: String in saved:
		var point := scene_root.get_node_or_null(point_path) as GatherPoint
		if point != null:
			point.deplete_for(float(saved[point_path]))


# Es wird nichts gespeichert, damit nichts überschrieben wird. Ein reiner Server beendet sich: Er soll nicht
# stundenlang laufen, ohne dass jemand merkt, dass nichts gespeichert wird.
func _block_saving(reason: String) -> void:
	_saving_blocked = true
	push_error("SaveSession: %s – es wird nicht gespeichert." % reason)
	if Network.mode == Network.Mode.DEDICATED:
		get_tree().quit.call_deferred(1)


func _block_damaged() -> void:
	_block_saving("Der Spielstand in %s ist beschädigt, und es gibt keine heile Kopie" % ProjectSettings.globalize_path(_store.root))
	Events.message_requested.emit.call_deferred("Spielstand nicht geladen",
		"Dein Spielstand ist beschädigt, und es gibt keine heile Kopie. Damit nichts überschrieben wird, " +
		"wird jetzt nichts gespeichert.")


func _block_too_new() -> void:
	_block_saving("Der Spielstand stammt von einer neueren Spielversion")
	Events.message_requested.emit.call_deferred("Spielstand nicht geladen",
		"Dein Spielstand stammt von einer neueren Version des Spiels. Damit er nicht verloren geht, " +
		"wird in dieser Version nichts gespeichert.")


# --------------------------------------------------------------------------------------------
# Mitspieler (Server)
# --------------------------------------------------------------------------------------------

## Ausweis dieses Servers, beim ersten Mal neu angelegt. null, wenn nichts gespeichert wird.
func get_identity() -> ServerIdentity:
	if _identity == null and _store != null and not _saving_blocked:
		finish_saving()
		var created: ServerIdentity = ServerIdentity.create()
		if _store.write_json(ServerIdentity.FILE, created.to_dict()):
			_identity = created
	return _identity


## Einladungscode laden oder beim ersten Mal erzeugen. «--open» gilt nur für dieses Mal und wird nicht gespeichert.
func open_access(arguments: PackedStringArray) -> void:
	_access = ServerAccess.from_dict(_store.read_json(ServerAccess.FILE) if _store != null else {})
	var stored: bool = _access.invite_required
	_access.apply_arguments(arguments)
	var wanted: bool = _access.invite_required
	_access.invite_required = stored
	save_access()
	_access.invite_required = wanted
	if _access.invite_required:
		print("Einladungscode für neue Leute: %s" % _access.shown_code())
	else:
		print("Der Server ist offen: Neue Leute brauchen keinen Einladungscode.")


## Einladungscode dieses Servers (Pausenmenü). null, wenn niemand beitreten kann.
func get_access() -> ServerAccess:
	return _access


func save_access() -> void:
	if _access != null and _store != null and not _saving_blocked:
		finish_saving()
		_store.write_json(ServerAccess.FILE, _access.to_dict())


# Gleich ins Journal und in die Datei: Ist accounts.json einmal beschädigt, fehlt das Neuste sonst in der Kopie.
func _on_accounts_changed(change: Dictionary) -> void:
	if _store == null or _saving_blocked:
		return
	finish_saving()
	var entry: Dictionary = {"tx": Uuid.v4(), "time": Time.get_datetime_string_from_system(true)}
	entry.merge(change)
	_store.append_journal(entry)
	_last_transaction_id = entry["tx"]
	_write_accounts()


func _write_accounts() -> bool:
	var data: Dictionary = {"save_version": SaveStore.SAVE_VERSION, "saved_at": Time.get_datetime_string_from_system(true)}
	data.merge(accounts.to_dict())
	return _store.write_json(ACCOUNTS_FILE, data)


## Stand einer Person fürs Startmenü (PlayerState.to_dict), egal ob sie gerade auf einem anderen Gerät spielt. Leer = noch nie gespielt.
func read_profile(account_id: String) -> Dictionary:
	var player_id: int = _find_player(account_id)
	if player_id != 0:
		return Server.get_state(player_id).to_dict()
	if _store == null:
		return {}
	finish_saving()
	return _read_player(account_id).get("state", {})


## Neues Aussehen aus dem Startmenü. Die Person ist dann meistens nicht in der Welt, also kommt es direkt in ihre Datei.
func choose_look(account_id: String, look: CharacterLook) -> void:
	var player_id: int = _find_player(account_id)
	if player_id != 0:
		Server.choose_look(player_id, look)
		return
	if _store == null or _saving_blocked:
		return
	finish_saving()
	var saved: Dictionary = _read_player(account_id)
	if saved.get("too_new", false) or saved.get("lost", false):
		return
	if (saved["state"] as Dictionary).is_empty():
		saved["explored"] = {}  # noch nie gespielt: nichts aufgedeckt (ohne Eintrag gälte das ganze Tal als bekannt, siehe ExplorationService)
	var state := PlayerState.new(0, GameData.rules.backpack_slots)
	state.load_from_dict(saved["state"])
	state.choose_look(look)
	saved["state"] = state.to_dict()
	_write_absent_player(account_id, saved)


# Nummer der Person mit diesem Konto, wenn sie gerade da ist, sonst 0.
func _find_player(account_id: String) -> int:
	for player_id: int in Server.get_player_ids():
		if Server.get_state(player_id).account_id == account_id:
			return player_id
	return 0


## Gespeicherten Stand eines Mitspielers in den Server laden (beim Beitreten).
## Gibt Position und Drehung zurück, falls gespeichert ({ "position", "rotation_y" }).
func load_player(peer_id: int, account_id: String) -> Dictionary:
	finish_saving()
	var saved: Dictionary = _read_player(account_id) if _store != null else {}
	if saved.get("too_new", false):
		push_error("SaveSession: Spielstand von %s stammt von einer neueren Version – wird nicht überschrieben." % account_id)
		_blocked_accounts[account_id] = true
		saved = {}
	elif saved.get("lost", false):
		push_error("SaveSession: Spielstand von %s ist beschädigt, ohne heile Kopie – wird nicht überschrieben." % account_id)
		_blocked_accounts[account_id] = true
		saved = {}
	_restoring = true
	Server.restore_player(peer_id, account_id, saved.get("state", {}))
	_restore_explored(peer_id, saved)
	_restoring = false
	return saved


## Stand eines Spielers sofort ganz speichern (beim Gehen).
func save_player(player_id: int) -> bool:
	if _store == null or _saving_blocked:
		return false
	finish_saving()
	flush_journal()
	var state: PlayerState = Server.get_state(player_id)
	var data: Dictionary = _describe_player(player_id, Time.get_datetime_string_from_system(true))
	return data.is_empty() or _store.write_json(_player_path(state.account_id), data)


# --------------------------------------------------------------------------------------------
# Journal (sofort)
# --------------------------------------------------------------------------------------------

func _on_player_changed(player_id: int) -> void:
	if _restoring or _store == null:
		return
	_dirty_players[player_id] = true
	_queue_flush()


# Chatprotokoll: eine Zeile pro Nachricht in chat/JJJJ-MM-TT.jsonl, nur für Meldungen und Moderation.
func _on_chat_logged(entry: Dictionary) -> void:
	if _store == null:
		return
	var day: String = Time.get_datetime_string_from_system(true).substr(0, 10)
	var file_path: String = _store.path("%s/%s.jsonl" % [CHAT_LOG_DIR, day])
	DirAccess.make_dir_recursive_absolute(file_path.get_base_dir())
	var mode: FileAccess.ModeFlags = FileAccess.READ_WRITE if FileAccess.file_exists(file_path) else FileAccess.WRITE
	var file := FileAccess.open(file_path, mode)
	if file == null:
		return
	file.seek_end()
	file.store_line(JSON.stringify(entry))
	file.close()


# Protokolle älter als log_days löschen (Datenschutz: 30 Tage).
func _prune_chat_logs() -> void:
	var dir_path: String = _store.path(CHAT_LOG_DIR)
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var oldest: String = Time.get_date_string_from_unix_time(
		int(Time.get_unix_time_from_system()) - GameData.chat.log_days * 86400)
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.get_basename() < oldest:
			DirAccess.remove_absolute(dir_path.path_join(file_name))


func _on_chat_reported(report: Dictionary) -> void:
	if _store != null:
		finish_saving()
		_store.write_json("reports/%s_%d.json" % [String(report["time"]).replace(":", "-"), Time.get_ticks_msec()], report)


func _on_moderation_changed() -> void:
	if _store != null:
		finish_saving()
		_store.write_json(MODERATION_FILE, {"save_version": SaveStore.SAVE_VERSION, "accounts": Server.chat.moderation_to_dict()})


func _on_building_spawned(instance: Node3D, _building: BuildingData) -> void:
	if _restoring or _store == null:
		return
	var data: Dictionary = Server.describe_building(instance)
	if not _belongs_to_world(data):
		return
	_pending_buildings.append(data)
	_queue_flush()


# Lagerbauten stehen im Spielstand der Person (CampState.builds), nicht in dem der Welt.
func _belongs_to_world(building: Dictionary) -> bool:
	return not CampGround.is_camp_owner(String(building["owner"]))


func _on_building_removed(object_id: String) -> void:
	if _restoring or _store == null:
		return
	_pending_removed.append(object_id)
	_queue_flush()


func _on_building_changed(instance: Node3D) -> void:
	if _restoring or _store == null or not instance.has_meta(&"object_id"):
		return
	_changed_buildings[String(instance.get_meta(&"object_id"))] = instance
	_queue_flush()


func _on_department_changed(department_id: String) -> void:
	if _restoring or _store == null:
		return
	_dirty_departments[department_id] = true
	_queue_flush()


func _on_department_deleted(department_id: String) -> void:
	if not _restoring and _store != null:
		_deleted_departments[department_id] = true


func _on_horse_changed(horse_id: String) -> void:
	if _restoring or _store == null:
		return
	_dirty_horses[horse_id] = true
	_queue_flush()


func _queue_flush() -> void:
	if not _flush_queued:
		_flush_queued = true
		flush_journal.call_deferred()


## Schreibt alle offenen Änderungen als eine Buchung ins Journal. Wird gerade gespeichert, folgt sie gleich danach: Der Thread legt das
## Journal ins Archiv, und diese Änderungen stehen noch nicht im Stand, den er schreibt.
func flush_journal() -> void:
	_flush_queued = false
	if _writer != null:
		return
	if _store == null or _saving_blocked or (_dirty_players.is_empty() and _pending_buildings.is_empty()
			and _pending_removed.is_empty() and _dirty_departments.is_empty() and _changed_buildings.is_empty() and _dirty_horses.is_empty()):
		_dirty_players.clear()
		_pending_buildings.clear()
		_pending_removed.clear()
		_dirty_departments.clear()
		_dirty_horses.clear()
		return
	var changed_buildings: Array[Dictionary] = []
	for object_id: String in _changed_buildings:
		# Erst prüfen, dann zuweisen: Während gespeichert wurde, kann der Bau verschwunden sein, und ein gelöschtes Objekt bricht hier ab.
		if is_instance_valid(_changed_buildings[object_id]) and (_changed_buildings[object_id] as Node3D).is_inside_tree():
			changed_buildings.append(Server.describe_building(_changed_buildings[object_id]))
	var departments: Dictionary = {}
	for department_id: String in _dirty_departments:
		var department: Department = Server.departments.get_department(department_id)
		if department != null:
			departments[department_id] = department.to_dict()
		elif _deleted_departments.has(department_id):
			departments[department_id] = null
	var horses: Dictionary = {}
	for horse_id: String in _dirty_horses:
		var horse: HorseRecord = Server.horses.get_record(horse_id)
		horses[horse_id] = horse.to_dict() if horse != null else null
	var players: Dictionary = {}
	for player_id: int in _dirty_players:
		var state: PlayerState = Server.get_state(player_id)
		if state != null and not state.account_id.is_empty() and not _blocked_accounts.has(state.account_id):
			players[state.account_id] = state.to_dict()
	var entry: Dictionary = {
		"tx": Uuid.v4(),
		"time": Time.get_datetime_string_from_system(true),
		"players": players,
		"buildings_added": _pending_buildings.duplicate(),
		"buildings_removed": _pending_removed.duplicate(),
		"departments": departments,
		"buildings_changed": changed_buildings,
		"horses": horses,
	}
	_store.append_journal(entry)
	_last_transaction_id = entry["tx"]
	_dirty_players.clear()
	_pending_buildings.clear()
	_pending_removed.clear()
	_dirty_departments.clear()
	_changed_buildings.clear()
	_dirty_horses.clear()


# --------------------------------------------------------------------------------------------
# Ganzer Stand (alle 60 s und beim Beenden)
# --------------------------------------------------------------------------------------------

## Speichert alles und wartet, bis es auf der Festplatte ist. Gibt true zurück, wenn es geklappt hat.
func save_game() -> bool:
	if _store == null or _saving_blocked:
		return false
	finish_saving()
	flush_journal()
	return _saved(_write_files(_collect_files(), _deleted_files(), _config.backup_days, _journal_applied))


## Speichert alles, während das Spiel weiterläuft.
func save_in_background() -> void:
	if _store == null or _saving_blocked or _writer != null:
		return
	flush_journal()
	var files: Dictionary[String, Dictionary] = _collect_files().duplicate(true)  # nichts davon ändert sich mehr unter dem Thread
	_writer = Thread.new()
	_writer.start(_write_files.bind(files, _deleted_files(), _config.backup_days, _journal_applied))


## Wartet auf ein Speichern im Hintergrund. Gibt true zurück, wenn es geklappt hat (oder keines lief).
func finish_saving() -> bool:
	if _writer == null:
		return true
	var ok: bool = _writer.wait_to_finish()
	_writer = null
	flush_journal()
	return _saved(ok)


func _process(_delta: float) -> void:
	if _writer != null and not _writer.is_alive():
		finish_saving()


func _saved(ok: bool) -> bool:
	if ok and _mirror != null:
		_mirror.tick()
	return ok


# Läuft auch im Thread, darum nur Dateien und die übergebenen Werte. Reihenfolge: erst die Sicherung des Tages, zuletzt das Journal.
# Gelöscht wird vor dem Schreiben: Bricht es dazwischen ab, steht die Löschung noch im Journal und gilt beim nächsten Start.
func _write_files(files: Dictionary[String, Dictionary], deleted: PackedStringArray, backup_days: int, archives_journal: bool) -> bool:
	_store.mark_running()
	var now: String = Time.get_datetime_string_from_system(true)
	_store.make_daily_backup(now.substr(0, 10), backup_days)
	for relative: String in deleted:
		_store.delete_file(relative)
	var ok: bool = true
	for relative: String in files:
		ok = _store.write_json(relative, files[relative]) and ok
	if ok and archives_journal:
		_store.archive_journal("%s_%d" % [now.replace(":", "-"), Time.get_ticks_msec()])
	return ok


func _deleted_files() -> PackedStringArray:
	var files := PackedStringArray()
	for department_id: String in _deleted_departments:
		files.append("departments/%s.json" % department_id)
	return files


# Der ganze Stand: Datei → Inhalt.
func _collect_files() -> Dictionary[String, Dictionary]:
	var files: Dictionary[String, Dictionary] = {}
	var now: String = Time.get_datetime_string_from_system(true)
	for player_id: int in Server.get_player_ids():
		var player_data: Dictionary = _describe_player(player_id, now)
		if not player_data.is_empty():
			files[_player_path(player_data["player_id"])] = player_data
	for department: Department in Server.departments.get_all():
		var department_data: Dictionary = department.to_dict()
		department_data["save_version"] = SaveStore.SAVE_VERSION
		department_data["saved_at"] = now
		department_data["last_transaction_id"] = _last_transaction_id
		department_data["explored"] = department.explored.to_dict()
		files["departments/%s.json" % department.id] = department_data

	var world_data: Dictionary = {
		"save_version": SaveStore.SAVE_VERSION,
		"last_transaction_id": _last_transaction_id,
		"local_player_id": _local_account_id,
		"saved_at": now,
		"buildings": Server.get_buildings_data().filter(_belongs_to_world),
		"gather_points": _collect_gather_points(),
		"horses": Server.horses.get_all_data(),
	}
	if GameWorld.of(self) != null:
		world_data["land"] = GameWorld.of(self).streamer.land.to_dict()
	if Server.harvest_field() != null:
		world_data["harvested"] = Server.harvest_field().pack_all()
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock != null:
		world_data["clock_minutes"] = clock.total_minutes
	files["world.json"] = world_data
	return files


func _collect_gather_points() -> Dictionary:
	var result: Dictionary = {}
	var scene_root: Node = get_parent()
	for point: GatherPoint in get_tree().get_nodes_in_group(GatherPoint.GROUP):
		var seconds_left: float = point.get_respawn_seconds_left()
		if seconds_left > 0.0 and scene_root.is_ancestor_of(point):
			result[String(scene_root.get_path_to(point))] = seconds_left
	return result


# Leer, wenn es für diese Person nichts zu speichern gibt.
func _describe_player(player_id: int, now: String) -> Dictionary:
	var state: PlayerState = Server.get_state(player_id)
	if state == null or state.account_id.is_empty() or _blocked_accounts.has(state.account_id):
		return {}
	var player_data: Dictionary = _player_file(state.account_id, state.to_dict(), now)
	player_data["explored"] = state.explored.to_dict()
	var player_node: Node3D = Server.get_player_node(player_id)
	if player_node != null and player_node.is_inside_tree():
		player_data["position"] = Server.position_for_save(player_id).to_list()
		player_data["rotation_y"] = float(player_node.call("get_yaw"))
	return player_data


func _player_path(account_id: String) -> String:
	return "players/%s.json" % account_id


func _player_file(account_id: String, state: Dictionary, now: String) -> Dictionary:
	return {
		"save_version": SaveStore.SAVE_VERSION,
		"last_transaction_id": _last_transaction_id,
		"player_id": account_id,
		"saved_at": now,
		"state": state,
	}


## Gibt es auf diesem Computer schon ein Abenteuer? (Startmenü: «Weiterspielen»)
static func has_saved_game() -> bool:
	var world_file: String = choose_root().path_join("world.json")
	return FileAccess.file_exists(world_file) or FileAccess.file_exists(world_file + SaveStore.TMP_SUFFIX) \
		or FileAccess.file_exists(world_file + SaveStore.PREVIOUS_SUFFIX)


## Speicherordner dieses Programms (Standard, Test oder «--save-dir»).
static func choose_root() -> String:
	if not root_override.is_empty():
		return root_override
	# Eigener Ordner, z. B. für einen zweiten Server auf demselben Rechner: «-- --save-dir=user://welt2»
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(SAVE_DIR_FLAG):
			return argument.trim_prefix(SAVE_DIR_FLAG)
	# Im Spieltest-Modus startet jede Testperson mit einem eigenen, frischen Spielstand.
	if PlaytestSession.COMMAND_LINE_FLAG in OS.get_cmdline_user_args():
		var stamp: String = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
		return "%s_spieltest/%s" % [DEFAULT_ROOT, stamp]
	# Die Server-exe teilt sich den Benutzerordner mit dem Spiel, darf dessen Spielstand aber nie anfassen.
	return OS.get_config_dir().path_join(SERVER_FOLDER) if LaunchMode.is_server_exe() else DEFAULT_ROOT
