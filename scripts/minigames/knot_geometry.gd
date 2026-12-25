# Rechnet die Wege der Seile (KnotRope) in glatte Linien um und findet, wo sich Seile kreuzen.
# Gebraucht vom Brett (KnotBoard) und vom Test, der die Knoten prüft.
class_name KnotGeometry
extends RefCounted

## So viele Stücke zwischen zwei Punkten eines Wegs.
const SUBDIVISIONS: int = 10


## Glatte Linie durch alle Punkte. Der Punkt i des Wegs liegt bei Index i * SUBDIVISIONS.
static func smooth(path: PackedVector3Array) -> PackedVector3Array:
	var line := PackedVector3Array()
	var last: int = path.size() - 1
	for index: int in last:
		var from := _flat(path[index])
		var to := _flat(path[index + 1])
		var span: float = from.distance_to(to)
		var tangent_from: Vector2 = _direction(path, index) * span
		var tangent_to: Vector2 = _direction(path, index + 1) * span
		for step: int in SUBDIVISIONS:
			var t: float = float(step) / SUBDIVISIONS
			# Hermite-Kurve: geht genau durch die Punkte und hat dort keinen Knick.
			var spot: Vector2 = from.bezier_interpolate(from + tangent_from / 3.0, to - tangent_to / 3.0, to, t)
			line.append(Vector3(spot.x, spot.y, lerpf(path[index].z, path[index + 1].z, smoothstep(0.0, 1.0, t))))
	line.append(path[last])
	return line


## Alle Kreuzungen der Linien. Jede: over/under = Nummer der Linie, over_at/under_at = Index auf der Linie,
## height = Höhe des oberen Seils.
static func crossings(lines: Array[PackedVector3Array]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for a: int in lines.size():
		for b: int in range(a, lines.size()):
			_find_crossings(lines, a, b, found)
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.height < y.height)
	return found


static func _find_crossings(lines: Array[PackedVector3Array], a: int, b: int, found: Array[Dictionary]) -> void:
	var boxes_a: Array[Rect2] = _boxes(lines[a])
	var boxes_b: Array[Rect2] = _boxes(lines[b])
	for block_a: int in boxes_a.size():
		for block_b: int in range(block_a if a == b else 0, boxes_b.size()):
			if not boxes_a[block_a].intersects(boxes_b[block_b], true):
				continue
			for i: int in range(block_a * SUBDIVISIONS, (block_a + 1) * SUBDIVISIONS):
				for j: int in range(block_b * SUBDIVISIONS, (block_b + 1) * SUBDIVISIONS):
					if a == b and j < i + 2:
						continue
					if Geometry2D.segment_intersects_segment(_flat(lines[a][i]), _flat(lines[a][i + 1]),
							_flat(lines[b][j]), _flat(lines[b][j + 1])) == null:
						continue
					if a == b and j == i + 2 and lines[a][i + 1].is_equal_approx(lines[b][j]):
						continue
					if _is_known(found, a, b, i, j):
						continue
					var a_is_over: bool = lines[a][i].z > lines[b][j].z
					found.append({
						"over": a if a_is_over else b, "over_at": i if a_is_over else j,
						"under": b if a_is_over else a, "under_at": j if a_is_over else i,
						"height": maxf(lines[a][i].z, lines[b][j].z),
						"gap": absf(lines[a][i].z - lines[b][j].z),
					})


# Liegt eine Kreuzung genau auf einem Stützpunkt, berühren sich dort bis zu vier Stückpaare: nur einmal zählen.
static func _is_known(found: Array[Dictionary], a: int, b: int, i: int, j: int) -> bool:
	for other: Dictionary in found:
		for ends: Array in [[other.over, other.over_at, other.under, other.under_at], [other.under, other.under_at, other.over, other.over_at]]:
			if ends[0] == a and ends[2] == b and absi(ends[1] - i) <= 2 and absi(ends[3] - j) <= 2:
				return true
	return false


# Ein Rechteck um jedes Stück zwischen zwei Punkten: So müssen nur nahe Stücke verglichen werden.
static func _boxes(line: PackedVector3Array) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	for start: int in range(0, line.size() - 1, SUBDIVISIONS):
		var box := Rect2(_flat(line[start]), Vector2.ZERO)
		for index: int in range(start + 1, start + SUBDIVISIONS + 1):
			box = box.expand(_flat(line[index]))
		boxes.append(box)
	return boxes


# Richtung des Seils in einem Punkt. Der nähere Nachbar zählt mehr, sonst gibt es Beulen.
static func _direction(path: PackedVector3Array, index: int) -> Vector2:
	var here := _flat(path[index])
	if index == 0:
		return here.direction_to(_flat(path[1]))
	if index == path.size() - 1:
		return _flat(path[index - 1]).direction_to(here)
	var before: Vector2 = here - _flat(path[index - 1])
	var after: Vector2 = _flat(path[index + 1]) - here
	return (before.normalized() * after.length() + after.normalized() * before.length()).normalized()


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.y)
