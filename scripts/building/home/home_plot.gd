# Ein Grundstück irgendwo im Land: hier entsteht ein Pfadiheim oder ein Eigenheim. Es
#   - ebnet den Boden ein und führt einen Weg zur nächsten Strasse, wenn eine da ist (TerrainLot beim WorldStreamer),
#   - zeichnet seinen Rasen selbst, Feld für Feld – wo ein Kellerboden liegt, ist ein Loch mit Erdwänden,
#   - kennt alle Bauteile (HomePiece), die darauf stehen, und welche Plätze sie belegen (HomeGrid).
# Der Stand liegt als Meta «project» am Knoten (vom Server gesetzt, gespeichert, an Clients geschickt):
#   {stage: Ausbaustufe, cells: Kantenlänge in Feldern, name: Schild, village: Dorf-ID oder "", path: [[x, z], …] oder leer, rooms: {Raum-ID: true},
#    number: das wievielte des Besitzers, paid: so viel Mal der Grundpreis wurde bezahlt}
# Die Drehung des Knotens sagt nur, wo das Gartentor ist (−Z). Das Raster liegt immer gleich.
class_name HomePlot
extends Node3D

## Stand, Bauteile oder Räume haben sich geändert (für offene Fenster).
signal changed

const CLUB_CHEST: PackedScene = preload("res://scenes/guilds/club_chest.tscn")
## So weit links vom Gartentor steht die Vereinskiste.
const CHEST_BESIDE_GATE: float = 1.9
const GROUP: StringName = &"home_plots"
## Figuren von Mitspielern und Leuten, für die Türen aufgehen.
const VISITOR_GROUP: StringName = &"home_visitors"
const META: StringName = &"project"
const WALL_THICKNESS: float = 0.3

var pieces: Dictionary[String, HomePiece] = {}
## Belegter Platz (HomeGrid.slots) → Bauteil
var slots: Dictionary[String, HomePiece] = {}

var _ground: Node3D
var _ground_mesh: MeshInstance3D
var _ground_shape: CollisionShape3D
var _pit: MeshInstance3D
var _pit_body: StaticBody3D
var _stakes: Node3D
## Vereinskiste neben dem Gartentor (nur beim Pfadiheim).
var _chest: ClubChest = null
var _sign_label: Label3D
var _vertices: PackedVector3Array = []
var _look: Dictionary = {}
var _is_dirty: bool = false


## Das Grundstück an dieser Stelle (oder null).
static func at(tree: SceneTree, point: Vector3, margin: float = 0.7) -> HomePlot:
	for plot: HomePlot in tree.get_nodes_in_group(GROUP):
		if plot.rect().grow(margin).has_point(Vector2(point.x, point.z)):
			return plot
	return null


func _ready() -> void:
	add_to_group(GROUP)
	WorldPosition.follow(self)
	_ground = Node3D.new()
	_ground.name = "Ground"
	_ground.top_level = true  # das Raster dreht sich nicht mit dem Gartentor
	add_child(_ground)
	var body := StaticBody3D.new()
	body.name = "Lawn"
	_ground_shape = CollisionShape3D.new()
	body.add_child(_ground_shape)
	_ground.add_child(body)
	_ground_mesh = MeshInstance3D.new()
	_ground.add_child(_ground_mesh)
	_pit = MeshInstance3D.new()
	_pit.material_override = PaletteMesh.PALETTE_MATERIAL
	_ground.add_child(_pit)
	_pit_body = StaticBody3D.new()
	_pit_body.name = "Pit"
	_ground.add_child(_pit_body)
	_add_sign()
	if data().kind == HomePlotData.Kind.CLUB:
		_chest = CLUB_CHEST.instantiate() as ClubChest
		_chest.owner_text = owner_text()
		add_child(_chest)
	if has_meta(META):
		set_project(get_meta(META))


func _exit_tree() -> void:
	var streamer: WorldStreamer = _streamer()
	if streamer != null:
		streamer.remove_lot(object_id())


func object_id() -> String:
	return String(get_meta(&"object_id", ""))


func data() -> HomePlotData:
	return GameData.get_building(String(get_meta(&"building_id", ""))) as HomePlotData


## Kantenlänge in Feldern. Alte Spielstände kennen keine Grösse: Dort bleibt es beim früheren Mass.
func cells() -> int:
	return int(get_project().get("cells", data().first_cells))


func side() -> float:
	return cells() * HomeGrid.CELL


func owner_text() -> String:
	return String(get_meta(&"owner", ""))


func get_project() -> Dictionary:
	return get_meta(META, {}) if has_meta(META) else {}


func stage() -> int:
	return maxi(int(get_project().get("stage", 1)), 1)


## Das wievielte Grundstück dieses Besitzers ist das? (für die Reihenfolge, z. B. «/haus 2»)
func number() -> int:
	return int(get_project().get("number", 1))


## Fläche in der Welt (x, z).
func rect() -> Rect2:
	var half: float = side() * 0.5
	return Rect2(global_position.x - half, global_position.z - half, half * 2.0, half * 2.0)


## Punkt der Welt → Ort im Raster (Mitte des Grundstücks, y = 0 ist der Rasen).
func to_grid(point: Vector3) -> Vector3:
	return point - global_position


func from_grid(point: Vector3) -> Vector3:
	return point + global_position


## Mitte des Gartentors auf dem Rasen.
func gate_position(inside: float = 0.0) -> Vector3:
	return global_position - global_basis.z * (side() * 0.5 - inside)


## Dieselbe Stelle, genau und in der Welt (für die Heimreise von weit her).
func world_gate(inside: float = 0.0) -> WorldPosition:
	return WorldPosition.place_of(self).moved(gate_position(inside) - global_position)


## Liegt in diesem Feld ein Kellerboden?
func is_dug(cell: Vector2i) -> bool:
	return slots.has(HomeGrid.floor_slot(HomeGrid.CELLAR, cell))


## Neuer Stand vom Server oder beim Laden. Verschiebt sich das Grundstück, kommen alle Bauteile mit.
func set_project(project: Dictionary) -> void:
	var old_cells: int = cells()
	set_meta(META, project)
	_sign_label.text = String(project.get("name", ""))
	(get_node("Sign") as Node3D).position.z = -(side() * 0.5 - 0.5)
	if _chest != null:
		_chest.position = Vector3(-CHEST_BESIDE_GATE, 0, -(side() * 0.5 - 0.6))
	if cells() != old_cells:
		slots.clear()  # die Felder sind neu nummeriert
		for piece: HomePiece in pieces.values():
			for slot: String in slots_of(piece.element, piece.global_transform):
				slots[slot] = piece
	if not _register_lot():
		changed.emit()  # nur Ausbau, Vorrat oder Räume – der Boden bleibt
		return
	for piece: Node in get_parent().get_children():  # Bauteile, die vor dem Grundstück geladen wurden
		if piece is HomePiece and (piece as HomePiece).plot == null \
				and rect().grow(0.7).has_point(Vector2((piece as Node3D).global_position.x, (piece as Node3D).global_position.z)):
			(piece as HomePiece).plot = self
			add_piece(piece as HomePiece)
	_ground.global_transform = Transform3D(Basis(), global_position)
	_look = {}
	_mark_dirty()


## Zieht das ganze Grundstück samt Bauteilen um. place: die genaue Stelle; ohne Angabe die aus placement.
func move_to(placement: Transform3D, place: WorldPosition = null) -> void:
	var from: WorldPosition = WorldPosition.place_of(self)
	var to: WorldPosition = place if place != null else WorldPosition.of(placement.origin)
	WorldPosition.put(self, to, placement.basis)
	for piece: HomePiece in pieces.values():
		var old: WorldPosition = WorldPosition.place_of(piece)
		WorldPosition.put(piece, WorldPosition.new(old.x + to.x - from.x, old.y + to.y - from.y, old.z + to.z - from.z), piece.global_basis)
		piece.reset_physics_interpolation()


# Die Szene rückt nach (WorldPosition.follow): Der Rasen hängt nicht am Grundstück und muss von Hand mit.
func shift_by(_by: Vector3) -> void:
	_ground.global_position = global_position


func add_piece(piece: HomePiece) -> void:
	pieces[piece.object_id()] = piece
	for slot: String in slots_of(piece.element, piece.global_transform):
		slots[slot] = piece
	_mark_dirty()


func remove_piece(piece: HomePiece) -> void:
	pieces.erase(piece.object_id())
	for slot: String in slots.keys():
		if slots[slot] == piece:
			slots.erase(slot)
	_mark_dirty()


## Plätze, die ein Bauteil an dieser Stelle belegt (leer = passt nicht ins Raster).
func slots_of(element: HomeElementData, placement: Transform3D) -> PackedStringArray:
	return HomeGrid.slots(element, cells(), to_grid(placement.origin), placement.basis.get_euler().y)


func _mark_dirty() -> void:
	if not _is_dirty:
		_is_dirty = true
		_rebuild.call_deferred()


func _rebuild() -> void:
	_is_dirty = false
	if not is_inside_tree():
		return
	_draw_ground()
	_draw_pit()
	_draw_stakes()
	changed.emit()


func _streamer() -> WorldStreamer:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld if is_inside_tree() else null
	return world.streamer if world != null and is_instance_valid(world.streamer) else null


# Meldet das Grundstück beim Gelände an. false = dort hat sich nichts geändert.
func _register_lot() -> bool:
	var streamer: WorldStreamer = _streamer()
	if streamer == null:
		return true
	var lot := TerrainLot.new()
	lot.id = object_id()
	lot.origin = WorldPosition.origin
	lot.rect = rect()
	lot.height = global_position.y
	lot.falloff = GameData.home_config.falloff
	var points: PackedVector2Array = []
	for point: Array in get_project().get("path", []):
		points.append(WorldPosition.flat_from_list(point))
	if points.size() > 1:
		lot.path = HomeRules.make_path(points)
	var known: TerrainLot = streamer.sampler.lots.get(lot.id) if streamer.sampler != null else null
	if known != null and known.fingerprint() == lot.fingerprint():
		return false
	streamer.set_lot(lot)
	return true


# --------------------------------------------------------------------------------------------
# Rasen und Keller
# --------------------------------------------------------------------------------------------

func _draw_ground() -> void:
	var streamer: WorldStreamer = _streamer()
	if streamer == null:
		return
	var count: int = cells() + 1
	if _look.is_empty():
		_compute_look(streamer.sampler, count)
	var indices: PackedInt32Array = []
	var faces: PackedVector3Array = []
	for row: int in count - 1:
		for column: int in count - 1:
			if is_dug(Vector2i(column, row)):
				continue
			var a: int = row * count + column
			for index: int in [a, a + 1, a + count, a + 1, a + count + 1, a + count]:
				indices.append(index)
				faces.append(_vertices[index])
	_ground_mesh.visible = not indices.is_empty()
	if indices.is_empty():
		_ground_shape.shape = null
		return
	var source: Dictionary = _look.duplicate()
	source.vertices = _vertices
	source.indices = indices
	_ground_mesh.mesh = WorldStreamer._array_mesh(source)
	_ground_mesh.material_override = streamer.world_data.terrain_material
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	_ground_shape.shape = shape


# Aussehen jedes Rasterpunkts – gleich gerechnet wie der Boden der Umgebung, damit am Rand keine Naht zu sehen ist.
func _compute_look(sampler: TerrainSampler, count: int) -> void:
	var normals: PackedVector3Array = []
	var colors: PackedColorArray = []
	var custom: PackedFloat32Array = []
	var origin: Vector2 = rect().position
	_vertices.clear()
	for row: int in count:
		for column: int in count:
			var place: Vector2 = origin + Vector2(column, row) * HomeGrid.CELL
			var look: Dictionary = ZoneBuilder._corner_look(sampler, place.x, place.y, HomeGrid.CELL)
			_vertices.append(Vector3(place.x - global_position.x, 0.0, place.y - global_position.z))
			normals.append(look.normal)
			colors.append(ZoneBuilder._weights_color(look.weights, 0))
			var extra: Color = ZoneBuilder._weights_color(look.weights, 4)
			custom.append_array([extra.r, extra.g, extra.b, extra.a])
	_look = {"normals": normals, "colors": colors, "custom0": custom}


# Erdwände rund um die ausgehobenen Felder: sichtbar und mit Kollision.
func _draw_pit() -> void:
	for child: Node in _pit_body.get_children():
		child.queue_free()
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	var uv: Vector2 = ArtPalette.field_uv(ArtPalette.main().index_of(&"erde"))
	var bottom: float = HomeGrid.floor_y(HomeGrid.CELLAR) - 0.1
	for column: int in cells():
		for row: int in cells():
			var cell := Vector2i(column, row)
			if not is_dug(cell):
				continue
			var center: Vector2 = HomeGrid.cell_center(cells(), cell)
			for turn: int in 4:
				var out: Vector2i = HomeGrid.front(turn)
				if is_dug(cell + out):
					continue
				var middle: Vector2 = center + Vector2(out)
				var side := Vector2(-out.y, out.x)
				var a := Vector3(middle.x - side.x, 0.0, middle.y - side.y)
				var b := Vector3(middle.x + side.x, 0.0, middle.y + side.y)
				var down := Vector3(0, bottom, 0)
				for point: Vector3 in [a, b, a + down, b, b + down, a + down]:
					vertices.append(point)
					normals.append(Vector3(-out.x, 0, -out.y))
					uvs.append(uv)
				var box := BoxShape3D.new()
				box.size = Vector3(HomeGrid.CELL, -bottom, WALL_THICKNESS) if out.x == 0 else Vector3(WALL_THICKNESS, -bottom, HomeGrid.CELL)
				var shape := CollisionShape3D.new()
				shape.shape = box
				shape.position = Vector3(middle.x + out.x * WALL_THICKNESS * 0.5, bottom * 0.5 - 0.02, middle.y + out.y * WALL_THICKNESS * 0.5)
				_pit_body.add_child(shape)
	_pit.visible = not vertices.is_empty()
	if not vertices.is_empty():
		_pit.mesh = WorldStreamer._array_mesh({"vertices": vertices, "normals": normals, "uvs": uvs})


# --------------------------------------------------------------------------------------------
# Pflöcke, Schnur und Schild
# --------------------------------------------------------------------------------------------

func _draw_stakes() -> void:
	if _stakes != null:
		_stakes.queue_free()
		_stakes = null
	if not pieces.is_empty():
		return
	_stakes = Node3D.new()
	_stakes.name = "Stakes"
	_ground.add_child(_stakes)
	var half: float = side() * 0.5 - 0.15
	for turn: int in 4:
		var out: Vector2i = HomeGrid.front(turn)
		var along := Vector2(-out.y, out.x)
		var corner: Vector2 = (Vector2(out) + along) * half
		_add_box(_stakes, Vector3(0.09, 0.9, 0.09), Vector3(corner.x, 0.45, corner.y), &"holz_mittel")
		var middle: Vector2 = Vector2(out) * half
		_add_box(_stakes, Vector3(half * 2.0, 0.015, 0.015) if out.x == 0 else Vector3(0.015, 0.015, half * 2.0),
			Vector3(middle.x, 0.75, middle.y), &"seil")


# Schild neben dem Gartentor: Name und Zugang zum Heim-Fenster.
func _add_sign() -> void:
	var board := Node3D.new()
	board.name = "Sign"
	board.position = Vector3(1.7, 0, -(side() * 0.5 - 0.5))
	add_child(board)
	for x: float in [-0.6, 0.6]:
		_add_box(board, Vector3(0.08, 1.35, 0.08), Vector3(x, 0.67, 0), &"holz_dunkel")
	_add_box(board, Vector3(1.4, 0.42, 0.05), Vector3(0, 1.1, 0), &"holz_hell")
	for face: float in [-1.0, 1.0]:
		var label := WorldLabel.new()
		label.font_size = 64
		label.pixel_size = 0.0026
		label.outline_size = 0
		label.width = 500.0
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.modulate = Color(0.16, 0.11, 0.08)
		label.double_sided = false
		label.position = Vector3(0, 1.1, face * 0.03)
		label.rotation.y = 0.0 if face > 0.0 else PI
		board.add_child(label)
		if face < 0.0:
			_sign_label = label
		else:
			label.name = "Back"
	var interactable := Interactable.new()
	interactable.name = "Interactable"
	interactable.prompt_text = tr("Heim ansehen")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 1.4, 0.4)
	shape.shape = box
	shape.position.y = 0.8
	interactable.add_child(shape)
	board.add_child(interactable)
	interactable.interacted.connect(func(user: Node3D) -> void:
		if user is Player:
			Events.home_requested.emit(self))


static func _add_box(parent: Node3D, size: Vector3, place: Vector3, swatch: StringName) -> void:
	var box := BoxMesh.new()
	box.size = size
	var part := PaletteMesh.new()
	part.mesh = box
	part.swatch = swatch
	part.position = place
	parent.add_child(part)
