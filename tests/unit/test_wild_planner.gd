# Offenes Land: Dörfer, Strassen und Seen, die das Spiel selbst erfindet (scripts/world/wildland/, data/world/wildland.tres).
extends GutTest

const WORLD: String = "res://data/world/tannental.tres"
## Geprüft wird das Land bis so weit (Meter) in jede Richtung.
const HALF: float = 2560.0

var _data: WorldData
var _planner: WildPlanner
var _villages: Array[SettlementPlan]


func before_all() -> void:
	_data = load(WORLD)
	_planner = WildPlanner.new(_data)
	_villages = _planner.settlements_in(Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0))


func test_villages_all_over_the_land() -> void:
	assert_gt(_villages.size(), 60, "viele Dörfer")
	var quarters: Dictionary[Vector2i, int] = {}
	var kinds: Dictionary[int, int] = {}
	for village: SettlementPlan in _villages:
		quarters[Vector2i(village.center.sign())] = quarters.get(Vector2i(village.center.sign()), 0) + 1
		kinds[village.kind] = kinds.get(village.kind, 0) + 1
		assert_gt(maxf(absf(village.center.x), absf(village.center.y)) - village.radius, _data.size * 0.5, "%s liegt ausserhalb des Tannentals" % village.name)
	assert_eq(quarters.size(), 4, "in jeder Himmelsrichtung")
	for count: int in quarters.values():
		assert_gt(count, 10)
	assert_eq(kinds.size(), 3, "Dörfer, Weiler und Alpdörfer")


func test_same_plan_every_time_and_in_any_order() -> void:
	var other := WildPlanner.new(_data)
	var shuffled: Array[SettlementPlan] = _villages.duplicate()
	shuffled.reverse()
	for village: SettlementPlan in shuffled:
		var again: SettlementPlan = other.settlement_by_id(village.id())
		assert_not_null(again, village.id())
		assert_eq([again.name, again.center, again.height, again.lots.size(), again.founded_day],
			[village.name, village.center, village.height, village.lots.size(), village.founded_day], village.id())
	assert_null(other.settlement_by_id("dorf_0_0"), "im Tannental plant niemand ein Dorf")
	assert_null(other.settlement_by_id("quatsch"))


func test_names_are_unique_and_new() -> void:
	var names: Dictionary[String, bool] = {}
	for place: String in GameData.map.labels:
		names[place] = true
	for village: SettlementPlan in _villages:
		assert_false(names.has(village.name), "%s gibt es nur einmal" % village.name)
		names[village.name] = true


func test_houses_stand_apart_and_beside_the_roads() -> void:
	for village: SettlementPlan in _villages:
		assert_gte(village.lots.size(), 3, village.name)
		for index: int in village.lots.size():
			var lot: SettlementPlan.Lot = village.lots[index]
			var half: Vector2 = _data.wildland.houses[lot.house].half_size
			assert_lt(lot.place.distance_to(village.center) + half.x, village.radius + 3.0, "%s: Haus auf der ebenen Fläche" % village.name)
			for entrance: Vector2 in village.entrances:
				var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(lot.place, village.center, entrance)
				assert_gt(nearest.distance_to(lot.place), minf(half.x, half.y) + _data.wildland.road_width * 0.5, "%s: Haus neben der Strasse" % village.name)
			for other: int in index:
				var gap: float = village.lots[other].place.distance_to(lot.place)
				var other_half: Vector2 = _data.wildland.houses[village.lots[other].house].half_size
				assert_gt(gap, minf(half.x, half.y) + minf(other_half.x, other_half.y), "%s: Häuser stehen nicht ineinander" % village.name)


func test_every_village_has_room_for_a_stable() -> void:
	for village: SettlementPlan in _villages:
		var room: float = WildPlanner.STABLE_RADIUS
		for lot: SettlementPlan.Lot in village.lots:
			assert_gt(lot.place.distance_to(village.stable_place), room, "%s: Stall neben den Häusern" % village.name)
		for entrance: Vector2 in village.entrances:
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(village.stable_place, village.center, entrance)
			assert_gt(nearest.distance_to(village.stable_place), room, "%s: Stall neben der Strasse" % village.name)
		assert_lt(village.stable_place.distance_to(village.center), village.radius + 10.0, village.name)
	var sampler := TerrainSampler.new(_data)
	for index: int in range(0, _villages.size(), 8):
		var place: Vector2 = _villages[index].stable_place
		for turn: int in 8:
			var spot: Vector2 = place + Vector2.from_angle(turn * TAU / 8.0) * 9.0
			assert_almost_eq(sampler.height_at(spot.x, spot.y), _villages[index].height, 0.05, "%s: Stall steht eben" % _villages[index].name)


## Vom Tannental aus muss man jedes Dorf auf Strassen erreichen, in jedem Land.
func test_roads_reach_every_village() -> void:
	for key: LandKey in [LandKey.new(), LandKey.new(7), LandKey.new(123_456_789), LandKey.first()]:
		var planner := WildPlanner.new(_data, key)
		assert_eq(planner.gate_roads().size(), _data.wildland.gates.size(), "%s: jede Strasse aus dem Tannental geht weiter" % key.text())
		var links: Dictionary[Vector2i, Array] = {}
		for x: int in range(-10, 11):
			for z: int in range(-10, 11):
				for road: WildPlanner.Road in planner._roads_from(Vector2i(x, z)):
					var from: Vector2i = planner._village_at(road.cell, road.path.points[0]).cell
					var to: Vector2i = planner._village_at(road.cell, road.path.points[-1]).cell
					links.get_or_add(from, []).append(to)
					links.get_or_add(to, []).append(from)
		var open: Array[Vector2i] = []
		for road: WildPlanner.Road in planner._roads_from_gates():
			var start: Vector2 = planner._in_world(road.cell, road.path.points[0])
			assert_true(Array(_data.wildland.gates).any(func(gate: Vector2) -> bool: return gate.distance_to(start) < 0.001), "beginnt genau am Rand")
			open.append(planner._village_at(road.cell, road.path.points[-1]).cell)
		var reached: Dictionary[Vector2i, bool] = {}
		while not open.is_empty():
			var cell: Vector2i = open.pop_back()
			if not reached.has(cell):
				reached[cell] = true
				open.append_array(links.get(cell, []))
		var lost: PackedStringArray = []
		for village: SettlementPlan in planner.settlements_in(Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0)):
			if not reached.has(village.cell):
				lost.append(village.name)
		assert_eq(lost.size(), 0, "%s: allein %s" % [key.text(), ", ".join(lost)])


func test_neighbours_know_each_other() -> void:
	for village: SettlementPlan in _villages:
		assert_gt(village.neighbours.size() + village.entrances.size(), 0, "%s hat eine Strasse" % village.name)
		for neighbour: String in village.neighbours:
			var place: Vector2 = village.neighbours[neighbour]
			var other: SettlementPlan = _planner._village_at(village.cell, place - _planner._in_world(village.cell, Vector2.ZERO))
			assert_eq(other.name, neighbour)
			assert_true(_planner.settlement_in(other.cell).neighbours.has(village.name), "%s und %s" % [village.name, neighbour])


## Weit draussen sieht ein Dorf von seiner eigenen Ecke aus genauso fein aus wie nahe beim Tannental.
func test_villages_are_exact_a_million_kilometres_away() -> void:
	var origin := Vector2(4096.0 * 244_141, -4096.0 * 244_141)  # rund eine Million Kilometer nach Osten und nach Norden
	var villages: Array[SettlementPlan] = _planner.settlements_in(Rect2(-1500, -1500, 3000, 3000), origin)
	assert_gt(villages.size(), 8)
	for village: SettlementPlan in villages:
		assert_lt(village.center.length(), 2600.0, "gemessen ab dem gewünschten Nullpunkt")
		assert_ne(village.lots[0].place, village.lots[0].place.round(), "keine groben Schritte")
		var again: SettlementPlan = WildPlanner.new(_data).settlement_by_id(village.id(), origin)
		assert_eq([again.name, again.center, again.height], [village.name, village.center, village.height])
	var step := Vector2(4096.0, 0.0)
	var moved: Array[SettlementPlan] = _planner.settlements_in(Rect2(-1500 - step.x, -1500, 3000, 3000), origin + step)
	assert_eq(moved.map(func(plan: SettlementPlan) -> String: return plan.id()), villages.map(func(plan: SettlementPlan) -> String: return plan.id()),
		"von einem anderen Nullpunkt aus stehen dieselben Dörfer da")
	for index: int in villages.size():
		assert_lt((moved[index].center + step).distance_to(villages[index].center), 0.001)


## Auf einer langen Reise vergisst der Planer, was weit hinter einem liegt. Beim Zurückkommen steht alles wieder gleich da.
func test_far_land_is_forgotten_and_comes_back_the_same() -> void:
	var planner := WildPlanner.new(_data)
	var before: Array[SettlementPlan] = planner.settlements_in(Rect2(1000, 1000, 2000, 2000))
	assert_gt(before.size(), 4)
	var most: int = 0
	for step: int in 260:
		var place := WorldPosition.new(step * 400.0, 0.0, 2000.0)
		planner.features_in(Rect2(place.x, place.z, 400, 400))
		planner.forget_far([place])
		most = maxi(most, planner.planned_cells())
	assert_between(most, WildPlanner.KEEP_LIMIT / 2, WildPlanner.KEEP_LIMIT + 200, "nach 100 km ist das Gedächtnis nicht grösser")
	assert_false(planner._villages.has(before[0].cell), "der Anfang der Reise ist vergessen")
	var after: Array[SettlementPlan] = planner.settlements_in(Rect2(1000, 1000, 2000, 2000))
	assert_eq(after.map(_facts), before.map(_facts), "und kommt genau gleich wieder")


## Zwei Leute weit auseinander: Das Land bei beiden bleibt im Gedächtnis.
func test_land_around_every_player_is_kept() -> void:
	var planner := WildPlanner.new(_data)
	var places: Array[WorldPosition] = [WorldPosition.new(3000.0, 0.0, 0.0), WorldPosition.new(900_000.0, 0.0, 0.0)]
	for place: WorldPosition in places:
		planner.village_in(planner.cell_of(place.x, place.z))
	for step: int in 3000:  # viel Land weit weg von beiden
		for row: int in 5:
			planner.village_in(Vector2i(500 + step, 200 + row))
	planner.forget_far(places)
	assert_lt(planner.planned_cells(), 60)
	for place: WorldPosition in places:
		assert_true(planner._villages.has(planner.cell_of(place.x, place.z)))


func _facts(village: SettlementPlan) -> Array:
	return [village.name, village.center, village.height, village.lots.size(), village.neighbours, village.entrances]


## Jedes Abenteuer hat sein eigenes Land, und es hört nicht auf.
func test_every_land_is_different_and_goes_on() -> void:
	var here: Array[Vector2] = []
	for key: LandKey in [LandKey.new(1), LandKey.new(2)]:
		var planner := WildPlanner.new(_data, key)
		var near: Array[SettlementPlan] = planner.settlements_in(Rect2(600, 600, 3000, 3000))
		assert_gt(near.size(), 10)
		here.append(near[0].center)
		var far: Array[SettlementPlan] = planner.settlements_in(Rect2(40_000, -40_000, 3000, 3000))
		assert_gt(far.size(), 5, "auch 40 km weiter draussen")
		assert_false(planner.features_in(Rect2(40_000, 200, 60, 60)).paths.is_empty(), "die Bahn fährt bis dorthin")
	assert_ne(here[0], here[1])


## Spielstände von vor E-126 behalten ihre Dörfer, sonst stünden Häuser der Spieler plötzlich im Wald.
func test_old_saves_keep_their_land() -> void:
	var planner := WildPlanner.new(_data, LandKey.first())
	var villages: Array[SettlementPlan] = planner.settlements_in(Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0)).filter(
		func(plan: SettlementPlan) -> bool: return maxi(absi(plan.cell.x), absi(plan.cell.y)) <= 5)  # weiter draussen war damals nichts
	assert_eq(villages.size(), 92)
	var found: Array[SettlementPlan] = villages.filter(func(plan: SettlementPlan) -> bool: return plan.name == "Dachsdorf")
	assert_eq(found.size(), 1)
	assert_eq(found[0].center, Vector2(-1419, 116))


func test_gates_meet_the_roads_of_the_valley() -> void:
	for gate: Vector2 in _data.wildland.gates:
		var found: bool = false
		for path: TerrainPath in _data.paths:
			found = found or path.points[-1].is_equal_approx(gate) or path.points[0].is_equal_approx(gate)
		assert_true(found, "Strasse im Tannental endet bei %s" % gate)


func test_villages_grow_from_day_to_day() -> void:
	var config: WildlandData = _data.wildland
	var from_start: int = 0
	for village: SettlementPlan in _villages:
		assert_between(village.founded_day, 0, config.last_founding_day)
		from_start += int(village.founded_day == 0)
		assert_eq(village.houses_on(village.founded_day - 1, config), 0, "vor der Gründung nichts")
		assert_eq(village.houses_on(village.founded_day, config), mini(config.first_houses, village.lots.size()))
		assert_eq(village.houses_on(village.founded_day + 100, config), village.lots.size(), "am Ende fertig")
	assert_between(from_start, 20, _villages.size() - 15, "einige stehen schon, andere entstehen erst")


func test_village_ground_is_flat_and_lakes_hold_water() -> void:
	var sampler := TerrainSampler.new(_data)
	for index: int in range(0, _villages.size(), 6):
		var village: SettlementPlan = _villages[index]
		for turn: int in 8:
			var spot: Vector2 = village.center + Vector2.from_angle(turn * TAU / 8.0) * village.radius * 0.7
			assert_almost_eq(sampler.height_at(spot.x, spot.y), village.height, 0.01, "%s ist eben" % village.name)
			assert_false(sampler.is_forest(spot.x, spot.y), "%s steht auf einer Lichtung" % village.name)
	var lakes: Array[TerrainHill] = sampler.lakes_in(Rect2(-2560, -2560, 5120, 5120))
	assert_gt(lakes.size(), 8, "Seen im offenen Land")
	for lake: TerrainHill in lakes:
		assert_lt(sampler.height_at(lake.center.x, lake.center.y), lake.water_level, "%s hat Wasser" % lake.name)
		for turn: int in 24:
			var rim: Vector2 = lake.center + Vector2.from_angle(turn * TAU / 24.0) * lake.radius
			assert_gt(sampler.height_at(rim.x, rim.y), lake.water_level - 0.05, "%s läuft nicht aus" % lake.name)


## Das Tannental selbst bleibt, wie es ist: Die Hügel beginnen erst am Rand, und dort ohne Stufe.
func test_no_step_at_the_border() -> void:
	var sampler := TerrainSampler.new(_data)
	for offset: float in range(-480, 480, 40):
		for side: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var edge: Vector2 = side * 512.0 + side.orthogonal() * offset
			var inside: Vector2 = edge - side * 0.5
			var outside: Vector2 = edge + side * 0.5
			assert_almost_eq(sampler.height_at(outside.x, outside.y), sampler.height_at(inside.x, inside.y), 1.2, str(edge))
