# Das Spiel bekommt nach einem Update eine neue Gegend – was passiert in einem Abenteuer, das schon läuft? (Landbuch, E-135)
#
# Mit der echten Hauptszene: reisen, speichern, Spiel beenden, Dateien ändern (nur im Speicher), neu starten.
# Erwartet: Wo jemand war, ist alles genau gleich. Die neue Gegend gibt es nur, wo noch niemand war.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ROOT: String = "user://test_saves/new_region"
const NEW_NAME: String = "Versuchsland"
## Hier waren die beiden Reisenden. Der erste ging nach Osten, der zweite nach Nordwesten.
const JOURNEYS: Array[Array] = [[Vector2(7000, 600), Vector2(13_000, 900), Vector2(21_000, 300), Vector2(29_000, -1500)],
	[Vector2(-9000, -8000), Vector2(-17_000, -19_000)]]

var _main: Node
var _wildland: WildlandData
var _regions_before: Array[LandRegion]
var _distance_before: float


func before_all() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	_wildland = (load("res://data/world/tannental.tres") as WorldData).wildland
	_regions_before = _wildland.regions
	_distance_before = _wildland.village_distance


func after_all() -> void:
	_wildland.regions = _regions_before
	_wildland.village_distance = _distance_before
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _start() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await wait_physics_frames(3)


func _stop() -> void:
	remove_child(_main)
	_main.free()
	Server.reset()


func _world() -> GameWorld:
	return _main.get_node("World")


func _planner() -> WildPlanner:
	return _world().streamer.sampler.planner


# Wie wenn jemand die Strecke zu Fuss ginge: Der Server schaut unterwegs immer wieder nach.
func _walk(journey: Array) -> void:
	var from := Vector2.ZERO
	for goal: Vector2 in journey:
		for step: int in range(0, ceili(from.distance_to(goal) / 100.0) + 1):
			var place: Vector2 = from.move_toward(goal, step * 100.0)
			_world().remember_land(WorldPosition.new(place.x, 0.0, place.y))
		from = goal


# Was im Landstück an dieser Stelle steht, so wie es das Spiel baut: Boden, Bäume, Steine, Strassen, Dörfer, Name der Gegend.
func _look(place: Vector2) -> Dictionary:
	var data: WorldData = _world().streamer.world_data
	var zone: Vector2i = data.zone_of(place.x, place.y)
	var sampler: TerrainSampler = _world().streamer.sampler.for_zone(zone)
	var built: Dictionary = ZoneBuilder.build(sampler, zone, true, 0.0)
	var plants: Dictionary[String, int] = {}
	for key: String in built.scatter:
		var layer: ScatterLayer = data.scatter_layers[int(key.get_slice(":", 0))]
		var scene: PackedScene = layer.all_scenes(sampler.planner.config.regions)[int(key.get_slice(":", 1))]
		plants["%s %s" % [layer.name, scene.resource_path]] = hash(built.scatter[key])
	var origin := Vector2(zone) * data.zone_size
	var villages: Array = _planner().settlements_in(Rect2(-2000, -2000, 4000, 4000), origin).map(func(plan: SettlementPlan) -> Array:
		return [plan.name, plan.center, plan.height, plan.lots.map(func(lot: SettlementPlan.Lot) -> Array: return [lot.house, lot.place, lot.yaw])])
	return {"ground": hash(built.terrain.vertices), "colors": hash(built.terrain.colors), "plants": plants, "villages": villages,
		"region": _planner().regions.name_of(_planner().regions.cell_at(place.x, place.y))}


func _all_looks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for journey: Array in JOURNEYS:
		for place: Vector2 in journey:
			result.append(_look(place))
	return result


# Ein Update des Spiels: eine achte Gegend, höhere Alpen und weiter auseinander liegende Dörfer.
func _change_files() -> void:
	var added: LandRegion = _regions_before[1].duplicate()
	added.display_name = NEW_NAME
	added.ground_height = 150.0
	added.trees = [load("res://scenes/world/nature/tree_dead.tscn")]
	_wildland.regions = _regions_before.duplicate()
	_wildland.regions[2] = _wildland.regions[2].duplicate()
	_wildland.regions[2].ground_height += 45.0
	_wildland.regions.append(added)
	_wildland.village_distance = 390.0


func test_seen_land_stays_and_new_regions_come_behind_it() -> void:
	await _start()
	for journey: Array in JOURNEYS:
		_walk(journey)
	var before: Array[Dictionary] = _all_looks()
	var known_before: Dictionary[Vector2i, int] = _world().streamer.land.book.squares.duplicate()
	var untouched_before: LandRegion = _planner().regions.region_in(Vector2i(500, 500))
	assert_gt(before.filter(func(look: Dictionary) -> bool: return look.plants.size() > 5 and look.villages.size() > 3).size(), 3, "es gibt etwas zu vergleichen")
	_stop()

	_change_files()
	# Gegenprobe: Ohne Landbuch hätte das Update das Land verschoben.
	var without := WildPlanner.new(load("res://data/world/tannental.tres"), LandKey.new())
	assert_ne(without.regions.name_of(without.regions.cell_at(21_000.0, 300.0)), before[2].region)

	await _start()
	_expect_same(before, "nach dem Update")
	var book: LandBook = _world().streamer.land.book
	assert_eq(book.kinds.size(), 9, "sieben alte, die neuen Alpen und das Versuchsland")
	for square: Vector2i in known_before:
		assert_ne(_planner().regions.region_in(square).display_name, NEW_NAME, "%s war schon entdeckt" % square)
	_measure_distance(known_before)

	# Jetzt geht jemand weiter und findet die neue Gegend.
	var goal: Vector2i = _nearest_new_square(known_before)
	var middle: WorldPosition = _planner().regions.middle_of(goal)
	var there := Vector2(middle.x, middle.z)
	assert_eq(_planner().regions.region_at(there.x, there.y).display_name, NEW_NAME)
	assert_gt(_planner().base_height(there.x, there.y), 100.0, "so hoch wie in der neuen Datei")
	_walk([there])
	var new_look: Dictionary = _look(there)
	assert_true(new_look.plants.keys().any(func(plant: String) -> bool: return plant.ends_with("tree_dead.tscn")), "mit ihren eigenen Bäumen")
	_stop()

	# Noch ein Update: Die neue Gegend verschwindet wieder. Wer sie gesehen hat, findet sie trotzdem noch.
	_wildland.regions = _regions_before
	await _start()
	_expect_same(before, "nach dem zweiten Update")
	assert_eq(_look(there), new_look, "auch die entfernte Gegend steht noch")
	assert_eq(_planner().regions.region_in(Vector2i(500, 500)).display_name, untouched_before.display_name, "wo niemand war, gilt wieder die Datei")
	_stop()


func _expect_same(before: Array[Dictionary], when: String) -> void:
	var now: Array[Dictionary] = _all_looks()
	for index: int in before.size():
		for part: String in before[index]:
			assert_true(now[index][part] == before[index][part], "%s, Ort %d: %s ist gleich" % [when, index, part])


func _nearest_new_square(known: Dictionary[Vector2i, int]) -> Vector2i:
	var best := Vector2i.MAX
	for x: int in range(-8, 9):
		for z: int in range(-8, 9):
			var square := Vector2i(x, z)
			if not known.has(square) and _planner().regions.region_in(square).display_name == NEW_NAME and square.length_squared() > 4 \
					and (best == Vector2i.MAX or square.length_squared() < best.length_squared()):
				best = square
	return best


# Wie weit hinter dem, was jemand gesehen hat, kann frühestens etwas Neues kommen?
func _measure_distance(known: Dictionary[Vector2i, int]) -> void:
	var regions: LandRegions = _planner().regions
	var distances: Array[float] = []
	for journey: Array in JOURNEYS:
		var place: Vector2 = journey[-1]
		for direction: int in 16:
			var way: Vector2 = Vector2.from_angle(direction * TAU / 16.0)
			var out: float = 0.0
			while known.has(regions.cell_at(place.x + way.x * out, place.y + way.y * out)):
				out += 200.0
			distances.append(out / 1000.0)
	distances.sort()
	gut.p("Neues Land ab %.1f km hinter dem Entdeckten, im Mittel %.1f km, spätestens %.1f km" % [distances[0], distances[distances.size() / 2], distances[-1]])
	assert_gt(distances[0], _planner().influence_reach() / 1000.0, "nie so nah, dass man es von einer entdeckten Stelle aus merkt")
