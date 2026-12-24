# Heime: Bauelemente, Modelle, Räume, Bücher und genug Bauland in jedem Dorf.
extends GutTest


func test_at_least_500_elements_with_model_and_cost() -> void:
	var elements: Array[HomeElementData] = GameData.homes.all_elements()
	assert_gte(elements.size(), 500, "Bauelemente")
	var names: Dictionary = {}
	for element: HomeElementData in elements:
		var model: HomeCatalog.Model = GameData.homes.model_of(element)
		if model.mesh == null or element.costs.is_empty() or element.description.is_empty() or names.has(element.display_name):
			fail_test("%s: Modell, Kosten, Text oder eigener Name fehlt" % element.id)
		names[element.display_name] = true
		for cost: ItemAmount in element.costs:
			assert_not_null(cost.item, element.id)
		if element.use == "door":
			assert_false(model.leaves.is_empty(), "%s: Türblatt" % element.id)
		if element.use.begins_with("book:"):
			assert_has(GameData.homes.books, element.use.get_slice(":", 1), element.id)
	assert_null(GameData.get_all_buildings().filter(func(building: BuildingData) -> bool: return building is HomeElementData).pop_back(),
		"Bauelemente stehen nicht im normalen Baumenü")


func test_every_room_kind_can_be_furnished() -> void:
	var tags: Dictionary = {}
	for element: HomeElementData in GameData.homes.all_elements():
		for tag: String in element.tags:
			tags[tag] = true
	assert_gte(GameData.homes.rooms.size(), 12)
	for kind: Dictionary in GameData.homes.rooms:
		for tag: String in kind.needs:
			assert_has(tags, tag, kind.id)
			assert_has(GameData.homes.tag_names, tag, kind.id)


func test_book_pages_only_use_known_pictures() -> void:
	var picture := PicturePage.new()
	for id: String in GameData.homes.books:
		assert_gte(GameData.homes.books[id].pages.size(), 4, id)
		for page: Dictionary in GameData.homes.books[id].pages:
			for thing: Array in page.things:
				assert_true(thing[0] in ["huegel", "see", "ast", "seil", "weg", "sterne"] or picture.has_method("_draw_" + thing[0]), "%s: %s" % [id, thing[0]])
	picture.free()


# Kernwunsch: In jedem erzeugten Dorf haben mehrere Pfadiheime und mehrere Eigenheime Platz.
func test_every_village_has_room_for_several_homes() -> void:
	var data: WorldData = load("res://data/world/tannental.tres")
	var sampler := TerrainSampler.new(data)
	var club := GameData.get_building("grundstueck_pfadiheim") as HomePlotData
	var home := GameData.get_building("grundstueck_eigenheim") as HomePlotData
	var villages: Array[SettlementPlan] = sampler.planner.settlements_in(Rect2(-2560, -2560, 5120, 5120))
	assert_gt(villages.size(), 50)
	var counts: Array[Vector2i] = []
	counts.resize(villages.size())
	var task: int = WorkerThreadPool.add_group_task(func(index: int) -> void:
		var copy: TerrainSampler = sampler.for_thread()
		var others: Array[HomeRules.Neighbour] = []
		counts[index] = Vector2i(_fill(copy, villages[index], club, 2, others), _fill(copy, villages[index], home, 4, others)), villages.size())
	while not WorkerThreadPool.is_group_task_completed(task):
		await wait_process_frames(5)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var clubs: Dictionary = {}
	var homes: Dictionary = {}
	for index: int in villages.size():
		clubs[counts[index].x] = int(clubs.get(counts[index].x, 0)) + 1
		homes[counts[index].y] = int(homes.get(counts[index].y, 0)) + 1
		assert_gte(counts[index].x, 2, "%s: Pfadiheime" % villages[index].name)
		assert_gte(counts[index].y, 4, "%s: Eigenheime" % villages[index].name)
	gut.p("Dörfer nach Zahl der Plätze: Pfadiheime %s, Eigenheime %s" % [clubs, homes])


# Sucht in einem Raster rund ums Dorf Plätze, bis «wanted» gefunden sind.
func _fill(sampler: TerrainSampler, plan: SettlementPlan, data: HomePlotData, wanted: int, others: Array[HomeRules.Neighbour]) -> int:
	var found: int = 0
	var reach: float = plan.radius + GameData.home_config.village_reach
	var spots: Array[Vector2] = []
	for x: float in range(-reach, reach, 8.0):
		for z: float in range(-reach, reach, 8.0):
			if Vector2(x, z).length() < reach - 4.0:
				spots.append(plan.center + Vector2(x, z))
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(plan.center) < b.distance_squared_to(plan.center))
	for spot: Vector2 in spots:
		for turn: int in 4:
			var site := HomeRules.Site.new()
			site.village = plan
			var placement: Transform3D = HomeRules.snap_site(data, Vector3(spot.x, 0, spot.y), turn)
			HomeRules.check_land(sampler, data, placement, site, others)
			if site.problem.is_empty():
				others.append(HomeRules.Neighbour.new(HomeRules.site_rect(data, placement), site.path))
				found += 1
				break
			if not site.problem.begins_with("Von hier"):
				break
		if found >= wanted:
			break
	return found
