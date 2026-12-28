# Der Plan eines Dorfes im offenen Land: Name, Lage, Häuser und wann sie entstehen. Reine Daten, gerechnet vom
# WildPlanner; die sichtbaren Häuser stellt Settlement auf.
#
# Alle Stellen (center, lots, stable_place, neighbours, entrances) zählen ab dem Nullpunkt, nach dem gefragt wurde
# (WildPlanner.settlements_in). Der WildPlanner selbst merkt sich jedes Dorf ab der Mitte seines Feldes.
class_name SettlementPlan
extends RefCounted

enum Kind { HAMLET, VILLAGE, ALP }

## Antwort von cell_of, wenn der Schlüssel zu keinem Dorf gehört.
const NO_CELL: Vector2i = Vector2i.MAX

## Ein Bauplatz: welches Haus (Nummer in WildlandData.houses), Mitte und Drehung.
class Lot:
	var house: int = 0
	var place: Vector2 = Vector2.ZERO
	var yaw: float = 0.0

## Feld im Raster des offenen Landes.
var cell: Vector2i
var name: String = ""
var kind: Kind = Kind.HAMLET
var center: Vector2 = Vector2.ZERO
var height: float = 0.0
## So weit ist der Boden eben.
var radius: float = 40.0
## Wer weichen muss, wenn sich zwei Dörfer zu nahe kommen: das mit dem kleineren Rang (0–1).
var rank: float = 0.0
## Spieltag der Gründung (0 = von Anfang an da).
var founded_day: int = 0
## Bauplätze in der Reihenfolge, in der sie bebaut werden.
var lots: Array[Lot] = []
## Mitte des Pferdestalls (HorseStable) und Drehung: Seine Vorderseite (+Z) schaut zur Dorfmitte.
var stable_place: Vector2 = Vector2.ZERO
var stable_yaw: float = 0.0
## Nachbardörfer mit direkter Strasse: Name → Mitte.
var neighbours: Dictionary[String, Vector2] = {}
## Hier kommen die Strassen ins Dorf (Punkte am Dorfrand).
var entrances: PackedVector2Array = []


## Dasselbe Dorf, von einem anderen Nullpunkt aus gemessen: alle Stellen um «by» verschoben.
func moved(by: Vector2) -> SettlementPlan:
	var copy := SettlementPlan.new()
	copy.cell = cell
	copy.name = name
	copy.kind = kind
	copy.center = center + by
	copy.height = height
	copy.radius = radius
	copy.rank = rank
	copy.founded_day = founded_day
	for lot: Lot in lots:
		var other := Lot.new()
		other.house = lot.house
		other.place = lot.place + by
		other.yaw = lot.yaw
		copy.lots.append(other)
	copy.stable_place = stable_place + by
	copy.stable_yaw = stable_yaw
	for other_name: String in neighbours:
		copy.neighbours[other_name] = neighbours[other_name] + by
	copy.entrances = Transform2D(0.0, by) * entrances
	return copy


## Eindeutiger Schlüssel, z. B. «dorf_3_-2» (Entdeckungen, Knotennamen).
func id() -> String:
	return "dorf_%d_%d" % [cell.x, cell.y]


## Das Feld zu einem solchen Schlüssel.
static func cell_of(village_id: String) -> Vector2i:
	var parts: PackedStringArray = village_id.split("_")
	if parts.size() != 3 or parts[0] != "dorf" or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return NO_CELL
	return Vector2i(int(parts[1]), int(parts[2]))


## So viele Häuser stehen an diesem Spieltag.
func houses_on(day: int, config: WildlandData) -> int:
	if day < founded_day:
		return 0
	return mini(config.first_houses + (day - founded_day) / config.days_per_house, lots.size())
