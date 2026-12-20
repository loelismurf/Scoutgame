# Geschichtenweber (scripts/story/endless/story_weaver.gd, E-039): Bausteine, Datenregeln, gleiche Quest
# aus gleicher ID, endloser Nachschub, Lage der neuen Orte, Faden im Spielstand.
extends GutTest

const SEED: int = 48213

var _weaver: StoryWeaver


func before_all() -> void:
	_weaver = GameData.story_weaver


func test_building_blocks_are_loaded() -> void:
	assert_not_null(_weaver, "weaver.tres geladen")
	assert_gte(_weaver.themes.size(), 5, "Themen")
	assert_gte(_weaver.plots.size(), 10, "Handlungsbausteine")
	assert_gte(_weaver.sites.size(), 5, "Ortsarten")
	for role: String in [StoryWeaver.ROLE_OPENING, StoryWeaver.ROLE_MIDDLE, StoryWeaver.ROLE_FINALE,
			StoryWeaver.ROLE_DISCOVERY]:
		assert_gte(_weaver._plots_for(role).size(), 2, "mindestens zwei Bausteine für «%s»" % role)
	for npc_id: String in _weaver.config.givers:
		assert_not_null(GameData.get_npc(npc_id), "Figur %s gibt es" % npc_id)
	assert_eq(StoryWeaver.parse("gen_ep_12_3"), {"kind": "ep", "seed": 12, "number": 3})
	assert_true(StoryWeaver.parse("main_1_1").is_empty())


func test_plot_rules() -> void:
	for plot: StoryPlotData in _weaver.plots:
		var kinds: Array[String] = []
		var gathering: int = 0
		for step: StoryPlotStep in plot.steps:
			kinds.append(step.kind)
			if step.kind in ["collect", "bring_giver", "bring_wanderer"]:
				gathering += 1
				assert_false(step.items.is_empty(), "%s: Sammelschritt ohne Gegenstand" % plot.id)
			assert_false(step.description_patterns.is_empty(), "%s: Schritt ohne Text" % plot.id)
		assert_lte(gathering, 1, "%s: höchstens ein Sammelschritt" % plot.id)
		assert_false(plot.title_patterns.is_empty() or plot.offer_patterns.is_empty()
			or plot.completion_patterns.is_empty(), "%s: Titel und Texte" % plot.id)
		if StoryWeaver.ROLE_DISCOVERY in plot.roles:
			assert_false("talk_giver" in kinds or "bring_giver" in kinds,
				"%s: Entdeckungsorte haben keine auslösende Figur" % plot.id)
		else:
			assert_has(kinds, "go_to_site", "%s: Jede Episode führt an einen neuen Ort" % plot.id)


func test_sites_have_task_and_wanderer_spot() -> void:
	for site: StorySiteData in _weaver.sites:
		assert_not_null(site.scene, "%s: Szene" % site.id)
		var node: Node3D = site.scene.instantiate()
		assert_true(node.get_node_or_null("Task") is TaskSpot, "%s: Arbeitsstelle «Task»" % site.id)
		assert_true(node.get_node_or_null("WandererSpot") is Marker3D, "%s: «WandererSpot»" % site.id)
		node.free()


func test_same_id_gives_same_quest() -> void:
	var fresh := StoryWeaver.new(_weaver.config, _weaver.themes, _weaver.plots, _weaver.sites)
	for id: String in [StoryWeaver.episode_id(SEED, 4), StoryWeaver.discovery_id(SEED, 7)]:
		var a: QuestData = _weaver.build_quest(id)
		var b: QuestData = fresh.build_quest(id)
		assert_eq(a.title, b.title, "gleicher Titel")
		assert_eq(a.offer_text, b.offer_text, "gleicher Text")
		assert_eq(a.objectives.size(), b.objectives.size())
		assert_eq(_weaver.describe(id)["position"], fresh.describe(id)["position"], "gleicher Ort")
	assert_eq(GameData.get_quest(StoryWeaver.episode_id(SEED, 4)).title,
		_weaver.build_quest(StoryWeaver.episode_id(SEED, 4)).title, "GameData kennt erfundene Quests")


## Die Geschichte endet nie: 90 Episoden = 30 Geschichten, alle gültig, mit Abwechslung.
func test_story_goes_on_forever() -> void:
	var titles: Dictionary = {}
	var stories: Dictionary = {}
	var places: Dictionary = {}
	for number: int in 90:
		var id: String = StoryWeaver.episode_id(SEED, number)
		var quest: QuestData = _weaver.build_quest(id)
		assert_not_null(quest, "Episode %d" % number)
		if quest == null:
			return
		assert_true(quest.generated)
		assert_eq(quest.category, "main")
		assert_false(quest.title.contains("{") or quest.offer_text.contains("{")
			or quest.completion_text.contains("{"), "%s: alle Platzhalter ersetzt" % quest.title)
		_assert_quest_rules(quest)
		_assert_grammar(quest)
		var plan: Dictionary = _weaver.describe(id)
		assert_eq(plan["role"] == StoryWeaver.ROLE_FINALE, number % 3 == 2, "jede dritte ist ein Finale")
		titles[quest.title] = true
		stories[_weaver.story_title_of(id)] = true
		places[plan["label"]] = true
		if number % 3 == 2:
			assert_gt(quest.reward_xp, _weaver.config.episode_xp, "Finale bringt mehr")
	assert_gte(titles.size(), 12, "abwechslungsreiche Episoden")
	assert_gte(stories.size(), 8, "verschiedene Geschichten")
	assert_gte(places.size(), 40, "viele verschiedene Orte")


func test_no_repeats_until_every_card_was_drawn() -> void:
	var discovery_plots: int = _weaver._plots_for(StoryWeaver.ROLE_DISCOVERY).size()
	var seen: Dictionary = {}
	for number: int in discovery_plots:
		seen[_weaver.describe(StoryWeaver.discovery_id(SEED, number))["plot"]] = true
	assert_eq(seen.size(), discovery_plots, "jeder Entdeckungs-Baustein einmal, bevor einer wiederkommt")
	seen.clear()
	for story: int in _weaver.themes.size():
		seen[_weaver.describe(StoryWeaver.episode_id(SEED, story * 3))["theme"]] = true
	assert_eq(seen.size(), _weaver.themes.size(), "jedes Thema einmal, bevor eines wiederkommt")


func test_story_keeps_its_giver_and_theme() -> void:
	var first: Dictionary = _weaver.describe(StoryWeaver.episode_id(SEED, 3))
	var last: Dictionary = _weaver.describe(StoryWeaver.episode_id(SEED, 5))
	assert_eq(first["theme"], last["theme"], "eine Geschichte, ein Thema")
	assert_eq(first["giver"].id, last["giver"].id, "eine Geschichte, eine auslösende Figur")
	assert_eq(first["values"]["wanderer"], last["values"]["wanderer"], "dieselbe wandernde Figur")
	assert_ne(first["position"], last["position"], "jede Episode an einem anderen Ort")


func test_discoveries_are_endless_and_well_placed() -> void:
	var limit: float = _weaver.config.world.size * 0.5
	for number: int in 40:
		var id: String = StoryWeaver.discovery_id(SEED, number)
		var quest: QuestData = _weaver.build_quest(id)
		assert_not_null(quest, "Entdeckungsort %d" % number)
		if quest == null:
			return
		assert_eq(quest.category, "side")
		_assert_quest_rules(quest)
		_assert_grammar(quest)
		var point: Vector2 = _weaver.describe(id)["position"]
		assert_true(_weaver.is_good_place(point), "%s: flach, frei, nicht im Wasser (%s)" % [id, point])
		assert_lt(absf(point.x), limit, "in der Welt")
		assert_lt(absf(point.y), limit, "in der Welt")
		var distance: float = point.distance_to(_weaver.config.reference_point)
		assert_between(distance, _weaver.config.min_distance - 1.0, _weaver.config.max_distance + 1.0)
		var on_map: Rect2 = Rect2(GameData.map.area_min, GameData.map.area_max - GameData.map.area_min)
		assert_true(on_map.has_point(point), "%s liegt auf der Karte (M)" % id)


func test_dative_forms() -> void:
	assert_eq(StoryWeaver.dative("die alte Mauer am Krähenfels"), "der alten Mauer am Krähenfels")
	assert_eq(StoryWeaver.dative("das verlassene Biwak beim Moosbühl"), "dem verlassenen Biwak beim Moosbühl")
	assert_eq(StoryWeaver.dative("die Quelle beim Moosbühl"), "der Quelle beim Moosbühl")
	assert_eq(StoryWeaver._place_forms("die alte Mauer am Fels")["zum_ort"], "zur alten Mauer am Fels")
	assert_eq(StoryWeaver._place_forms("das alte Biwak am Fels")["Beim_ort"], "Beim alten Biwak am Fels")
	for theme: StoryThemeData in _weaver.themes:
		for keepsake: String in theme.keepsakes:
			assert_true(keepsake.begins_with("die ") or keepsake.begins_with("das "),
				"%s: Fundstück «%s» beginnt mit «die»/«das»" % [theme.id, keepsake])
	for site: StorySiteData in _weaver.sites:
		for label: String in site.label_patterns:
			assert_true(label.begins_with("die ") or label.begins_with("das "),
				"%s: Ortsname «%s» beginnt mit «die»/«das»" % [site.id, label])


func test_wanderer_is_known_by_id() -> void:
	for number: int in 20:
		var plan: Dictionary = _weaver.describe(StoryWeaver.discovery_id(SEED, number))
		var wanderer: NpcData = plan.get("wanderer")
		if wanderer == null:
			continue
		assert_eq(GameData.get_npc(wanderer.id).display_name, wanderer.display_name, "GameData kennt sie")
		return
	fail_test("kein Entdeckungsort mit wandernder Figur in 20 Versuchen")


func test_generated_quests_do_not_fill_the_completed_list() -> void:
	var log := QuestLog.new()
	var inventory := Inventory.new(10)
	var quest: QuestData = _weaver.build_quest(StoryWeaver.discovery_id(SEED, 0))
	assert_true(log.accept(quest))
	for objective: QuestObjective in quest.objectives:
		if objective is CollectObjective or objective is DeliverObjective:
			inventory.add(objective.get("item").id, objective.get("amount"))
	var events: Array[QuestEvent] = []
	for objective: QuestObjective in quest.objectives:
		if objective is TalkObjective or objective is DeliverObjective:
			events.append(QuestEvent.new(QuestEvent.NPC_TALKED, objective.get("npc_id")))
		elif objective is InteractObjective:
			events.append(QuestEvent.new(QuestEvent.OBJECT_INTERACTED, (objective as InteractObjective).interaction_id))
		elif objective is GoToObjective:
			events.append(QuestEvent.new(QuestEvent.LOCATION_REACHED, (objective as GoToObjective).location_id))
		else:
			events.append(QuestEvent.new(QuestEvent.INVENTORY_CHANGED))
	for event: QuestEvent in events:
		log.handle_event(event, inventory)
	assert_false(log.is_active(quest.id), "erledigt")
	assert_false(log.is_completed(quest.id), "nicht in der Liste der erledigten Quests")


func test_thread_saves_only_numbers() -> void:
	var thread := StoryThread.new()
	thread.ensure_seed(SEED)
	thread.ensure_seed(99)
	assert_eq(thread.seed_value, SEED, "Startwert bleibt")
	assert_eq(thread.fill_discoveries(3), [0, 1, 2] as Array[int])
	thread.finish_discovery(1)
	assert_eq(thread.fill_discoveries(3), [3] as Array[int], "ein neuer Ort ersetzt den erledigten")
	thread.finish_episode("Die Zeitkapsel", true, 2)
	thread.finish_episode("A", true, 2)
	thread.finish_episode("B", true, 2)
	var copy := StoryThread.new()
	copy.load_from_dict(thread.to_dict())
	assert_eq(copy.to_dict(), thread.to_dict(), "gleicher Stand nach dem Laden")
	assert_eq(copy.episode, 3)
	assert_eq(copy.chronicle, ["A", "B"] as Array[String], "Chronik gekürzt")


func _assert_quest_rules(quest: QuestData) -> void:
	var types: Dictionary = {}
	var collects: int = 0
	for objective: QuestObjective in quest.objectives:
		types[objective.get_type_name()] = true
		if objective is CollectObjective:
			collects += 1
		assert_false(objective.description.contains("{"), "%s: Zieltext ohne Platzhalter" % quest.id)
	assert_gte(types.size(), 2, "%s: mindestens zwei Zieltypen" % quest.id)
	assert_lte(collects, 1, "%s: höchstens ein Sammelziel" % quest.id)


# Häufige Fehler beim Einsetzen: Präposition mit Dativ vor «die/das» («zu das alte Biwak»).
func _assert_grammar(quest: QuestData) -> void:
	var wrong := RegEx.create_from_string("\\b([Zz]u|[Bb]ei|[Vv]on|[Mm]it|[Aa]us|[Nn]ach) (die|das)\\b")
	var texts: Array[String] = [quest.title, quest.description, quest.offer_text, quest.completion_text]
	for objective: QuestObjective in quest.objectives:
		texts.append(objective.description)
	for text: String in texts:
		assert_null(wrong.search(text), "%s: Grammatik «%s»" % [quest.id, text])
