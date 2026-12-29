# Plant das offene Land rund ums Tannental: Dörfer, Strassen, Bahnlinie und Seen (WildlandData).
#
# Das Land ist in Felder geteilt (cell_size). Pro Feld wird – immer gleich, aus «seed» und Feldnummer – überlegt:
#   1. Dorf: Ob es eines gibt, hängt von der Gegend ab (region_noise). Von mehreren Stellen im Feld gewinnt die flachste. Der Boden wird
#      dort eben gemacht (TerrainPad). Liegen zwei Dörfer zu nahe beieinander, bleibt eines weg.
#   2. Strassen: Zwei Dörfer sind verbunden, wenn kein drittes näher bei beiden liegt (_links_of). So kommt man auf Strassen in jedes Dorf,
#      obwohl niemand das ganze Netz kennen muss. Dazu kommen die Anschlüsse ans Tannental (gates). Strassen weichen Steigungen aus.
#   3. See: an einer tiefen Stelle, weg von Dorf und Strassen.
# Gerechnet wird erst, wenn jemand danach fragt, und nur einmal. Darum hat das Land keinen Rand.
# Mehrere Threads dürfen gleichzeitig fragen.
#
# Stellen: Innen zählt alles ab der Mitte eines Feldes (_step, _offset), damit die Zahlen auch eine Million Kilometer weit draussen klein und
# genau bleiben. Wer von aussen fragt, sagt mit «origin», ab welcher Stelle der Welt seine Flächen und die Antworten zählen (wie
# TerrainSampler.origin). hills_at, base_height und cell_of nehmen Stellen ab der Mitte der Welt; das geht, weil einzelne Zahlen in GDScript
# 64 Bit haben, Vector2 aber nur 32.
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
## So viele Felder weit muss man schauen, um alle Dörfer und Seen zu finden, die an einer Stelle liegen können.
const REACH: int = 2
## So viele Felder weit reicht eine Strasse höchstens, und so weit muss man nach Strassen schauen.
const LINK_REACH: int = 4
const ROAD_REACH: int = LINK_REACH + 1
## Weiter als das sieht niemand Häuser und Strassen (Meter). In der Fernlandschaft dahinter gibt es nur Hügel und Seen.
const SEEN_AROUND: float = 1000.0
## Die Bahnlinie besteht aus Stücken dieser Länge (Damm und zwei Schienen).
const RAIL_PIECE: float = 256.0
const RAIL_WIDTH: float = 5.0
const RAIL_GAUGE: float = 1.5
## So viele Felder rund um jede Figur bleiben im Gedächtnis (eine Strasse oder ein Nachbardorf braucht ihre Umgebung).
const KEEP_REACH: int = 24
## Aufgeräumt wird erst, wenn pro Figur so viele Felder geplant sind. Das sind rund 60 km Reise.
const KEEP_LIMIT: int = 6000
## Namen wiederholen sich erst weit weg: Innerhalb eines Blocks von so vielen Feldern ist jeder einmalig, andere Blöcke haben Vorsilben.
const NAME_BLOCK: int = 13
const NAME_PREFIXES: Array[String] = ["", "Unter", "Hinter", "Alt", "Neu", "Vorder", "Gross", "Klein", "Hoch"]

var config: WildlandData
var data: WorldData
var hill_noise: LandNoise = null
## Seenland, Hochalpen …: wo welche Gegend liegt und was dort gilt.
var regions: LandRegions

# Eine Strasse. Ihre Punkte zählen ab der Mitte des Feldes, in dem sie beginnt.
class Road:
	var cell: Vector2i
	var path: TerrainPath
	var bounds: Rect2

var _ground_noise: LandNoise = null
var _region_noise: LandNoise = null
var _lock: Mutex = Mutex.new()  # derselbe Thread darf ihn mehrmals nehmen
var _sites: Dictionary[Vector2i, SettlementPlan] = {}  # wo ein Dorf Platz hätte, bevor die Nachbarn mitreden
var _villages: Dictionary[Vector2i, SettlementPlan] = {}
var _links: Dictionary[Vector2i, Array] = {}
var _rails: Dictionary[int, Array] = {}
var _laid_out: Dictionary[Vector2i, bool] = {}
var _roads: Dictionary[Vector2i, Array] = {}
var _gate_roads: Array[Road] = []
var _gates_ready: bool = false
var _lakes: Dictionary[Vector2i, TerrainHill] = {}


## key: welches Land (null = das aus den Einstellungen).
func _init(world: WorldData, key: LandKey = null) -> void:
	data = world
	config = world.wildland.for_land(key) if key != null else world.wildland
	hill_noise = LandNoise.from(config.hill_noise)
	_region_noise = LandNoise.from(config.region_noise)
	_ground_noise = LandNoise.from(data.noise)
	regions = LandRegions.new(data, config, _region_noise, key.book if key != null else null)


## Aus diesem Umkreis (Meter) kann etwas mitbestimmen, was man an einer Stelle sieht: Ob eine Strasse vorbeiführt, hängt von den
## Dörfern an ihren beiden Enden ab, und die wieder von ihren Nachbarn.
func influence_reach() -> float:
	return SEEN_AROUND + (ROAD_REACH + LINK_REACH + 2) * config.cell_size


## Die grossen Hügel des offenen Landes: im Tannental 0, dahinter weich ansteigend, entlang der Bahn flach. Wie hoch, sagt die Gegend.
func hills_at(x: float, z: float) -> float:
	var out: float = maxf(absf(x), absf(z)) - data.size * 0.5
	if out <= 0.0 or hill_noise == null:
		return 0.0
	var amount: float = smoothstep(0.0, config.blend_width, out)
	var from_rail: float = absf(z - config.rail_z)
	amount *= smoothstep(config.rail_flat_width, config.rail_flat_width + config.rail_blend_width, from_rail)
	var lift: float = smoothstep(config.rail_flat_width, config.rail_flat_width + config.rail_lift_width, from_rail)
	return regions.hills(x, z, hill_noise.at(x, z), amount, lift)


## Höhe des Landes ohne Dörfer, Strassen und Seen. Danach sucht der Planer gute Plätze.
func base_height(x: float, z: float) -> float:
	var height: float = data.base_height + TerrainSampler.ramp_height(data, x, z) + TerrainSampler.hill_height(data.hills, x, z) + hills_at(x, z)
	return height + _ground_noise.at(x, z) * data.noise_amplitude if _ground_noise != null else height


# Dasselbe an einer Stelle ab der Mitte eines Feldes.
func _base_height_in(cell: Vector2i, spot: Vector2) -> float:
	return base_height(cell.x * config.cell_size + spot.x, cell.y * config.cell_size + spot.y)


func cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(roundi(x / config.cell_size), roundi(z / config.cell_size))


## Vergisst das Land, das von allen Figuren weit weg ist. Kommt jemand zurück, entsteht es genau gleich noch einmal.
## Rechnet gerade ein anderer Thread, passiert nichts – der Nächste, der fragt, räumt auf.
func forget_far(places: Array[WorldPosition]) -> void:
	if planned_cells() <= KEEP_LIMIT * maxi(places.size(), 1) or not _lock.try_lock():
		return
	var centers: Array[Vector2i] = []
	for place: WorldPosition in places:
		centers.append(cell_of(place.x, place.z))
	for memory: Dictionary in [_sites, _villages, _links, _laid_out, _roads, _lakes]:
		for cell: Vector2i in memory.keys():
			if not centers.any(func(center: Vector2i) -> bool: return maxi(absi(cell.x - center.x), absi(cell.y - center.y)) <= KEEP_REACH):
				memory.erase(cell)
	_rails.clear()
	_lock.unlock()


## So viele Felder sind geplant und im Gedächtnis.
func planned_cells() -> int:
	return _sites.size()


# So weit liegt die Mitte des Feldes vom Nullpunkt «origin» weg.
func _offset(cell: Vector2i, origin: Vector2) -> Vector2:
	return Vector2(cell.x * config.cell_size - origin.x, cell.y * config.cell_size - origin.y)


# Von der Mitte des einen Feldes zur Mitte des anderen.
func _step(from: Vector2i, to: Vector2i) -> Vector2:
	return Vector2(to - from) * config.cell_size


# Ungefähre Stelle in der Welt. Nur für Vergleiche mit dem Tannental: Weit draussen ist sie ungenau, aber dort geht es klar aus.
func _in_world(cell: Vector2i, spot: Vector2) -> Vector2:
	return _offset(cell, Vector2.ZERO) + spot


## Das Dorf in diesem Feld, ohne Häuser und Nachbarn (null = keines).
func village_in(cell: Vector2i, origin: Vector2 = Vector2.ZERO) -> SettlementPlan:
	var plan: SettlementPlan = _village(cell)
	return plan.moved(_offset(cell, origin)) if plan != null else null


func _village(cell: Vector2i) -> SettlementPlan:
	_lock.lock()
	if not _villages.has(cell):
		_villages[cell] = _site_in(cell) if _may_stay(cell) else null
	var plan: SettlementPlan = _villages[cell]
	_lock.unlock()
	return plan


func _site_in(cell: Vector2i) -> SettlementPlan:
	if not _sites.has(cell):
		_sites[cell] = _plan_village(cell)
	return _sites[cell]


# Hat das Dorf genug Abstand? Bei zweien, die sich zu nahe kommen, bleibt das mit dem höheren Rang.
func _may_stay(cell: Vector2i) -> bool:
	var plan: SettlementPlan = _site_in(cell)
	if plan == null:
		return false
	for x: int in range(-1, 2):
		for z: int in range(-1, 2):
			var other: SettlementPlan = _site_in(cell + Vector2i(x, z)) if x != 0 or z != 0 else null
			if other != null and other.rank > plan.rank and (other.center + _step(cell, other.cell)).distance_to(plan.center) < config.village_distance:
				return false
	return true


## Das fertig geplante Dorf in diesem Feld: mit Bauplätzen, Nachbarn und Dorfeingängen.
func settlement_in(cell: Vector2i, origin: Vector2 = Vector2.ZERO) -> SettlementPlan:
	var plan: SettlementPlan = _settlement(cell)
	return plan.moved(_offset(cell, origin)) if plan != null else null


func _settlement(cell: Vector2i) -> SettlementPlan:
	_lock.lock()
	var plan: SettlementPlan = _village(cell)
	if plan != null and not _laid_out.has(cell):
		_laid_out[cell] = true
		_lay_out(plan)
	_lock.unlock()
	return plan


## Alle Dörfer, deren Mitte in dieser Fläche liegt.
func settlements_in(rect: Rect2, origin: Vector2 = Vector2.ZERO) -> Array[SettlementPlan]:
	var result: Array[SettlementPlan] = []
	for cell: Vector2i in _cells_around(rect, origin, 1):
		var plan: SettlementPlan = _village(cell)
		if plan != null and rect.has_point(plan.center + _offset(cell, origin)):
			result.append(settlement_in(cell, origin))
	return result


## Dorf zu einem Schlüssel wie «dorf_3_-2» (null = gibt es nicht).
func settlement_by_id(id: String, origin: Vector2 = Vector2.ZERO) -> SettlementPlan:
	var cell: Vector2i = SettlementPlan.cell_of(id)
	return settlement_in(cell, origin) if cell != SettlementPlan.NO_CELL else null


# Strassen, die in diesem Feld beginnen. Die anderen Strassen eines Dorfes beginnen bei seinen Nachbarn.
func _roads_from(cell: Vector2i) -> Array:
	_lock.lock()
	if not _roads.has(cell):
		_roads[cell] = _plan_roads(cell)
	var roads: Array = _roads[cell]
	_lock.unlock()
	return roads


# Strassen von den Toren des Tannentals zum nächsten Dorf.
func _roads_from_gates() -> Array[Road]:
	_lock.lock()
	if not _gates_ready:
		_gates_ready = true
		for index: int in config.gates.size():
			var gate: Vector2 = config.gates[index]
			var goal: SettlementPlan = _village_near(gate)
			if goal != null:
				var cell: Vector2i = cell_of(gate.x, gate.y)
				_gate_roads.append(_road("Strasse nach %s" % goal.name, cell, gate - _offset(cell, Vector2.ZERO), goal, index + 1000))
	_lock.unlock()
	return _gate_roads


## Die Strassen vom Tannental ins offene Land, gemessen ab der Mitte der Welt.
func gate_roads() -> Array[TerrainPath]:
	var result: Array[TerrainPath] = []
	for road: Road in _roads_from_gates():
		result.append(_moved_path(road.path, _offset(road.cell, Vector2.ZERO), {}))
	return result


func _lake(cell: Vector2i) -> TerrainHill:
	_lock.lock()
	if not _lakes.has(cell):
		_lakes[cell] = _plan_lake(cell)
	var lake: TerrainHill = _lakes[cell]
	_lock.unlock()
	return lake


## Alles, was die Fläche berührt: {"pads": …, "paths": …, "lakes": …}, gemessen ab «origin».
## moved: Speicher des Fragenden (einer pro Nullpunkt). So bekommt er für dieselbe Strasse immer dasselbe Objekt.
func features_in(rect: Rect2, origin: Vector2 = Vector2.ZERO, moved: Dictionary[Resource, Resource] = {}) -> Dictionary:
	var pads: Array[TerrainPad] = []
	var paths: Array[TerrainPath] = []
	var lakes: Array[TerrainHill] = []
	_lock.lock()
	for cell: Vector2i in _cells_around(rect, origin, REACH):
		var by: Vector2 = _offset(cell, origin)
		var plan: SettlementPlan = _village(cell)
		if plan != null and _touches(rect, plan.center + by, plan.radius + PAD_FALLOFF):
			pads.append(_pad_of(plan, by))
			pads.append(_stable_pad_of(_settlement(cell), by))
		var lake: TerrainHill = _lake(cell)
		if lake != null and _touches(rect, lake.center + by, lake.radius):
			if not moved.has(lake):
				moved[lake] = lake.duplicate()
				(moved[lake] as TerrainHill).center = lake.center + by
			lakes.append(moved[lake])
	for road: Road in _roads_near(rect, origin):
		var by: Vector2 = _offset(road.cell, origin)
		if Rect2(road.bounds.position + by, road.bounds.size).intersects(rect):
			paths.append(_moved_path(road.path, by, moved))
	for piece: int in _rail_pieces_in(rect, origin):
		for rail: TerrainPath in _rails_of(piece):
			paths.append(_moved_path(rail, Vector2(piece * RAIL_PIECE - origin.x, -origin.y), moved))
	_lock.unlock()
	return {"pads": pads, "paths": paths, "lakes": lakes}


static func _moved_path(path: TerrainPath, by: Vector2, moved: Dictionary[Resource, Resource]) -> TerrainPath:
	if not moved.has(path):
		var copy: TerrainPath = path.duplicate()
		copy.points = Transform2D(0.0, by) * path.points
		moved[path] = copy
	return moved[path]


# Alle Strassen, die in diese Fläche hineinreichen könnten.
func _roads_near(rect: Rect2, origin: Vector2) -> Array[Road]:
	var result: Array[Road] = []
	for cell: Vector2i in _cells_around(rect, origin, ROAD_REACH):
		result.append_array(_roads_from(cell))
	result.append_array(_roads_from_gates())
	return result


# Die Bahnlinie ausserhalb des Tannentals (dort liegt sie in WorldData), in Stücken: Welche berühren diese Fläche?
func _rail_pieces_in(rect: Rect2, origin: Vector2) -> Array[int]:
	var result: Array[int] = []
	if rect.position.y + origin.y > config.rail_z + RAIL_WIDTH or rect.end.y + origin.y < config.rail_z - RAIL_WIDTH:
		return result
	for piece: int in range(floori((rect.position.x + origin.x) / RAIL_PIECE), floori((rect.end.x + origin.x) / RAIL_PIECE) + 1):
		if absf((piece + 0.5) * RAIL_PIECE) >= data.size * 0.5:
			result.append(piece)
	return result


# Damm und zwei Schienen, gemessen ab dem Anfang des Stücks.
func _rails_of(piece: int) -> Array:
	if not _rails.has(piece):
		_rails[piece] = [_rail(piece, 0.0, RAIL_WIDTH, config.road_swatch, 0.1),
			_rail(piece, -RAIL_GAUGE * 0.5, 0.12, &"eisen", 0.2), _rail(piece, RAIL_GAUGE * 0.5, 0.12, &"eisen", 0.2)]
	return _rails[piece]


func _rail(piece: int, offset: float, width: float, swatch: StringName, lift: float) -> TerrainPath:
	var path := TerrainPath.new()
	path.name = "Bahn %d" % piece
	path.points = [Vector2(0.0, config.rail_z + offset), Vector2(RAIL_PIECE, config.rail_z + offset)]
	path.width = width
	path.swatch = swatch
	path.lift = lift
	path.flattens_ground = width > 1.0
	return path


# --------------------------------------------------------------------------------------------
# Dörfer
# --------------------------------------------------------------------------------------------

func _plan_village(cell: Vector2i) -> SettlementPlan:
	var rng: RandomNumberGenerator = _rng(cell, 1)
	if rng.randf() > _chance_at(cell):
		return null
	var is_big: bool = rng.randf() < config.plaza_share
	var radius: float = 47.0 if is_big else 34.0
	var best: Vector2 = Vector2.INF
	var best_range: float = 15.0  # steiler als so viele Meter Unterschied: kein Dorf
	var best_height: float = 0.0
	for attempt: int in SITE_TRIES:
		var spot: Vector2 = Vector2(rng.randf_range(-config.village_jitter, config.village_jitter),
			rng.randf_range(-config.village_jitter, config.village_jitter)) * config.cell_size
		if not _is_open_country(cell, spot, radius):
			continue
		var low: float = INF
		var high: float = -INF
		var sum: float = 0.0
		for index: int in 9:
			var probe: Vector2 = spot if index == 8 else spot + Vector2.from_angle(index * TAU / 8.0) * radius
			var height: float = _base_height_in(cell, probe)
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
	plan.rank = rng.randf()
	return plan


# So wahrscheinlich ist ein Dorf in dieser Gegend: von einsam bis dicht besiedelt.
func _chance_at(cell: Vector2i) -> float:
	var region: LandRegion = _region_of(cell)
	var most: float = region.village_chance if region != null else config.village_chance
	var least: float = region.lonely_chance if region != null else config.lonely_chance
	if _region_noise == null:
		return most
	return lerpf(least, most, smoothstep(-0.3, 0.3, _region_noise.at(cell.x * config.cell_size, cell.y * config.cell_size)))


# In welcher Gegend liegt dieses Feld? null = rund ums Tannental.
func _region_of(cell: Vector2i) -> LandRegion:
	return regions.region_at(cell.x * config.cell_size, cell.y * config.cell_size)


# Weit genug vom Tannental und von der Bahn.
func _is_open_country(cell: Vector2i, spot: Vector2, radius: float) -> bool:
	var place: Vector2 = _in_world(cell, spot)
	return maxf(absf(place.x), absf(place.y)) > data.size * 0.5 + config.core_distance + radius * 0.5 \
		and absf(place.y - config.rail_z) > radius + 30.0


# Namen kommen im weiten Umkreis nur einmal vor: Die Felder eines Blocks werden durchgezählt und über alle Wortpaare verteilt, die
# Blöcke ringsum haben je eine eigene Vorsilbe («Hinternusswil»).
func _name_of(cell: Vector2i) -> String:
	if config.name_starts.is_empty() or config.name_ends.is_empty():
		return "Dorf %d/%d" % [cell.x, cell.y]
	var counted: Vector2i = cell + Vector2i.ONE * (NAME_BLOCK / 2)
	var inside := Vector2i(posmod(counted.x, NAME_BLOCK), posmod(counted.y, NAME_BLOCK))
	var block: Vector2i = (counted - inside) / NAME_BLOCK
	var number: int = inside.y * NAME_BLOCK + inside.x
	var is_far: bool = (maxi(absi(block.x), absi(block.y)) - 0.5) * NAME_BLOCK * config.cell_size > config.regions_from
	var first: PackedStringArray = config.name_starts + config.far_name_starts if is_far else config.name_starts
	var second: PackedStringArray = config.name_ends + config.far_name_ends if is_far else config.name_ends
	var starts: int = first.size()
	var ends: int = second.size()
	var total: int = starts * ends
	var step: int = 37  # teilerfremd zu «total»: So kommen alle Paare einmal dran, in gemischter Reihenfolge
	while _common_divisor(step, total) > 1:
		step += 2
	var shift: int = hash(block) if block != Vector2i.ZERO else 0
	var pick: int = posmod(number * step + config.seed + shift, total)
	var name: String = first[pick % starts] + second[pick / starts]
	var prefix: String = NAME_PREFIXES[posmod(block.y, 3) * 3 + posmod(block.x, 3)]
	return prefix + name.to_lower() if not prefix.is_empty() else name


static func _common_divisor(a: int, b: int) -> int:
	while b != 0:
		var rest: int = a % b
		a = b
		b = rest
	return a


static func _pad_of(plan: SettlementPlan, by: Vector2) -> TerrainPad:
	var pad := TerrainPad.new()
	pad.name = plan.name
	pad.center = plan.center + by
	pad.radius = plan.radius
	pad.height = plan.height
	pad.falloff = PAD_FALLOFF
	if plan.kind == SettlementPlan.Kind.VILLAGE:
		pad.paved_radius = PLAZA_RADIUS
		pad.paved_lift = PLAZA_LIFT
	return pad


static func _stable_pad_of(plan: SettlementPlan, by: Vector2) -> TerrainPad:
	var pad := TerrainPad.new()
	pad.name = "Stall " + plan.name
	pad.center = plan.stable_place + by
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
	var roads: Array[TerrainPath] = []
	for road: Road in _roads_near(Rect2(plan.center, Vector2.ZERO), _offset(plan.cell, Vector2.ZERO)):
		var points: PackedVector2Array = Transform2D(0.0, _step(plan.cell, road.cell)) * road.path.points
		var is_start: bool = points[0].distance_to(plan.center) < 1.0
		if not is_start and points[points.size() - 1].distance_to(plan.center) >= 1.0:
			continue
		var path: TerrainPath = road.path.duplicate()
		path.points = points
		roads.append(path)
		var other: SettlementPlan = _village_at(plan.cell, points[points.size() - 1] if is_start else points[0])
		if other != null:
			plan.neighbours[other.name] = other.center + _step(plan.cell, other.cell)
		var next: Vector2 = points[1] if is_start else points[points.size() - 2]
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
	var roads: Array[Road] = []
	var here: SettlementPlan = _village(cell)
	if here == null:
		return roads
	if config.grid_roads:
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var other: SettlementPlan = _grid_neighbour(cell, step)
			if other != null:
				roads.append(_road("%s–%s" % [here.name, other.name], cell, here.center, other, step.x))
	for other: SettlementPlan in _links_of(cell):
		if (cell.y < other.cell.y or (cell.y == other.cell.y and cell.x < other.cell.x)) \
				and not (config.grid_roads and _is_grid_linked(cell, other.cell)):  # jede Strasse nur einmal
			roads.append(_road("%s–%s" % [here.name, other.name], cell, here.center, other, 20))
	return roads


# Mit wem ist das Dorf in diesem Feld direkt verbunden? Mit jedem anderen, zu dem kein drittes Dorf näher liegt als die beiden
# zueinander («relative Nachbarschaft»). Dieses Netz enthält immer den kürzesten Baum über alle Dörfer, hängt also zusammen, und
# seine Strassen kreuzen sich nicht. Strassen quer durchs Tannental gibt es nicht; dort verbinden die Tore (gates).
func _links_of(cell: Vector2i) -> Array:
	if _links.has(cell):
		return _links[cell]
	var here: SettlementPlan = _village(cell)
	var others: Array[SettlementPlan] = []
	var places: Dictionary[SettlementPlan, Vector2] = {here: here.center}  # alle ab der Mitte dieses Feldes
	for x: int in range(-LINK_REACH, LINK_REACH + 1):
		for z: int in range(-LINK_REACH, LINK_REACH + 1):
			var other: SettlementPlan = _village(cell + Vector2i(x, z)) if x != 0 or z != 0 else null
			if other != null and not _is_core_between(here, other):
				others.append(other)
				places[other] = other.center + _step(cell, other.cell)
	others.sort_custom(func(a: SettlementPlan, b: SettlementPlan) -> bool:
		return places[a].distance_squared_to(here.center) < places[b].distance_squared_to(here.center))
	var result: Array[SettlementPlan] = []
	for index: int in others.size():
		var other: SettlementPlan = others[index]
		var far: float = places[other].distance_squared_to(here.center)
		var is_direct: bool = true
		for nearer: int in index:
			if places[others[nearer]].distance_squared_to(places[other]) < far and not _is_core_between(others[nearer], other):
				is_direct = false
				break
		if is_direct:
			result.append(other)
	_links[cell] = result
	return result


# Alte Spielstände (WildlandData.grid_roads): die Strasse nach Osten oder Süden, bei einer Lücke im Raster schräg weiter.
func _grid_neighbour(cell: Vector2i, step: Vector2i) -> SettlementPlan:
	var here: SettlementPlan = _village(cell)
	var other: SettlementPlan = _village(cell + step)
	if other == null:
		other = _village(cell + Vector2i.ONE) if step == Vector2i.RIGHT else _village(cell + Vector2i(-1, 1))
	return other if here != null and other != null and not _is_core_between(here, other) else null


# Kommt man auf den Strassen des Rasters schon von a nach b? Gesucht wird nur in der Umgebung.
func _is_grid_linked(a: Vector2i, b: Vector2i) -> bool:
	var open: Array[Vector2i] = [a]
	var seen: Dictionary[Vector2i, bool] = {a: true}
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		if cell == b:
			return true
		for x: int in range(-1, 2):
			for z: int in range(-1, 2):
				var next: Vector2i = cell + Vector2i(x, z)
				if seen.has(next) or maxi(absi(next.x - a.x), absi(next.y - a.y)) > LINK_REACH:
					continue
				for pair: Array in [[cell, next], [next, cell]]:
					for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
						var goal: SettlementPlan = _grid_neighbour(pair[0], step)
						if goal != null and goal.cell == pair[1] and not seen.has(next):
							seen[next] = true
							open.append(next)
	return false


# Eine Strasse mit Stützpunkten, die seitlich ausweichen, wo es dadurch flacher wird. from: Anfang, ab der Mitte des Feldes «cell».
func _road(road_name: String, cell: Vector2i, from: Vector2, goal: SettlementPlan, number: int) -> Road:
	var to: Vector2 = goal.center + _step(cell, goal.cell)
	var rng: RandomNumberGenerator = _rng(cell * 100 + goal.cell, 10 + number)
	var side: Vector2 = (to - from).normalized().orthogonal()
	var pieces: int = maxi(3, roundi(from.distance_to(to) / ROAD_STEP))
	var points: PackedVector2Array = [from]
	var last_offset: float = 0.0
	var last_height: float = _base_height_in(cell, from)
	for index: int in range(1, pieces):
		var along: float = float(index) / pieces
		var room: float = config.road_wander * sin(along * PI)  # an beiden Enden kein Ausweichen
		var best_cost: float = INF
		var best: Vector2 = from.lerp(to, along)
		for option: int in 5:
			var offset: float = (option - 2) * 0.5 * room + rng.randf_range(-5.0, 5.0)
			var spot: Vector2 = from.lerp(to, along) + side * offset
			var height: float = _base_height_in(cell, spot)
			var cost: float = absf(height - last_height) + absf(offset - last_offset) * 0.12
			if cost < best_cost:
				best_cost = cost
				best = spot
		last_offset = (best - from.lerp(to, along)).dot(side)
		last_height = _base_height_in(cell, best)
		points.append(best)
	points.append(to)
	var path := TerrainPath.new()
	path.name = road_name
	path.points = _rounded(points)
	path.width = config.road_width
	path.swatch = config.road_swatch
	var road := Road.new()
	road.cell = cell
	road.path = path
	road.bounds = _bounds(path.points).grow(path.width)
	return road


# Ecken abschneiden, damit die Strasse in Kurven statt in Knicken verläuft. Anfang und Ende bleiben.
static func _rounded(points: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = [points[0]]
	for index: int in range(1, points.size() - 1):
		result.append(points[index].lerp(points[index - 1], 0.25))
		result.append(points[index].lerp(points[index + 1], 0.25))
	result.append(points[points.size() - 1])
	return result


func _is_core_between(a: SettlementPlan, b: SettlementPlan) -> bool:
	return _crosses_core(_in_world(a.cell, a.center), _in_world(b.cell, b.center))


# from, to: ab der Mitte der Welt
func _crosses_core(from: Vector2, to: Vector2) -> bool:
	var core: float = data.size * 0.5 + 30.0
	if minf(from.x, to.x) > core or maxf(from.x, to.x) < -core or minf(from.y, to.y) > core or maxf(from.y, to.y) < -core:
		return false  # beide auf derselben Seite
	for step: int in 9:
		var point: Vector2 = from.lerp(to, step / 8.0)
		if maxf(absf(point.x), absf(point.y)) < core:
			return true
	return false


# Das Dorf, dessen Mitte genau hier liegt. point: ab der Mitte des Feldes «cell».
func _village_at(cell: Vector2i, point: Vector2) -> SettlementPlan:
	var there: Vector2i = cell + cell_of(point.x, point.y)
	for x: int in range(-1, 2):
		for z: int in range(-1, 2):
			var plan: SettlementPlan = _village(there + Vector2i(x, z))
			if plan != null and (plan.center + _step(cell, plan.cell)).distance_to(point) < 1.0:
				return plan
	return null


# Das nächste Dorf bei einem Tor des Tannentals (point: ab der Mitte der Welt).
func _village_near(point: Vector2) -> SettlementPlan:
	var best: SettlementPlan = null
	var nearest: float = INF
	var cell: Vector2i = cell_of(point.x, point.y)
	for x: int in range(-LINK_REACH, LINK_REACH + 1):
		for z: int in range(-LINK_REACH, LINK_REACH + 1):
			var plan: SettlementPlan = _village(cell + Vector2i(x, z))
			if plan == null or _crosses_core(point + point.sign() * 40.0, _in_world(plan.cell, plan.center)):
				continue
			var away: float = _in_world(plan.cell, plan.center).distance_to(point)
			if away < nearest:
				best = plan
				nearest = away
	return best


# --------------------------------------------------------------------------------------------
# Seen
# --------------------------------------------------------------------------------------------

func _plan_lake(cell: Vector2i) -> TerrainHill:
	var rng: RandomNumberGenerator = _rng(cell, 3)
	var region: LandRegion = _region_of(cell)
	if rng.randf() > (region.lake_chance if region != null else config.lake_chance):
		return null
	var sizes: Vector2 = region.lake_radius if region != null else config.lake_radius
	var radius: float = rng.randf_range(sizes.x, sizes.y)
	var best: Vector2 = Vector2.INF
	var best_middle: float = INF
	var best_rim: float = 0.0
	for attempt: int in LAKE_TRIES:
		var spot: Vector2 = Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)) * config.cell_size
		if not _is_open_country(cell, spot, radius) or not _is_away_from_people(cell, spot, radius):
			continue
		var low: float = INF
		var high: float = -INF
		for index: int in 24:
			var probe: Vector2 = spot + Vector2.from_angle(index * TAU / 24.0) * radius
			var height: float = _base_height_in(cell, probe)
			low = minf(low, height)
			high = maxf(high, height)
		if high - low > LAKE_SLOPE or high > data.snow_height - 25.0:
			continue
		var middle: float = _base_height_in(cell, spot)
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


func _is_away_from_people(cell: Vector2i, spot: Vector2, radius: float) -> bool:
	for x: int in range(-1, 2):
		for z: int in range(-1, 2):
			var plan: SettlementPlan = _village(cell + Vector2i(x, z))
			if plan != null and (plan.center + _step(cell, plan.cell)).distance_to(spot) < plan.radius + PAD_FALLOFF + radius:
				return false
	for road: Road in _roads_near(Rect2(spot, Vector2.ZERO), _offset(cell, Vector2.ZERO)):
		var here: Vector2 = spot - _step(cell, road.cell)
		if road.bounds.grow(radius + 12.0).has_point(here) and _distance_to_line(road.path.points, here) < radius + 12.0:
			return false
	return true


# --------------------------------------------------------------------------------------------
# Hilfen
# --------------------------------------------------------------------------------------------

func _cells_around(rect: Rect2, origin: Vector2, margin: int) -> Array[Vector2i]:
	var first: Vector2i = cell_of(rect.position.x + origin.x, rect.position.y + origin.y) - Vector2i.ONE * margin
	var last: Vector2i = cell_of(rect.end.x + origin.x, rect.end.y + origin.y) + Vector2i.ONE * margin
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
