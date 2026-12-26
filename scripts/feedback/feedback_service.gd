# Rückmeldungen von Testpersonen auf dem Server: eine Zeile JSON pro Rückmeldung in feedback.jsonl im Speicherordner (E-106).
#
# Es steht nicht dabei, wer geschrieben hat: kein Name, kein Konto, kein genauer Ort. Persönliche Daten im Text lehnt der
# TextFilter ab. Nichts geht an einen fremden Dienst; wer den Server betreibt, liest die Datei. Grenzen: data/balancing/feedback.tres.
class_name FeedbackService
extends RefCounted

const FILE: String = "feedback.jsonl"
## Angaben zur Technik, die das Programm mitschickt. Anderes wird weggelassen.
const DETAILS: Array[String] = ["profile", "fps", "place"]
const MAX_DETAIL_LENGTH: int = 40

var _server: Node
# Spieler → Zeitpunkt der letzten Rückmeldung (ms)
var _last: Dictionary[int, int] = {}


func _init(server: Node) -> void:
	_server = server


func path() -> String:
	return SaveSession.choose_root().path_join(FILE)


func forget(player_id: int) -> void:
	_last.erase(player_id)


func request_send(player_id: int, kind: String, text: String, details: Dictionary) -> RequestResult:
	var config: FeedbackConfig = GameData.feedback
	var message: String = text.strip_edges()
	if not config.kinds.has(kind) or _server.get_state(player_id) == null:
		return RequestResult.failure("Ungültige Anfrage.")
	if message.length() < config.min_length or message.length() > config.max_length:
		return _server._fail(player_id, _tr("Schreib zwischen %d und %d Zeichen.") % [config.min_length, config.max_length])
	if TextFilter.contains_personal_data(message):
		return _server._fail(player_id, _tr("Teile keine persönlichen Daten (Telefonnummer, E-Mail, Adresse, Links)."))
	var now: int = Time.get_ticks_msec()
	if _last.has(player_id) and now - _last[player_id] < int(config.pause_seconds * 1000.0):
		return _server._fail(player_id, _tr("Danke! Warte einen Moment bis zur nächsten Rückmeldung."))
	var entry: Dictionary = {"date": Time.get_date_string_from_system(), "version": GameVersion.own()["version"], "kind": kind, "text": message}
	for key: String in DETAILS:
		if details.has(key):
			entry[key] = str(details[key]).left(MAX_DETAIL_LENGTH)
	if not _append(entry, config.max_file_bytes):
		return _server._fail(player_id, _tr("Die Rückmeldung konnte nicht gespeichert werden."))
	_last[player_id] = now
	_server._notify(player_id, _tr("Danke für deine Rückmeldung!"))
	return RequestResult.success()


func _append(entry: Dictionary, max_bytes: int) -> bool:
	DirAccess.make_dir_recursive_absolute(SaveSession.choose_root())
	var exists: bool = FileAccess.file_exists(path())
	var file: FileAccess = FileAccess.open(path(), FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if file == null or file.get_length() > max_bytes:
		return false
	file.seek_end()
	return file.store_line(JSON.stringify(entry))


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
