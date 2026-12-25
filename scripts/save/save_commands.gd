# Wartungsbefehle für den Spielstand, ohne Spiel und ohne Fenster (documentation/architecture/persistenz.md):
#   -- --list-backups            vorhandene Sicherungen zeigen
#   -- --restore=2026-12-24      Sicherung dieses Tages zurückspielen (Server vorher beenden)
# Mit «--save-dir=…» für einen anderen Speicherordner. Danach beendet sich das Programm.
class_name SaveCommands
extends RefCounted

const LIST_FLAG: String = "--list-backups"
const RESTORE_FLAG: String = "--restore="
## Kein passender Befehl dabei: normal weiterfahren.
const NOTHING: int = -1


## Führt einen Wartungsbefehl aus. Gibt den Rückgabewert des Programms zurück (0 = gut, 1 = Fehler) oder NOTHING.
static func run(arguments: PackedStringArray) -> int:
	for argument: String in arguments:
		if argument == LIST_FLAG:
			return _list(SaveStore.new(SaveSession.choose_root()))
		if argument.begins_with(RESTORE_FLAG):
			return _restore(SaveStore.new(SaveSession.choose_root()), argument.trim_prefix(RESTORE_FLAG))
	return NOTHING


static func _list(store: SaveStore) -> int:
	print("Sicherungen in %s:" % ProjectSettings.globalize_path(store.path(SaveStore.BACKUP_DIR)))
	for day: String in store.list_backups():
		print("  ", day)
	return 0


static func _restore(store: SaveStore, day: String) -> int:
	var config: SaveConfig = load(SaveSession.CONFIG_PATH) as SaveConfig
	# Ein laufender Server würde den zurückgespielten Stand beim nächsten Speichern wieder überschreiben.
	if store.is_running(config.autosave_seconds * 2.0):
		print("FEHLER: Mit diesem Ordner läuft noch ein Spiel. Bitte zuerst beenden (nach einem Absturz %d Sekunden warten)."
			% int(config.autosave_seconds * 2.0))
		return 1
	var problem: String = store.restore_backup(day)
	if not problem.is_empty():
		print("FEHLER: ", problem)
		_list(store)
		return 1
	print("Sicherung vom %s zurückgespielt. Der vorherige Stand liegt in %s."
		% [day, ProjectSettings.globalize_path(store.path(SaveStore.BEFORE_RESTORE_DIR))])
	return 0
