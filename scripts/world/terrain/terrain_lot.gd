# Ein Grundstück im Gelände: rechteckig und eben, frei gesetzt von den Spielern (HomePlot). Im Unterschied zu TerrainPad
# steht es nicht in den Weltdaten, sondern kommt und geht im laufenden Spiel (WorldStreamer.set_lot).
# Den Boden auf dem Grundstück zeichnet HomePlot selbst, Feld für Feld – darum kann man dort einen Keller graben.
class_name TerrainLot
extends RefCounted

var id: String = ""
## Ab dieser Stelle der Welt zählen «rect» und «path» (wie TerrainSampler.origin).
var origin: Vector2 = Vector2.ZERO
var rect: Rect2 = Rect2()
var height: float = 0.0
## Breite der Böschung rundherum.
var falloff: float = 6.0
## Weg vom Gartentor zur Strasse (null = keiner).
var path: TerrainPath = null

var _mark: String = ""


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


## Dasselbe Grundstück, von einem anderen Nullpunkt aus gemessen.
func seen_from(start: Vector2) -> TerrainLot:
	if start == origin:
		return self
	var copy := TerrainLot.new()
	copy.id = id
	copy.origin = start
	copy.rect = Rect2(rect.position + (origin - start), rect.size)
	copy.height = height
	copy.falloff = falloff
	if path != null:
		copy.path = path.duplicate()
		copy.path.points = Transform2D(0.0, origin - start) * path.points
	copy._mark = fingerprint()
	return copy


## Ändert sich etwas, das man im Gelände sieht, ändert sich dieser Text (Schlüssel für den Zwischenspeicher der Zonen).
## Wo der Nullpunkt gerade liegt, spielt keine Rolle.
func fingerprint() -> String:
	if _mark.is_empty():
		_mark = "%s:%.2f:%.2f:%s:%.2f" % [id, rect.position.x + origin.x, rect.position.y + origin.y, rect.size, height]
		for point: Vector2 in path.points if path != null else PackedVector2Array():
			_mark += ":%.1f:%.1f" % [point.x + origin.x, point.y + origin.y]
	return _mark
