# Spieltest-Modus: Hilfe für die Spielleitung beim Spielspass-Test (Entwicklungsplan 10.7).
#
# Nur aktiv, wenn das Spiel mit «-- --spieltest» gestartet wird. Dann:
#   • schreibt es ein Protokoll mit Zeitstempeln in eine Textdatei (user://spieltests/…):
#     Meldungen («+2 Holz», «Zu weit weg»), Gespräche, neue Quest-Ziele, Fenster, Baumodus,
#   • notiert alle 30 s die Position der Figur (wo hält sie sich auf?),
#   • markiert mit «!!», wenn 2 Minuten lang nichts passiert ist (Erfolgskriterium: niemand > 2 Min. ratlos),
#   • F9 lässt alle Sammelpunkte sofort nachwachsen (für den Wiederholungstest «10-mal Bank bauen»).
#
# Datenschutz: Es werden keine Namen oder persönlichen Daten erfasst, nur Spielereignisse.
# Die Datei bleibt auf dem Testrechner.
class_name PlaytestSession
extends Node

## Start-Argument, das den Spieltest-Modus einschaltet.
const COMMAND_LINE_FLAG: String = "--spieltest"
## Ordner für die Protokolle.
const LOG_DIR: String = "user://spieltests"

## Für Tests: Modus auch ohne Start-Argument einschalten.
@export var force_enabled: bool = false
## Die Spielerfigur, deren Position notiert wird.
@export var player: Node3D
## Nach so vielen Sekunden ohne Ereignis wird «ratlos?» notiert.
@export var stall_seconds: float = 120.0
## Abstand zwischen zwei Positions-Notizen.
@export var position_interval_seconds: float = 30.0

var _file: FileAccess = null
var _log_path: String = ""
var _start_msec: int = 0
var _since_last_event: float = 0.0
var _since_last_position: float = 0.0
# Pro aktiver Quest der zuletzt gesehene Schritt – um «neues Ziel» zu erkennen.
var _known_steps: Dictionary = {}


func _ready() -> void:
	if not (force_enabled or COMMAND_LINE_FLAG in OS.get_cmdline_user_args()):
		set_process(false)
		set_process_unhandled_input(false)
		return
	_open_log()
	Server.player_notified.connect(_on_player_notified)
	Server.quests_changed.connect(_on_quests_changed)
	Server.quest_completed.connect(_on_quest_completed)
	Events.dialog_requested.connect(_on_dialog_requested)
	Events.crafting_requested.connect(_on_crafting_requested)
	Events.menu_toggled.connect(_on_menu_toggled)
	Events.map_toggled.connect(_on_menu_toggled)
	Events.build_mode_changed.connect(_on_build_mode_changed)
	write("Spieltest gestartet")


func _exit_tree() -> void:
	if _file != null:
		write("Spieltest beendet")
		_file.close()
		_file = null


func is_active() -> bool:
	return _file != null


func get_log_path() -> String:
	return _log_path


## Schreibt eine Zeile mit Zeitstempel (mm:ss seit Start) ins Protokoll.
func write(text: String) -> void:
	if _file == null:
		return
	var seconds: int = (Time.get_ticks_msec() - _start_msec) / 1000
	_file.store_line("%02d:%02d  %s" % [seconds / 60, seconds % 60, text])
	_file.flush()  # sofort speichern, falls das Spiel abstürzt
	_since_last_event = 0.0


func _process(delta: float) -> void:
	_since_last_event += delta
	_since_last_position += delta
	if _since_last_position >= position_interval_seconds:
		_since_last_position = 0.0
		var stall_time: float = _since_last_event
		write("Position %s" % _describe_position())
		_since_last_event = stall_time  # eine Positions-Notiz ist kein Fortschritt
	if _since_last_event >= stall_seconds:
		write("!! %d s ohne Ereignis – ratlos? (Position %s)" % [int(stall_seconds), _describe_position()])


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F9:
		for point: GatherPoint in get_tree().get_nodes_in_group(GatherPoint.GROUP):
			point.respawn_now()
		Server.harvest_field().regrow_all()
		write("[Spielleitung] Alle Sammelpunkte nachgefüllt (F9)")
		get_viewport().set_input_as_handled()


func _open_log() -> void:
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_log_path = LOG_DIR.path_join("spieltest_%s.txt" % stamp)
	_file = FileAccess.open(_log_path, FileAccess.WRITE)
	if _file == null:
		push_error("Spieltest-Protokoll konnte nicht angelegt werden: %s" % _log_path)
		return
	_start_msec = Time.get_ticks_msec()
	print("Spieltest-Modus: Protokoll in ", ProjectSettings.globalize_path(_log_path))


func _describe_position() -> String:
	if player == null:
		return "?"
	var position: WorldPosition = WorldPosition.of(player.global_position)
	return "(%d, %d)" % [roundi(position.x), roundi(position.z)]


func _on_player_notified(_player_id: int, text: String) -> void:
	write("Meldung: %s" % text)


func _on_quests_changed(player_id: int) -> void:
	var quest_log: QuestLog = Server.get_state(player_id).quest_log
	for quest_id: String in quest_log.get_active_ids():
		var step: int = quest_log.get_step(quest_id)
		if _known_steps.get(quest_id, -1) != step:
			_known_steps[quest_id] = step
			var objective: QuestObjective = quest_log.get_current_objective(quest_id)
			var description: String = objective.description if objective != null else "?"
			write("Quest %s: Ziel %d «%s»" % [quest_id, step + 1, description])


func _on_quest_completed(_player_id: int, quest: QuestData) -> void:
	_known_steps.erase(quest.id)
	write("Quest abgeschlossen: %s" % quest.title)


func _on_dialog_requested(talk: TalkResult) -> void:
	write("Gespräch mit %s" % talk.npc_name)


func _on_crafting_requested(_station_id: String, station_name: String, _source: Node) -> void:
	write("%s geöffnet" % station_name)


func _on_menu_toggled(is_open: bool) -> void:
	write("Fenster geöffnet" if is_open else "Fenster geschlossen")


func _on_build_mode_changed(is_active_now: bool) -> void:
	write("Baumodus an" if is_active_now else "Baumodus aus")
