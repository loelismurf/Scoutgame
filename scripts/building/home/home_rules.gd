# Regeln «Wo darf ein Grundstück hin?» und «Passt dieses Bauteil?». Server und Vorschau fragen hier – beide prüfen also
# genau dasselbe. Alle Prüfungen geben "" zurück, wenn es geht, sonst den Grund auf Deutsch.
class_name HomeRules
extends RefCounted

## Schrittweite beim Abtasten des Bodens (Meter).
const PROBE_STEP: float = 4.0
## So heisst der Weg vom Gartentor zur Strasse (TerrainPath.name). Daran erkennt man ihn unter den anderen Wegen.
const GARDEN_PATH: String = "Gartenweg"
## Strassenpunkte, zu denen ein Weg versucht wird, liegen so dicht.
const ROAD_PROBE: float = 3.0
## So hoch ist der Quader (um die Mitte des Bodens), in dem nach Häusern, Zäunen und Tafeln gesucht wird.
const THING_HEIGHT: float = 12.0
const MAX_HITS: int = 256


# Ergebnis der Prüfung eines Platzes.
class Site:
	var problem: String = ""
	## Dorf in der Nähe (null = keines).
	var village: SettlementPlan = null
	var height: float = 0.0
	## Weg zur nächsten Strasse (leer = keine in der Nähe).
	var path: PackedVector2Array = []


# Ein Grundstück in der Nachbarschaft: Fläche und Weg.
class Neighbour:
	var rect: Rect2
	var path: PackedVector2Array

	func _init(area: Rect2, way: PackedVector2Array) -> void:
		rect = area
		path = way


# --------------------------------------------------------------------------------------------
# Grundstück
# --------------------------------------------------------------------------------------------

## Prüft einen Platz für ein Grundstück. Gebaut wird im ganzen Land, wo das Gelände passt (E-097).
## moving: dieses Grundstück zieht um (sein alter Platz zählt nicht als belegt).
static func check_site(tree: SceneTree, data: HomePlotData, placement: Transform3D, moving: HomePlot = null) -> Site:
	var site := Site.new()
	var world: GameWorld = tree.get_first_node_in_group(GameWorld.GROUP) as GameWorld
	if world == null or world.streamer.sampler == null or StoryInstances.is_instance_position(placement.origin):
		site.problem = "Hier kann man nicht bauen."
		return site
	var sampler: TerrainSampler = world.streamer.sampler
	var rect: Rect2 = site_rect(data, placement)
	site.height = placement.origin.y
	site.village = _village_near(sampler, rect.get_center(), GameData.home_config.village_reach)
	var others: Array[Neighbour] = []
	for plot: HomePlot in tree.get_nodes_in_group(HomePlot.GROUP):
		if plot != moving:
			others.append(Neighbour.new(plot.rect(), _path_of(plot)))
	site.problem = _check_ground(sampler, site, rect, others, _path_of(moving) if moving != null else PackedVector2Array())
	if site.problem.is_empty():
		site.problem = _check_people(tree, rect)
	if site.problem.is_empty():
		site.problem = _check_obstacles(tree, rect, site, moving)
	if site.problem.is_empty():
		site.path = _find_path(sampler, rect, -placement.basis.z, others,
			func(line: PackedVector2Array) -> bool: return _is_line_open(tree, sampler, line, moving))
	return site


static func site_rect(data: HomePlotData, placement: Transform3D) -> Rect2:
	var half: float = data.side() * 0.5
	return Rect2(placement.origin.x - half, placement.origin.z - half, half * 2.0, half * 2.0)


## Der Teil der Prüfung, der nur Gelände und Dorfplan braucht (geht auch, wenn die Gegend nicht geladen ist).
static func check_land(sampler: TerrainSampler, data: HomePlotData, placement: Transform3D, site: Site, others: Array[Neighbour]) -> void:
	var rect: Rect2 = site_rect(data, placement)
	site.problem = _check_ground(sampler, site, rect, others, PackedVector2Array())
	if site.problem.is_empty():
		site.path = _find_path(sampler, rect, -placement.basis.z, others)


static func make_path(points: PackedVector2Array) -> TerrainPath:
	var path := TerrainPath.new()
	path.name = GARDEN_PATH
	path.points = points
	path.width = GameData.home_config.path_width
	path.swatch = GameData.home_config.path_swatch
	return path


## Rastet die Mitte eines Grundstücks auf dem Bodenraster ein.
static func snap_site(data: HomePlotData, point: Vector3, turn: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn * PI * 0.5), snap_place(data, WorldPosition.of(point)).scene())


## Dasselbe für eine Stelle der Welt. Das Raster zählt ab der Mitte des Tannentals, damit alle Rechner auf denselben Punkt kommen.
static func snap_place(data: HomePlotData, place: WorldPosition) -> WorldPosition:
	var offset: float = fposmod(data.side() * 0.5, HomeGrid.CELL)
	return WorldPosition.new(snappedf(place.x - offset, HomeGrid.CELL) + offset, place.y, snappedf(place.z - offset, HomeGrid.CELL) + offset)


# Das Dorf, zu dem ein Platz gehört (null = er liegt für sich allein). Nur für Namen in Meldungen und Chronik.
static func _village_near(sampler: TerrainSampler, middle: Vector2, reach: float) -> SettlementPlan:
	var best: SettlementPlan = null
	for plan: SettlementPlan in sampler.settlements_in(Rect2(middle, Vector2.ZERO).grow(reach + 60.0)):
		var distance: float = plan.center.distance_to(middle)
		if distance < plan.radius + reach and (best == null or distance < best.center.distance_to(middle)):
			best = plan
	return best


static func _check_ground(sampler: TerrainSampler, site: Site, rect: Rect2, others: Array[Neighbour], own_path: PackedVector2Array) -> String:
	var config: HomeConfig = GameData.home_config
	for other: Neighbour in others:
		if other.rect.grow(config.plot_gap).intersects(rect):
			return "Zu nah am Nachbargrundstück."
		if _line_distance(other.path, rect) < config.path_width * 0.5 + config.road_gap:
			return "Hier geht der Weg der Nachbarn durch."
	var problem: String = _check_villages(sampler, rect)
	if not problem.is_empty():
		return problem
	for path: TerrainPath in sampler.paths_in(rect.grow(12.0)):
		if path.name == GARDEN_PATH and _is_same_line(path.points, own_path):
			continue
		if _line_distance(path.points, rect) < path.width * 0.5 + config.road_gap:
			return "Zu nah am Bach." if path.is_water else "Zu nah am Weg."
	for spot: Vector3 in sampler.free_spots():  # die Böschung darf Figuren und Tafeln nicht den Boden wegziehen
		var point := Vector2(spot.x, spot.y)
		if point.clamp(rect.position, rect.end).distance_to(point) < maxf(spot.z, config.falloff):
			return "Hier braucht es Platz für die Leute."
	var low: float = INF
	var high: float = -INF
	var sum: float = 0.0
	var count: int = 0
	var steps: int = ceili(rect.size.x / PROBE_STEP)
	for column: int in steps + 1:
		for row: int in steps + 1:
			var x: float = rect.position.x + rect.size.x * column / steps
			var z: float = rect.position.y + rect.size.y * row / steps
			var height: float = sampler.height_at(x, z)
			if sampler.is_under_lake(x, z, height, 0.6):
				return "Hier ist es zu nass."
			if sampler.gorge_clearance(x, z) < config.falloff:
				return "Zu nah an der Schlucht."
			if sampler.is_paved(x, z):
				return "Auf dem Platz baut man nicht."
			if sampler.is_reserved(x, z):
				return "Dieser Platz gehört schon anderen Pfadis."
			low = minf(low, height)
			high = maxf(high, height)
			sum += height
			count += 1
	if high - low > config.max_height_difference:
		return "Hier ist es zu steil."
	site.height = snappedf(sum / count, 0.05)
	return ""


# Dörfer im offenen Land behalten ihre Mitte, ihre Häuser (auch die geplanten) und die Wege dazwischen.
static func _check_villages(sampler: TerrainSampler, rect: Rect2) -> String:
	var config: HomeConfig = GameData.home_config
	for plan: SettlementPlan in sampler.settlements_in(rect.grow(80.0)):
		if plan.center.clamp(rect.position, rect.end).distance_to(plan.center) < config.center_gap:
			return "Zu nah an der Dorfmitte."
		if plan.stable_place.clamp(rect.position, rect.end).distance_to(plan.stable_place) < WildPlanner.STABLE_RADIUS + config.house_gap:
			return "Zu nah am Pferdestall."
		for lot: SettlementPlan.Lot in plan.lots:
			if rect.grow(config.house_gap).intersects(_house_bounds(lot, sampler.planner.config.houses[lot.house])):
				return "Zu nah an einem Haus im Dorf."
			if _line_distance([lot.place, plan.center], rect) < 0.1:
				return "Das versperrt dem Dorf den Weg zur Mitte."
	return ""


# Plätze der Abteilungen, Orte laufender Geschichten und die Laufwege der Figuren bleiben frei.
static func _check_people(tree: SceneTree, rect: Rect2) -> String:
	var config: HomeConfig = GameData.home_config
	for zone: BuildZone in tree.get_nodes_in_group(BuildZone.GROUP):
		var half: float = maxf(zone.size.x, zone.size.z) * 0.5
		if Rect2(zone.global_position.x - half, zone.global_position.z - half, half * 2.0, half * 2.0).grow(config.falloff).intersects(rect):
			return "Zu nah am Platz einer Abteilung."
	for sites: Node in tree.get_nodes_in_group(StorySites.GROUP):
		for story_site: Node in sites.get_children():
			if story_site is Node3D and not story_site.is_queued_for_deletion() \
					and rect.grow(StorySites.PLOT_GAP).has_point(Vector2((story_site as Node3D).global_position.x, (story_site as Node3D).global_position.z)):
				return "Hier wartet noch eine Aufgabe."
	for npc: Node in tree.get_nodes_in_group(Npc.GROUP):
		if npc is Npc:
			for route: PackedVector2Array in (npc as Npc).daily_routes():
				if _line_distance(route, rect) < config.road_gap:
					return "Hier gehen die Leute durch."
	return ""


static func _path_of(plot: HomePlot) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for point: Array in plot.get_project().get("path", []):
		points.append(WorldPosition.flat_from_list(point))
	return points


# Derselbe Weg, auch wenn er einmal von einem anderen Nullpunkt aus gerechnet wurde (Rundung).
static func _is_same_line(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.size() != b.size():
		return false
	for index: int in a.size():
		if a[index].distance_to(b[index]) > 0.05:
			return false
	return true


static func _house_bounds(lot: SettlementPlan.Lot, house: VillageHouse) -> Rect2:
	var side := Vector2(house.half_size.x, 0).rotated(-lot.yaw)
	var deep := Vector2(0, house.half_size.y).rotated(-lot.yaw)
	var reach := Vector2(absf(side.x) + absf(deep.x), absf(side.y) + absf(deep.y))
	return Rect2(lot.place - reach, reach * 2.0)


# Abstand eines Linienzugs von einem Rechteck (0 = berührt oder geht hindurch).
static func _line_distance(points: PackedVector2Array, rect: Rect2) -> float:
	var best: float = INF
	var corners: PackedVector2Array = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for index: int in points.size() - 1:
		var a: Vector2 = points[index]
		var b: Vector2 = points[index + 1]
		if rect.has_point(a) or rect.has_point(b):
			return 0.0
		for side: int in 4:
			if Geometry2D.segment_intersects_segment(a, b, corners[side], corners[(side + 1) % 4]) != null:
				return 0.0
			best = minf(best, Geometry2D.get_closest_point_to_segment(corners[side], a, b).distance_to(corners[side]))
		best = minf(best, minf(a.distance_to(a.clamp(rect.position, rect.end)), b.distance_to(b.clamp(rect.position, rect.end))))
	return best


# Kürzester gerader Weg vom Gartentor zu einer Strasse oder Dorfmitte, der niemandem durch den Garten geht. Leer = keine
# in der Nähe; dann steht das Heim ohne Weg im Grünen. is_open: zusätzliche Prüfung in der geladenen Welt.
static func _find_path(sampler: TerrainSampler, rect: Rect2, out: Vector3, others: Array[Neighbour], is_open: Callable = Callable()) -> PackedVector2Array:
	var config: HomeConfig = GameData.home_config
	var ahead := Vector2(out.x, out.z)
	var gate: Vector2 = rect.get_center() + ahead * rect.size.x * 0.5
	var area: Rect2 = rect.grow(config.path_max_length)
	var plans: Array[SettlementPlan] = sampler.settlements_in(area)
	var goals: PackedVector2Array = []
	for plan: SettlementPlan in plans:
		goals.append(plan.center)
	var streams: Array[TerrainPath] = []
	for path: TerrainPath in sampler.paths_in(area):
		if path.is_water:
			streams.append(path)
		elif path.name != GARDEN_PATH:
			for index: int in path.points.size() - 1:
				var pieces: int = maxi(1, ceili(path.points[index].distance_to(path.points[index + 1]) / ROAD_PROBE))
				for piece: int in pieces:
					goals.append(path.points[index].lerp(path.points[index + 1], float(piece) / pieces))
	var sorted: Array[Vector2] = []
	for goal: Vector2 in goals:
		var way: Vector2 = goal - gate
		if way.length() < config.path_max_length and way.normalized().dot(ahead) > 0.25:
			sorted.append(goal)
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(gate) < b.distance_squared_to(gate))
	for goal: Vector2 in sorted:
		var line: PackedVector2Array = [gate, goal]
		if _is_path_free(sampler, plans, streams, line, others) and (not is_open.is_valid() or is_open.call(line)):
			return line
	return PackedVector2Array()


static func _is_path_free(sampler: TerrainSampler, plans: Array[SettlementPlan], streams: Array[TerrainPath], line: PackedVector2Array,
		others: Array[Neighbour]) -> bool:
	var config: HomeConfig = GameData.home_config
	var room: float = config.path_width * 0.5 + 0.4
	for other: Neighbour in others:
		if _line_distance(line, other.rect) < room:
			return false
	for plan: SettlementPlan in plans:
		for lot: SettlementPlan.Lot in plan.lots:
			if _line_distance(line, _house_bounds(lot, sampler.planner.config.houses[lot.house])) < room:
				return false
	for stream: TerrainPath in streams:
		for index: int in stream.points.size() - 1:
			if Geometry2D.segment_intersects_segment(line[0], line[1], stream.points[index], stream.points[index + 1]) != null:
				return false
	for step: int in 9:
		var point: Vector2 = line[0].lerp(line[1], step / 8.0)
		if sampler.is_under_lake(point.x, point.y, sampler.height_at(point.x, point.y), 0.2) or sampler.gorge_clearance(point.x, point.y) < room:
			return false
	return true


# Steht auf dem Weg vom Gartentor ein Haus, ein Zaun oder ein Bau?
static func _is_line_open(tree: SceneTree, sampler: TerrainSampler, line: PackedVector2Array, moving: HomePlot) -> bool:
	var from := Vector3(line[0].x, sampler.height_at(line[0].x, line[0].y) + 1.2, line[0].y)
	var to := Vector3(line[1].x, sampler.height_at(line[1].x, line[1].y) + 1.2, line[1].y)
	if from.distance_to(to) < 0.5:
		return true
	var size := Vector3(GameData.home_config.path_width, 1.6, from.distance_to(to))
	return _things_in(tree, size, Transform3D(Basis.looking_at(to - from), (from + to) * 0.5), moving).is_empty()


# Bäume muss man zuerst fällen; Häuser, Dinge des Dorfs und andere Bauten bleiben stehen.
static func _check_obstacles(tree: SceneTree, rect: Rect2, site: Site, moving: HomePlot) -> String:
	var around: Rect2 = rect.grow(GameData.home_config.falloff)  # auch auf der Böschung verändert sich der Boden
	if not BuildRules.objects_in(tree, around).is_empty():
		return "Hier steht schon etwas."
	var middle := Vector3(rect.get_center().x, site.height, rect.get_center().y)
	for thing: Node in _things_in(tree, Vector3(around.size.x, THING_HEIGHT, around.size.y), Transform3D(Basis(), middle), moving):
		if not thing is Settlement:
			return "Hier steht schon etwas."
	for thing: Node in _things_in(tree, Vector3(rect.size.x, THING_HEIGHT, rect.size.y), Transform3D(Basis(), middle), moving):
		return "Hier steht schon etwas."
	var field: HarvestField = tree.get_first_node_in_group(HarvestField.GROUP) as HarvestField
	if field != null:
		var trees: int = 0
		for spot: HarvestSpot in field.spots_near(middle, rect.size.length() * 0.5 + 1.0):
			var place := Vector2(spot.place().x, spot.place().z)
			if spot.data.id.begins_with("baum") and rect.grow(0.5).has_point(place) and field.phase_of(spot.id) == HarvestField.Phase.STANDING:
				trees += 1
		if trees > 0:
			return TranslationServer.translate("Zuerst roden: Hier stehen noch %d Bäume.") % trees
	return ""


# Feste Dinge in diesem Quader, ohne Boden, Bäume und Heime. Was zu einem Dorf gehört, kommt als Settlement zurück.
static func _things_in(tree: SceneTree, size: Vector3, placement: Transform3D, moving: HomePlot) -> Array[Node]:
	var box := BoxShape3D.new()
	box.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 1
	query.transform = placement
	var ignored: Array[RID] = []
	for body: Node in tree.get_nodes_in_group(WorldStreamer.GROUND_GROUP):
		ignored.append((body as CollisionObject3D).get_rid())
	if moving != null:
		for piece: HomePiece in moving.pieces.values():
			ignored.append(piece.get_rid())
	query.exclude = ignored
	var result: Array[Node] = []
	for hit: Dictionary in tree.root.world_3d.direct_space_state.intersect_shape(query, MAX_HITS):
		var thing: Node = hit.collider
		var is_home: bool = false
		for node: Node in _parents_of(hit.collider):
			is_home = is_home or node is HomePlot or node is HomePiece
			if node is Settlement:
				thing = node
		if not is_home:
			result.append(thing)
	return result


static func _parents_of(node: Node) -> Array[Node]:
	var result: Array[Node] = []
	while node != null:
		result.append(node)
		node = node.get_parent()
	return result


# --------------------------------------------------------------------------------------------
# Bauteil
# --------------------------------------------------------------------------------------------

## Prüft ein Bauteil an einer Stelle auf dem Grundstück. solid_check = false: ohne Suche nach Möbeln im Weg (Baupläne).
static func check_piece(plot: HomePlot, element: HomeElementData, placement: Transform3D, solid_check: bool = true) -> String:
	var config: HomeConfig = GameData.home_config
	if element.club_only and plot.data().kind != HomePlotData.Kind.CLUB:
		return "Das gibt es nur im Pfadiheim."
	var at: Vector3 = plot.to_grid(placement.origin)
	var cells: int = plot.cells()
	var half_side: float = cells * HomeGrid.CELL * 0.5
	if absf(at.x) > half_side + 0.05 or absf(at.z) > half_side + 0.05:
		return "Das liegt nicht auf dem Grundstück."
	if plot.pieces.size() >= config.max_pieces(plot.data().kind):
		return "Mehr Bauteile haben auf diesem Grundstück nicht Platz."
	var top: int = config.top_level(plot.stage())
	if element.is_structure():
		return _check_structure(plot, element, placement, at, top)
	var lowest: float = HomeGrid.floor_y(HomeGrid.CELLAR) - 0.1 if config.has_cellar(plot.stage()) else -0.1
	if at.y < lowest or at.y > HomeGrid.floor_y(top + 2) + 1.0:
		return "Das ist zu hoch oder zu tief."
	if solid_check and element.is_solid and element.snap == HomeElementData.Snap.FREE and _is_furniture_blocked(plot, element, placement):
		return "Hier steht schon etwas."
	return ""


static func _check_structure(plot: HomePlot, element: HomeElementData, placement: Transform3D, at: Vector3, top: int) -> String:
	var config: HomeConfig = GameData.home_config
	var cells: int = plot.cells()
	var used: PackedStringArray = plot.slots_of(element, placement)
	if used.is_empty():
		return "Das passt hier nicht ins Raster."
	var cell: Vector2i = HomeGrid.cell_of(cells, at.x, at.z)
	var half: int = maxi(HomeGrid.half_of(at.y), -2) if absf(at.y) > HomeGrid.TOLERANCE else 0
	var level: int = floori(half / 2.0)
	if level < 0 and not config.has_cellar(plot.stage()):
		return "Für einen Keller braucht das Heim zuerst die nächste Ausbaustufe."
	var highest: int = top
	match element.snap:
		HomeElementData.Snap.STAIRS, HomeElementData.Snap.LADDER: highest = top - 1
		HomeElementData.Snap.EDGE: highest = top + 1
		HomeElementData.Snap.ROOF, HomeElementData.Snap.EAVE: highest = top + 4
	if level > highest:
		return "So hoch geht es erst mit der nächsten Ausbaustufe."
	for slot: String in used:
		if plot.slots.has(slot):
			if slot.begins_with("f") and element.snap != HomeElementData.Snap.FLOOR:
				return "Darüber muss der Boden offen sein – zuerst die Bodenplatte abbauen."
			return "Hier ist schon etwas gebaut."
	if level <= 0:  # Bänke und Feuerstellen auf dem Rasen bleiben stehen
		var area: Rect2 = BuildRules.footprint_rect(element, placement).grow(-0.05)
		if not BuildRules.objects_in(plot.get_tree(), area).is_empty():
			return "Hier steht schon etwas."
	match element.snap:
		HomeElementData.Snap.FLOOR:
			if level == HomeGrid.CELLAR:
				return _check_digging(plot, cell)
			if level > 0 and not _is_floor_carried(plot, cell, level):
				return "Der Boden braucht eine Wand darunter oder einen Boden daneben."
		HomeElementData.Snap.EDGE:
			if half != 0 and not _is_wall_carried(plot, used[0], half):
				return "Die Wand braucht unten einen Boden oder eine Wand."
		HomeElementData.Snap.ROOF:
			if not _is_roof_carried(plot, cell, half):
				return "Das Dach braucht eine Wand oder ein Dach daneben."
		HomeElementData.Snap.STAIRS, HomeElementData.Snap.LADDER:
			if level != 0:
				for stair_cell: Vector2i in HomeGrid.stair_cells(element, cells, at, HomeGrid.turn_of(placement.basis.get_euler().y)):
					if not plot.slots.has(HomeGrid.floor_slot(level, stair_cell)):
						return "Die Treppe braucht unten einen Boden."
	return ""


# Graben kann man nur, wenn auf dem Rasen darüber nichts steht (auf einem Boden im EG darf etwas stehen).
static func _check_digging(plot: HomePlot, cell: Vector2i) -> String:
	if plot.slots.has(HomeGrid.floor_slot(0, cell)):
		return ""
	for piece: HomePiece in plot.pieces.values():
		var at: Vector3 = plot.to_grid(piece.global_position)
		if not piece.element.is_structure() and at.y > -0.5 and at.y < 0.5 and HomeGrid.cell_of(plot.cells(), at.x, at.z) == cell:
			return "Hier steht noch etwas im Garten – zuerst wegräumen."
	return ""


static func _is_floor_carried(plot: HomePlot, cell: Vector2i, level: int) -> bool:
	for turn: int in 4:
		var side: Vector2i = HomeGrid.front(turn)
		if plot.slots.has(HomeGrid.floor_slot(level, cell + side)) or plot.slots.has(HomeGrid.edge_slot_of(level * 2 - 1, cell, side)):
			return true
	return false


# slot: der unterste Platz der Wand, «e<halbes Geschoss>:<Richtung>:<entlang>:<Linie>».
static func _is_wall_carried(plot: HomePlot, slot: String, half: int) -> bool:
	var parts: PackedStringArray = slot.substr(1).split(":")
	var along: int = int(parts[2])
	var line: int = int(parts[3])
	if plot.slots.has(HomeGrid.edge_slot(half - 1, int(parts[1]), along, line)):
		return true
	if half % 2 != 0:
		return false
	for step: int in [0, -1]:
		var cell: Vector2i = Vector2i(along, line + step) if parts[1] == "0" else Vector2i(line + step, along)
		if plot.slots.has(HomeGrid.floor_slot(half / 2, cell)):
			return true
	return false


static func _is_roof_carried(plot: HomePlot, cell: Vector2i, half: int) -> bool:
	if half % 2 == 0 and plot.slots.has(HomeGrid.floor_slot(half / 2, cell)):
		return true
	for turn: int in 4:
		var side: Vector2i = HomeGrid.front(turn)
		if plot.slots.has(HomeGrid.edge_slot_of(half - 1, cell, side)):
			return true
		for step: int in [-1, 0, 1]:
			if plot.slots.has(HomeGrid.roof_slot(half + step, cell + side)):
				return true
	return false


static func _is_furniture_blocked(plot: HomePlot, element: HomeElementData, placement: Transform3D) -> bool:
	var box := BoxShape3D.new()
	box.size = (element.footprint - Vector3(0.2, 0.4, 0.2)).max(Vector3.ONE * 0.05)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = HomePiece.WORLD_LAYER | 2
	query.transform = placement.translated_local(Vector3(0, element.footprint.y * 0.5, 0))
	return not plot.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Darf dieses Bauteil weg? Nur der Kellerboden macht Mühe: Darauf darf nichts mehr stehen.
static func check_removal(plot: HomePlot, piece: HomePiece) -> String:
	if piece.element.snap != HomeElementData.Snap.FLOOR:
		return ""
	var at: Vector3 = plot.to_grid(piece.global_position)
	if HomeGrid.level_of(at.y) != HomeGrid.CELLAR:
		return ""
	var cell: Vector2i = HomeGrid.cell_of(plot.cells(), at.x, at.z)
	for other: HomePiece in plot.pieces.values():
		var place: Vector3 = plot.to_grid(other.global_position)
		if other != piece and HomeGrid.level_of(place.y) == HomeGrid.CELLAR and HomeGrid.cell_of(plot.cells(), place.x, place.z) == cell \
				and other.element.snap != HomeElementData.Snap.EDGE:
			return "Zuerst den Keller an dieser Stelle leer räumen."
	return ""
