# Eine genaue Stelle in der Welt, gemessen ab der Mitte des Tannentals, mit 64 Bit pro Zahl.
#
# Warum es das braucht: Vector3 speichert 32-Bit-Zahlen. Weit weg von der Mitte werden sie grob (nach 1650 km 12 cm), und Figuren
# zittern. Darum steht die Szene immer nahe bei der Figur: Ist sie weit gegangen, rückt GameWorld alles um ein Vielfaches von STEP
# Metern zurück. «origin» sagt, welche Stelle der Welt gerade im Nullpunkt der Szene liegt.
#
# Es gibt darum zwei Arten von Positionen:
#   - in der Szene (Vector3): alles, was Godot zeichnet und bewegt, und jeder Abstand zwischen zwei Dingen in der Nähe
#   - in der Welt (WorldPosition): was die Zeit überdauert oder den Rechner verlässt – Spielstand, Netzwerk, Karte, Orte aus data/
# Umgerechnet wird nur hier: of() und scene(), für feste Orte im Tannental scene_of().
class_name WorldPosition
extends RefCounted

## Die Szene rückt nur um Vielfache davon. Muster im Boden wiederholen sich darin ganzzahlig, darum sieht man nichts springen.
const STEP: float = 4096.0

## Diese Stelle der Welt (x, z) liegt im Nullpunkt der Szene. Ein Vielfaches von STEP, darum auch mit 32 Bit genau. Ändert nur GameWorld.
static var origin: Vector2 = Vector2.ZERO

var x: float
var y: float
var z: float


func _init(east: float = 0.0, height: float = 0.0, south: float = 0.0) -> void:
	x = east
	y = height
	z = south


## Welche Stelle der Welt ist dieser Punkt der Szene?
static func of(place: Vector3) -> WorldPosition:
	return WorldPosition.new(place.x + origin.x, place.y, place.z + origin.y)


## Wo liegt diese Stelle in der Szene?
func scene() -> Vector3:
	return Vector3(x - origin.x, y, z - origin.y)


## Ein fester Ort aus den Spieldaten (im Tannental, also nahe der Mitte der Welt) als Punkt der Szene.
static func scene_of(place: Vector3) -> Vector3:
	return Vector3(place.x - origin.x, place.y, place.z - origin.y)


## Dasselbe in der Ebene (x, z).
static func flat_scene_of(place: Vector2) -> Vector2:
	return place - origin


## Für den Spielstand und das Netzwerk: [x, y, z].
func to_list() -> Array:
	return [x, y, z]


## Gegenstück zu to_list. Stimmt etwas nicht, kommt null zurück (Spielstände und Nachrichten können beschädigt sein).
static func from_list(list: Variant) -> WorldPosition:
	if not (list is Array or list is PackedFloat64Array) or list.size() != 3:
		return null
	for number: Variant in list:
		if not (number is float or number is int) or not is_finite(number):
			return null
	return WorldPosition.new(list[0], list[1], list[2])


## Eine Stelle in der Ebene (Vector2 der Szene) für den Spielstand: [x, z]. Gegenstück: flat_from_list.
static func flat_to_list(place: Vector2) -> Array:
	return [place.x + origin.x, place.y + origin.y]


static func flat_from_list(list: Array) -> Vector2:
	return Vector2(list[0] - origin.x, list[1] - origin.y)


func distance_to(other: WorldPosition) -> float:
	return sqrt((x - other.x) * (x - other.x) + (y - other.y) * (y - other.y) + (z - other.z) * (z - other.z))


## Abstand in der Ebene (ohne Höhe).
func flat_distance_to(other: WorldPosition) -> float:
	return sqrt((x - other.x) * (x - other.x) + (z - other.z) * (z - other.z))
