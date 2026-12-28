# Anfragen von Person zu Person auf dem Server (E-130): «Passt du auf das Feuer auf?», «Darf ich zu dir kommen?».
# Die gefragte Person sieht eine Karte (AskCard) und stimmt zu oder lehnt ab. Erst dann passiert etwas. Zugriff: Server.asks.
#
# Neue Art von Anfrage: open(…) aufrufen und mitgeben, was bei «Ja» geschehen soll. Diese Funktion prüft selbst noch einmal,
# ob alles noch stimmt, denn bis zur Antwort kann sich viel ändern. Werte: data/balancing/asks.tres.
class_name AskService
extends RefCounted

## Die Anfrage an diese Person ist neu oder erledigt (view_of).
signal changed(player_id: int)

const CONFIG: AskConfig = preload("res://data/balancing/asks.tres")

var _server: Node
# Gefragte Person → {from, text, on_yes: Callable, seconds: Restzeit}
var _asks: Dictionary[int, Dictionary] = {}
# Person → so lange darf sie nicht wieder fragen (Sekunden)
var _pauses: Dictionary[int, float] = {}


func _init(server: Node) -> void:
	_server = server


## Offene Anfrage an diese Person: {text, seconds}, leer = keine.
func view_of(player_id: int) -> Dictionary:
	var ask: Dictionary = _asks.get(player_id, {})
	return {} if ask.is_empty() else {"text": ask["text"], "seconds": ask["seconds"]}


func open(from: int, target: int, text: String, on_yes: Callable) -> RequestResult:
	var target_state: PlayerState = _server.get_state(target)
	if target_state == null or ChatService.hides(target_state, _server.get_state(from)):
		return _server._fail(from, _tr("Diese Person ist gerade nicht erreichbar."))
	if _pauses.has(from):
		return _server._fail(from, _tr("Warte einen Moment, bevor du wieder fragst."))
	if _asks.has(target):
		return _server._fail(from, _tr("%s hat gerade eine andere Anfrage.") % _server.display_name_of(target))
	_asks[target] = {"from": from, "text": text, "on_yes": on_yes, "seconds": CONFIG.answer_seconds}
	_pauses[from] = CONFIG.pause_seconds
	_server._notify(from, _tr("Anfrage an %s gesendet.") % _server.display_name_of(target))
	changed.emit(target)
	return RequestResult.success()


func request_answer(player_id: int, is_yes: bool) -> RequestResult:
	var ask: Dictionary = _asks.get(player_id, {})
	if ask.is_empty():
		return RequestResult.failure(_tr("Die Anfrage gilt nicht mehr."))
	_asks.erase(player_id)
	changed.emit(player_id)
	if is_yes:
		(ask["on_yes"] as Callable).call()
	else:
		_server._notify(ask["from"], _tr("%s möchte gerade nicht.") % _server.display_name_of(player_id))
	return RequestResult.success()


## Alte Anfragen verfallen (Server, jede Sekunde).
func tick(delta: float) -> void:
	for player_id: int in _asks.keys():
		_asks[player_id]["seconds"] -= delta
		if _asks[player_id]["seconds"] <= 0.0:
			var from: int = _asks[player_id]["from"]
			_asks.erase(player_id)
			changed.emit(player_id)
			_server._notify(from, _tr("%s hat nicht geantwortet.") % _server.display_name_of(player_id))
	for player_id: int in _pauses.keys():
		_pauses[player_id] -= delta
		if _pauses[player_id] <= 0.0:
			_pauses.erase(player_id)


## Spieler ist gegangen: Seine Anfragen und die an ihn gelten nicht mehr.
func forget(player_id: int) -> void:
	_pauses.erase(player_id)
	for target: int in _asks.keys():
		if target == player_id or _asks[target]["from"] == player_id:
			_asks.erase(target)
			changed.emit(target)


func clear() -> void:
	_pauses.clear()
	for target: int in _asks.keys():
		_asks.erase(target)
		changed.emit(target)


func _tr(text: String) -> String:
	return TranslationServer.translate(text)
