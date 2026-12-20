# Startet und stoppt die Docker-Dienste neben dem Spielserver (server/docker-compose.yml): eCamp und die
# Spiel-Brücke. Teil von EcampLink; läuft nur im Spielserver.
#
# Ablauf beim Start:
#   1. server/.env prüfen – fehlt sie, wird sie aus .env.example mit zufälligen Geheimnissen angelegt
#   2. «docker compose up -d» in einem eigenen Thread (das Spiel ruckelt nicht, auch wenn es dauert)
#   3. Signal «finished» mit Erfolg und Ausgabe – auf die Brücke wartet danach EcampLink
class_name EcampStack
extends Node

## «docker compose up» ist fertig (ok = Befehl erfolgreich). message: letzte Zeilen der Ausgabe.
signal finished(ok: bool, message: String)

const ENV_FILE: String = ".env"
const ENV_TEMPLATE: String = ".env.example"
const PLACEHOLDER: String = "bitte-aendern"

var _config: EcampConfig
var _thread: Thread
## Hat dieser Spielserver die Dienste selbst gestartet? (Nur dann beim Beenden ggf. wieder stoppen.)
var started_by_us: bool = false


func setup(config: EcampConfig) -> void:
	_config = config


## Absoluter Ordner mit docker-compose.yml. Aus dem Projekt gestartet: res://server.
## Exportiertes Spiel: Ordner «server» neben dem Programm.
func stack_dir() -> String:
	var dir: String = ProjectSettings.globalize_path(_config.stack_dir) if _config.stack_dir.begins_with("res://") \
		else _config.stack_dir
	if not DirAccess.dir_exists_absolute(dir):
		dir = OS.get_executable_path().get_base_dir().path_join("server")
	return dir


## Liest server/.env (legt sie bei Bedarf an). Leer, wenn der Ordner fehlt.
func ensure_env() -> Dictionary:
	var dir: String = stack_dir()
	var env_path: String = dir.path_join(ENV_FILE)
	if not FileAccess.file_exists(env_path):
		var example: String = FileAccess.get_file_as_string(dir.path_join(ENV_TEMPLATE))
		if example.is_empty():
			push_warning("EcampStack: %s fehlt – Lagerplaner bleibt aus." % dir.path_join(ENV_TEMPLATE))
			return {}
		var lines: PackedStringArray = []
		for line: String in example.split("\n"):
			lines.append(line.replace(PLACEHOLDER, Crypto.new().generate_random_bytes(16).hex_encode()))
		var file := FileAccess.open(env_path, FileAccess.WRITE)
		if file == null:
			return {}
		file.store_string("\n".join(lines))
		file.close()
		print("EcampStack: %s mit neuen Schlüsseln angelegt." % env_path)
	return parse_env(FileAccess.get_file_as_string(env_path))


## «NAME=Wert»-Zeilen lesen (Kommentare mit # werden übersprungen).
static func parse_env(text: String) -> Dictionary:
	var values: Dictionary = {}
	for line: String in text.split("\n"):
		var clean: String = line.strip_edges()
		if clean.is_empty() or clean.begins_with("#") or not "=" in clean:
			continue
		values[clean.get_slice("=", 0).strip_edges()] = clean.substr(clean.find("=") + 1).strip_edges()
	return values


## Dienste hochfahren (asynchron, Ergebnis über das Signal «finished»).
func compose_up() -> void:
	if _thread != null:
		return
	started_by_us = true
	_thread = Thread.new()
	_thread.start(_run_compose.bind(["up", "-d"]))


## Dienste anhalten (blockiert kurz – nur beim Beenden verwenden). Daten bleiben im Docker-Volume.
func compose_stop() -> void:
	var output: Array = []
	OS.execute("docker", _compose_args(["stop"]), output, true)


func _compose_args(command: Array) -> PackedStringArray:
	var dir: String = stack_dir()
	var args := PackedStringArray(["compose", "-f", dir.path_join("docker-compose.yml"), "-p", _config.compose_project])
	args.append_array(command)
	return args


# Läuft im Thread: Docker kann beim ersten Start einige Minuten brauchen (Image bauen, Datenbank anlegen).
func _run_compose(command: Array) -> void:
	var output: Array = []
	var exit_code: int = OS.execute("docker", _compose_args(command), output, true)
	_on_compose_done.call_deferred(exit_code, "\n".join(output))


func _on_compose_done(exit_code: int, output: String) -> void:
	_thread.wait_to_finish()
	_thread = null
	var lines: PackedStringArray = output.strip_edges().split("\n")
	var tail: String = "\n".join(lines.slice(maxi(lines.size() - 4, 0)))
	if exit_code != 0:
		push_warning("EcampStack: docker compose meldet Fehler %d:\n%s" % [exit_code, tail])
	finished.emit(exit_code == 0, tail if exit_code != 0 else "")


func _exit_tree() -> void:
	if _thread != null:
		_thread.wait_to_finish()
