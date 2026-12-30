# Regeln «Darf hier gebaut werden?». Benutzt vom Server (verbindliche Prüfung) und von der
# Bauvorschau (grün/rot) – beide prüfen also genau dasselbe.
#
# Gebaut wird nur auf eigenem Grund (Entscheid E-155): auf dem eigenen Eigenheim-Grundstück, beim Pfadiheim und auf dem
# Materiallagerplatz der eigenen Abteilung. Ausnahmen: Lagerbauten im eigenen Lager, Baumhäuser an ihrem Baum. Grundstücke und Lager
# steckt man überall ab, wo das Gelände passt und niemand gestört wird: nicht auf Wegen und Plätzen, im Wasser, am Steilhang,
# in der Dorfmitte, wo das Dorf Häuser plant oder in fremden Lagern. Rund um Figuren, Tafeln und Sammelstellen bleibt etwas Platz.
class_name BuildRules
extends RefCounted

## Gruppe des Nodes, unter den gebaute Objekte gehängt werden.
const CONTAINER_GROUP: StringName = &"building_container"
## Physik-Ebenen, die einen Bauplatz blockieren: 1 «world» und 2 «player».
const BLOCKING_LAYERS: int = 1 | 2
## Die Prüfbox schwebt so hoch über dem Boden, damit Unebenheiten nicht als Hindernis zählen.
const GROUND_CLEARANCE: float = 0.05
## So weit darf die gemeldete Höhe vom Boden abweichen.
const HEIGHT_TOLERANCE: float = 0.6
## Abstand der Punkte, an denen der Boden geprüft wird.
const PROBE_STEP: float = 1.5
## Der grosse Lagerplatz kommt mit einem gröberen Raster aus (enger als der schmalste Weg samt Abstand).
const CAMP_PROBE_STEP: float = 2.5
## So viele Treffer schaut die Platzprüfung an (der Boden selbst zählt mit).
const MAX_HITS: int = 32
const PROBLEM_BLOCKED: String = "Hier ist kein Platz."
const PROBLEM_NOT_YOURS: String = "Gebaut wird auf deinem Grundstück oder auf dem Platz deiner Abteilung. Ein Grundstück steckst du im Baumenü ab."


## Das Gebäude, zu dem ein Node gehört (z. B. die Sitzfläche einer Bank), oder null.
## Gebäude erkennt man an der Objekt-ID, die der Server beim Bauen vergibt.
static func find_building(node: Node) -> Node3D:
	while node != null:
		if node.has_meta(&"object_id") and node.get_parent() != null \
				and node.get_parent().is_in_group(CONTAINER_GROUP):
			return node as Node3D
		node = node.get_parent()
	return null


## Gibt "" zurück, wenn gebaut werden darf, sonst den Grund auf Deutsch.
## account_id: wer baut. moving: dieser Bau zieht um, sein alter Platz zählt nicht als belegt.
## in_camp: ein Lagerbau im eigenen Lager (CampGround.takes), dafür braucht es kein Grundstück.
static func check_placement(context: Node3D, building: BuildingData, placement: Transform3D, account_id: String = "",
		moving: Node3D = null, in_camp: bool = false) -> String:
	if not building.anchor.is_empty():
		return _check_anchor(context.get_tree(), building, placement)
	var problem: String = check_ground(context, building, placement)
	if problem.is_empty():
		problem = _check_owners(context.get_tree(), building, placement, account_id, moving, in_camp)
	if problem.is_empty() and building.is_camp_site:
		problem = _check_trees(context.get_tree(), building, placement)
	if problem.is_empty() and _is_blocked(context.get_world_3d(), building, placement, moving):
		problem = PROBLEM_BLOCKED
	return problem


# Gebäude mit festem Bauplatz (Baumhaus): Platz und Drehung gibt der BuildAnchor vor. Die Prüfbox entfällt,
# denn der Baum selbst steht ja mitten im Gebäude.
static func _check_anchor(tree: SceneTree, building: BuildingData, placement: Transform3D) -> String:
	var anchor: BuildAnchor = BuildAnchor.nearest(
		tree, building.anchor, placement.origin, BuildAnchor.POSITION_TOLERANCE)
	if anchor == null or not anchor.matches(placement):
		return building.anchor_hint
	if anchor.is_occupied():
		return "Hier steht schon ein Bau."
	return ""


## Der Teil der Prüfung, der nur Gelände und Dorfplan braucht (geht auch, wenn die Zone nicht geladen ist).
static func check_ground(context: Node3D, building: BuildingData, placement: Transform3D) -> String:
	var world: GameWorld = GameWorld.of(context)
	if world == null or world.streamer.sampler == null or not placement.is_finite() \
			or StoryInstances.is_instance_position(placement.origin):
		return "Hier kann man nicht bauen."
	var rules: GameRules = GameData.rules
	var sampler: TerrainSampler = world.streamer.sampler
	var origin: Vector3 = placement.origin
	if absf(origin.y - sampler.height_at(origin.x, origin.z)) > HEIGHT_TOLERANCE:
		return "Das muss auf dem Boden stehen."
	var low: float = INF
	var high: float = -INF
	for point: Vector2 in _probe_points(building, placement):
		var height: float = sampler.height_at(point.x, point.y)
		low = minf(low, height)
		high = maxf(high, height)
		if sampler.is_under_lake(point.x, point.y, height, rules.water_gap * 0.3):
			return "Hier ist es zu nass."
		if sampler.gorge_clearance(point.x, point.y) < rules.water_gap:
			return "Zu nah an der Schlucht."
		if sampler.is_paved(point.x, point.y):
			return "Auf dem Platz baut man nicht."
		if sampler.is_reserved(point.x, point.y):
			return "Dieser Platz gehört schon anderen Pfadis."
		var clearance: Array = sampler.path_clearance(point.x, point.y)
		if clearance[1] and clearance[0] < rules.water_gap:
			return "Hier ist es zu nass."
		if not clearance[1] and clearance[0] < rules.path_gap:
			return "Hier geht ein Weg durch."
	if high - low > _allowed_difference(building):
		return "Hier ist es zu steil."
	var on_plot: bool = zone_for(context.get_tree(), building, placement) != null  # der Abteilungsplatz ist selbst so ein Punkt
	for spot: Vector3 in sampler.free_spots():
		if not on_plot and _distance_to(building, placement, Vector2(spot.x, spot.y)) < minf(spot.z, rules.object_gap):
			return "Hier braucht es Platz für die Leute."
	return _check_village(sampler, footprint_rect(building, placement))


## Steht hier schon ein Bau von jemand anderem? allowed_owner: dessen Bauten zählen nicht.
static func is_built_on(container: Node3D, building: BuildingData, placement: Transform3D, allowed_owner: String = "") -> bool:
	var rect: Rect2 = footprint_rect(building, placement)
	for node: Node in container.get_children():
		var other: BuildingData = GameData.get_building(String(node.get_meta(&"building_id", "")))
		if other == null or node.is_queued_for_deletion() or node is HomePiece \
				or (not allowed_owner.is_empty() and String(node.get_meta(&"owner", "")) == allowed_owner):
			continue
		var area: Rect2 = (node as HomePlot).rect() if node is HomePlot else footprint_rect(other, (node as Node3D).global_transform)
		if area.intersects(rect):
			return true
	return false


## Fläche des Gebäudes in der Welt (x, z), auch gedreht ganz darin.
static func footprint_rect(building: BuildingData, placement: Transform3D) -> Rect2:
	var side: Vector3 = placement.basis.x.normalized() * building.footprint.x * 0.5
	var deep: Vector3 = placement.basis.z.normalized() * building.footprint.z * 0.5
	var reach := Vector2(absf(side.x) + absf(deep.x), absf(side.z) + absf(deep.z))
	return Rect2(Vector2(placement.origin.x, placement.origin.z) - reach, reach * 2.0)


## Der Platz einer Abteilung, auf dem das ganze Gebäude liegt (oder null).
static func zone_for(tree: SceneTree, building: BuildingData, placement: Transform3D) -> BuildZone:
	var half_x: float = building.footprint.x * 0.5
	var half_z: float = building.footprint.z * 0.5
	for zone: BuildZone in tree.get_nodes_in_group(BuildZone.GROUP):
		var all_inside: bool = true
		for corner: Vector3 in [Vector3(-half_x, 0, -half_z), Vector3(half_x, 0, -half_z), Vector3(-half_x, 0, half_z), Vector3(half_x, 0, half_z)]:
			all_inside = all_inside and zone.contains_point(placement * corner)
		if all_inside:
			return zone
	return null


# Rasterpunkte über der ganzen Grundfläche, Ränder eingeschlossen.
static func _probe_points(building: BuildingData, placement: Transform3D) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var step: float = CAMP_PROBE_STEP if building.is_camp_site else PROBE_STEP
	var columns: int = maxi(1, ceili(building.footprint.x / step))
	var rows: int = maxi(1, ceili(building.footprint.z / step))
	for column: int in columns + 1:
		for row: int in rows + 1:
			var point: Vector3 = placement * Vector3(building.footprint.x * (float(column) / columns - 0.5), 0.0,
				building.footprint.z * (float(row) / rows - 0.5))
			points.append(Vector2(point.x, point.z))
	return points


# Ein grosser Bau darf etwas mehr Gefälle unter sich haben als eine Bank. Am Lagerplatz steht jedes Ding für sich.
static func _allowed_difference(building: BuildingData) -> float:
	if building.is_camp_site:
		return GameData.camp_rules.max_height_difference
	return GameData.rules.max_tilt_base + GameData.rules.max_tilt_per_meter * maxf(building.footprint.x, building.footprint.z)


# Abstand eines Punkts von der (gedrehten) Grundfläche.
static func _distance_to(building: BuildingData, placement: Transform3D, point: Vector2) -> float:
	var local: Vector3 = placement.affine_inverse() * Vector3(point.x, placement.origin.y, point.y)
	return Vector2(maxf(absf(local.x) - building.footprint.x * 0.5, 0.0), maxf(absf(local.z) - building.footprint.z * 0.5, 0.0)).length()


# Dörfer im offenen Land: Mitte und geplante Häuser bleiben frei, auch wenn sie noch nicht gebaut sind.
static func _check_village(sampler: TerrainSampler, rect: Rect2) -> String:
	for plan: SettlementPlan in sampler.settlements_in(rect.grow(80.0)):
		if plan.center.clamp(rect.position, rect.end).distance_to(plan.center) < GameData.rules.village_center_gap:
			return "Zu nah an der Dorfmitte."
		if plan.stable_place.clamp(rect.position, rect.end).distance_to(plan.stable_place) < WildPlanner.STABLE_RADIUS:
			return "Zu nah am Pferdestall."
		for lot: SettlementPlan.Lot in plan.lots:
			if rect.grow(1.0).intersects(HomeRules._house_bounds(lot, sampler.planner.config.houses[lot.house])):
				return "Hier braucht das Dorf Platz für ein Haus."
	return ""


## Das Grundstück, auf dem das ganze Gebäude liegt (oder null = öffentliches Land).
static func plot_for(tree: SceneTree, building: BuildingData, placement: Transform3D) -> HomePlot:
	for plot: HomePlot in tree.get_nodes_in_group(HomePlot.GROUP):
		if plot.rect().grow(0.01).encloses(footprint_rect(building, placement)):
			return plot
	return null


## Bauten aus dem Baumenü (keine Heim-Teile), die auf diese Fläche ragen.
static func objects_in(tree: SceneTree, area: Rect2) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for container: Node in tree.get_nodes_in_group(CONTAINER_GROUP):
		for node: Node in container.get_children():
			var building: BuildingData = GameData.get_building(String(node.get_meta(&"building_id", "")))
			if building != null and not node is HomePlot and not node is HomePiece and not node.is_queued_for_deletion() \
					and footprint_rect(building, (node as Node3D).global_transform).intersects(area):
				result.append(node as Node3D)
	return result


# Wem gehört die Fläche? Gebaut wird nur auf Grundstücken und Abteilungsplätzen der eigenen Leute.
static func _check_owners(tree: SceneTree, building: BuildingData, placement: Transform3D, account_id: String, moving: Node3D,
		in_camp: bool = false) -> String:
	var rect: Rect2 = footprint_rect(building, placement)
	for plot: HomePlot in tree.get_nodes_in_group(HomePlot.GROUP):
		if plot.rect().grow(0.01).encloses(rect):
			var problem: String = _check_plot(plot, building, placement, account_id)
			if not problem.is_empty():
				return problem
			continue
		if plot.rect().intersects(rect):
			return "Das muss ganz auf dem Grundstück stehen oder ganz daneben."
		if plot.rect().grow(GameData.home_config.falloff).intersects(rect):  # zieht das Heim weg, ändert sich hier der Boden
			return "Zu nah an einem Grundstück."
	var own: Department = Server.departments.of_account(account_id) if not account_id.is_empty() else null
	for zone: BuildZone in tree.get_nodes_in_group(BuildZone.GROUP):
		if (own == null or own.plot_id != zone.plot_id) and _touches_zone(zone, building, placement):
			return "Hier baut nur die Abteilung, der dieser Platz gehört."
	for site: CampSite in tree.get_nodes_in_group(CampSite.GROUP):
		if site == moving or String(site.get_meta(&"owner", "")) == Permissions.camp_owner(account_id):
			continue
		var plan: BuildingData = GameData.get_building(String(site.get_meta(&"building_id", "")))
		if plan != null and footprint_rect(plan, site.global_transform).intersects(rect):
			return "Hier steht das Lager von jemand anderem."
	var needs_ground: bool = building.is_for_players() and not building.is_camp_site and not in_camp
	if needs_ground and plot_for(tree, building, placement) == null and zone_for(tree, building, placement) == null:
		return PROBLEM_NOT_YOURS
	return ""


static func _check_plot(plot: HomePlot, building: BuildingData, placement: Transform3D, account_id: String) -> String:
	if not HomeService.may_build(plot, account_id):
		return "Dieses Grundstück gehört jemand anderem."
	if not building.is_free() and not building.is_for_home():
		return "Das gehört in ein Lager, nicht auf ein Grundstück."
	for point: Vector2 in _probe_points(building, placement):
		if plot.is_dug(HomeGrid.cell_of(plot.cells(), point.x - plot.global_position.x, point.y - plot.global_position.z)):
			return "Hier ist der Keller im Weg."
	return ""


static func _touches_zone(zone: BuildZone, building: BuildingData, placement: Transform3D) -> bool:
	for point: Vector2 in _probe_points(building, placement):
		if zone.contains_point(Vector3(point.x, zone.global_position.y, point.y)):
			return true
	return false


# Für den grossen Lagerplatz sagt der Hinweis, wie viele Bäume im Weg stehen.
static func _check_trees(tree: SceneTree, building: BuildingData, placement: Transform3D) -> String:
	var field: HarvestField = tree.get_first_node_in_group(HarvestField.GROUP) as HarvestField
	if field == null:
		return ""
	var trees: int = 0
	for spot: HarvestSpot in field.spots_near(placement.origin, building.footprint.length() * 0.5 + 1.0):
		var place := Vector2(spot.place().x, spot.place().z)
		if spot.data.id.begins_with("baum") and field.phase_of(spot.id) == HarvestField.Phase.STANDING \
				and _distance_to(building, placement, place) < 0.5:
			trees += 1
	return "" if trees == 0 else TranslationServer.translate("Hier stehen %d Bäume im Weg. Such eine Lichtung oder fälle sie.") % trees


static func _is_blocked(world: World3D, building: BuildingData, placement: Transform3D, moving: Node3D) -> bool:
	var box := BoxShape3D.new()
	box.size = building.footprint
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = 1 if building.is_camp_site else BLOCKING_LAYERS
	query.transform = placement.translated_local(
		Vector3(0.0, building.footprint.y * 0.5 + GROUND_CLEARANCE, 0.0))
	for hit: Dictionary in world.direct_space_state.intersect_shape(query, MAX_HITS):
		if not _is_terrain(hit) and (moving == null or not moving.is_ancestor_of(hit["collider"])):
			return true
	return false


# Der Boden zählt nicht als Hindernis (sein Gefälle prüft check_ground), Baumstämme in derselben Gruppe schon.
static func _is_terrain(hit: Dictionary) -> bool:
	var body := hit["collider"] as CollisionObject3D
	if body == null or not body.is_in_group(WorldStreamer.GROUND_GROUP):
		return false
	return body.shape_owner_get_shape(body.shape_find_owner(hit["shape"]), 0) is ConcavePolygonShape3D
