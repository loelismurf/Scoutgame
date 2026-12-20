# Server-Messwerte für den Lasttest (tests/network/load_test.ps1). Nur aktiv mit «-- --stats».
# Schreibt alle paar Sekunden eine Zeile «STATS: …» in die Ausgabe: Spielerzahl, Bilder pro Sekunde,
# Rechenzeit pro Bild (Durchschnitt und Spitze), Speicher. Ohne den Schalter tut der Knoten nichts.
class_name ServerStats
extends Node

const COMMAND_LINE_FLAG: String = "--stats"
## Abstand zwischen zwei Zeilen (Sekunden).
@export var interval_seconds: float = 5.0

var _elapsed: float = 0.0
var _since_line: float = 0.0
var _frames: int = 0
var _sum_ms: float = 0.0
var _max_ms: float = 0.0
var _peak_players: int = 0


func _ready() -> void:
	if not COMMAND_LINE_FLAG in OS.get_cmdline_user_args():
		set_process(false)
		set_physics_process(false)


func _process(delta: float) -> void:
	_elapsed += delta
	_since_line += delta
	_frames += 1
	var frame_ms: float = (Performance.get_monitor(Performance.TIME_PROCESS)
		+ Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	_sum_ms += frame_ms
	_max_ms = maxf(_max_ms, frame_ms)
	var players: int = _player_count()
	_peak_players = maxi(_peak_players, players)
	if _since_line >= interval_seconds:
		print("STATS: t=%d spieler=%d spitze_spieler=%d bilder_s=%.0f rechenzeit_ms=%.2f spitze_ms=%.2f speicher_mb=%.0f" % [
			roundi(_elapsed), players, _peak_players, _frames / _since_line,
			_sum_ms / maxi(_frames, 1), _max_ms, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
		_since_line = 0.0
		_frames = 0
		_sum_ms = 0.0
		_max_ms = 0.0


# Mitspielende; ein reiner Server zählt seine eigene (unsichtbare) Figur nicht mit.
func _player_count() -> int:
	var count: int = Server.get_player_ids().size()
	return count - 1 if not Network.has_local_player() and Server.LOCAL_PLAYER_ID in Server.get_player_ids() else count
