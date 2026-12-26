# Sauberes Beenden eines reinen Servers von aussen: Liegt stop.txt im Speicherordner, speichert er und hört auf.
# (Ein Programm ohne Fenster bekommt unter Windows sonst kein Zeichen, dass es sich beenden soll.)
# Aufruf: server/stop_server.ps1. Neustart nach einem Absturz macht server/run_server.ps1.
class_name ServerWatch
extends Timer

const STOP_FILE: String = "stop.txt"
const CHECK_SECONDS: float = 2.0

var _stop_path: String


func _init(save_root: String) -> void:
	_stop_path = save_root.path_join(STOP_FILE)
	wait_time = CHECK_SECONDS
	autostart = true


func _ready() -> void:
	if FileAccess.file_exists(_stop_path):
		DirAccess.remove_absolute(_stop_path)  # Rest vom letzten Mal: gilt nicht für diesen Start
	timeout.connect(_check)


func stop_requested() -> bool:
	return FileAccess.file_exists(_stop_path)


func _check() -> void:
	if stop_requested():
		stop()
		DirAccess.remove_absolute(_stop_path)
		print("ServerWatch: Der Server speichert und beendet sich.")
		get_tree().quit(0)
