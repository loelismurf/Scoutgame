# Dateizugriff für den Spielstand (Persistenzmodell, documentation/architecture/persistenz.md, Abschnitt 5).
# Weiss nichts über das Spiel – nur, wie man JSON-Dateien sicher schreibt und liest.
#
# Ordner (Standard user://server_data/):
#   world.json                  Welt: Gebäude, Sammelpunkte, ID des Solo-Spielers
#   players/<spieler-id>.json   Rucksack, Quests, Position
#   journal/current.jsonl       Journal: eine Zeile pro Buchung seit dem letzten Speichern
#   journal/archive/…           abgearbeitete Journale
#   backups/<JJJJ-MM-TT>/       tägliche Kopien
#
# Sicheres Schreiben: erst «datei.json.tmp» vollständig schreiben, dann die alte Datei ersetzen.
# Stürzt das Spiel mittendrin ab, ist entweder die alte oder die neue Datei vollständig vorhanden.
class_name SaveStore
extends RefCounted

## Aktuelle Version des Speicherformats. Bei Änderungen erhöhen und in SaveMigrations nachführen.
const SAVE_VERSION: int = 1
const JOURNAL_FILE: String = "journal/current.jsonl"
const JOURNAL_ARCHIVE_DIR: String = "journal/archive"
const BACKUP_DIR: String = "backups"
const TMP_SUFFIX: String = ".tmp"

var root: String


func _init(root_dir: String) -> void:
	root = root_dir
	DirAccess.make_dir_recursive_absolute(root)


func path(relative: String) -> String:
	return root.path_join(relative)


# --------------------------------------------------------------------------------------------
# JSON-Dateien
# --------------------------------------------------------------------------------------------

## Schreibt sicher (erst .tmp, dann ersetzen). Gibt false zurück, wenn etwas schiefging.
func write_json(relative: String, data: Dictionary) -> bool:
	var target: String = path(relative)
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var tmp: String = target + TMP_SUFFIX
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("SaveStore: Kann %s nicht schreiben (%s)." % [tmp, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	file.close()
	# Erst jetzt ist die .tmp-Datei vollständig. Unter Windows wird die alte Datei beim Umbenennen
	# kurz entfernt – deshalb nimmt read_json die .tmp-Datei, falls die Hauptdatei fehlt.
	if DirAccess.rename_absolute(tmp, target) != OK:
		push_error("SaveStore: Umbenennen %s → %s fehlgeschlagen." % [tmp, target])
		return false
	return true


## Liest eine JSON-Datei. Fehlt sie oder ist sie beschädigt, kommt {} zurück.
func read_json(relative: String) -> Dictionary:
	var target: String = path(relative)
	var tmp: String = target + TMP_SUFFIX
	if FileAccess.file_exists(target):
		if FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(tmp)  # unvollständiger Schreibversuch – die Hauptdatei gilt
		return _parse(target)
	if FileAccess.file_exists(tmp):
		return _parse(tmp)  # Absturz zwischen Schreiben und Umbenennen: .tmp ist vollständig
	return {}


## Alle JSON-Dateien in einem Unterordner (relative Pfade, z. B. «departments/<id>.json»).
func list_json(relative_dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	if not DirAccess.dir_exists_absolute(path(relative_dir)):
		return result
	for file_name: String in DirAccess.get_files_at(path(relative_dir)):
		if file_name.ends_with(".json"):
			result.append(relative_dir.path_join(file_name))
	return result


func has_file(relative: String) -> bool:
	return FileAccess.file_exists(path(relative)) or FileAccess.file_exists(path(relative) + TMP_SUFFIX)


func _parse(file_path: String) -> Dictionary:
	var parsed: Variant = parse_dictionary(FileAccess.get_file_as_string(file_path))
	if parsed is Dictionary:
		return parsed
	push_error("SaveStore: %s ist beschädigt und wird ignoriert." % file_path)
	return {}


## JSON-Text → Dictionary oder null (ohne Fehlermeldung der Engine bei kaputtem Text).
static func parse_dictionary(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return null
	return json.data


# --------------------------------------------------------------------------------------------
# Journal
# --------------------------------------------------------------------------------------------

## Hängt eine Buchung ans Journal an und schreibt sie sofort auf die Festplatte.
func append_journal(entry: Dictionary) -> void:
	var target: String = path(JOURNAL_FILE)
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var mode: FileAccess.ModeFlags = FileAccess.READ_WRITE if FileAccess.file_exists(target) else FileAccess.WRITE
	var file := FileAccess.open(target, mode)
	if file == null:
		push_error("SaveStore: Journal %s nicht beschreibbar." % target)
		return
	file.seek_end()
	file.store_line(JSON.stringify(entry))
	file.flush()


## Alle Buchungen des aktuellen Journals in Reihenfolge. Eine halb geschriebene letzte Zeile
## (Absturz beim Schreiben) wird übersprungen.
func read_journal() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var target: String = path(JOURNAL_FILE)
	if not FileAccess.file_exists(target):
		return entries
	for line: String in FileAccess.get_file_as_string(target).split("\n", false):
		var parsed: Variant = parse_dictionary(line)
		if parsed is Dictionary and (parsed as Dictionary).has("tx"):
			entries.append(parsed)
	return entries


## Nach erfolgreichem Speichern: das Journal ist im Stand enthalten und wandert ins Archiv.
func archive_journal(stamp: String) -> void:
	var target: String = path(JOURNAL_FILE)
	if not FileAccess.file_exists(target):
		return
	var archive_dir: String = path(JOURNAL_ARCHIVE_DIR)
	DirAccess.make_dir_recursive_absolute(archive_dir)
	DirAccess.rename_absolute(target, archive_dir.path_join("%s.jsonl" % stamp))


# --------------------------------------------------------------------------------------------
# Sicherungskopien
# --------------------------------------------------------------------------------------------

## Einmal pro Tag (vor dem ersten Speichern des Tages) eine Kopie der Spielstand-Dateien anlegen
## und alte Kopien und Journal-Archive löschen, sodass höchstens keep_days übrig bleiben.
func make_daily_backup(day: String, keep_days: int) -> void:
	if keep_days <= 0:
		return
	var backup_root: String = path(BACKUP_DIR)
	var today_dir: String = backup_root.path_join(day)
	if not DirAccess.dir_exists_absolute(today_dir) and FileAccess.file_exists(path("world.json")):
		DirAccess.make_dir_recursive_absolute(today_dir.path_join("players"))
		DirAccess.copy_absolute(path("world.json"), today_dir.path_join("world.json"))
		var players_dir: String = path("players")
		var player_files: PackedStringArray = DirAccess.get_files_at(players_dir) \
			if DirAccess.dir_exists_absolute(players_dir) else PackedStringArray()
		for file_name: String in player_files:
			if file_name.ends_with(".json"):
				DirAccess.copy_absolute(path("players").path_join(file_name),
					today_dir.path_join("players").path_join(file_name))
	_keep_newest(backup_root, keep_days, true)
	_keep_newest(path(JOURNAL_ARCHIVE_DIR), keep_days * 24 * 60, false)  # ca. ein Archiv pro Minute


## Liste der vorhandenen Sicherungen (Ordnernamen = Datum), älteste zuerst.
func list_backups() -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(path(BACKUP_DIR)):
		return PackedStringArray()
	var names: PackedStringArray = DirAccess.get_directories_at(path(BACKUP_DIR))
	names.sort()
	return names


func _keep_newest(dir_path: String, keep: int, are_dirs: bool) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var names: PackedStringArray = DirAccess.get_directories_at(dir_path) if are_dirs \
		else DirAccess.get_files_at(dir_path)
	names.sort()  # Namen beginnen mit dem Datum → alphabetisch = zeitlich
	for i: int in range(names.size() - keep):
		var old: String = dir_path.path_join(names[i])
		if are_dirs:
			delete_recursive(old)
		else:
			DirAccess.remove_absolute(old)


## Löscht einen Ordner mit allem Inhalt (für alte Sicherungen und für Tests).
static func delete_recursive(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	for file_name: String in DirAccess.get_files_at(dir_path):
		DirAccess.remove_absolute(dir_path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		delete_recursive(dir_path.path_join(sub_dir))
	DirAccess.remove_absolute(dir_path)
