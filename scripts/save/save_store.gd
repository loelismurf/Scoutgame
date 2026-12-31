# Dateizugriff für den Spielstand (Persistenzmodell, documentation/architecture/persistenz.md, Abschnitt 5).
# Weiss nichts über das Spiel – nur, wie man JSON-Dateien sicher schreibt und liest.
#
# Ordner (Standard user://server_data/):
#   world.json                  Welt: Gebäude, Sammelpunkte, ID des Solo-Spielers
#   players/<spieler-id>.json   Rucksack, Quests, Position
#   journal/current.jsonl       Journal: eine Zeile pro Buchung seit dem letzten Speichern
#   journal/archive/…           abgearbeitete Journale
#   accounts.json, departments/ Konten (Zugangsschlüssel → Spieler-ID) und Abteilungen
#   server.json                 Ausweis des Servers (geheim, siehe ServerIdentity)
#   access.json                 Einladungscode (siehe ServerAccess)
#   backups/<JJJJ-MM-TT>/       tägliche Kopien aller Dateien oben
#   damaged/                    beschädigte Dateien, zum Nachschauen aufgehoben
#   before_restore/<zeit>/      der Stand, der vor dem Zurückspielen einer Sicherung galt
#
# Sicheres Schreiben: erst «datei.json.tmp» vollständig schreiben, dann die alte Datei zu «datei.json.bak»
# machen, dann «.tmp» umbenennen. Stürzt das Spiel mittendrin ab, ist immer eine vollständige Datei da.
#
# Sicheres Lesen: Ist eine Datei beschädigt oder fehlt sie, gilt die neuste heile Kopie: «.tmp», «.bak», dann
# die täglichen Sicherungen. «recovered» sagt, welche Dateien so gerettet wurden – SaveSession spielt
# danach die Buchungen aus dem Journal-Archiv nach. «lost» sind Dateien ohne eine einzige heile Kopie.
class_name SaveStore
extends RefCounted

## Aktuelle Version des Speicherformats. Bei Änderungen erhöhen und in SaveMigrations nachführen.
const SAVE_VERSION: int = 1
const JOURNAL_FILE: String = "journal/current.jsonl"
const JOURNAL_ARCHIVE_DIR: String = "journal/archive"
const BACKUP_DIR: String = "backups"
const TMP_SUFFIX: String = ".tmp"
const PREVIOUS_SUFFIX: String = ".bak"
const DAMAGED_DIR: String = "damaged"
const BEFORE_RESTORE_DIR: String = "before_restore"
## Liegt in jeder vollständigen Sicherung (ältere Sicherungen enthielten nur Welt und Spieler).
const BACKUP_INFO_FILE: String = "backup.json"
## Gibt es nur, solange gespielt wird. Schützt davor, einen laufenden Server zurückzusetzen.
const RUNNING_FILE: String = "running.txt"
const SINGLE_FILES: Array[String] = ["world.json", "accounts.json", "moderation.json", "server.json", "access.json"]
const FILE_DIRS: Array[String] = ["players", "departments"]

var root: String
## Gerettete Dateien: relativer Pfad → Kopie, die stattdessen gelesen wurde.
var recovered: Dictionary[String, String] = {}
## Beschädigte Dateien ohne heile Kopie. Sie bleiben unverändert liegen.
var lost: Dictionary[String, bool] = {}

# Beschädigte Dateien, die in dieser Sitzung schon nach damaged/ kopiert sind.
var _kept_damaged: Dictionary[String, bool] = {}


func _init(root_dir: String) -> void:
	root = root_dir
	DirAccess.make_dir_recursive_absolute(root)


func path(relative: String) -> String:
	return root.path_join(relative)


# --------------------------------------------------------------------------------------------
# JSON-Dateien
# --------------------------------------------------------------------------------------------

## Schreibt sicher (erst .tmp, dann ersetzen, die alte Datei bleibt als .bak). false = etwas ging schief,
## die bisherige Datei gilt weiter.
func write_json(relative: String, data: Dictionary) -> bool:
	var target: String = path(relative)
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var tmp: String = target + TMP_SUFFIX
	var bytes: PackedByteArray = JSON.stringify(data, "\t").to_utf8_buffer()
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("SaveStore: Kann %s nicht schreiben (%s)." % [tmp, error_string(FileAccess.get_open_error())])
		return false
	file.store_buffer(bytes)
	file.flush()
	file.close()
	# Volle Festplatte: Die .tmp-Datei ist dann zu kurz und darf die gute Datei nicht ersetzen.
	if _length_of(tmp) != bytes.size():
		DirAccess.remove_absolute(tmp)
		push_error("SaveStore: %s konnte nicht vollständig geschrieben werden. Ist die Festplatte voll?" % tmp)
		return false
	# Eine beschädigte Datei darf die heile .bak-Kopie nicht verdrängen.
	if FileAccess.file_exists(target) and not recovered.has(relative) and not lost.has(relative):
		DirAccess.rename_absolute(target, target + PREVIOUS_SUFFIX)
	# Fehlt die Hauptdatei wegen eines Absturzes genau hier, nimmt read_json die vollständige .tmp-Datei.
	if DirAccess.rename_absolute(tmp, target) != OK:
		push_error("SaveStore: Umbenennen %s → %s fehlgeschlagen." % [tmp, target])
		return false
	if not FileAccess.file_exists(target + PREVIOUS_SUFFIX):
		DirAccess.copy_absolute(target, target + PREVIOUS_SUFFIX)  # auch eine neue Datei hat sofort eine zweite Kopie
	recovered.erase(relative)
	lost.erase(relative)
	return true


## Liest eine JSON-Datei. Ist sie beschädigt oder fehlt sie, gilt die neuste heile Kopie (siehe «recovered»).
## Gibt es keine, kommt {} zurück.
func read_json(relative: String) -> Dictionary:
	var target: String = path(relative)
	recovered.erase(relative)
	lost.erase(relative)
	var main_exists: bool = FileAccess.file_exists(target)
	if main_exists:
		var parsed: Variant = _load(target)
		if parsed != null:
			if FileAccess.file_exists(target + TMP_SUFFIX):
				DirAccess.remove_absolute(target + TMP_SUFFIX)  # unvollständiger Schreibversuch – die Hauptdatei gilt
			return parsed
		push_error("SaveStore: %s ist beschädigt." % target)
		_keep_damaged(relative)
	for copy: String in _older_copies(relative):
		var parsed: Variant = _load(copy)
		if parsed == null:
			continue
		if main_exists or not copy.ends_with(TMP_SUFFIX):
			recovered[relative] = copy
			print("SaveStore: %s gerettet aus %s." % [relative, copy])
		return parsed  # .tmp ohne Hauptdatei: Absturz zwischen Schreiben und Umbenennen, nichts verloren
	if main_exists:
		lost[relative] = true
	return {}


## Dasselbe, aber nur zum Nachschauen: meldet nichts, merkt sich nichts und räumt nichts auf.
func peek_json(relative: String) -> Dictionary:
	var copies: Array[String] = _older_copies(relative)
	copies.push_front(path(relative))
	for copy: String in copies:
		var parsed: Variant = _load(copy)
		if parsed != null:
			return parsed
	return {}


# Alle Kopien, die es von einer Datei geben kann, neuste zuerst.
func _older_copies(relative: String) -> Array[String]:
	var result: Array[String] = [path(relative) + TMP_SUFFIX, path(relative) + PREVIOUS_SUFFIX]
	var backups: PackedStringArray = list_backups()
	backups.reverse()
	for day: String in backups:
		result.append(path(BACKUP_DIR).path_join(day).path_join(relative))
	return result


# Inhalt einer Datei oder null, wenn sie fehlt oder beschädigt ist.
func _load(file_path: String) -> Variant:
	return parse_dictionary(FileAccess.get_file_as_string(file_path)) if FileAccess.file_exists(file_path) else null


func _keep_damaged(relative: String) -> void:
	if _kept_damaged.has(relative):
		return
	_kept_damaged[relative] = true
	DirAccess.make_dir_recursive_absolute(path(DAMAGED_DIR))
	DirAccess.copy_absolute(path(relative),
		path(DAMAGED_DIR).path_join("%s_%s" % [_stamp(), relative.replace("/", "_")]))


static func _length_of(file_path: String) -> int:
	var file := FileAccess.open(file_path, FileAccess.READ)
	return file.get_length() if file != null else -1


static func _stamp() -> String:
	return Time.get_datetime_string_from_system(true).replace(":", "-")


## Alle JSON-Dateien in einem Unterordner (relative Pfade, z. B. «departments/<id>.json»).
func list_json(relative_dir: String) -> PackedStringArray:
	var result := PackedStringArray()
	if not DirAccess.dir_exists_absolute(path(relative_dir)):
		return result
	for raw_name: String in DirAccess.get_files_at(path(relative_dir)):
		var file_name: String = raw_name.trim_suffix(TMP_SUFFIX).trim_suffix(PREVIOUS_SUFFIX)
		var relative: String = relative_dir.path_join(file_name)
		if file_name.ends_with(".json") and not relative in result:
			result.append(relative)
	return result


## Löscht eine Datei samt ihren Kopien daneben (gelöschte Abteilung). In den Tagessicherungen bleibt sie, bis diese wegfallen.
func delete_file(relative: String) -> void:
	for suffix: String in ["", PREVIOUS_SUFFIX, TMP_SUFFIX]:
		if FileAccess.file_exists(path(relative) + suffix):
			DirAccess.remove_absolute(path(relative) + suffix)


func has_file(relative: String) -> bool:
	return FileAccess.file_exists(path(relative)) or FileAccess.file_exists(path(relative) + TMP_SUFFIX)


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
	if file.get_error() != OK:
		push_error("SaveStore: Buchung nicht ins Journal geschrieben (%s)." % error_string(file.get_error()))


## Alle Buchungen des aktuellen Journals in Reihenfolge. Eine halb geschriebene letzte Zeile
## (Absturz beim Schreiben) wird übersprungen.
func read_journal() -> Array[Dictionary]:
	return _read_entries(path(JOURNAL_FILE))


## Abgearbeitete Buchungen seit «since» (Zeit wie in «saved_at», leer = alle), älteste zuerst. Nur nötig, wenn
## eine Datei aus einer älteren Kopie gerettet wurde.
func read_archive(since: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var archive_dir: String = path(JOURNAL_ARCHIVE_DIR)
	if not DirAccess.dir_exists_absolute(archive_dir):
		return entries
	var names: PackedStringArray = DirAccess.get_files_at(archive_dir)
	names.sort()  # Namen beginnen mit der Zeit
	for file_name: String in names:
		if file_name >= since.replace(":", "-"):
			entries.append_array(_read_entries(archive_dir.path_join(file_name)))
	return entries


func _read_entries(target: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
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

## Einmal pro Tag (vor dem ersten Speichern des Tages) alle Spielstand-Dateien kopieren und alte Kopien und
## Journal-Archive löschen, sodass höchstens keep_days übrig bleiben. Von einer beschädigten Datei wird die
## neuste heile Kopie genommen, sonst wären nach ein paar Tagen alle Sicherungen beschädigt.
func make_daily_backup(day: String, keep_days: int) -> void:
	if keep_days <= 0:
		return
	var backup_root: String = path(BACKUP_DIR)
	var today_dir: String = backup_root.path_join(day)
	if not DirAccess.dir_exists_absolute(today_dir) and FileAccess.file_exists(path("world.json")):
		if not _copy_all_to(today_dir):
			push_error("SaveStore: Tägliche Sicherung nach %s fehlgeschlagen." % today_dir)
			return  # ohne neue Sicherung auch keine alte löschen
	_keep_newest(backup_root, keep_days, true)
	_keep_newest(path(JOURNAL_ARCHIVE_DIR), keep_days * 24 * 60, false)  # ca. ein Archiv pro Minute


# Erst in einen .tmp-Ordner, dann umbenennen: Eine halbe Sicherung sieht nie wie eine ganze aus.
func _copy_all_to(target_dir: String) -> bool:
	var tmp_dir: String = target_dir + TMP_SUFFIX
	delete_recursive(tmp_dir)
	var files: Array[String] = SINGLE_FILES.duplicate()
	for dir_name: String in FILE_DIRS:
		files.append_array(Array(list_json(dir_name)))
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	for relative: String in files:
		var source: String = path(relative) if _load(path(relative)) != null else ""
		if source.is_empty():
			for copy: String in _older_copies(relative):
				if _load(copy) != null:
					source = copy
					break
		if source.is_empty():
			continue  # gibt es (noch) nicht
		if not _copy_file(source, tmp_dir.path_join(relative)):
			delete_recursive(tmp_dir)
			return false
	var info := FileAccess.open(tmp_dir.path_join(BACKUP_INFO_FILE), FileAccess.WRITE)
	if info == null:
		delete_recursive(tmp_dir)
		return false
	info.store_string(JSON.stringify({"created": _stamp(), "save_version": SAVE_VERSION}))
	info.close()
	if DirAccess.rename_absolute(tmp_dir, target_dir) != OK:
		delete_recursive(tmp_dir)
		return false
	return true


## Den heutigen Stand (ohne Journal und ohne ältere Sicherungen) in einen eigenen Ordner kopieren, für BackupMirror.
func copy_current_to(target_dir: String) -> bool:
	delete_recursive(target_dir)
	return _copy_all_to(target_dir)


## Ordner mit allem Inhalt kopieren. false, sobald eine Datei fehlt oder nicht gleich gross ankommt.
static func copy_tree(source_dir: String, target_dir: String) -> bool:
	if not DirAccess.dir_exists_absolute(source_dir) or DirAccess.make_dir_recursive_absolute(target_dir) != OK:
		return false
	for file_name: String in DirAccess.get_files_at(source_dir):
		if not _copy_file(source_dir.path_join(file_name), target_dir.path_join(file_name)):
			return false
	for dir_name: String in DirAccess.get_directories_at(source_dir):
		if not copy_tree(source_dir.path_join(dir_name), target_dir.path_join(dir_name)):
			return false
	return true


static func _copy_file(source: String, target: String) -> bool:
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	return DirAccess.copy_absolute(source, target) == OK and _length_of(target) == _length_of(source)


## Liste der vorhandenen Sicherungen (Ordnernamen = Datum), älteste zuerst.
func list_backups() -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(path(BACKUP_DIR)):
		return PackedStringArray()
	var names := PackedStringArray()
	for dir_name: String in DirAccess.get_directories_at(path(BACKUP_DIR)):
		if not dir_name.ends_with(TMP_SUFFIX):
			names.append(dir_name)
	names.sort()
	return names


## Spielt die Sicherung eines Tages zurück. Der heutige Stand wandert nach before_restore/<zeit>/, es geht also
## nichts verloren. Konten, Sperren und Ausweis bleiben, wie sie heute sind (sonst käme niemand mehr herein, der seither
## dazugekommen ist) – ausser sie sind beschädigt. Gibt "" zurück, wenn es geklappt hat, sonst den Grund.
func restore_backup(day: String) -> String:
	if not day in list_backups():
		return "Es gibt keine Sicherung vom %s." % day
	var source_dir: String = path(BACKUP_DIR).path_join(day)
	if _load(source_dir.path_join("world.json")) == null:
		return "Die Sicherung vom %s ist beschädigt." % day
	var aside: String = path(BEFORE_RESTORE_DIR).path_join(_stamp())
	DirAccess.make_dir_recursive_absolute(aside)
	# Das Journal muss mit weg: Es enthält Buchungen, die nach der Sicherung passiert sind.
	var replaced: Array[String] = ["players", "journal"]
	if FileAccess.file_exists(source_dir.path_join(BACKUP_INFO_FILE)):
		replaced.append("departments")
	for file_name: String in SINGLE_FILES:
		var keep: bool = file_name != "world.json" and _load(path(file_name)) != null
		if not keep:
			replaced.append_array([file_name, file_name + TMP_SUFFIX, file_name + PREVIOUS_SUFFIX])
	for name: String in replaced:
		if DirAccess.dir_exists_absolute(path(name)) or FileAccess.file_exists(path(name)):
			if DirAccess.rename_absolute(path(name), aside.path_join(name)) != OK:
				return "«%s» lässt sich nicht verschieben. Läuft der Server noch? Bisher Verschobenes liegt in %s." % [name, aside]
	var files: Array[String] = []
	for file_name: String in SINGLE_FILES:
		files.append(file_name)
	for dir_name: String in FILE_DIRS:
		if DirAccess.dir_exists_absolute(source_dir.path_join(dir_name)):
			for file_name: String in DirAccess.get_files_at(source_dir.path_join(dir_name)):
				files.append(dir_name.path_join(file_name))
	for relative: String in files:
		var source: String = source_dir.path_join(relative)
		if FileAccess.file_exists(source) and not FileAccess.file_exists(path(relative)):
			if not _copy_file(source, path(relative)):
				return "«%s» lässt sich nicht zurückkopieren. Der vorherige Stand liegt in %s." % [relative, aside]
	recovered.clear()
	lost.clear()
	return ""


# --------------------------------------------------------------------------------------------
# Läuft gerade ein Spiel mit diesem Ordner?
# --------------------------------------------------------------------------------------------

## Bei jedem Speichern aufrufen: «Ich laufe noch».
func mark_running() -> void:
	var file := FileAccess.open(path(RUNNING_FILE), FileAccess.WRITE)
	if file != null:
		file.store_string(_stamp())


func clear_running() -> void:
	if FileAccess.file_exists(path(RUNNING_FILE)):
		DirAccess.remove_absolute(path(RUNNING_FILE))


## Hat sich in den letzten Sekunden ein Spiel gemeldet? (Nach einem Absturz bleibt die Datei liegen und veraltet.)
func is_running(max_age_seconds: float) -> bool:
	var file_path: String = path(RUNNING_FILE)
	return FileAccess.file_exists(file_path) \
		and Time.get_unix_time_from_system() - FileAccess.get_modified_time(file_path) < max_age_seconds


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
