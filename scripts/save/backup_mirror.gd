# Zweite Kopie der Spielstände auf einem anderen Gerät (USB-Platte, NAS, anderer Rechner), falls die Festplatte des
# Servers kaputtgeht. Eingeschaltet mit «-- --backup-copy=E:/scoutgame» (server/run_server.ps1 -BackupCopy …).
#
# Im Zielordner liegen danach:
#   aktuell/          der letzte Stand, alle mirror_minutes neu (data/balancing/save.tres)
#   <JJJJ-MM-TT>/     dieselben Tagessicherungen wie beim Server
# Beides sieht aus wie eine normale Sicherung: Nach backups/<Datum>/ kopieren und mit --restore zurückspielen.
#
# Kopiert wird in zwei Schritten: Zuerst schnell in einen lokalen Zwischenordner, dann in einem eigenen Thread aufs
# andere Gerät. So steht das Spiel nicht still, wenn das Netzlaufwerk langsam oder nicht da ist.
class_name BackupMirror
extends RefCounted

const FLAG: String = "--backup-copy="
const CURRENT_DIR: String = "aktuell"
const OLD_SUFFIX: String = ".alt"
const STAGE_DIR: String = "mirror_stage"

var target: String
## Meldung des letzten Durchgangs, "" = alles gut.
var last_problem: String = ""

var _store: SaveStore
var _interval_ms: int
var _keep_days: int
var _next_ms: int = 0
var _thread: Thread = null


func _init(store: SaveStore, target_dir: String, interval_minutes: float, keep_days: int) -> void:
	_store = store
	target = target_dir.replace("\\", "/").trim_suffix("/")
	_interval_ms = int(maxf(interval_minutes, 1.0) * 60000.0)
	_keep_days = keep_days


## Zielordner aus der Kommandozeile, "" = keine zweite Kopie gewünscht.
static func wanted_target(arguments: PackedStringArray) -> String:
	for argument: String in arguments:
		if argument.begins_with(FLAG):
			return argument.trim_prefix(FLAG)
	return ""


## Nach jedem Speichern aufrufen. Startet eine Kopie, wenn es wieder Zeit ist.
func tick() -> void:
	if _thread != null:
		if _thread.is_alive():
			return
		finish()
	if Time.get_ticks_msec() >= _next_ms:
		start()


func start() -> void:
	if _thread != null:
		return
	_next_ms = Time.get_ticks_msec() + _interval_ms
	if not _store.copy_current_to(_store.path(STAGE_DIR)):
		_report("Der Zwischenordner lässt sich nicht schreiben. Ist die Festplatte voll?")
		return
	_thread = Thread.new()
	_thread.start(_copy)


## Wartet, bis eine laufende Kopie fertig ist (beim Beenden des Servers).
func finish() -> void:
	if _thread == null:
		return
	_report(String(_thread.wait_to_finish()))
	_thread = null


func _report(problem: String) -> void:
	if not problem.is_empty():
		push_warning("BackupMirror: %s" % problem)
	elif not last_problem.is_empty() or _next_ms <= _interval_ms * 2:
		print("BackupMirror: Zweite Kopie liegt in %s." % target)
	last_problem = problem


# Läuft im Thread und fasst darum nur Dateien an, die der Server nicht mehr ändert.
func _copy() -> String:
	if DirAccess.make_dir_recursive_absolute(target) != OK:
		return "%s ist nicht erreichbar. Der nächste Versuch folgt später." % target
	var problem: String = _copy_dir(_store.path(STAGE_DIR), CURRENT_DIR)
	if not problem.is_empty():
		return problem
	for day: String in _store.list_backups():
		if not DirAccess.dir_exists_absolute(target.path_join(day)):
			problem = _copy_dir(_store.path(SaveStore.BACKUP_DIR).path_join(day), day)
			if not problem.is_empty():
				return problem
	_prune()
	return ""


# Erst vollständig unter anderem Namen, dann tauschen: Reisst die Verbindung ab, bleibt die letzte gute Kopie.
func _copy_dir(source: String, name: String) -> String:
	var tmp: String = target.path_join(name + SaveStore.TMP_SUFFIX)
	var final: String = target.path_join(name)
	var old: String = final + OLD_SUFFIX
	SaveStore.delete_recursive(tmp)
	if not SaveStore.copy_tree(source, tmp):
		return "%s liess sich nicht vollständig kopieren." % final
	SaveStore.delete_recursive(old)
	if DirAccess.dir_exists_absolute(final) and DirAccess.rename_absolute(final, old) != OK:
		return "%s lässt sich nicht ersetzen." % final
	if DirAccess.rename_absolute(tmp, final) != OK:
		return "%s lässt sich nicht umbenennen." % tmp
	SaveStore.delete_recursive(old)
	return ""


# Alte Tagessicherungen löschen – nur Ordner, die sicher von hier stammen (Datum als Name und backup.json darin).
func _prune() -> void:
	var days: PackedStringArray = []
	for name: String in DirAccess.get_directories_at(target):
		if name.length() == 10 and Time.get_unix_time_from_datetime_string(name) > 0 \
				and FileAccess.file_exists(target.path_join(name).path_join(SaveStore.BACKUP_INFO_FILE)):
			days.append(name)
	days.sort()
	for index: int in days.size() - _keep_days:
		SaveStore.delete_recursive(target.path_join(days[index]))
