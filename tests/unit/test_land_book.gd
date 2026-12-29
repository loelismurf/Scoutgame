# Das Landbuch: Was jemand gesehen hat, bleibt gleich, auch wenn sich die Dateien unter data/world/ ändern
# (scripts/world/wildland/land_book.gd, land_values.gd).
extends GutTest

const WORLD: String = "res://data/world/tannental.tres"
## Stellen in ganz verschiedenen Gegenden.
const PLACES: Array[Vector2] = [Vector2(900, -700), Vector2(14_000, 9000), Vector2(-33_000, 52_000), Vector2(410_000, -7000)]

var _data: WorldData


func before_all() -> void:
	_data = load(WORLD)


func _new_land(land_seed: int = 4711) -> LandKey:
	var key := LandKey.new(land_seed)
	key.renew_book(_data.wildland)
	return key


# So kommt das Land aus dem Spielstand zurück.
func _saved(key: LandKey) -> LandKey:
	return LandKey.from_dict(JSON.parse_string(JSON.stringify(key.to_dict())))


# Alles, was man an einer Stelle sieht: Hügel, Wald, Felder, Dörfer mit Häusern, Strassen, Seen, Bäume, Namen.
func _look(planner: WildPlanner, place: Vector2) -> Array:
	var origin := Vector2(snappedf(place.x, 256.0), snappedf(place.y, 256.0))
	var seen: Array = [planner.regions.name_of(planner.regions.cell_at(origin.x, origin.y))]
	for x: int in range(-600, 601, 150):
		for z: int in range(-600, 601, 150):
			seen.append(planner.base_height(origin.x + x, origin.y + z))
			seen.append(planner.regions.forest_threshold(origin.x + x, origin.y + z))
			seen.append(planner.regions.golden_fields(origin.x + x, origin.y + z))
	for tree: PackedScene in planner.regions.trees_at(origin.x, origin.y, Vector2(0.5, 0.5)):
		seen.append(tree.resource_path)
	var area := Rect2(-700, -700, 1400, 1400)
	for village: SettlementPlan in planner.settlements_in(area, origin):
		seen.append_array([village.name, village.center, village.height, village.founded_day, village.stable_place])
		for lot: SettlementPlan.Lot in village.lots:
			seen.append_array([lot.place, lot.yaw, planner.config.houses[lot.house].scene.resource_path])
	var features: Dictionary = planner.features_in(area, origin)
	for road: TerrainPath in features.paths:
		seen.append(road.points)
	for lake: TerrainHill in features.lakes:
		seen.append_array([lake.center, lake.radius, lake.water_level])
	return seen


## Mit den Werten aus dem Buch entsteht auf den Millimeter dasselbe Land wie mit den Dateien – auch nach dem Speichern und Laden.
func test_the_book_gives_the_same_land_as_the_files() -> void:
	for land_seed: int in [4711, 99]:
		var from_files := WildPlanner.new(_data, LandKey.new(land_seed))
		var key: LandKey = _new_land(land_seed)
		var from_book := WildPlanner.new(_data, _saved(key))
		for place: Vector2 in PLACES:
			var expected: Array = _look(from_files, place)
			assert_gt(expected.size(), 245, "hier gibt es etwas zu vergleichen")
			assert_true(_look(from_book, place) == expected, "%s, Land %d" % [place, land_seed])
		assert_eq(_saved(key).text(), key.text())


## Wer beitritt, hat vielleicht andere Dateien: mehr Gegenden, andere Hügel, andere Dörfer. Es gilt das Buch des Servers.
func test_a_computer_with_other_files_sees_the_land_of_the_server() -> void:
	var server: LandKey = _new_land(815)
	var other: WorldData = _data.duplicate()
	other.wildland = _data.wildland.duplicate()
	other.wildland.regions = _data.wildland.regions.slice(3)
	other.wildland.regions[0] = other.wildland.regions[0].duplicate()
	other.wildland.regions[0].ground_height = 150.0
	other.wildland.cell_size = 700.0
	other.wildland.houses = _data.wildland.houses.slice(4)
	other.wildland.hill_noise = _data.wildland.hill_noise.duplicate()
	other.wildland.hill_noise.frequency *= 2.0
	var sent: Dictionary = bytes_to_var(var_to_bytes(server.to_dict()))
	gut.p("Landbuch auf der Leitung: %d Bytes" % var_to_bytes(server.to_dict()).size())
	var here := WildPlanner.new(other, LandKey.from_dict(sent))
	for place: Vector2 in PLACES:
		var expected: Array = _look(WildPlanner.new(_data, server), place)
		assert_true(_look(here, place) == expected, "%s: gleich wie auf dem Server" % place)
		assert_false(_look(WildPlanner.new(other, LandKey.new(815)), place) == expected, "%s: ohne Buch wäre es anders" % place)


## Auch in Abenteuern von vor E-133 und E-126.
func test_old_layouts_keep_their_rules() -> void:
	for layout: int in [LandKey.LAYOUT_GRID, LandKey.LAYOUT_FREE]:
		var key := LandKey.new(4711, layout)
		key.renew_book(_data.wildland)
		var place := Vector2(5000, -9000)
		assert_true(_look(WildPlanner.new(_data, _saved(key)), place) == _look(WildPlanner.new(_data, LandKey.new(4711, layout)), place))


## Wo jemand war, steht danach alles im Buch, wovon das Land ringsum abhängt.
func test_remember_writes_down_everything_that_matters() -> void:
	for place: Vector2 in [Vector2(9000, 100), Vector2(-20_050, 19_900), Vector2(745_000, 31_000), Vector2(0, 0)]:
		var key: LandKey = _new_land()
		var planner := WildPlanner.new(_data, key)
		var started: int = Time.get_ticks_usec()
		key.book.remember(WorldPosition.new(place.x, 0.0, place.y), planner)
		gut.p("%s: %d Quadrate, %.1f ms" % [place, key.book.squares.size(), (Time.get_ticks_usec() - started) / 1000.0])
		var reach: float = planner.influence_reach()
		var missing: Dictionary[Vector2i, bool] = {}
		for x: float in range(-reach, reach, 300.0):
			for z: float in range(-reach, reach, 300.0):
				if maxf(absf(place.x + x), absf(place.y + z)) < planner.config.regions_from:
					continue
				var cells: Array[Array] = planner.regions._cells_near(place.x + x, place.y + z)
				var nearest: float = cells.map(func(entry: Array) -> float: return entry[1]).min()
				for entry: Array in cells:
					if entry[1] - nearest < planner.config.region_blend and not key.book.squares.has(entry[0]):
						missing[entry[0]] = true
		assert_eq(missing.size(), 0, "%s: %s fehlen" % [place, missing.keys()])
		assert_between(key.book.squares.size(), 1, 20)
		for square: Vector2i in key.book.squares:
			assert_eq(key.book.squares[square], planner.regions.kind_in(square))


## Wer nur weiterläuft, hat immer noch dasselbe Land (sonst würde alles neu aufgebaut).
func test_walking_does_not_change_the_land() -> void:
	var key: LandKey = _new_land()
	var before: String = key.text()
	var planner := WildPlanner.new(_data, key)
	for step: int in 60:
		key.book.remember(WorldPosition.new(step * 1000.0, 0.0, 500.0), planner)
	assert_between(key.book.squares.size(), 12, 40, "auf 60 km")
	assert_eq(_saved(key).text(), before)
	assert_ne(_new_land(4712).text(), before)
	assert_ne(LandKey.new().text(), before, "ohne Buch gelten die Dateien, das ist nicht dasselbe")


## Das Buch wächst nicht, wenn jemand beim Entwickeln immer wieder an denselben Werten dreht.
func test_unused_versions_are_dropped() -> void:
	var key: LandKey = _new_land()
	var count: int = key.book.kinds.size()
	assert_eq(count, _data.wildland.regions.size())
	key.renew_book(_data.wildland)
	assert_eq(key.book.kinds.size(), count, "unverändert: nichts kommt dazu")
	var changed: WildlandData = _data.wildland.duplicate()
	changed.regions = _data.wildland.regions.duplicate()
	for height: float in [90.0, 100.0, 120.0]:
		changed.regions[2] = changed.regions[2].duplicate()
		changed.regions[2].ground_height = height
		key.renew_book(changed)
	assert_eq(key.book.kinds.size(), count, "keine der Fassungen hat je jemand gesehen")
	assert_eq(LandValues.read(changed.regions[2]), key.book.kinds[key.book.today[2]], "es gilt die neuste")


func test_all_numbers_fit_their_limits() -> void:
	var copy: WildlandData = _data.wildland.duplicate()
	LandValues.write(LandValues.read(_data.wildland, LandBook.NOT_LAND), copy)
	assert_eq(LandValues.read(copy, LandBook.NOT_LAND), LandValues.read(_data.wildland, LandBook.NOT_LAND))
	for region: LandRegion in _data.wildland.regions:
		var again := LandRegion.new()
		LandValues.write(LandValues.read(region), again)
		assert_eq(LandValues.read(again), LandValues.read(region), region.display_name)
	for name: StringName in LandBook.NOT_LAND:
		assert_true(name in _data.wildland, "%s gibt es in WildlandData" % name)


## Das Buch kann von einem fremden Server kommen: Unsinn darf weder abstürzen noch fremde Dateien laden.
func test_nonsense_is_harmless() -> void:
	var good: Dictionary = _new_land().to_dict()["book"]
	for bad: Variant in [null, 5, {}, {"rules": {}, "kinds": [5], "today": [0]}, {"rules": {}, "kinds": good.kinds, "today": [99]},
			{"rules": {}, "kinds": good.kinds, "today": []}, {"rules": {}, "kinds": good.kinds, "today": ["a"]}]:
		assert_null(LandBook.from_dict(bad))
	var region := LandRegion.new()
	LandValues.write({"hill_amplitude": 1e12, "ground_height": "hoch", "lake_radius": [1], "display_name": 7, "name_starts": [1, "Blau"],
		"trees": ["user://boese.tscn", "res://../boese.tscn", "res://gibt/es/nicht.tscn", 3], "script": "res://boese.gd"}, region)
	assert_eq(region.hill_amplitude, 200.0, "höchstens so viel wie erlaubt")
	assert_eq(region.ground_height, 20.0)
	assert_eq(region.lake_radius, Vector2(32, 62))
	assert_eq(region.display_name, "")
	assert_eq(region.name_starts, PackedStringArray(["Blau"]))
	assert_true(region.trees.is_empty())
	var book: LandBook = LandBook.from_dict({"rules": good.rules, "kinds": good.kinds, "today": good.today, "squares": {"1,2": 3, "x,2": 1, "4": 1, "5,5": 99}})
	assert_eq(book.squares.size(), 1)
	assert_eq(book.squares[Vector2i(1, 2)], 3)


func test_missing_models_are_noticed() -> void:
	var book: LandBook = _new_land().book
	assert_eq(book.missing_models(), PackedStringArray())
	assert_gt(LandValues.models_in([book.rules, book.kinds]).size(), 15, "Häuser und Bäume stehen darin")
	book.kinds[0]["trees"] = ["res://scenes/world/nature/tree_palm.tscn"]
	assert_eq(book.missing_models(), PackedStringArray(["res://scenes/world/nature/tree_palm.tscn"]))
