# Raster eines Heims: Felder von 2 m, Geschosse von 3 m (halbe Schritte 1,5 m für Kniestock und Dach).
#
# Geschosse: −1 Keller, 0 Erdgeschoss, 1 Obergeschoss, 2 Estrich. Alle Orte sind relativ zur Mitte des Grundstücks,
# y = 0 ist der Rasen. Jedes Bauteil des Rohbaus belegt feste «Plätze» (Texte wie «f0:3:4»); zwei Teile mit dem gleichen
# Platz gehen nicht. Reine Rechnung – Server, Vorschau und Tests benutzen dasselbe.
class_name HomeGrid
extends RefCounted

const CELL: float = 2.0
const STOREY: float = 3.0
const HALF: float = 1.5
## So hoch liegt der Boden im Erdgeschoss über dem Rasen.
const LIFT: float = 0.08
const TOLERANCE: float = 0.03
const CELLAR: int = -1
const LEVEL_NAMES: Dictionary[int, String] = {-1: "Keller", 0: "Erdgeschoss", 1: "Obergeschoss", 2: "Estrich", 3: "Dach"}


static func floor_y(level: int) -> float:
	return LIFT + level * STOREY


## Geschoss, in dem dieser Punkt liegt (y relativ zum Rasen).
static func level_of(y: float) -> int:
	return floori((y - LIFT + 0.2) / STOREY)


static func cell_of(cells: int, x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL + cells * 0.5), floori(z / CELL + cells * 0.5))


static func cell_center(cells: int, cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5) - Vector2.ONE * cells * 0.5) * CELL


static func is_inside(cells: int, cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < cells and cell.y < cells


## Vierteldrehung 0–3, −1 = schief.
static func turn_of(yaw: float) -> int:
	var turns: float = yaw / (PI * 0.5)
	return posmod(roundi(turns), 4) if absf(turns - roundf(turns)) < 0.02 else -1


## Richtung «nach vorn» (−Z des Modells) bei dieser Vierteldrehung, in Feldern.
static func front(turn: int) -> Vector2i:
	return [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0)][turn]


## Halbes Geschoss (0 = Erdgeschoss unten, 1 = 1,5 m darüber …), −99 = passt nicht ins Raster.
static func half_of(y: float) -> int:
	var steps: float = (y - LIFT) / HALF
	return roundi(steps) if absf(steps - roundf(steps)) * HALF < TOLERANCE else -99


## Die Plätze, die ein Bauteil belegt. Leer = passt nicht ins Raster oder liegt ausserhalb.
static func slots(element: HomeElementData, cells: int, at: Vector3, yaw: float) -> PackedStringArray:
	var turn: int = turn_of(yaw)
	var none: PackedStringArray = []
	if turn < 0:
		return none
	match element.snap:
		HomeElementData.Snap.FLOOR:
			var cell: Vector2i = _exact_cell(cells, at)
			var half: int = half_of(at.y)
			return none if cell.x < 0 or half < -2 or half % 2 != 0 else PackedStringArray([floor_slot(half / 2, cell)])
		HomeElementData.Snap.STAIRS, HomeElementData.Snap.LADDER:
			var half: int = half_of(at.y)
			var used: Array[Vector2i] = stair_cells(element, cells, at, turn)
			if used.is_empty() or half < -2 or half % 2 != 0:
				return none
			var result: PackedStringArray = []
			for cell: Vector2i in used:
				result.append("s%d:%d:%d" % [half / 2, cell.x, cell.y])
				result.append(floor_slot(half / 2 + 1, cell))  # darüber muss offen bleiben
			return result
		HomeElementData.Snap.ROOF:
			var cell: Vector2i = _exact_cell(cells, at)
			var half: int = half_of(at.y)
			return none if cell.x < 0 or half < 1 else PackedStringArray([roof_slot(half, cell)])
		HomeElementData.Snap.EDGE, HomeElementData.Snap.EAVE:
			var edge: Vector3i = _edge_at(cells, at, turn)
			var half: int = 0 if element.is_fence() and absf(at.y) < TOLERANCE else half_of(at.y)
			if edge.z < 0 or half < -2:
				return none
			if element.snap == HomeElementData.Snap.EAVE:
				return PackedStringArray(["t%d:%d:%d:%d" % [half, turn, edge.x, edge.y]])
			var walls: PackedStringArray = []
			for step: int in element.half_storeys():
				walls.append(edge_slot(half + step, edge.z, edge.x, edge.y))
			return walls
	return none


static func floor_slot(level: int, cell: Vector2i) -> String:
	return "f%d:%d:%d" % [level, cell.x, cell.y]


static func roof_slot(half: int, cell: Vector2i) -> String:
	return "r%d:%d:%d" % [half, cell.x, cell.y]


## Kante: axis 0 = läuft in x-Richtung (line = Linie in z), axis 1 = läuft in z-Richtung (line = Linie in x).
static func edge_slot(half: int, axis: int, along: int, line: int) -> String:
	return "e%d:%d:%d:%d" % [half, axis, along, line]


## Kante eines Felds in Richtung «front» (siehe front()), im halben Geschoss «half».
static func edge_slot_of(half: int, cell: Vector2i, side: Vector2i) -> String:
	if side.x == 0:
		return edge_slot(half, 0, cell.x, cell.y + (1 if side.y > 0 else 0))
	return edge_slot(half, 1, cell.y, cell.x + (1 if side.x > 0 else 0))


## Felder unter einer Treppe: unten (vorn) und oben (hinten); bei der Leiter nur eines.
static func stair_cells(element: HomeElementData, cells: int, at: Vector3, turn: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if element.snap == HomeElementData.Snap.LADDER:
		result.append(_exact_cell(cells, at))
	else:
		var ahead: Vector2i = front(turn)
		for side: int in [1, -1]:
			result.append(_exact_cell(cells, at + Vector3(ahead.x, 0, ahead.y) * side * CELL * 0.5))
	for cell: Vector2i in result:
		if cell.x < 0:
			return []
	return result


# Feld, dessen Mitte genau hier liegt; (−1, −1) = keines.
static func _exact_cell(cells: int, at: Vector3) -> Vector2i:
	var cell: Vector2i = cell_of(cells, at.x, at.z)
	if not is_inside(cells, cell) or cell_center(cells, cell).distance_to(Vector2(at.x, at.z)) > TOLERANCE:
		return Vector2i(-1, -1)
	return cell


# Kante an dieser Stelle: x = Nummer entlang, y = Linie, z = Richtung (0/1, −1 = keine).
static func _edge_at(cells: int, at: Vector3, turn: int) -> Vector3i:
	var axis: int = turn % 2
	var along: float = (at.x if axis == 0 else at.z) / CELL + cells * 0.5 - 0.5
	var line: float = (at.z if axis == 0 else at.x) / CELL + cells * 0.5
	if absf(along - roundf(along)) > TOLERANCE or absf(line - roundf(line)) > TOLERANCE:
		return Vector3i(0, 0, -1)
	var result := Vector3i(roundi(along), roundi(line), axis)
	return result if result.x >= 0 and result.x < cells and result.y >= 0 and result.y <= cells else Vector3i(0, 0, -1)
