# Der Faden der endlosen Geschichte EINES Spielers (Teil von PlayerState, geändert nur vom Server).
#
# Gespeichert werden nur ein paar Zahlen – die Quests selbst rechnet der Geschichtenweber jederzeit aus
# diesen Zahlen neu aus (StoryWeaver). So bleibt der Spielstand klein, egal wie lange jemand spielt.
class_name StoryThread
extends RefCounted

signal changed

## Startwert für alle Zufallsentscheide dieses Spielers (0 = noch nicht gesetzt).
var seed_value: int = 0
## Nummer der nächsten bzw. laufenden Episode (= Anzahl erledigter Episoden).
var episode: int = 0
## Nummern der Entdeckungsorte, die gerade in der Welt liegen (unentdeckt oder angefangen).
var open_discoveries: Array[int] = []
## Nummer des nächsten Entdeckungsortes, der entsteht.
var next_discovery: int = 0
## Titel der abgeschlossenen Geschichten, neueste zuletzt (gekürzt auf chronicle_size).
var chronicle: Array[String] = []


## Setzt den Startwert einmalig (danach bleibt er für immer gleich).
func ensure_seed(value: int) -> void:
	if seed_value == 0:
		seed_value = maxi(1, absi(value) % 2147483647)
		changed.emit()


## Füllt die Welt auf «count» Entdeckungsorte auf. Gibt die neu entstandenen Nummern zurück.
func fill_discoveries(count: int) -> Array[int]:
	var added: Array[int] = []
	while open_discoveries.size() < count:
		open_discoveries.append(next_discovery)
		added.append(next_discovery)
		next_discovery += 1
	if not added.is_empty():
		changed.emit()
	return added


func finish_discovery(number: int) -> void:
	open_discoveries.erase(number)
	changed.emit()


func finish_episode(story_title: String, is_finale: bool, chronicle_size: int) -> void:
	episode += 1
	if is_finale:
		chronicle.append(story_title)
		while chronicle.size() > chronicle_size:
			chronicle.remove_at(0)
	changed.emit()


func to_dict() -> Dictionary:
	return {"seed": seed_value, "episode": episode, "open_discoveries": open_discoveries.duplicate(),
		"next_discovery": next_discovery, "chronicle": chronicle.duplicate()}


func load_from_dict(data: Dictionary) -> void:
	seed_value = int(data.get("seed", 0))
	episode = int(data.get("episode", 0))
	open_discoveries.assign(data.get("open_discoveries", []).map(func(value: Variant) -> int: return int(value)))
	next_discovery = int(data.get("next_discovery", 0))
	chronicle.assign(data.get("chronicle", []).map(func(value: Variant) -> String: return String(value)))
	changed.emit()
