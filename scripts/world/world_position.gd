# Eine genaue Stelle in der Welt, gemessen ab der Mitte des Tannentals, mit 64 Bit pro Zahl.
#
# Warum es das braucht: Vector3 speichert 32-Bit-Zahlen. Weit weg von der Mitte werden sie grob (nach 1650 km 12 cm), und Figuren
# zittern. Darum steht die Szene immer nahe bei der Figur: Ist sie weit gegangen, rückt GameWorld alles um ein Vielfaches von STEP
# Metern zurück. «origin» sagt, welche Stelle der Welt gerade im Nullpunkt der Szene liegt.
#
# Es gibt darum zwei Arten von Positionen:
#   - in der Szene (Vector3): alles, was Godot zeichnet und bewegt, und jeder Abstand zwischen zwei Dingen in der Nähe
#   - in der Welt (WorldPosition): was die Zeit überdauert oder den Rechner verlässt – Spielstand, Netzwerk, Orte aus data/
# Umgerechnet wird nur hier: of() und scene(), für feste Orte im Tannental scene_of().
#
# Das Nachrücken selbst macht WorldShift. Drei Dinge muss es dafür wissen:
#   - stay_at_zero(node): ein Behälter für Bewegliches. Er bleibt im Nullpunkt stehen, seine Kinder rücken einzeln nach.
#   - pin(node): ein Node mit genauem Platz (Gebäude). Auch nach einer Reise ans andere Ende der Welt steht er wieder exakt dort.
#   - follow(node): ein Skript, das sich Stellen der Szene merkt. Es hat eine Funktion shift_by(by: Vector3) und zählt «by» dazu.
class_name WorldPosition
extends RefCounted

## Die Szene rückt nur um Vielfache davon. Muster im Boden wiederholen sich darin ganzzahlig, darum sieht man nichts springen.
const STEP: float = 4096.0
## Gruppen und Meta-Angabe für WorldShift.
const ZERO_GROUP: StringName = &"stays_at_zero"
const FOLLOWERS: StringName = &"world_followers"
const PLACE_META: StringName = &"world_place"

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


## Dasselbe für eine Stelle in der Ebene (x, z).
static func of_flat(place: Vector2) -> WorldPosition:
	return of(Vector3(place.x, 0.0, place.y))


## Wo liegt diese Stelle in der Szene?
func scene() -> Vector3:
	return Vector3(x - origin.x, y, z - origin.y)


## Dasselbe in der Ebene (x, z).
func flat_scene() -> Vector2:
	return Vector2(x - origin.x, z - origin.y)


## Ein fester Ort aus den Spieldaten (im Tannental, also nahe der Mitte der Welt) als Punkt der Szene.
static func scene_of(place: Vector3) -> Vector3:
	return Vector3(place.x - origin.x, place.y, place.z - origin.y)


## Dasselbe in der Ebene (x, z).
static func flat_scene_of(place: Vector2) -> Vector2:
	return place - origin


## Dasselbe für eine Fläche.
static func rect_scene_of(area: Rect2) -> Rect2:
	return Rect2(area.position - origin, area.size)


## Dieser Behälter bleibt im Nullpunkt der Szene, auch wenn sein Eltern-Node verschoben wird. So bleiben die Zahlen seiner Kinder klein.
static func stay_at_zero(node: Node3D) -> void:
	node.add_to_group(ZERO_GROUP)
	node.top_level = true
	node.transform = Transform3D.IDENTITY


## Merkt sich den genauen Platz dieses Nodes (ohne Angabe: dort, wo er gerade steht).
static func pin(node: Node3D, place: WorldPosition = null) -> void:
	node.set_meta(PLACE_META, place if place != null else of(node.global_position))


## Stellt einen Node an diese Stelle und merkt sie sich genau.
static func put(node: Node3D, place: WorldPosition, turn: Basis = Basis()) -> void:
	node.global_transform = Transform3D(turn, place.scene())
	pin(node, place)


## Genauer Platz eines Nodes: der gemerkte (pin), sonst der aus der Szene.
static func place_of(node: Node3D) -> WorldPosition:
	return node.get_meta(PLACE_META) if node.has_meta(PLACE_META) else of(node.global_position)


## Dieser Node merkt sich Stellen der Szene und will beim Nachrücken Bescheid wissen: shift_by(by: Vector3).
static func follow(node: Node) -> void:
	node.add_to_group(FOLLOWERS)


## Eine gemerkte Stelle beim Nachrücken anpassen. INF heisst überall «keine Stelle» und bleibt es.
static func shifted(place: Vector3, by: Vector3) -> Vector3:
	return place + by if place.is_finite() else place


static func flat_shifted(place: Vector2, by: Vector3) -> Vector2:
	return place + Vector2(by.x, by.z) if place.is_finite() else place


## Dieselbe Stelle, um ein Stück verschoben (Meter).
func moved(by: Vector3) -> WorldPosition:
	return WorldPosition.new(x + by.x, y + by.y, z + by.z)


## Für den Spielstand und das Netzwerk: [x, y, z].
func to_list() -> Array:
	return [x, y, z]


## Dasselbe knapp verpackt, für Nachrichten über das Netz. Gegenstück ist ebenfalls from_list.
func pack() -> PackedFloat64Array:
	return PackedFloat64Array([x, y, z])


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


## Weg von einer anderen Stelle bis hierher. Zieht zuerst genau ab, darum stimmt er auch weit weg vom Nullpunkt der Szene.
func minus(other: WorldPosition) -> Vector3:
	return Vector3(x - other.x, y - other.y, z - other.z)


## Abstand in der Ebene (ohne Höhe).
func flat_distance_to(other: WorldPosition) -> float:
	return sqrt((x - other.x) * (x - other.x) + (z - other.z) * (z - other.z))
