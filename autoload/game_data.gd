# Lädt beim Start alle Spielinhalte aus data/ und bietet Zugriff per ID (siehe Technik-Kapitel 9.4).
#
# Beispiel: GameData.get_item("holz") → die ItemData aus data/items/holz.tres
#
# Neue Inhalte brauchen keinen Code: Datei in den passenden Ordner legen, fertig.
# Doppelte IDs werden beim Start als Fehler gemeldet (und von tests/unit/test_game_data.gd geprüft).
extends Node

const ITEMS_DIR: String = "res://data/items/"
const WORK_TOOLS_DIR: String = "res://data/work_tools/"
const HANDWORK_DIR: String = "res://data/handwork/"
const RECIPES_DIR: String = "res://data/recipes/"
const BUILDINGS_DIR: String = "res://data/buildings/"
const NPCS_DIR: String = "res://data/npcs/"
const ANIMALS_DIR: String = "res://data/animals/"
const QUESTS_DIR: String = "res://data/quests/"
const GATHERING_DIR: String = "res://data/gathering/"
const HARVEST_DIR: String = "res://data/harvest/"
const SAFETY_HINTS_DIR: String = "res://data/safety_hints/"
const SKILLS_DIR: String = "res://data/skills/"
const BADGES_DIR: String = "res://data/badges/"
const KNOWLEDGE_DIR: String = "res://data/knowledge/"
const NEEDS_DIR: String = "res://data/needs/"
const SHOPS_DIR: String = "res://data/shops/"
const JOBS_DIR: String = "res://data/jobs/"
const STORY_DIR: String = "res://data/story/"
## Bausteine der endlosen Geschichte (Geschichtenweber, E-039)
const ENDLESS_DIR: String = "res://data/story/endless/"
const WEAVER_PATH: String = "res://data/story/endless/weaver.tres"
const LESSONS_DIR: String = "res://data/lessons/"
const HANDBOOK_DIR: String = "res://data/handbook/"
const KNOTS_DIR: String = "res://data/knots/"
const FISH_DIR: String = "res://data/fish/"
const SONGS_DIR: String = "res://data/songs/"
const CHORDS_DIR: String = "res://data/chords/"
const LEISURE_PATH: String = "res://data/balancing/leisure.tres"
const FIRE_GAME_PATH: String = "res://data/minigames/feuer.tres"
const DISCOVERIES_DIR: String = "res://data/discoveries/"
const CAMP_TEMPLATES_DIR: String = "res://data/camps/templates/"
const CAMP_TYPES_DIR: String = "res://data/camps/activity_types/"
const CAMP_DUTIES_DIR: String = "res://data/camps/duties/"
const CAMP_HOSTS_DIR: String = "res://data/camps/hosts/"
const CAMP_MAPPING_PATH: String = "res://data/camps/category_mapping.tres"
const CAMP_RULES_PATH: String = "res://data/camps/camp_rules.tres"
## Selbst exportierte Lagervorlagen (Block E) – im Benutzerordner, damit sie offline spielbar sind.
const CAMP_EXPORTS_DIR: String = "user://camp_templates/"
const MAP_PATH: String = "res://data/map/tannental_map.tres"
const WORLD_MAP_PATH: String = "res://data/map/world_map.tres"
const PFADINAMEN_PATH: String = "res://data/story/pfadinamen.tres"
const RULES_PATH: String = "res://data/balancing/rules.tres"
const PROGRESSION_PATH: String = "res://data/balancing/progression.tres"
const GOOD_DEEDS_PATH: String = "res://data/balancing/good_deeds.tres"
const GUILDS_PATH: String = "res://data/balancing/guilds.tres"
const PROJECTS_PATH: String = "res://data/balancing/projects.tres"
const HOMES_PATH: String = "res://data/balancing/homes.tres"
const GROUPS_PATH: String = "res://data/balancing/groups.tres"
const CHAT_PATH: String = "res://data/balancing/chat.tres"
const HORSES_DIR: String = "res://data/horses/"
const TACK_DIR: String = "res://data/tack/"
const RIDING_PATH: String = "res://data/balancing/riding.tres"
const FEEDBACK_PATH: String = "res://data/balancing/feedback.tres"
const PHOTO_PATH: String = "res://data/balancing/photo.tres"
const BOATS_PATH: String = "res://data/balancing/boats.tres"
const PRANKS_PATH: String = "res://data/balancing/pranks.tres"
const PRANKS_DIR: String = "res://data/pranks/"
const ROLES_DIR: String = "res://data/guilds/roles/"
const GOALS_DIR: String = "res://data/guilds/goals/"
const TIE_TEMPLATES_PATH: String = "res://data/guilds/tie_templates.json"
const LOGO_PARTS_PATH: String = "res://data/guilds/logo_parts.tres"
const GARMENTS_DIR: String = "res://data/looks/garments/"
const UNIFORMS_DIR: String = "res://data/looks/uniforms/"
const LOOK_OPTIONS_PATH: String = "res://data/looks/options.tres"
const DEFAULT_LOOK_PATH: String = "res://data/looks/default_look.tres"
const BLOCKED_WORDS_PATH: String = "res://data/moderation/blocked_words.tres"

## Erfindet die endlose Geschichte und die Entdeckungsorte (scripts/story/endless/story_weaver.gd).
var story_weaver: StoryWeaver
## Allgemeine Regeln (Rucksackgrösse, Reichweiten).
var rules: GameRules
var progression: ProgressionConfig
var good_deeds: GoodDeedConfig
var pfadinamen: PfadinameList
var map: MapData
## Karte des ganzen Landes mit den Dörfern (data/map/world_map.tres)
var world_map: MapData
var camp_rules: CampRules
## Zuordnung eCamp-Kategorie → Aktivitätstyp und Farbe (data/camps/category_mapping.tres)
var camp_mapping: CampCategoryMapping
## Spielerabteilungen: Regeln und Fristen, Logo-Bausteine
var guilds: GuildConfig
## Gemeinsame Bauprojekte: Punkte und Belohnungen
var projects: ProjectConfig
## Pfadiheime und Eigenheime: Regeln und alles, was man dafür bauen kann
var home_config: HomeConfig
var homes: HomeCatalog
## Angeln, Bogenschiessen, Musik
var leisure: LeisureConfig
## Feuer-Minispiel: Handgriffe und Glut
var fire_game: FireGameData
## Spielgruppen, Begleiter, Koop-Mission
var groups: GroupConfig
## Chat, Schnellchat, Emotes, Moderation
var chat: ChatConfig
## Reiten: Gangarten, Pflege, Miete, Reitbeteiligung (Rassen: get_all_breeds, Zubehör: get_all_tack)
var riding: RidingConfig
## Kanu: Miete, Tempo, Rundkurs
var boats: BoatConfig
var pranks: PrankConfig
## Fotomodus: Kamera, Tiere erkennen, Album
var photo: PhotoConfig
## Rückmeldungen: Arten und Grenzen
var feedback: FeedbackConfig
var logo_parts: LogoParts
## Vorlagen für den Krawatteneditor: Muster (TiePattern) mit «name» und «group».
var tie_templates: Array[Dictionary] = []
## Aussehen der Spielfigur: Auswahl und Standard (Kleider: get_all_garments)
var look_options: LookOptions
var default_look: CharacterLook
## Gesperrte Wörter für Namen und Chat
var blocked_words: WordList

# Je ein Wörterbuch ID → Ressource.
var _items: Dictionary = {}
# Werkzeuge, die am Arbeitsplatz bereitliegen: Man hält sie nur in der Hand, sie kommen nie in den Rucksack.
var _work_tools: Dictionary = {}
var _handwork: Dictionary = {}
var _recipes: Dictionary = {}
var _buildings: Dictionary = {}
var _npcs: Dictionary = {}
var _animals: Dictionary = {}
var _quests: Dictionary = {}
var _gather_sources: Dictionary = {}
var _harvests: Dictionary = {}
var _safety_hints: Dictionary = {}
var _skills: Dictionary = {}
var _badges: Dictionary = {}
var _knowledge: Dictionary = {}
var _needs: Dictionary = {}
var _shops: Dictionary = {}
var _jobs: Dictionary = {}
var _chapters: Array[StoryChapterData] = []
var _knots: Dictionary = {}
var _lessons: Dictionary = {}
var _handbook: Dictionary = {}
var _discoveries: Dictionary = {}
var _fish: Dictionary = {}
var _songs: Dictionary = {}
var _chords: Dictionary = {}
var _camp_types: Dictionary = {}
var _camp_templates: Dictionary = {}
var _camp_duties: Dictionary = {}
var _camp_hosts: Dictionary = {}
var _roles: Dictionary = {}
var _goals: Dictionary = {}
var _breeds: Dictionary = {}
var _tack: Dictionary = {}
var _pranks: Dictionary = {}
var _garments: Dictionary = {}
var _uniforms: Dictionary = {}


func _ready() -> void:
	reload()


## Liest alle Dateien neu ein (wird beim Start automatisch aufgerufen).
func reload() -> void:
	rules = load(RULES_PATH) as GameRules
	progression = load(PROGRESSION_PATH) as ProgressionConfig
	good_deeds = load(GOOD_DEEDS_PATH) as GoodDeedConfig
	pfadinamen = load(PFADINAMEN_PATH) as PfadinameList
	map = load(MAP_PATH) as MapData
	world_map = load(WORLD_MAP_PATH) as MapData
	camp_rules = load(CAMP_RULES_PATH) as CampRules
	guilds = load(GUILDS_PATH) as GuildConfig
	projects = load(PROJECTS_PATH) as ProjectConfig
	home_config = load(HOMES_PATH) as HomeConfig
	fire_game = load(FIRE_GAME_PATH) as FireGameData
	groups = load(GROUPS_PATH) as GroupConfig
	chat = load(CHAT_PATH) as ChatConfig
	logo_parts = load(LOGO_PARTS_PATH) as LogoParts
	_load_tie_templates()
	blocked_words = load(BLOCKED_WORDS_PATH) as WordList
	look_options = load(LOOK_OPTIONS_PATH) as LookOptions
	default_look = load(DEFAULT_LOOK_PATH) as CharacterLook
	_roles = _load_by_id(ROLES_DIR)
	_goals = _load_by_id(GOALS_DIR)
	riding = load(RIDING_PATH) as RidingConfig
	boats = load(BOATS_PATH) as BoatConfig
	pranks = load(PRANKS_PATH) as PrankConfig
	_pranks = _load_by_id(PRANKS_DIR)
	photo = load(PHOTO_PATH) as PhotoConfig
	feedback = load(FEEDBACK_PATH) as FeedbackConfig
	_breeds = _load_by_id(HORSES_DIR)
	_tack = _load_by_id(TACK_DIR)
	_garments = _load_by_id(GARMENTS_DIR)
	_uniforms = _load_by_id(UNIFORMS_DIR)
	_items = _load_by_id(ITEMS_DIR)
	_work_tools = _load_by_id(WORK_TOOLS_DIR)
	_handwork = _load_by_id(HANDWORK_DIR)
	homes = HomeCatalog.new(get_item)
	_recipes = _load_by_id(RECIPES_DIR)
	_buildings = _load_by_id(BUILDINGS_DIR)
	_npcs = _load_by_id(NPCS_DIR)
	_animals = _load_by_id(ANIMALS_DIR)
	_quests = _load_by_id(QUESTS_DIR)
	_gather_sources = _load_by_id(GATHERING_DIR)
	_harvests = _load_by_id(HARVEST_DIR)
	_safety_hints = _load_by_id(SAFETY_HINTS_DIR)
	_skills = _load_by_id(SKILLS_DIR)
	_badges = _load_by_id(BADGES_DIR)
	_knowledge = _load_by_id(KNOWLEDGE_DIR)
	_needs = _load_by_id(NEEDS_DIR)
	_shops = _load_by_id(SHOPS_DIR)
	_jobs = _load_by_id(JOBS_DIR)
	_knots = _load_by_id(KNOTS_DIR)
	_lessons = _load_by_id(LESSONS_DIR)
	_handbook = _load_by_id(HANDBOOK_DIR)
	_discoveries = _load_by_id(DISCOVERIES_DIR)
	_fish = _load_by_id(FISH_DIR)
	_songs = _load_by_id(SONGS_DIR)
	_chords = _load_by_id(CHORDS_DIR)
	leisure = load(LEISURE_PATH) as LeisureConfig
	_load_camps()
	_chapters.clear()
	for path: String in list_resource_files(STORY_DIR):
		var chapter := load(path) as StoryChapterData
		if chapter != null:
			_chapters.append(chapter)
	_chapters.sort_custom(func(a: StoryChapterData, b: StoryChapterData) -> bool: return a.number < b.number)
	story_weaver = _load_weaver()


func get_item(id: String) -> ItemData:
	return _items.get(id) as ItemData


## Werkzeug, das am Arbeitsplatz bereitliegt (data/work_tools/), z. B. die Schermaschine.
func get_work_tool(id: String) -> ItemData:
	return _work_tools.get(id) as ItemData


## Wie man hier arbeitet (data/handwork/): Bewegung und Werkzeug. place: Kennung der Arbeitsstelle, «craft:<Station>» oder
## «horse:<was>». null = keine besondere Tätigkeit.
func get_handwork(place: String) -> Handwork:
	if place.is_empty():
		return null
	for work: Handwork in _handwork.values():
		if work.fits(place):
			return work
	return null


func get_all_handwork() -> Array[Handwork]:
	var result: Array[Handwork] = []
	result.assign(_handwork.values())
	return result


func get_recipe(id: String) -> RecipeData:
	return _recipes.get(id) as RecipeData


## Auch Bauelemente für Heime («heim_…»). In get_all_buildings kommen sie nicht vor.
func get_building(id: String) -> BuildingData:
	var building: BuildingData = _buildings.get(id) as BuildingData
	return building if building != null else homes.get_element(id)


## Auch wandernde Figuren der endlosen Geschichte («gen_wd_…») – die erfindet der Geschichtenweber.
func get_npc(id: String) -> NpcData:
	var npc: NpcData = _npcs.get(id) as NpcData
	if npc == null and StoryWeaver.is_generated(id) and story_weaver != null:
		return story_weaver.wanderer_for(id)
	return npc


## Auch erfundene Quests der endlosen Geschichte («gen_…») – die rechnet der Geschichtenweber aus der ID.
func get_quest(id: String) -> QuestData:
	var quest: QuestData = _quests.get(id) as QuestData
	if quest == null and StoryWeaver.is_generated(id) and story_weaver != null:
		return story_weaver.build_quest(id)
	return quest


## Die letzte Hauptaufgabe der Geschichte aus Dateien. Danach erzählt der Geschichtenweber weiter.
func get_last_story_quest() -> String:
	for index: int in range(_chapters.size() - 1, -1, -1):
		if not _chapters[index].quest_ids.is_empty():
			return _chapters[index].quest_ids[-1]
	return ""


func get_safety_hint(id: String) -> SafetyHintData:
	return _safety_hints.get(id) as SafetyHintData


func get_fish(id: String) -> FishData:
	return _fish.get(id) as FishData


## Alle Fischarten in der Reihenfolge des Fischbuchs.
func get_all_fish() -> Array[FishData]:
	var result: Array[FishData] = []
	result.assign(_fish.values())
	result.sort_custom(func(a: FishData, b: FishData) -> bool: return a.order < b.order)
	return result


func get_song(id: String) -> SongData:
	return _songs.get(id) as SongData


func get_all_songs() -> Array[SongData]:
	var result: Array[SongData] = []
	result.assign(_songs.values())
	result.sort_custom(func(a: SongData, b: SongData) -> bool: return a.order < b.order)
	return result


func get_chord(id: String) -> ChordData:
	return _chords.get(id) as ChordData


func get_all_chords() -> Array[ChordData]:
	var result: Array[ChordData] = []
	result.assign(_chords.values())
	result.sort_custom(func(a: ChordData, b: ChordData) -> bool: return a.order < b.order)
	return result


func get_skill(id: String) -> SkillData:
	return _skills.get(id) as SkillData


## Wissensfrage zu einer Abzeichen-Aufgabe.
func get_knowledge(id: String) -> KnowledgeData:
	return _knowledge.get(id) as KnowledgeData


func get_badge(id: String) -> BadgeData:
	return _badges.get(id) as BadgeData


func get_need(id: String) -> NeedData:
	return _needs.get(id) as NeedData


func get_all_shops() -> Array[ShopData]:
	var result: Array[ShopData] = []
	result.assign(_shops.values())
	return result


func get_shop(id: String) -> ShopData:
	return _shops.get(id) as ShopData


func get_job(id: String) -> JobData:
	return _jobs.get(id) as JobData


func get_role(id: String) -> RoleData:
	return _roles.get(id) as RoleData


## Gemeinsames Ziel einer Kleingruppe.
func get_goal(id: String) -> SubgroupGoal:
	return _goals.get(id) as SubgroupGoal


func get_all_goals() -> Array[SubgroupGoal]:
	var result: Array[SubgroupGoal] = []
	for goal: SubgroupGoal in _goals.values():
		result.append(goal)
	result.sort_custom(func(a: SubgroupGoal, b: SubgroupGoal) -> bool: return a.display_name < b.display_name)
	return result


## Alle Rollen, Abteilungsleitung zuerst.
func get_all_roles() -> Array[RoleData]:
	var result: Array[RoleData] = []
	for role: RoleData in _roles.values():
		result.append(role)
	result.sort_custom(func(a: RoleData, b: RoleData) -> bool: return a.order < b.order)
	return result


func get_all_needs() -> Array:
	return _needs.values()


## Alle Kapitel der Hauptgeschichte, nach Nummer sortiert.
func get_story_chapters() -> Array[StoryChapterData]:
	return _chapters


## Das Kapitel, zu dem eine Hauptaufgabe gehört (oder null).
func get_chapter_of_quest(quest_id: String) -> StoryChapterData:
	for chapter: StoryChapterData in _chapters:
		if quest_id in chapter.quest_ids:
			return chapter
	return null


func get_camp_template(id: String) -> CampTemplate:
	return _camp_templates.get(id) as CampTemplate


func get_all_camp_templates() -> Array:
	return _camp_templates.values()


## Vorlagen, die alle wählen dürfen: ausgelieferte und exportierte (ohne Lager anderer aus eCamp und ohne offene Lager).
func get_offline_camp_templates() -> Array[CampTemplate]:
	var result: Array[CampTemplate] = []
	for template: CampTemplate in _camp_templates.values():
		if template.source != CampTemplate.SOURCE_ECAMP and template.host_id.is_empty():
			result.append(template)
	return result


## Gastgeber offener Lager (data/camps/hosts/) oder null.
func get_camp_host(id: String) -> CampHostData:
	return _camp_hosts.get(id) as CampHostData


## Der Gastgeber, dessen Lager diese Figur leitet (oder null).
func get_camp_host_of_npc(npc_id: String) -> CampHostData:
	for host: CampHostData in _camp_hosts.values():
		if host.leader_npc == npc_id:
			return host
	return null


## Die offenen Lager eines Gastgebers, in der Reihenfolge der Dateinamen.
func get_open_camps(host_id: String) -> Array[CampTemplate]:
	var result: Array[CampTemplate] = []
	for template: CampTemplate in _camp_templates.values():
		if template.host_id == host_id and not host_id.is_empty():
			result.append(template)
	return result


func get_camp_activity_type(id: String) -> CampActivityType:
	return _camp_types.get(id) as CampActivityType


func get_camp_duty(id: String) -> CampDutyData:
	return _camp_duties.get(id) as CampDutyData


## Alle Ämtli (data/camps/duties/), in der Reihenfolge fürs Lagerfenster.
func get_camp_duties() -> Array[CampDutyData]:
	var result: Array[CampDutyData] = []
	for duty: CampDutyData in _camp_duties.values():
		result.append(duty)
	result.sort_custom(func(a: CampDutyData, b: CampDutyData) -> bool: return a.order < b.order)
	return result


# Lagervorlagen (JSON, eCamp-Format) lesen: ausgeliefert (data/camps/templates/) und selbst exportiert
# (user://camp_templates/). Lager aus eCamp kommen zur Laufzeit über register_camp_template() dazu.
func _load_tie_templates() -> void:
	tie_templates.clear()
	for template: Variant in JSON.parse_string(FileAccess.get_file_as_string(TIE_TEMPLATES_PATH)):
		if TiePattern.checked(template).is_empty():
			push_error("GameData: Krawattenvorlage unbrauchbar: %s" % str(template).left(80))
			continue
		tie_templates.append(template)


func _load_camps() -> void:
	_camp_types = _load_by_id(CAMP_TYPES_DIR)
	_camp_duties = _load_by_id(CAMP_DUTIES_DIR)
	_camp_hosts = _load_by_id(CAMP_HOSTS_DIR)
	_camp_templates.clear()
	camp_mapping = load(CAMP_MAPPING_PATH) as CampCategoryMapping
	for dir_path: String in [CAMP_TEMPLATES_DIR, CAMP_EXPORTS_DIR]:
		if not DirAccess.dir_exists_absolute(dir_path):
			continue
		for file_name: String in DirAccess.get_files_at(dir_path):
			if not file_name.ends_with(".json"):
				continue
			var template: CampTemplate = CampTemplate.load_from_file(dir_path + file_name, camp_mapping)
			if template == null:
				continue
			if dir_path == CAMP_EXPORTS_DIR:
				template.source = CampTemplate.SOURCE_EXPORT
			register_camp_template(template)


## Eine Lagervorlage bekannt machen und aus jeder Aktivität eine Mission (Quest der Kategorie «camp»)
## machen. Die Missionen stehen damit wie alle Quests in GameData und im Spielstand.
## Gibt false zurück, wenn die Vorlage unbrauchbar ist (keine ID, unbekannter Aktivitätstyp).
func register_camp_template(template: CampTemplate) -> bool:
	if template == null or template.id.is_empty():
		return false
	var ok: bool = true
	for activity: Dictionary in template.activities:
		var type: CampActivityType = get_camp_activity_type(activity["activity_type"])
		if type == null:
			push_error("GameData: Aktivitätstyp «%s» fehlt (Lager %s)." % [activity["activity_type"], template.id])
			ok = false
			continue
		var mission := QuestData.new()
		mission.id = template.mission_id(activity["id"])
		mission.title = activity["title"]
		mission.description = tr("%s · %s") % [template.title, template.categories.get(activity["category"], "")]
		mission.category = "camp"
		mission.offer_text = type.description
		mission.completion_text = "Programmpunkt geschafft!"
		mission.objectives = type.objectives
		mission.repeatable = true
		mission.reward_xp = type.reward_xp
		mission.reward_skills = type.reward_skills
		_quests[mission.id] = mission
	_camp_templates[template.id] = template
	return ok


func get_lesson(id: String) -> LessonData:
	return _lessons.get(id) as LessonData


## Alle Kurse eines Themas der Reihe nach (leeres Thema = alle).
func get_lessons(topic: String = "") -> Array[LessonData]:
	var result: Array[LessonData] = []
	for lesson: LessonData in _lessons.values():
		if topic.is_empty() or lesson.topic == topic:
			result.append(lesson)
	result.sort_custom(func(a: LessonData, b: LessonData) -> bool:
		return a.order_index < b.order_index if a.topic == b.topic else a.topic < b.topic)
	return result


func get_handbook_page(id: String) -> HandbookPage:
	return _handbook.get(id) as HandbookPage


## Alle Seiten des Pfadibüchleins, von vorne nach hinten.
func get_handbook_pages() -> Array[HandbookPage]:
	var result: Array[HandbookPage] = []
	result.assign(_handbook.values())
	result.sort_custom(func(a: HandbookPage, b: HandbookPage) -> bool: return a.order_index < b.order_index)
	return result


## Die Seite, auf der die Antwort auf eine Wissensfrage steht (null = keine).
func get_handbook_page_for(question_id: String) -> HandbookPage:
	for page: HandbookPage in _handbook.values():
		if question_id in page.questions:
			return page
	return null


func get_knot(id: String) -> KnotData:
	return _knots.get(id) as KnotData


## Alle Knoten in der Reihenfolge der Knotenkunde.
func get_all_knots() -> Array[KnotData]:
	var knots: Array[KnotData] = []
	for knot: KnotData in _knots.values():
		knots.append(knot)
	knots.sort_custom(func(a: KnotData, b: KnotData) -> bool: return a.order_index < b.order_index)
	return knots


func get_all_jobs() -> Array:
	return _jobs.values()


## Der Laden, dessen Theke diese Figur betreut (oder null).
func get_shop_of_npc(npc_id: String) -> ShopData:
	for shop: ShopData in _shops.values():
		if shop.npc_id == npc_id:
			return shop
	return null


## Der Job, zu dem diese Schicht-Quest gehört (oder null).
func get_job_of_quest(quest_id: String) -> JobData:
	for job: JobData in _jobs.values():
		if job.shift_quest != null and job.shift_quest.id == quest_id:
			return job
	return null


## Alle Aufgaben für das Gute-Tat-Brett (Quests der Kategorie «daily»), nach ID sortiert.
func get_good_deed_pool() -> Array[QuestData]:
	var result: Array[QuestData] = []
	for quest: QuestData in _quests.values():
		if quest.category == "daily":
			result.append(quest)
	result.sort_custom(func(a: QuestData, b: QuestData) -> bool: return a.id < b.id)
	return result


## Alle Fähigkeiten in Anzeige-Reihenfolge.
func get_all_skills() -> Array[SkillData]:
	var result: Array[SkillData] = []
	for skill: SkillData in _skills.values():
		result.append(skill)
	result.sort_custom(func(a: SkillData, b: SkillData) -> bool: return a.order < b.order)
	return result


## Was eine Fähigkeit freischaltet: Stufe → Namen der Inhalte. Kommt aus required_skill und required_level der
## Rezepte, Baupläne, Sammelstellen und Quests – so verspricht das Spiel nur, was es wirklich gibt.
func unlocks_of(skill_id: String) -> Dictionary[int, PackedStringArray]:
	var unlocks: Dictionary[int, PackedStringArray] = {}
	var steps: Array = _gather_sources.values()
	for harvest: HarvestData in _harvests.values():
		steps.append_array([harvest.first_step, harvest.fallen_step])
	for content: Resource in _recipes.values() + _buildings.values() + steps + _quests.values():
		if content == null or content.get(&"required_skill") != skill_id:
			continue
		var level: int = content.get(&"required_level")
		var names: PackedStringArray = unlocks.get(level, PackedStringArray())
		names.append(_unlock_name(content))
		unlocks[level] = names
	return unlocks


## Freischaltungen auf genau dieser Stufe als Text, z. B. «Beil machen, Pickel machen» (leer = keine).
func unlocks_at(skill_id: String, level: int) -> String:
	return ", ".join(unlocks_of(skill_id).get(level, PackedStringArray()))


## Bedingung als Text, z. B. «Handwerk Stufe 2».
func skill_text(skill_id: String, level: int) -> String:
	var skill: SkillData = get_skill(skill_id)
	return tr("%s Stufe %d") % [tr(skill.display_name) if skill != null else skill_id, level]


func _unlock_name(content: Resource) -> String:
	if content is HarvestStep:
		return tr((content as HarvestStep).prompt_text)
	if content is QuestData:
		return tr("Aufgabe «%s»") % tr((content as QuestData).title)
	return tr(content.get(&"display_name"))


## Alle Abzeichen in Anzeige-Reihenfolge.
func get_all_badges() -> Array[BadgeData]:
	var result: Array[BadgeData] = []
	for badge: BadgeData in _badges.values():
		result.append(badge)
	result.sort_custom(func(a: BadgeData, b: BadgeData) -> bool: return a.order < b.order)
	return result


## Kleidungsstück der Spielfigur per ID (data/looks/garments/).
func get_garment(id: String) -> GarmentData:
	return _garments.get(id)


## Alle Kleider für einen Platz am Körper, in Anzeige-Reihenfolge.
func get_garments_for(slot: StringName) -> Array[GarmentData]:
	var result: Array[GarmentData] = []
	for garment: GarmentData in _garments.values():
		if garment.slot == slot:
			result.append(garment)
	result.sort_custom(func(a: GarmentData, b: GarmentData) -> bool: return a.order < b.order)
	return result


## Pferderasse per ID (data/horses/).
func get_breed(id: String) -> HorseBreed:
	return _breeds.get(id) as HorseBreed


## Alle Rassen in Anzeige-Reihenfolge.
func get_all_breeds() -> Array[HorseBreed]:
	var result: Array[HorseBreed] = []
	result.assign(_breeds.values())
	result.sort_custom(func(a: HorseBreed, b: HorseBreed) -> bool: return a.order < b.order)
	return result


## Sattel, Zaum, Putzzeug … per ID (data/tack/).
func get_tack(id: String) -> TackData:
	return _tack.get(id) as TackData


func get_prank(id: String) -> PrankData:
	return _pranks.get(id) as PrankData


## Alle Streiche für Haustüren oder für Mitspielende, in Anzeige-Reihenfolge.
func get_pranks(target: PrankData.Target) -> Array[PrankData]:
	var result: Array[PrankData] = []
	for prank: PrankData in _pranks.values():
		if prank.target == target:
			result.append(prank)
	result.sort_custom(func(a: PrankData, b: PrankData) -> bool: return a.order < b.order)
	return result


## Alles Zubehör in Anzeige-Reihenfolge; category leer = alles.
func get_all_tack(category: String = "") -> Array[TackData]:
	var result: Array[TackData] = []
	for tack: TackData in _tack.values():
		if category.is_empty() or tack.category == category:
			result.append(tack)
	var categories: Array = TackData.CATEGORIES.keys()
	result.sort_custom(func(a: TackData, b: TackData) -> bool:
		return a.order < b.order if a.category == b.category else categories.find(a.category) < categories.find(b.category))
	return result


## Uniform einer Stufe per ID (data/looks/uniforms/).
func get_uniform(id: String) -> UniformData:
	return _uniforms.get(id) as UniformData


## Alle Uniformen in Anzeige-Reihenfolge.
func get_all_uniforms() -> Array[UniformData]:
	var result: Array[UniformData] = []
	result.assign(_uniforms.values())
	result.sort_custom(func(a: UniformData, b: UniformData) -> bool: return a.order < b.order)
	return result


## Entdeckungsort per ID (data/discoveries/).
func get_discovery(id: String) -> DiscoveryData:
	return _discoveries.get(id) as DiscoveryData


## Alle Entdeckungsorte, sortiert nach Name.
func get_all_discoveries() -> Array[DiscoveryData]:
	var result: Array[DiscoveryData] = []
	for discovery: DiscoveryData in _discoveries.values():
		result.append(discovery)
	result.sort_custom(func(a: DiscoveryData, b: DiscoveryData) -> bool: return a.display_name < b.display_name)
	return result


func get_all_items() -> Array:
	return _items.values()


func get_all_recipes() -> Array:
	return _recipes.values()


func get_all_buildings() -> Array:
	return _buildings.values()


func get_all_npcs() -> Array:
	return _npcs.values()


func get_animal(id: String) -> AnimalData:
	return _animals.get(id) as AnimalData


func get_all_animals() -> Array[AnimalData]:
	var result: Array[AnimalData] = []
	result.assign(_animals.values())
	return result


func get_all_quests() -> Array:
	return _quests.values()


func get_all_gather_sources() -> Array:
	return _gather_sources.values()


## Alles, was man in der freien Natur abbaut (data/harvest).
func get_all_harvests() -> Array:
	return _harvests.values()


## Alle Rezepte, die man an dieser Station herstellen kann (sortiert nach Name).
func get_recipes_for_station(station_id: String) -> Array[RecipeData]:
	var result: Array[RecipeData] = []
	for recipe: RecipeData in _recipes.values():
		if recipe.station_id == station_id:
			result.append(recipe)
	result.sort_custom(func(a: RecipeData, b: RecipeData) -> bool: return a.display_name < b.display_name)
	return result


## Alle Ressourcen-Dateien eines Ordners (inkl. Unterordner) laden, nach «id» sortiert ablegen.
func _load_by_id(dir_path: String) -> Dictionary:
	var by_id: Dictionary = {}
	for path: String in list_resource_files(dir_path):
		var resource: Resource = load(path)
		var id: String = resource.get("id") if resource != null else ""
		if id.is_empty():
			push_error("GameData: %s hat keine id." % path)
		elif by_id.has(id):
			push_error("GameData: Doppelte id «%s» in %s." % [id, path])
		else:
			by_id[id] = resource
	return by_id


## Pfade aller .tres-Dateien eines Ordners, rekursiv. Öffentlich, damit Tests sie nutzen können.
func _load_weaver() -> StoryWeaver:
	var config := load(WEAVER_PATH) as StoryWeaverConfig
	if config == null:
		return null
	var themes: Array[StoryThemeData] = []
	var plots: Array[StoryPlotData] = []
	var sites: Array[StorySiteData] = []
	for path: String in list_resource_files(ENDLESS_DIR):
		var resource: Resource = load(path)
		if resource is StoryThemeData:
			themes.append(resource)
		elif resource is StoryPlotData:
			plots.append(resource)
		elif resource is StorySiteData:
			sites.append(resource)
	# Feste Reihenfolge (nach Dateipfad) – sonst würfelt der Weber auf jedem Rechner anders.
	themes.sort_custom(func(a: Resource, b: Resource) -> bool: return a.resource_path < b.resource_path)
	plots.sort_custom(func(a: Resource, b: Resource) -> bool: return a.resource_path < b.resource_path)
	sites.sort_custom(func(a: Resource, b: Resource) -> bool: return a.resource_path < b.resource_path)
	return StoryWeaver.new(config, themes, plots, sites)


static func list_resource_files(dir_path: String) -> Array[String]:
	var files: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return files
	for sub_dir: String in dir.get_directories():
		files.append_array(list_resource_files(dir_path.path_join(sub_dir)))
	for file_name: String in dir.get_files():
		# Im exportierten Spiel heissen die Dateien «xyz.tres.remap» – das Suffix abschneiden.
		var clean_name: String = file_name.trim_suffix(".remap")
		if clean_name.ends_with(".tres"):
			files.append(dir_path.path_join(clean_name))
	return files
