# Zieltyp «map»: Eine Stelle auf der Karte (Taste M) finden und anklicken, z. B. mit Rasterfeldern beschrieben.
# Der Server prüft die Stelle (Server.request_mark_map) und sagt bei einem Fehlgriff, in welcher Richtung man weitersucht.
class_name MapObjective
extends QuestObjective

## Kennung der gesuchten Stelle.
@export var mark_id: String = ""
## Die gesuchte Stelle in der Welt (x = Osten, y = Süden, in Metern wie auf der Karte).
@export var map_position: Vector2 = Vector2.ZERO
## So weit daneben darf man klicken.
@export_range(5.0, 200.0, 1.0, "suffix:m") var tolerance: float = 35.0


func is_hit(clicked: Vector2) -> bool:
	return clicked.distance_to(map_position) <= tolerance


## Himmelsrichtung, in der die gesuchte Stelle von hier aus liegt.
func direction_from(clicked: Vector2) -> String:
	var way: Vector2 = map_position - clicked
	if absf(way.x) > absf(way.y):
		return TranslationServer.translate("im Osten") if way.x > 0.0 else TranslationServer.translate("im Westen")
	return TranslationServer.translate("im Süden") if way.y > 0.0 else TranslationServer.translate("im Norden")


func update_progress(progress: int, event: QuestEvent, _inventory: Inventory) -> int:
	if event.type == QuestEvent.MAP_MARKED and event.target_id == mark_id:
		return 1
	return progress


func get_type_name() -> String:
	return "map"
