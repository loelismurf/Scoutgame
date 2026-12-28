# Gespräche auf dem Server: Solange jemand mit einer Figur spricht (Dialog, Laden, Knotenprüfung), bleibt sie stehen und
# läuft nicht nach ihrem Tagesplan davon. Danach holt sie den Rückstand auf (Npc.own_minutes). Zugriff: Server.talks.
#
# Beginn: Server.request_talk. Ende: Der Spieler schliesst das Fenster (Client.end_talk), geht weg oder verlässt das Spiel.
class_name TalkService
extends RefCounted

## Eine Figur bleibt stehen (true) oder geht weiter (false). Der Host schickt das an alle Mitspieler.
signal held_changed(npc: Npc, held: bool)

## Ist man weiter weg als so viele Meter, ist das Gespräch zu Ende, auch wenn das Fenster nie geschlossen wurde.
const LOST_DISTANCE: float = 8.0

var _server: Node
# Spieler → Figur, mit der er gerade spricht.
var _talks: Dictionary[int, Npc] = {}
# Figuren, die aus einem anderen Grund hier bleiben (Feuerwache).
var _kept: Array = []


func _init(server: Node) -> void:
	_server = server


func begin(player_id: int, npc: Npc) -> void:
	if _talks.get(player_id) == npc:
		return
	end(player_id)
	_talks[player_id] = npc
	_hold(npc, true)


func end(player_id: int) -> void:
	if not _talks.has(player_id):
		return
	var npc: Variant = _talks[player_id]
	_talks.erase(player_id)
	if is_instance_valid(npc) and npc not in _talks.values() and npc not in _kept:  # vielleicht spricht noch jemand anders mit ihr
		_hold(npc, false)


## Figur bleibt an ihrem Platz, bis das wieder aufgehoben wird – auch ohne Gespräch (FireWatch).
func keep(npc: Npc, is_kept: bool) -> void:
	_kept = _kept.filter(func(other: Variant) -> bool: return is_instance_valid(other) and other != npc)
	if is_kept:
		_kept.append(npc)
		_hold(npc, true)
	elif npc not in _talks.values():
		_hold(npc, false)


## Regelmässig prüfen, ob noch alle da sind (Server, jede Sekunde).
func tick() -> void:
	for player_id: int in _talks.keys():
		var player: Node3D = _server.get_player_node(player_id)
		var npc: Variant = _talks[player_id]
		if player == null or not is_instance_valid(npc) \
				or player.global_position.distance_to((npc as Npc).global_position) > LOST_DISTANCE:
			end(player_id)


func clear() -> void:
	for player_id: int in _talks.keys():
		end(player_id)


func _hold(npc: Npc, held: bool) -> void:
	npc.is_held = held
	held_changed.emit(npc, held)
