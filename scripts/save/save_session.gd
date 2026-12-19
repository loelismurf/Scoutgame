# Speichern und Laden des Spielstands (Persistenzmodell, documentation/architecture/persistenz.md).
# Läuft auf dem Server – im Solo-Spiel also im selben Programm. Hängt in scenes/main/main.tscn.
#
# Ablauf:
#   Start    → letzten Stand laden, Journal danach erneut anwenden, gleich wieder speichern.
#   Spielen  → jede Änderung an Rucksack, Quests oder Gebäuden wird SOFORT als Journal-Buchung
#              (mit Transaktions-ID) geschrieben – am Ende des Bildes, auch wenn mehrere Signale kommen.
#   Alle 60 s und beim Beenden → ganzer Stand (inkl. Position, Sammelpunkte), Journal ins Archiv.
#
# Höchstens verloren gehen bei einem Absturz: Position und Nachwachszeiten der letzten 60 Sekunden.
class_name SaveSession
extends Node

const DEFAULT_ROOT: String = "user://server_data"
const CONFIG_PATH: String = "res://data/balancing/save.tres"
const SAVE_DIR_FLAG: String = "--save-dir="

## Für Tests: anderer Speicherordner (leer = Standard).
static var root_override: String = ""
## Für Tests, die nichts mit Speichern zu tun haben: ganz ausschalten.
static var enabled: bool = true

## Die lokale Spielerfigur (Position wird gespeichert).
@export var player: Player

var _store: SaveStore = null
var _config: SaveConfig
var _local_account_id: String = ""
# Transaktions-ID der letzten Buchung, die im Speicher angewendet ist.
var _last_transaction_id: String = ""
# Änderungen, die am Ende des Bildes als EINE Buchung ins Journal gehen.
var _dirty_players: Dictionary = {}
var _pending_buildings: Array[Dictionary] = []
var _flush_queued: bool = false
var _restoring: bool = false
# Gesperrt, wenn der Stand von einer neueren Spielversion stammt (sonst ginge er verloren).
var _saving_blocked: bool = false
var _autosave_timer: Timer


func _ready() -> void:
	# Gespeichert wird nur dort, wo entschieden wird. Ein Client hat keinen eigenen Spielstand
	# (sonst würde er den Solo-Spielstand auf diesem Rechner überschreiben).
	Network.ensure_started()
	if not enabled or not Network.is_server():
		return
	_config = load(CONFIG_PATH) as SaveConfig
	assert(_config != null, "SaveSession: %s fehlt." % CONFIG_PATH)
	_store = SaveStore.new(_choose_root())
	load_game()
	Server.inventory_changed.connect(_on_player_changed)
	Server.quests_changed.connect(_on_player_changed)
	Server.building_spawned.connect(_on_building_spawned)
	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = maxf(_config.autosave_seconds, 1.0)
	_autosave_timer.timeout.connect(save_game)
	add_child(_autosave_timer)
	_autosave_timer.start()


func _exit_tree() -> void:
	# SaveSession ist das letzte Kind der Hauptszene und verlässt den Baum zuerst –
	# Figur und Welt sind hier noch vorhanden.
	if _store != null:
		save_game()


func get_root() -> String:
	return _store.root if _store != null else ""


func get_local_account_id() -> String:
	return _local_account_id


## Für den Absturz-Test: ab jetzt nichts mehr speichern (wie ein abgestürztes Spiel).
func simulate_crash() -> void:
	_store = null
	if _autosave_timer != null:
		_autosave_timer.stop()


# --------------------------------------------------------------------------------------------
# Laden
# --------------------------------------------------------------------------------------------

func load_game() -> void:
	_restoring = true
	var world_raw: Dictionary = _store.read_json("world.json")
	if SaveMigrations.is_too_new(world_raw):
		_block_saving()
		_restoring = false
		return
	var world: Dictionary = SaveMigrations.migrate(world_raw)
	_local_account_id = String(world.get("local_player_id", ""))
	if _local_account_id.is_empty():
		_local_account_id = Uuid.v4()  # erster Start: neue Spieler-ID (vom Server erzeugt)

	var player_file: String = "players/%s.json" % _local_account_id
	var player_raw: Dictionary = _store.read_json(player_file)
	if SaveMigrations.is_too_new(player_raw):
		_block_saving()
		_restoring = false
		return
	var player_data: Dictionary = SaveMigrations.migrate(player_raw)

	# Journal nach dem gespeicherten Stand erneut anwenden (jede Datei ab ihrer eigenen letzten Buchung).
	var journal: Array[Dictionary] = _store.read_journal()
	var player_state: Dictionary = player_data.get("state", {})
	for entry: Dictionary in _entries_after(journal, String(player_data.get("last_transaction_id", ""))):
		var players: Dictionary = entry.get("players", {})
		if players.has(_local_account_id):
			player_state = players[_local_account_id]
	var buildings: Array = world.get("buildings", []).duplicate()
	for entry: Dictionary in _entries_after(journal, String(world.get("last_transaction_id", ""))):
		buildings.append_array(entry.get("buildings_added", []))
	if not journal.is_empty():
		_last_transaction_id = String(journal.back()["tx"])
	else:
		_last_transaction_id = String(world.get("last_transaction_id", ""))

	Server.restore_player(Server.LOCAL_PLAYER_ID, _local_account_id, player_state)
	for building: Variant in buildings:
		if building is Dictionary:
			Server.restore_building(building)
	_restore_gather_points(world.get("gather_points", {}))
	var saved_position: Array = player_data.get("position", [])
	if player != null and saved_position.size() == 3:
		player.restore_transform(Vector3(saved_position[0], saved_position[1], saved_position[2]),
			float(player_data.get("rotation_y", 0.0)))
	_restoring = false
	# Wiederhergestellten Stand gleich speichern und das abgearbeitete Journal archivieren.
	save_game()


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


func _block_saving() -> void:
	_saving_blocked = true
	push_error("SaveSession: Der Spielstand stammt von einer neueren Spielversion – es wird nicht gespeichert.")
	Events.message_requested.emit.call_deferred("Spielstand nicht geladen",
		"Dein Spielstand stammt von einer neueren Version des Spiels. Damit er nicht verloren geht, " +
		"wird in dieser Version nichts gespeichert.")


# --------------------------------------------------------------------------------------------
# Journal (sofort)
# --------------------------------------------------------------------------------------------

func _on_player_changed(player_id: int) -> void:
	if _restoring or _store == null:
		return
	_dirty_players[player_id] = true
	_queue_flush()


func _on_building_spawned(instance: Node3D, _building: BuildingData) -> void:
	if _restoring or _store == null:
		return
	_pending_buildings.append(Server.describe_building(instance))
	_queue_flush()


func _queue_flush() -> void:
	if not _flush_queued:
		_flush_queued = true
		flush_journal.call_deferred()


## Schreibt alle offenen Änderungen als eine Buchung ins Journal.
func flush_journal() -> void:
	_flush_queued = false
	if _store == null or _saving_blocked or (_dirty_players.is_empty() and _pending_buildings.is_empty()):
		_dirty_players.clear()
		_pending_buildings.clear()
		return
	var players: Dictionary = {}
	for player_id: int in _dirty_players:
		var state: PlayerState = Server.get_state(player_id)
		if state != null and not state.account_id.is_empty():
			players[state.account_id] = state.to_dict()
	var entry: Dictionary = {
		"tx": Uuid.v4(),
		"time": Time.get_datetime_string_from_system(true),
		"players": players,
		"buildings_added": _pending_buildings.duplicate(),
	}
	_store.append_journal(entry)
	_last_transaction_id = entry["tx"]
	_dirty_players.clear()
	_pending_buildings.clear()


# --------------------------------------------------------------------------------------------
# Ganzer Stand (alle 60 s und beim Beenden)
# --------------------------------------------------------------------------------------------

## Speichert alles. Gibt true zurück, wenn es geklappt hat.
func save_game() -> bool:
	if _store == null or _saving_blocked:
		return false
	flush_journal()
	var now: String = Time.get_datetime_string_from_system(true)
	_store.make_daily_backup(now.substr(0, 10), _config.backup_days)

	var state: PlayerState = Server.get_state(Server.LOCAL_PLAYER_ID)
	var ok: bool = true
	if state != null:
		var player_data: Dictionary = {
			"save_version": SaveStore.SAVE_VERSION,
			"last_transaction_id": _last_transaction_id,
			"player_id": _local_account_id,
			"saved_at": now,
			"state": state.to_dict(),
		}
		if player != null and player.is_inside_tree():
			var position: Vector3 = player.global_position
			player_data["position"] = [position.x, position.y, position.z]
			player_data["rotation_y"] = player.get_yaw()
		ok = _store.write_json("players/%s.json" % _local_account_id, player_data)

	var world_data: Dictionary = {
		"save_version": SaveStore.SAVE_VERSION,
		"last_transaction_id": _last_transaction_id,
		"local_player_id": _local_account_id,
		"saved_at": now,
		"buildings": Server.get_buildings_data(),
		"gather_points": _collect_gather_points(),
	}
	ok = _store.write_json("world.json", world_data) and ok
	if ok:
		_store.archive_journal("%s_%d" % [now.replace(":", "-"), Time.get_ticks_msec()])
	return ok


func _collect_gather_points() -> Dictionary:
	var result: Dictionary = {}
	var scene_root: Node = get_parent()
	for point: GatherPoint in get_tree().get_nodes_in_group(GatherPoint.GROUP):
		var seconds_left: float = point.get_respawn_seconds_left()
		if seconds_left > 0.0 and scene_root.is_ancestor_of(point):
			result[String(scene_root.get_path_to(point))] = seconds_left
	return result


func _choose_root() -> String:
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
	return DEFAULT_ROOT
