# Erkennt die Räume eines Heims: zusammenhängende Bodenfelder eines Geschosses, getrennt durch Wände. Was darin steht,
# entscheidet, welche Raumarten erfüllt sind (Merkmale «tags» der Bauteile, Regeln in data/heim/rooms.json).
class_name HomeRooms
extends RefCounted


class Room:
	var level: int = 0
	var cells: Array[Vector2i] = []
	## Merkmal → wie viele Bauteile es haben
	var tags: Dictionary[String, int] = {}
	## Erfüllte Raumarten (IDs)
	var kinds: Array[String] = []


## Alle Räume, unterstes Geschoss zuerst.
static func find(plot: HomePlot) -> Array[Room]:
	var rooms: Array[Room] = []
	var room_of: Dictionary[Vector3i, Room] = {}
	for slot: String in plot.slots:
		if not slot.begins_with("f") or plot.slots[slot].element.snap != HomeElementData.Snap.FLOOR:
			continue
		var parts: PackedStringArray = slot.substr(1).split(":")
		var start := Vector3i(int(parts[1]), int(parts[2]), int(parts[0]))
		if room_of.has(start):
			continue
		var room := Room.new()
		room.level = start.z
		var open: Array[Vector3i] = [start]
		room_of[start] = room
		while not open.is_empty():
			var here: Vector3i = open.pop_back()
			var cell := Vector2i(here.x, here.y)
			room.cells.append(cell)
			for turn: int in 4:
				var side: Vector2i = HomeGrid.front(turn)
				var next := Vector3i(here.x + side.x, here.y + side.y, here.z)
				if room_of.has(next) or not plot.slots.has(HomeGrid.floor_slot(here.z, Vector2i(next.x, next.y))):
					continue
				var wall: HomePiece = plot.slots.get(HomeGrid.edge_slot_of(here.z * 2, cell, side))
				if wall == null or not wall.element.divides_rooms():
					room_of[next] = room
					open.append(next)
		rooms.append(room)
	for piece: HomePiece in plot.pieces.values():
		if piece.element.tags.is_empty():
			continue
		# Wandsachen hängen genau auf der Kante: einen halben Schritt nach vorn schauen.
		var at: Vector3 = plot.to_grid(piece.global_position - piece.global_basis.z * (0.3 if piece.element.snap == HomeElementData.Snap.WALL else 0.0))
		if piece.element.snap == HomeElementData.Snap.CEILING:
			at.y -= 1.0  # hängt am Boden des Geschosses darüber
		var cell: Vector2i = HomeGrid.cell_of(plot.cells(), at.x, at.z)
		var room: Room = room_of.get(Vector3i(cell.x, cell.y, HomeGrid.level_of(at.y)))
		if room != null:
			for tag: String in piece.element.tags:
				room.tags[tag] = int(room.tags.get(tag, 0)) + 1
	for room: Room in rooms:
		for kind: Dictionary in GameData.homes.rooms_for(plot.data().kind):
			if missing(room, kind).is_empty():
				room.kinds.append(kind.id)
	rooms.sort_custom(func(a: Room, b: Room) -> bool: return a.level < b.level)
	return rooms


## Was dieser Raumart im Raum noch fehlt: Merkmal → Anzahl. Falsches Geschoss: {"level": Geschoss}.
static func missing(room: Room, kind: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	if kind.has("level") and int(kind.level) != room.level:
		return {"level": int(kind.level)}
	for tag: String in kind.needs:
		var lacking: int = int(kind.needs[tag]) - int(room.tags.get(tag, 0))
		if lacking > 0:
			result[tag] = lacking
	return result


## Steht auf diesem Geschoss ein Haus? Von aussen darf man nicht auf jeden Boden kommen, ohne durch eine Wand (oder Tür)
## zu gehen. Löcher für die Treppe stören nicht. Geprüft wird vom Rand her: Was die Suche nicht erreicht, ist drinnen.
static func has_storey(plot: HomePlot, level: int) -> bool:
	var cells: int = plot.cells()
	var area := Rect2i(-1, -1, cells + 2, cells + 2)  # ein Feld breiter als das Grundstück
	var outside: Dictionary[Vector2i, bool] = {area.position: true}
	var open: Array[Vector2i] = [area.position]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for turn: int in 4:
			var side: Vector2i = HomeGrid.front(turn)
			if outside.has(cell + side) or not area.has_point(cell + side):
				continue
			var wall: HomePiece = plot.slots.get(HomeGrid.edge_slot_of(level * 2, cell, side))
			if wall == null or not wall.element.is_house_wall():
				outside[cell + side] = true
				open.append(cell + side)
	for x: int in cells:
		for z: int in cells:
			if plot.slots.has(HomeGrid.floor_slot(level, Vector2i(x, z))) and not outside.has(Vector2i(x, z)):
				return true
	return false


## IDs aller Raumarten, die es in diesem Heim gibt.
static func kinds_in(plot: HomePlot) -> Array[String]:
	var result: Array[String] = []
	for room: Room in find(plot):
		for kind: String in room.kinds:
			if not kind in result:
				result.append(kind)
	return result
