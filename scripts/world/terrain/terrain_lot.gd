# Ein Grundstück im Gelände: rechteckig und eben, frei gesetzt von den Spielern (HomePlot). Im Unterschied zu TerrainPad
# steht es nicht in den Weltdaten, sondern kommt und geht im laufenden Spiel (WorldStreamer.set_lot).
# Den Boden auf dem Grundstück zeichnet HomePlot selbst, Feld für Feld – darum kann man dort einen Keller graben.
class_name TerrainLot
extends RefCounted

var id: String = ""
var rect: Rect2 = Rect2()
var height: float = 0.0
## Breite der Böschung rundherum.
var falloff: float = 6.0
## Weg vom Gartentor zur Dorfstrasse (null = keiner).
var path: TerrainPath = null


## Fläche, in der dieses Grundstück den Boden oder den Bewuchs verändert.
func area() -> Rect2:
	var result: Rect2 = rect.grow(falloff + 6.0)
	if path != null:
		for point: Vector2 in path.points:
			result = result.merge(Rect2(point, Vector2.ZERO).grow(path.width + 5.0))
	return result


## Abstand eines Punkts vom Rand (0 = auf dem Grundstück).
func distance_to(x: float, z: float) -> float:
	return Vector2(x, z).distance_to(Vector2(x, z).clamp(rect.position, rect.end))


## Ändert sich etwas, das man im Gelände sieht, ändert sich dieser Text (Schlüssel für den Zwischenspeicher der Zonen).
func fingerprint() -> String:
	return "%s:%s:%.2f:%s" % [id, rect, height, path.points if path != null else PackedVector2Array()]
