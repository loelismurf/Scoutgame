# Plant das offene Land rund ums Tannental: Dörfer, Strassen und Seen (WildlandData).
#
# Das Land ist in Felder geteilt (cell_size). Pro Feld wird – immer gleich, aus «seed» und Feldnummer – überlegt:
#   1. Dorf: Von mehreren Stellen im Feld gewinnt die flachste. Der Boden wird dort eben gemacht (TerrainPad).
#   2. Strassen: Jedes Dorf hat eine Strasse zum Dorf im Osten und zu dem im Süden; so entsteht ein Netz. Dazu
#      kommen die Anschlüsse ans Tannental (gates). Strassen weichen Steigungen etwas aus.
#   3. See: an einer tiefen Stelle, weg von Dorf und Strassen.
# Gerechnet wird erst, wenn jemand danach fragt, und nur einmal. Mehrere Threads dürfen gleichzeitig fragen.
class_name WildPlanner
extends RefCounted

## Rand der ebenen Fläche eines Dorfes bis zum normalen Gelände.
const PAD_FALLOFF: float = 34.0
## Pflaster des Dorfplatzes (Modell lw_plaza) und seine Dicke.
const PLAZA_RADIUS: float = 13.5
const PLAZA_LIFT: float = 0.1
## Häuser stehen in Ringen um die Mitte: So viele Meter liegen sie hinter dem ersten Ring.
const RING_GAPS: Array[float] = [0.0, 17.0, 9.0]
## Platz für den Pferdestall am Dorfrand: Radius und so viele Meter weiter innen oder aussen als der Rand des Dorfes.
const STABLE_RADIUS: float = 10.5
const STABLE_FALLOFF: float = 16.0
const STABLE_RINGS: Array[float] = [-11.0, -5.0, 1.0, 7.0]
const SITE_TRIES: int = 14
const LAKE_TRIES: int = 24
## So viele Meter darf das Ufer eines Sees rundherum höchstens steigen und fallen.
const LAKE_SLOPE: float = 10.0
## Eine Strasse bekommt etwa alle … Meter einen Stützpunkt.
const ROAD_STEP: float = 55.0
## So viele Felder weit muss man schauen, um alles zu finden, was an einer Stelle liegen kann.
const REACH: int = 2

var config: WildlandData
var data: WorldData

var _lock: Mutex = Mutex.new()  # derselbe Thread darf ihn mehrmals nehmen
var _villages: Dictionary[Vector2i, SettlementPlan] = {}
var _laid_out: Dictionary[Vector2i, bool] = {}
var _roads: Dictionary[Vector2i, Array] = {}
var _gate_roads: Array[TerrainPath] = []
var _gates_ready: bool = false
var _lakes: Dictionary[Vector2i, TerrainHill] = {}


func _init(world: WorldData) -> void:
	data = world
	config = world.wildland


## Die grossen Hügel des offenen Landes: im Tannental 0, dahinter weich ansteigend, entlang der Bahn flach.
func hills_at(x: float, z: float) -> float:
	var out: float = maxf(absf(x), absf(z)) - data.size * 0.5
	if out <= 0.0 or config.hill_noise == null:
		return 0.0
	var amount: float = smoothstep(0.0, config.blend_width, out)
	amount *= smoothstep(config.rail_flat_width, config.rail_flat_width + config.rail_blend_width, absf(z - config.rail_z))
	return config.hill_noise.get_noise_2d(x, z) * config.hill_amplitude * amount


## Höhe des Landes ohne Dörfer, Strassen und Seen. Danach sucht der Planer gute Plätze.
func base_height(x: float, z: float) -> float:
	var height: float = TerrainSampler.shape_height(data, x, z, data.hills) + hills_at(x, z)
	return height + data.noise.get_noise_2d(x, z) * data.noise_amplitude if data.noise != null else height


func cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(roundi(x / config.cell_size), roundi(z / config.cell_size))


## Das Dorf in diesem Feld, ohne Häuser und Nachbarn (null = keines).
func village_in(cell: Vector2i) -> SettlementPlan:
	_lock.lock()
	if not _villages.has(cell):
		_villages[cell] = _plan_village(cell)
	var plan: SettlementPlan = _villages[cell]
	_lock.unlock()
	return plan


## Das fertig geplante Dorf in diesem Feld: mit Bauplätzen, Nachbarn und Dorfeingängen.
func settlement_in(cell: Vector2i) -> SettlementPlan:
	_lock.lock()
	var plan: SettlementPlan = village_in(cell)
	if plan != null and not _laid_out.has(cell):
		_laid_out[cell] = true
		_lay_out(plan)
	_lock.unlock()
	return plan


## Alle Dörfer, deren Mitte in dieser Fläche liegt.
func settlements_in(rect: Rect2) -> Array[SettlementPlan]:
	var result: Array[SettlementPlan] = []
	for cell: Vector2i in _cells_around(rect, 1):
		var plan: SettlementPlan = village_in(cell)
		if plan != null and rect.has_point(plan.center):
			result.append(settlement_in(cell))
	return result


## Dorf zu einem Schlüssel wie «dorf_3_-2» (null = gibt es nicht).
func settlement_by_id(id: String) -> SettlementPlan:
	var parts: PackedStringArray = id.split("_")
	if parts.size() != 3 or parts[0] != "dorf" or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return null
	return settlement_in(Vector2i(int(parts[1]), int(parts[2])))


## Strassen, die in diesem Feld beginnen (nach Osten und nach Süden).
func roads_from(cell: Vector2i) -> Array:
	_lock.lock()
	if not _roads.has(cell):
		_roads[cell] = _plan_roads(cell)
	var roads: Array = _roads[cell]
	_lock.unlock()
	return roads


## Strassen von den Toren des Tannentals zum nächsten Dorf.
func gate_roads() -> Array[TerrainPath]:
	_lock.lock()
	if not _gates_ready:
		_gates_ready = true
		for index: int in config.gates.size():
			var goal: SettlementPlan = _village_near(config.gates[index])
			if goal != null:
				_gate_roads.append(_road("Strasse nach %s" % goal.name, config.gates[index], goal.center, index + 1000))
	_lock.unlock()
	return _gate_roads


func lake_in(cell: Vector2i) -> TerrainHill:
	_lock.lock()
	if not _lakes.has(cell):
		_lakes[cell] = _plan_lake(cell)
	var lake: TerrainHill = _lakes[cell]
	_lock.unlock()
	return lake


## Alles, was die Fläche berührt: {"pads": …, "paths": …, "lakes": …}.
func features_in(rect: Rect2) -> Dictionary:
	var pads: Array[TerrainPad] = []
	var paths: Array[TerrainPath] = []
	var lakes: Array[TerrainHill] = []
	for cell: Vector2i in _cells_around(rect, REACH):
		var plan: SettlementPlan = village_in(cell)
		if plan != null and _touches(rect, plan.center, plan.radius + PAD_FALLOFF):
			pads.append(_pad_of(plan))
			pads.append(_stable_pad_of(settlement_in(cell)))
		for road: TerrainPath in roads_from(cell):
			if _bounds(road.points).grow(road.width).intersects(rect):
				paths.append(road)
		var lake: TerrainHill = lake_in(cell)
		if lake != null and _touches(rect, lake.center, lake.radius):
			lakes.append(lake)
	for road: TerrainPath in gate_roads():
		if _bounds(road.points).grow(road.width).intersects(rect):
			paths.append(road)
	return {"pads": pads, "paths": paths, "lakes": lakes}


# --------------------------------------------------------------------------------------------
# Dörfer
# --------------------------------------------------------------------------------------------

func _plan_village(cell: Vector2i) -> SettlementPlan:
	var rng: RandomNumberGenerator = _rng(cell, 1)
	if rng.randf() > config.village_chance:
		return null
	var is_big: bool = rng.randf() < config.plaza_share
	var radius: float = 47.0 if is_big else 34.0
	var best: Vector2 = Vector2.INF
	var best_range: float = 15.0  # steiler als so viele Meter Unterschied: kein Dorf
	var best_height: float = 0.0
	for attempt: int in SITE_TRIES:
		var spot: Vector2 = Vector2(cell) * config.cell_size \
			+ Vector2(rng.randf_range(-0.27, 0.27), rng.randf_range(-0.27, 0.27)) * config.cell_size
		if not _is_open_country(spot, radius):
			continue
		var low: float = INF
		var high: float = -INF
		var sum: float = 0.0
		for index: int in 9:
			var probe: Vector2 = spot if index == 8 else spot + Vector2.from_angle(index * TAU / 8.0) * radius
			var height: float = base_height(probe.x, probe.y)
			low = minf(low, height)
			high = maxf(high, height)
			sum += height
		if high < config.highest_village and high - low < best_range:
			best_range = high - low
			best = spot
			best_height = sum / 9.0
	if best == Vector2.INF:
		return null
	var plan := SettlementPlan.new()
	plan.cell = cell
	plan.center = best.snappedf(0.5)
	plan.height = snappedf(best_height, 0.1)
	plan.radius = radius
	plan.kind = SettlementPlan.Kind.VILLAGE if is_big else SettlementPlan.Kind.HAMLET
	if plan.height > config.alpine_height:
		plan.kind = SettlementPlan.Kind.ALP
	plan.founded_day = 0 if rng.randf() < config.founded_share else rng.randi_range(1, config.last_founding_day)
	plan.name = _name_of(cell)
	return plan


# Weit genug vom Tannental, von der Bahn und vom Rand der Welt.
func _is_open_country(spot: Vector2, radius: float) -> bool:
	var core: float = data.size * 0.5
	var out: float = maxf(absf(spot.x), absf(spot.y))
	return out > core + config.core_distance + radius * 0.5 \
		and out < data.half_extent() - radius - 60.0 \
		and absf(spot.y - config.rail_z) > radius + 30.0


# Jeder Name kommt nur einmal vor: Die Felder werden durchgezählt und über alle Wortpaare verteilt.
func _name_of(cell: Vector2i) -> String:
	var starts: int = config.name_starts.size()
	var ends: int = config.name_ends.size()
	if starts == 0 or ends == 0:
		return "Dorf %d/%d" % [cell.x, cell.y]
	var side: int = 2 * ceili(data.half_extent() / config.cell_size) + 1
	var number: int = (cell.y + side / 2) * side + cell.x + side / 2
	var total: int = starts * ends
	var step: int = 37  # teilerfremd zu «total»: So kommen alle Paare einmal dran, in gemischter Reihenfolge
	while _common_divisor(step, total) > 1:
		step += 2
	var pick: int = posmod(number * step + config.seed, total)
	return config.name_starts[pick % starts] + config.name_ends[pick / starts]


static func _common_divisor(a: int, b: int) -> int:
	while b != 0:
		var rest: int = a % b
		a = b
		b = rest
	return a


static func _pad_of(plan: SettlementPlan) -> TerrainPad:
	var pad := TerrainPad.new()
	pad.name = plan.name
	pad.center = plan.center
	pad.radius = plan.radius
	pad.height = plan.height
	pad.falloff = PAD_FALLOFF
	if plan.kind == SettlementPlan.Kind.VILLAGE:
		pad.paved_radius = PLAZA_RADIUS
		pad.paved_lift = PLAZA_LIFT
	return pad


static func _stable_pad_of(plan: SettlementPlan) -> TerrainPad:
	var pad := TerrainPad.new()
	pad.name = "Stall " + plan.name
	pad.center = plan.stable_place
	pad.radius = STABLE_RADIUS
	pad.height = plan.height
	pad.falloff = STABLE_FALLOFF
	return pad


# Der Pferdestall kommt an den Dorfrand: möglichst nah an der Mitte, aber neben Strassen und Häusern.
func _place_stable(plan: SettlementPlan, roads: Array[TerrainPath]) -> void:
	var best_room: float = -INF
	for ring: float in STABLE_RINGS:
		for step: int in 72:
			var out: Vector2 = Vector2.from_angle(step * TAU / 72.0)
			var place: Vector2 = plan.center + out * (plan.radius + ring)
			var room: float = INF
			for road: TerrainPath in roads:
				for index: int in road.points.size() - 1:
					var closest: Vector2 = Geometry2D.get_closest_point_to_segment(place, road.points[index], road.points[index + 1])
					room = minf(room, closest.distance_to(place) - road.width * 0.5 - STABLE_RADIUS)
			for lot: SettlementPlan.Lot in plan.lots:
				room = minf(room, lot.place.distance_to(place) - config.houses[lot.house].half_size.length() - STABLE_RADIUS)
			if room > best_room:
				best_room = room
				plan.stable_place = place
				plan.stable_yaw = atan2(-out.x, -out.y)
		if best_room >= 0.5:
			return


# Verteilt die Häuser in Ringen um die Mitte, Tür zum Platz, mit Abstand zu Strassen und Nachbarhäusern.
func _lay_out(plan: SettlementPlan) -> void:
	var rng: RandomNumberGenerator = _rng(plan.cell, 2)
	var roads: Array[TerrainPath] = _roads_at(plan)
	for road: TerrainPath in roads:
		var from_center: bool = road.points[0].distance_to(plan.center) < 1.0
		var other: SettlementPlan = _village_at(road.points[road.points.size() - 1] if from_center else road.points[0])
		if other != null:
			plan.neighbours[other.name] = other.center
		var next: Vector2 = road.points[1] if from_center else road.points[road.points.size() - 2]
		plan.entrances.append(plan.center + (next - plan.center).normalized() * plan.radius)
	var is_big: bool = plan.radius > 40.0
	var wanted: int = rng.randi_range(config.village_houses.x, config.village_houses.y) if is_big \
		else rng.randi_range(config.hamlet_houses.x, config.hamlet_houses.y)
	var stock: Array[int] = _house_stock(plan, rng, wanted)
	var first_ring: float = PLAZA_RADIUS + 3.0 if plan.kind == SettlementPlan.Kind.VILLAGE else 7.5
	for ring: int in RING_GAPS.size():
		var turn: float = rng.randf() * TAU
		for step: int in 48:
			var out: Vector2 = Vector2.from_angle(turn + step * TAU / 48.0)
			var back: float = rng.randf_range(0.0, 1.5)
			var tilt: float = rng.randf_range(-0.08, 0.08)
			for index: int in stock.size():  # das erste Haus der Liste, das an diese Stelle passt
				var house: VillageHouse = config.houses[stock[index]]
				var reach: float = first_ring + RING_GAPS[ring] + house.half_size.y + back
				var place: Vector2 = plan.center + out * reach
				if reach + house.half_size.length() > plan.radius + 1.0 or not _is_lot_free(plan, place, house, roads):
					continue
				var lot := SettlementPlan.Lot.new()
				lot.house = stock[index]
				lot.place = place
				# Die Tür (−Z des Modells) schaut zur Mitte: Die Rückseite (+Z) zeigt nach aussen.
				lot.yaw = atan2(out.x, out.y) + tilt
				plan.lots.append(lot)
				stock.remove_at(index)
				break
	_place_stable(plan, roads)


func _house_stock(plan: SettlementPlan, rng: RandomNumberGenerator, wanted: int) -> Array[int]:
	var special: Array[int] = []
	var normal: Array[int] = []
	for index: int in config.houses.size():
		var house: VillageHouse = config.houses[index]
		if house.in_alps if plan.kind == SettlementPlan.Kind.ALP else house.in_valley:
			(special if house.only_once else normal).append(index)
	_shuffle(special, rng)
	_shuffle(normal, rng)
	if plan.kind == SettlementPlan.Kind.HAMLET:
		special.resize(mini(special.size(), 1))
	var result: Array[int] = []
	for index: int in wanted:  # abwechselnd besondere und gewöhnliche Häuser
		if index % 2 == 0 and not special.is_empty():
			result.append(special.pop_front())
		elif not normal.is_empty():
			result.append(normal[index % normal.size()])
	return result


func _is_lot_free(plan: SettlementPlan, place: Vector2, house: VillageHouse, roads: Array[TerrainPath]) -> bool:
	var reach: float = house.half_size.length()
	for road: TerrainPath in roads:
		for index: int in road.points.size() - 1:
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(place, road.points[index], road.points[index + 1])
			if closest.distance_to(place) < road.width * 0.5 + reach + 0.6:
				return false
	for lot: SettlementPlan.Lot in plan.lots:
		if lot.place.distance_to(place) < reach + config.houses[lot.house].half_size.length() + 1.5:
			return false
	return true


# --------------------------------------------------------------------------------------------
# Strassen
# --------------------------------------------------------------------------------------------

func _plan_roads(cell: Vector2i) -> Array:
	var roads: Array[TerrainPath] = []
	var here: SettlementPlan = village_in(cell)
	if here == null:
		return roads
	for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var other: SettlementPlan = village_in(cell + step)
		if other == null:  # Lücke im Raster: schräg weiter, damit kein Dorf abgeschnitten ist
			other = village_in(cell + Vector2i.ONE) if step == Vector2i.RIGHT else village_in(cell + Vector2i(-1, 1))
		if other != null and not _crosses_core(here.center, other.center):
			roads.append(_road("%s–%s" % [here.name, other.name], here.center, other.center, step.x))
	return roads


# Eine Strasse mit Stützpunkten, die seitlich ausweichen, wo es dadurch flacher wird.
func _road(road_name: String, from: Vector2, to: Vector2, number: int) -> TerrainPath:
	var rng: RandomNumberGenerator = _rng(cell_of(from.x, from.y) * 100 + cell_of(to.x, to.y), 10 + number)
	var side: Vector2 = (to - from).normalized().orthogonal()
	var pieces: int = maxi(3, roundi(from.distance_to(to) / ROAD_STEP))
	var points: PackedVector2Array = [from]
	var last_offset: float = 0.0
	var last_height: float = base_height(from.x, from.y)
	for index: int in range(1, pieces):
		var along: float = float(index) / pieces
		var room: float = config.road_wander * sin(along * PI)  # an beiden Enden kein Ausweichen
		var best_cost: float = INF
		var best: Vector2 = from.lerp(to, along)
		for option: int in 5:
			var offset: float = (option - 2) * 0.5 * room + rng.randf_range(-5.0, 5.0)
			var spot: Vector2 = from.lerp(to, along) + side * offset
			var height: float = base_height(spot.x, spot.y)
			var cost: float = absf(height - last_height) + absf(offset - last_offset) * 0.12
			if cost < best_cost:
				best_cost = cost
				best = spot
		last_offset = (best - from.lerp(to, along)).dot(side)
		last_height = base_height(best.x, best.y)
		points.append(best)
	points.append(to)
	var road := TerrainPath.new()
	road.name = road_name
	road.points = _rounded(points)
	road.width = config.road_width
	road.swatch = config.road_swatch
	return road


# Ecken abschneiden, damit die Strasse in Kurven statt in Knicken verläuft. Anfang und Ende bleiben.
static func _rounded(points: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = [points[0]]
	for index: int in range(1, points.size() - 1):
		result.append(points[index].lerp(points[index - 1], 0.25))
		result.append(points[index].lerp(points[index + 1], 0.25))
	result.append(points[points.size() - 1])
	return result


func _crosses_core(from: Vector2, to: Vector2) -> bool:
	var core: float = data.size * 0.5 + 30.0
	for step: int in 9:
		var point: Vector2 = from.lerp(to, step / 8.0)
		if maxf(absf(point.x), absf(point.y)) < core:
			return true
	return false


func _roads_at(plan: SettlementPlan) -> Array[TerrainPath]:
	var result: Array[TerrainPath] = []
	for x: int in range(-1, 2):
		for z: int in range(-1, 2):
			for road: TerrainPath in roads_from(plan.cell + Vector2i(x, z)):
				if road.points[0].distance_to(plan.center) < 1.0 or road.points[road.points.size() - 1].distance_to(plan.center) < 1.0:
					result.append(road)
	for road: TerrainPath in gate_roads():
		if road.points[road.points.size() - 1].distance_to(plan.center) < 1.0:
			result.append(road)
	return result


func _village_at(point: Vector2) -> SettlementPlan:
	var cell: Vector2i = cell_of(point.x, point.y)
	for x: int in range(-1, 2):
		for z: int in range(-1, 2):
			var plan: SettlementPlan = village_in(cell + Vector2i(x, z))
			if plan != null and plan.center.distance_to(point) < 1.0:
				return plan
	return null


func _village_near(point: Vector2) -> SettlementPlan:
	var best: SettlementPlan = null
	var cell: Vector2i = cell_of(point.x, point.y)
	for x: int in range(-2, 3):
		for z: int in range(-2, 3):
			var plan: SettlementPlan = village_in(cell + Vector2i(x, z))
			if plan == null or _crosses_core(point + point.sign() * 40.0, plan.center):
				continue
			if best == null or plan.center.distance_to(point) < best.center.distance_to(point):
				best = plan
	return best


# --------------------------------------------------------------------------------------------
# Seen
# --------------------------------------------------------------------------------------------

func _plan_lake(cell: Vector2i) -> TerrainHill:
	var rng: RandomNumberGenerator = _rng(cell, 3)
	if rng.randf() > config.lake_chance:
		return null
	var radius: float = rng.randf_range(config.lake_radius.x, config.lake_radius.y)
	var best: Vector2 = Vector2.INF
	var best_middle: float = INF
	var best_rim: float = 0.0
	for attempt: int in LAKE_TRIES:
		var spot: Vector2 = (Vector2(cell) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))) * config.cell_size
		if not _is_open_country(spot, radius) or not _is_away_from_people(spot, radius):
			continue
		var low: float = INF
		var high: float = -INF
		for index: int in 24:
			var probe: Vector2 = spot + Vector2.from_angle(index * TAU / 24.0) * radius
			var height: float = base_height(probe.x, probe.y)
			low = minf(low, height)
			high = maxf(high, height)
		if high - low > LAKE_SLOPE or high > data.snow_height - 25.0:
			continue
		var middle: float = base_height(spot.x, spot.y)
		if middle < best_middle:
			best = spot
			best_middle = middle
			best_rim = low
	if best == Vector2.INF:
		return null
	var lake := TerrainHill.new()
	lake.name = "See_%d_%d" % [cell.x, cell.y]
	lake.center = best
	lake.radius = radius
	lake.has_water = true
	# Etwas unter dem tiefsten Punkt des Ufers, sonst liefe er aus. Das Rauschen des Bodens ist eingerechnet.
	lake.water_level = best_rim - 0.7
	lake.height = lake.water_level - best_middle - 4.0
	lake.basin_depth = rng.randf_range(config.lake_basin.x, config.lake_basin.y)
	return lake


func _is_away_from_people(spot: Vector2, radius: float) -> bool:
	for cell: Vector2i in _cells_around(Rect2(spot, Vector2.ZERO), 1):
		var plan: SettlementPlan = village_in(cell)
		if plan != null and plan.center.distance_to(spot) < plan.radius + PAD_FALLOFF + radius:
			return false
		for road: TerrainPath in roads_from(cell):
			if _distance_to_line(road.points, spot) < radius + 12.0:
				return false
	for road: TerrainPath in gate_roads():
		if _distance_to_line(road.points, spot) < radius + 12.0:
			return false
	return true


# --------------------------------------------------------------------------------------------
# Hilfen
# --------------------------------------------------------------------------------------------

func _cells_around(rect: Rect2, margin: int) -> Array[Vector2i]:
	var first: Vector2i = cell_of(rect.position.x, rect.position.y) - Vector2i.ONE * margin
	var last: Vector2i = cell_of(rect.end.x, rect.end.y) + Vector2i.ONE * margin
	var result: Array[Vector2i] = []
	for z: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			result.append(Vector2i(x, z))
	return result


func _rng(cell: Vector2i, topic: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector4i(config.seed, cell.x, cell.y, topic))
	return rng


static func _shuffle(list: Array[int], rng: RandomNumberGenerator) -> void:
	for index: int in range(list.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var kept: int = list[index]
		list[index] = list[other]
		list[other] = kept


static func _touches(rect: Rect2, center: Vector2, reach: float) -> bool:
	return center.clamp(rect.position, rect.end).distance_to(center) <= reach


static func _bounds(points: PackedVector2Array) -> Rect2:
	var result := Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		result = result.expand(point)
	return result


static func _distance_to_line(points: PackedVector2Array, spot: Vector2) -> float:
	var best: float = INF
	for index: int in points.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(spot, points[index], points[index + 1]).distance_to(spot))
	return best
