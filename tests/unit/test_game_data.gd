# Datenprüfung aller Inhalte in data/ (Technik-Kapitel 9.9):
# eindeutige IDs, gültige Verweise, Quest-Regeln aus Konzept Kapitel 6.1.
extends GutTest


func test_every_item_has_id_and_name() -> void:
	assert_gt(GameData.get_all_items().size(), 0, "es gibt Gegenstände")
	for item: ItemData in GameData.get_all_items():
		assert_false(item.display_name.is_empty(), "%s hat einen Namen" % item.id)
		assert_eq(item.id, item.id.to_lower(), "%s: ID in Kleinbuchstaben" % item.id)


func test_ids_are_unique_and_match_file_names() -> void:
	for dir_path: String in [GameData.ITEMS_DIR, GameData.RECIPES_DIR, GameData.BUILDINGS_DIR,
			GameData.NPCS_DIR, GameData.QUESTS_DIR, GameData.GATHERING_DIR, GameData.SAFETY_HINTS_DIR,
			GameData.SKILLS_DIR, GameData.BADGES_DIR]:
		var seen: Dictionary = {}
		for path: String in GameData.list_resource_files(dir_path):
			var id: String = load(path).get("id")
			assert_false(seen.has(id), "ID %s ist eindeutig (%s)" % [id, path])
			seen[id] = true
			assert_eq(path.get_file().get_basename(), id, "Dateiname passt zur ID: %s" % path)


func test_rules_are_set() -> void:
	assert_not_null(GameData.rules)
	assert_gt(GameData.rules.backpack_slots, 0)
	assert_gt(GameData.rules.max_use_distance, 0.0)
	assert_gt(GameData.rules.max_station_distance, 0.0)
	assert_gt(GameData.rules.max_build_distance, 0.0)


func test_quests_follow_design_rules() -> void:
	# Konzept 6.1: mindestens zwei verschiedene Zieltypen, höchstens ein Sammelziel pro Quest.
	assert_gt(GameData.get_all_quests().size(), 0, "es gibt Quests")
	for quest: QuestData in GameData.get_all_quests():
		var types: Dictionary = {}
		var collect_count: int = 0
		for objective: QuestObjective in quest.objectives:
			types[objective.get_type_name()] = true
			if objective is CollectObjective:
				collect_count += 1
			assert_false(objective.description.is_empty(), "%s: jedes Ziel hat einen Text" % quest.id)
		if quest.id != GameData.camp_rules.site_quest:  # nur der Auftakt des Lagers: einen Platz suchen
			assert_gte(types.size(), 2, "%s: mindestens zwei Zieltypen" % quest.id)
		assert_lte(collect_count, 1, "%s: höchstens ein Sammelziel" % quest.id)


func test_quest_references_exist() -> void:
	for quest: QuestData in GameData.get_all_quests():
		# Gute Taten hängen am Brett, Hauptaufgaben beginnen von selbst – beide ohne Auftraggeber.
		if quest.category not in ["daily", "camp"] and not quest.auto_start:  # Lager: vom Lagerprogramm
			assert_not_null(GameData.get_npc(quest.giver_npc_id), "%s: Auftraggeber existiert" % quest.id)
		for required_id: String in quest.required_quests:
			assert_not_null(GameData.get_quest(required_id), "%s: Vorbedingung %s existiert" % [quest.id, required_id])
		for objective: QuestObjective in quest.objectives:
			var npc_id: String = objective.get("npc_id") if "npc_id" in objective else ""
			if not npc_id.is_empty():
				assert_not_null(GameData.get_npc(npc_id), "%s: Figur %s existiert" % [quest.id, npc_id])
		for reward: ItemAmount in quest.reward_items:
			assert_not_null(reward.item, "%s: Belohnung hat einen Gegenstand" % quest.id)


func test_recipes_and_buildings_are_complete() -> void:
	for recipe: RecipeData in GameData.get_all_recipes():
		assert_false(recipe.station_id.is_empty(), "%s: Station gesetzt" % recipe.id)
		assert_gt(recipe.ingredients.size(), 0, "%s: hat Zutaten" % recipe.id)
		assert_not_null(recipe.result, "%s: hat Ergebnis" % recipe.id)
		for ingredient: ItemAmount in recipe.ingredients:
			assert_not_null(ingredient.item, "%s: Zutat hat Gegenstand" % recipe.id)
	for building: BuildingData in GameData.get_all_buildings():
		if building.server_only:  # steht nicht im Baumenü
			assert_not_null(building.scene, "%s: hat eine Szene" % building.id)
			continue
		assert_not_null(building.icon, "%s: hat ein Bild fürs Baumenü" % building.id)
		if not building is HomePlotData:  # Grundstücke entstehen ohne Szene (HomePlot)
			assert_not_null(building.scene, "%s: hat eine Szene" % building.id)
		if building.is_camp_site:  # der Lagerplatz gehört zum Lager, bezahlt ist er schon
			continue
		if not building.is_project():
			assert_gt(building.costs.size(), 0, "%s: hat Baukosten" % building.id)
			continue
		var scene_root: Node = building.scene.instantiate()
		assert_true(scene_root is BuildProject, "%s: Bauprojekt-Szene mit BuildProject" % building.id)
		for stage: BuildStageData in building.stages:
			assert_gt(stage.costs.size(), 0, "%s/%s: Etappe hat Material" % [building.id, stage.display_name])
			assert_gt(stage.work_steps, 0, "%s/%s: Etappe hat Arbeitsschritte" % [building.id, stage.display_name])
			assert_not_null(scene_root.get_node_or_null(stage.part_node), "%s: Teil «%s» in der Szene" % [building.id, stage.part_node])
		scene_root.free()
	for source: GatherSourceData in GameData.get_all_gather_sources():
		_assert_step(source, source.id)


func test_harvest_data_is_complete() -> void:
	var world: WorldData = load("res://data/world/tannental.tres")
	var seeds: Dictionary = {}
	for layer: ScatterLayer in world.scatter_layers:
		assert_false(seeds.has(layer.seed), "%s: eigener «seed» (gehört zur Kennung der Bäume)" % layer.name)
		seeds[layer.seed] = true
		if layer.harvest == null:
			continue
		var data: HarvestData = layer.harvest
		assert_false(layer.follows_vegetation_setting,
			"%s: abbaubar, muss deshalb auf allen Rechnern gleich dicht sein" % layer.name)
		_assert_step(data.first_step, data.id)
		if data.fallen_step != null:
			_assert_step(data.fallen_step, data.id)
			assert_gt(data.height, 0.0, "%s: Höhe für den liegenden Stamm" % data.id)
		for stage: GrowthStage in data.growth:
			if stage.own_step != null:
				_assert_step(stage.own_step, data.id)
		for i: int in range(1, data.growth.size()):
			assert_gt(data.growth[i].scale, data.growth[i - 1].scale, "%s: jede Grösse ist grösser" % data.id)
		if not data.growth.is_empty():
			assert_eq(data.growth[-1].scale, 1.0, "%s: die letzte Grösse ist ausgewachsen" % data.id)
			assert_eq(data.growth[-1].yield_factor, 1.0, "%s: ausgewachsen gibt alles" % data.id)
	assert_eq((load("res://data/harvest/baum.tres") as HarvestData).growth.size(), 4, "vier Wachstumsgrössen")


func _assert_step(step: HarvestStep, where: String) -> void:
	assert_not_null(step.item, "%s: liefert einen Gegenstand" % where)
	assert_false(step.prompt_text.is_empty(), "%s: hat einen Hinweistext" % where)
	assert_lte(step.hits_with_tool, step.hits_by_hand, "%s: Werkzeug macht es nie langsamer" % where)
	assert_true(FigureMoves.is_known(step.hand_move), "%s: Bewegung von Hand" % where)
	assert_true(not step.needs_tool or not step.tools.is_empty(), "%s: braucht ein Werkzeug, nennt aber keines" % where)


func test_tool_levels_get_better() -> void:
	var levels: int = 0
	for item: ItemData in GameData.get_all_items():
		if item.upgrade_of == null:
			continue
		levels += 1
		assert_gt(item.work_power, item.upgrade_of.work_power, "%s: schneller als die Stufe davor" % item.id)
		assert_gt(item.bonus_yield, item.upgrade_of.bonus_yield, "%s: etwas mehr Material" % item.id)
		assert_eq([item.work_move, item.standing_move, item.work_game], [item.upgrade_of.work_move, item.upgrade_of.standing_move, item.upgrade_of.work_game])
		assert_true(GameData.get_all_recipes().any(func(recipe: RecipeData) -> bool: return recipe.result.item == item \
			and recipe.ingredients.any(func(entry: ItemAmount) -> bool: return entry.item == item.upgrade_of)), "%s: aus der Stufe davor" % item.id)
	assert_eq(levels, 6)


## Gesamtkosten der grossen Bauten wie im Konzept (07-belohnung-fortschritt-ressourcen.md).
func test_large_buildings_cost_what_the_concept_says() -> void:
	assert_eq(GameData.get_building("baumhaus").total_stage_costs(), {"holz": 80, "seil": 20, "bretter": 40, "naegel": 10})
	assert_eq(GameData.get_building("aussichtsturm").total_stage_costs(), {"stein": 20, "holz": 120, "bretter": 60, "seil": 30})


func test_anchored_buildings_have_a_hint() -> void:
	for building: BuildingData in GameData.get_all_buildings():
		if not building.anchor.is_empty():
			assert_false(building.anchor_hint.is_empty(), "%s: Hinweis zum Bauplatz" % building.id)


func test_every_station_has_recipes() -> void:
	for station: String in ["werkbank", "feuerstelle", "naehtisch", "backofen"]:
		assert_gt(GameData.get_recipes_for_station(station).size(), 2, "%s: mindestens drei Rezepte" % station)


# Wer alle Zutaten kauft und das Ergebnis verkauft, darf daran nichts verdienen (sonst Geld ohne Spiel).
func test_crafting_is_no_money_machine() -> void:
	for recipe: RecipeData in GameData.get_all_recipes():
		var cost: int = 0
		for ingredient: ItemAmount in recipe.ingredients:
			if ingredient.item.buy_price <= 0:
				cost = 1_000_000  # muss man sammeln
			cost += ingredient.item.buy_price * ingredient.amount
		assert_gte(cost, recipe.result.item.sell_price * recipe.result.amount, recipe.id)


func test_safety_hint_references_exist() -> void:
	for recipe: RecipeData in GameData.get_all_recipes():
		if not recipe.safety_hint_id.is_empty():
			assert_not_null(GameData.get_safety_hint(recipe.safety_hint_id),
				"%s: Sicherheitshinweis %s existiert" % [recipe.id, recipe.safety_hint_id])
	var fire_scene: Node = load("res://scenes/buildings/feuerstelle.tscn").instantiate()
	var fire_hint: String = fire_scene.get("safety_hint_id")
	fire_scene.free()
	assert_not_null(GameData.get_safety_hint(fire_hint), "Feuerstelle hat einen gültigen Sicherheitshinweis")



func test_skill_requirements_are_valid() -> void:
	assert_eq(GameData.unlocks_at("natur", 3), "Pilze sammeln, Aufgabe «Pilze für die Älplermagronen»")
	assert_eq(GameData.unlocks_at("baukunst", 4), "Waldhütte")
	assert_eq(GameData.unlocks_at("natur", 2), "", "keine leeren Versprechen")
	for content: Resource in GameData.get_all_recipes() + GameData.get_all_buildings() + GameData.get_all_quests():
		var skill_id: String = content.get("required_skill")
		if not skill_id.is_empty():
			assert_not_null(GameData.get_skill(skill_id), "%s: Fähigkeit %s existiert" % [content.get("id"), skill_id])


# Niemand soll eine Aufgabe annehmen können, deren Gegenstand er noch nicht beschaffen kann.
func test_quests_never_need_locked_items() -> void:
	for quest: QuestData in GameData.get_all_quests():
		if quest.category in ["main", "daily", "job", "camp"]:
			assert_eq(quest.required_skill, "", "%s: ohne Stufe spielbar" % quest.id)
		for objective: QuestObjective in quest.objectives:
			var item: ItemData = objective.get("item") as ItemData
			if item == null:
				continue
			var is_sold: bool = GameData.get_all_shops().any(func(shop: ShopData) -> bool: return item in shop.items_for_sale)
			if is_sold and not objective is CraftObjective:
				continue
			var locks: Array = GameData.get_all_recipes().filter(func(recipe: RecipeData) -> bool: return recipe.result.item == item)
			if item.id == "pilze":
				locks.append((load("res://data/harvest/waldpilze.tres") as HarvestData).first_step)
			if locks.is_empty():
				continue
			assert_true(locks.any(func(lock: Resource) -> bool:
				return lock.get("required_skill") == "" or (lock.get("required_skill") == quest.required_skill \
					and lock.get("required_level") <= quest.required_level)), "%s: %s ist beschaffbar" % [quest.id, item.id])


func test_progression_data_is_complete() -> void:
	# Konzept 8.2: zehn Fähigkeiten; Quests verteilen ihre XP auf 1–3 davon.
	assert_not_null(GameData.progression)
	assert_eq(GameData.get_all_skills().size(), 10, "zehn Fähigkeiten")
	for quest: QuestData in GameData.get_all_quests():
		assert_gt(quest.reward_xp, 0, "%s: gibt Erfahrung" % quest.id)
		assert_between(quest.reward_skills.size(), 1, 3, "%s: 1–3 Fähigkeiten" % quest.id)
		for skill_id: String in quest.reward_skills:
			assert_not_null(GameData.get_skill(skill_id), "%s: Fähigkeit %s existiert" % [quest.id, skill_id])
	for badge: BadgeData in GameData.get_all_badges():
		if not badge.tasks.is_empty():
			continue  # Stufen-Abzeichen: tests/unit/test_stage_badges.gd
		assert_false(badge.stat.is_empty(), "%s: hat einen Zähler" % badge.id)
		assert_gt(badge.amount, 0, "%s: Ziel grösser als 0" % badge.id)
