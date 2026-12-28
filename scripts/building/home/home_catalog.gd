# Alles, was man für ein Heim auswählen kann: Bauelemente (data/heim/elements/*.json), Raumarten (rooms.json),
# Bilderbücher (books.json) und fertige Baupläne (blueprints/*.json). Zugriff: GameData.homes.
#
# Die Modelle einer Kategorie liegen zusammen in einer .glb-Datei; sie wird erst geladen, wenn ein Element daraus gebraucht wird.
class_name HomeCatalog
extends RefCounted

const ELEMENTS_DIR: String = "res://data/heim/elements/"
const BLUEPRINTS_DIR: String = "res://data/heim/blueprints/"
const ROOMS_PATH: String = "res://data/heim/rooms.json"
const BOOKS_PATH: String = "res://data/heim/books.json"
const MODEL_PATH: String = "res://assets/models/heim/heim_%s.glb"


# Modell eines Elements: Mesh, Kollisionsformen und Türblätter (mit der Lage ihrer Angel).
class Model:
	var mesh: Mesh = null
	var shapes: Array[Shape3D] = []
	var shape_places: Array[Transform3D] = []
	var leaves: Array[Mesh] = []
	var hinges: Array[Vector3] = []


## Kategorien in Anzeige-Reihenfolge: [{key, name, elements: Array[HomeElementData]}]
var categories: Array[Dictionary] = []
## Raumarten: [{id, name, text, needs: {Merkmal: Anzahl}, level (wahlweise), club: true = nur im Pfadiheim}]
var rooms: Array[Dictionary] = []
## Name jedes Merkmals, das eine Raumart verlangt.
var tag_names: Dictionary = {}
## Buch-ID → {title, pages: [{text, icon}]}
var books: Dictionary = {}
## Bauplan-ID → {name, text, kind, stage, pieces: [[Element, x, y, z, Vierteldrehung oder Grad]]}
var blueprints: Dictionary = {}

var _elements: Dictionary[String, HomeElementData] = {}
var _models: Dictionary[String, Model] = {}
var _loaded: Dictionary[String, bool] = {}


func _init(item_of: Callable) -> void:
	for file: String in ResourceLoader.list_directory(ELEMENTS_DIR):
		_read_elements(file, item_of)
	categories.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	var room_file: Dictionary = _read(ROOMS_PATH)
	rooms.assign(room_file.get("rooms", []))
	tag_names = room_file.get("tags", {})
	books = _read(BOOKS_PATH)
	for file: String in ResourceLoader.list_directory(BLUEPRINTS_DIR):
		blueprints[file.get_basename()] = _read(BLUEPRINTS_DIR + file)


func get_element(id: String) -> HomeElementData:
	return _elements.get(id)


func all_elements() -> Array[HomeElementData]:
	return _elements.values()


## Raumarten, die es in dieser Art Heim gibt.
func rooms_for(kind: HomePlotData.Kind) -> Array[Dictionary]:
	return rooms.filter(func(room: Dictionary) -> bool: return kind == HomePlotData.Kind.CLUB or not room.get("club", false))


## Das Modell eines Elements (leer, wenn es fehlt – das meldet ein Test).
func model_of(element: HomeElementData) -> Model:
	if not _loaded.has(element.category):
		_loaded[element.category] = true
		_load_models(element.category)
	return _models.get(element.id, Model.new())


## Material für alle Teile eines Bauplans samt Ausbaustufen: Gegenstand → Menge.
func blueprint_costs(id: String, from_stage: int, config: HomeConfig, kind: HomePlotData.Kind = HomePlotData.Kind.HOME) -> Dictionary:
	var total: Dictionary = {}
	var blueprint: Dictionary = blueprints.get(id, {})
	for entry: Array in blueprint.get("pieces", []):
		var element: HomeElementData = get_element(entry[0])
		if element != null:
			for cost: ItemAmount in element.costs:
				total[cost.item.id] = int(total.get(cost.item.id, 0)) + cost.amount
	for stage: int in range(from_stage, int(blueprint.get("stage", 1))):
		var costs: Dictionary = config.stage_cost(kind, stage)
		for item_id: String in costs:
			total[item_id] = int(total.get(item_id, 0)) + int(costs[item_id])
	return total


## Batzen aus der Vereinskasse für die Ausbaustufen eines Bauplans.
func blueprint_cash(id: String, from_stage: int, config: HomeConfig, kind: HomePlotData.Kind) -> int:
	var total: int = 0
	for stage: int in range(from_stage, int(blueprints.get(id, {}).get("stage", 1))):
		total += config.stage_cash(kind)
	return total


func _read_elements(file: String, item_of: Callable) -> void:
	var data: Dictionary = _read(ELEMENTS_DIR + file)
	var elements: Array[HomeElementData] = []
	for entry: Dictionary in data.get("elements", []):
		var element := HomeElementData.new()
		element.id = entry.id
		element.display_name = entry.name
		element.description = entry.text
		element.category = file.get_basename()
		element.snap = HomeElementData.SNAPS[entry.snap]
		element.footprint = Vector3(entry.size[0], entry.size[1], entry.size[2])
		element.use = entry.get("use", "")
		element.info = entry.get("info", "")
		element.tags = PackedStringArray(entry.get("tags", []))
		element.is_solid = entry.get("solid", true)
		element.club_only = entry.get("club", false)
		element.light = PackedFloat32Array(entry.get("light", []))
		if entry.has("light_at"):
			element.light_at = Vector3(entry.light_at[0], entry.light_at[1], entry.light_at[2])
		for item_id: String in entry.cost:
			var cost := ItemAmount.new()
			cost.item = item_of.call(item_id)
			cost.amount = int(entry.cost[item_id])
			element.costs.append(cost)
		if _elements.has(element.id):
			push_error("HomeCatalog: Doppelte id «%s»." % element.id)
		_elements[element.id] = element
		elements.append(element)
	categories.append({"key": file.get_basename(), "name": data.get("category", file), "order": data.get("order", 99), "elements": elements})


func _load_models(category: String) -> void:
	var scene := load(MODEL_PATH % category) as PackedScene
	if scene == null:
		push_error("HomeCatalog: Modelle für «%s» fehlen." % category)
		return
	var root: Node = scene.instantiate()
	var nodes: Dictionary[String, Node] = {}
	for node: Node in root.get_children():
		nodes[String(node.name)] = node
	for entry: Dictionary in categories:
		if entry.key != category:
			continue
		for element: HomeElementData in entry.elements:
			var model := Model.new()
			var main := nodes.get(element.id) as MeshInstance3D
			if main != null:
				model.mesh = main.mesh
				for body: Node in main.get_children():
					for child: Node in body.get_children():
						if child is CollisionShape3D:
							model.shapes.append((child as CollisionShape3D).shape)
							model.shape_places.append((body as Node3D).transform * (child as CollisionShape3D).transform)
			for index: int in [1, 2]:
				var leaf := nodes.get("%s_leaf%d" % [element.id, index]) as MeshInstance3D
				if leaf != null:
					model.leaves.append(leaf.mesh)
					model.hinges.append(leaf.position)
			_models[element.id] = model
	root.free()


static func _read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("HomeCatalog: %s ist nicht lesbar." % path)
	return {}
