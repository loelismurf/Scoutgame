# Ein Tastenhinweis für neue Spielerinnen und Spieler (scripts/ui/key_hints.gd). Liste: data/balancing/key_hints.tres.
class_name KeyHintData
extends Resource

## Kennung; damit merkt sich der Computer, dass der Hinweis erledigt ist.
@export var id: String = ""
## Text. «%s» wird durch die Tasten ersetzt.
@export var text: String = ""
## Text, solange man mit den Fingern spielt. {key:toggle_map} nennt den Knopf. Leer = der Hinweis kommt mit Touch nicht.
@export var touch_text: String = ""
## Aktionen aus der Eingabebelegung. Der Hinweis ist erledigt, sobald man eine davon benutzt hat …
@export var actions: Array[StringName] = []
## … und zwar so lange.
@export_range(0.0, 10.0, 0.1, "suffix:s") var practice_seconds: float = 0.0
## Spätestens nach so vielen Sekunden verschwindet er von selbst (0 = bleibt, bis man es gemacht hat).
@export_range(0.0, 120.0, 1.0, "suffix:s") var max_seconds: float = 20.0

@export_group("Erst zeigen, wenn …")
## … diese Aufgabe läuft (leer = egal).
@export var needs_quest: String = ""
## … etwas im Rucksack liegt.
@export var needs_items: bool = false
## … dieser Gegenstand im Rucksack ist (ID aus data/items/, leer = egal).
@export var needs_item: String = ""
## … die Figur schwimmt.
@export var needs_water: bool = false
