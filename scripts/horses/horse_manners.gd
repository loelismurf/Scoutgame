# Fremde Pferde streichelt man nicht ungefragt: Sie können erschrecken, beissen oder ausschlagen, und nicht jedes darf gefüttert werden.
#
# Wem ein Pferd gehört, wer es mietet oder daran beteiligt ist, darf es streicheln. Für die Pferde auf den Weiden fragt man im
# Reitstall des Dorfes (Knopf im StablePanel). Die Erlaubnis gilt für den laufenden Spieltag. Streicheln ist nur Stimmung und kein
# Spielstand, darum läuft das ohne Server, bei jeder Person für sich.
class_name HorseManners
extends RefCounted

const TITLE: String = "Fremde Pferde nicht streicheln"
const WARNING: String = "Dieses Pferd gehört dir nicht. Fass fremde Pferde nie ungefragt an und füttere sie nicht: Sie können erschrecken, beissen oder ausschlagen. Frag zuerst im Reitstall um Erlaubnis."
const ADVICE: String = "Gern! Geh langsam von vorn seitlich auf das Pferd zu und sprich es an. Lass es an deiner Hand riechen und streichle es am Hals. Stell dich nie direkt hinter ein Pferd."

# Ort des Stalls → Tag, an dem man gefragt hat
static var _asked: Dictionary[WorldPosition, int] = {}


## Im Stall um Erlaubnis fragen.
static func ask_at(stable: HorseStable) -> void:
	_asked[WorldPosition.of(stable.global_position)] = _today(stable)


static func is_allowed_at(place: Node3D) -> bool:
	var here: WorldPosition = WorldPosition.of(place.global_position)
	for stable_place: WorldPosition in _asked:
		if _asked[stable_place] == _today(place) and stable_place.distance_to(here) <= GameData.riding.petting_reach:
			return true
	return false


## Warnt, wenn man dieses Pferd nicht streicheln soll. Zurück kommt, ob man darf.
static func check(horse: Node3D) -> bool:
	if is_allowed_at(horse):
		return true
	Events.message_requested.emit(TITLE, WARNING)
	return false


static func forget() -> void:
	_asked.clear()


static func _today(node: Node) -> int:
	var clock := node.get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	return clock.day() if clock != null else 0
