# Ein Dorf im offenen Land, wie man es sieht: stellt auf, was im Plan steht (SettlementPlan, vom WildPlanner).
#
# Das Dorf wächst mit den Spieltagen. Vor der Gründung steht nur ein Bauplatz mit Tafel da, danach kommen Platz, Schilder,
# Leute und die ersten Häuser, später alle paar Tage ein weiteres Haus. Wie viele es sind, folgt allein aus Spieltag und
# Plan – Server und Mitspieler sehen darum dasselbe, ohne dass etwas übertragen wird.
class_name Settlement
extends Node3D

## Umkreis einer Tierweide am Dorfrand (Meter).
const PASTURE_RADIUS: float = 7.0
const GROUP: StringName = &"settlements"
## Statistik, in der entdeckte Dörfer gezählt werden (Abzeichen, Aufgaben).
const COUNTER: String = "villages"
const PLACES: String = "res://assets/models/places/"
const PROPS: String = "res://assets/models/props/"
const NPC_SCENE: String = "res://scenes/npc/npc.tscn"
const TREE_SCENE: String = "res://scenes/world/nature/tree_leaf.tscn"
const BENCH_SCENE: String = "res://scenes/world/landmarks/rastbank.tscn"
const MARKET_SCENE: String = "res://scenes/world/landmarks/marktstand.tscn"
const BOARD_SCENE: String = "res://scenes/interactables/deed_board.tscn"
const TASK_SCENE: String = "res://scenes/interactables/task_point.tscn"
const LEAVES_SCENE: String = "res://scenes/interactables/task_leaves.tscn"
const TRAIL_SIGN_SCENE: String = "res://scenes/world/landmarks/wegweiser.tscn"
const SMOKE_SCENE: String = "res://scenes/effects/chimney_smoke.tscn"
const FOUNTAIN_SCENE: String = "res://scenes/world/places/village_fountain.tscn"
const TROUGH_SCENE: String = "res://scenes/world/places/alp_trough.tscn"
## So viel Platz braucht der Marktstand rundherum (Meter).
const FIRE_SCENE: String = "res://scenes/buildings/feuerstelle.tscn"
const STABLE_SCENE: String = "res://scenes/horses/horse_stable.tscn"
const PRANK_DOOR_SCENE: String = "res://scenes/pranks/prank_door.tscn"
const LESSON_SCENE: String = "res://scenes/interactables/lesson_post.tscn"
## Der Dorfkern: An dieser Werkbank darf jeder herstellen, auch wer kein eigenes Grundstück hat.
const WORKBENCH_SCENE: String = "res://scenes/interactables/workbench.tscn"
## Vereinsleben in jedem Dorf (Szenen) und was grössere Dörfer zusätzlich haben.
const SCOUT_CORNER: Array[String] = ["res://scenes/guilds/guild_board.tscn", "res://scenes/interactables/knot_table.tscn"]
const SCOUT_CORNER_VILLAGE: Array[String] = ["res://scenes/interactables/rest_log.tscn", "res://scenes/camp/camp_board.tscn", "res://scenes/interactables/song_spot.tscn"]
## Quest-Kennung der Feuerstelle im Dorf (Ziel «fire:vereinsfeuer»).
const FIRE_ID: String = "vereinsfeuer"
const CORNER_ROOM: float = 2.6
## So weit weiter aussen wird gesucht, wenn auf dem Kreis kein Platz ist (Meter).
const CORNER_RINGS: Array[float] = [0.0, 1.3, 2.6, 4.0, 5.5, 7.0]
## Abstand zu den Wänden eines Hauses, und so viel mehr vor der Haustür.
const HOUSE_ROOM: float = 1.8
const DOOR_ROOM: float = 2.0
const STALL_ROOM: float = 3.0
## Steht jemand so nah an einem Bauplatz, wartet das neue Haus, bis der Platz frei ist.
const LOT_FREE_DISTANCE: float = 14.0
const CHECK_SECONDS: float = 3.0
## Kreis um die Dorfmitte, auf dem die Leute spazieren (die Häuser stehen weiter aussen).
const STROLL_RADIUS: Dictionary[SettlementPlan.Kind, float] = {
	SettlementPlan.Kind.VILLAGE: 10.5, SettlementPlan.Kind.HAMLET: 5.4, SettlementPlan.Kind.ALP: 5.4}

var plan: SettlementPlan
var config: WildlandData

var _houses: int = 0
var _houses_at_load: int = 0
var _is_founded: bool = false
# Was von der Gründung noch fehlt; im Spiel ein Schritt pro Bild.
var _steps: Array[Callable] = []
var _building_site: Node3D = null
# Stellen (Meter ab Dorfmitte), an denen schon etwas steht
var _taken: Array[Vector2] = []
var _check_timer: float = 0.0
var _clock: WorldClock = null


static func create(settlement: SettlementPlan, wildland: WildlandData) -> Settlement:
	var village := Settlement.new()
	village.plan = settlement
	village.config = wildland
	village.name = settlement.id().replace("-", "m")
	return village


func _ready() -> void:
	add_to_group(GROUP)
	position = Vector3(plan.center.x, plan.height, plan.center.y)
	_clock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	_houses_at_load = plan.houses_on(today(), config)


# Pro Bild höchstens ein Haus oder ein Schritt der Gründung, damit das Laden eines Dorfes nicht ruckelt.
func _process(delta: float) -> void:
	if _is_founded and not _steps.is_empty():
		_next_step()
		return
	if not _is_founded and today() >= plan.founded_day:
		_begin()
		return
	_check_timer -= delta
	if _check_timer <= 0.0 and not grow(today()):
		_check_timer = CHECK_SECONDS


## Der laufende Spieltag (0 ohne Spieluhr).
func today() -> int:
	return _clock.day() if _clock != null else 0


## Zahl der Häuser, die gerade stehen.
func house_count() -> int:
	return _houses


## Baut, was an diesem Spieltag dazugehört: höchstens einen Schritt. false = nichts (mehr) zu tun.
func grow(day: int) -> bool:
	if day < plan.founded_day:
		if _building_site == null:
			_add_building_site()
		return false
	if not _is_founded:
		_begin()
	if not _steps.is_empty():
		while not _steps.is_empty():
			_next_step()
		return true
	if _houses >= plan.houses_on(day, config) or not _may_build(_houses):
		return false
	_add_house(plan.lots[_houses], _houses)
	_houses += 1
	return true


# Häuser, die beim Laden schon da sein müssen, kommen sofort. Ein neues Haus wartet, bis niemand im Weg steht.
func _may_build(index: int) -> bool:
	if index < _houses_at_load:
		return true
	var place: Vector2 = plan.lots[index].place - plan.center
	for node: Node in get_tree().get_nodes_in_group(Player.LOCAL_GROUP):
		var human: Vector3 = (node as Node3D).global_position - global_position
		if Vector2(human.x, human.z).distance_to(place) < LOT_FREE_DISTANCE:
			return false
	return true


func _next_step() -> void:
	_steps.pop_front().call()


# Die Reihenfolge ist wichtig: Jeder Schritt belegt Plätze (_taken) und zieht Zufallszahlen, von denen die nächsten abhängen.
func _begin() -> void:
	_is_founded = true
	if _building_site != null:
		_building_site.queue_free()
		_building_site = null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(plan.id())
	_steps = [_add_stable, _add_middle.bind(rng)]
	for index: int in 3 if plan.kind == SettlementPlan.Kind.VILLAGE else 1:
		_steps.append(_add_tree.bind(rng, index))
	_steps.append_array([_add_signs, _add_market, _add_scout_corner, _add_people.bind(rng), _add_animals.bind(rng), _add_discovery, _refresh_markers])


# Brunnen oder Trog, Bank, Laterne und Briefkasten.
func _add_middle(rng: RandomNumberGenerator) -> void:
	match plan.kind:
		SettlementPlan.Kind.VILLAGE:
			_put(PLACES + "lw_plaza.glb", Vector2.ZERO, 0.0)
			var turn: float = rng.randf() * TAU
			_put(FOUNTAIN_SCENE, Vector2.ZERO, turn)
			_add_leaves(Vector2.ZERO, turn, false)
			_put(BOARD_SCENE, _beside_roads(_stroll_radius() + 1.8, 5.3), 0.0, true)
		_:
			var trough: Vector2 = _beside_roads(3.4, 0.2)
			var trough_turn: float = rng.randf() * TAU
			_put(TROUGH_SCENE, trough, trough_turn)
			_add_leaves(trough, trough_turn, true)
	_put(BENCH_SCENE, _beside_roads(_stroll_radius() - 2.0, 2.2), 0.0, true)
	_put(PROPS + "lantern_post.glb", _beside_roads(_stroll_radius() + 1.6, 1.3), 0.0)
	var mailbox: Vector2 = _beside_roads(_stroll_radius() + 1.8, 3.4)
	_put(PROPS + "mailbox.glb", mailbox, 0.0, true)
	_add_task(mailbox, "dorf_briefkasten", "Briefe einwerfen", 1.3)


func _refresh_markers() -> void:
	var markers := get_tree().get_first_node_in_group(QuestMarkers.GROUP) as QuestMarkers
	if markers != null:
		markers.refresh.call_deferred()  # Aufgaben und Ziele in diesem Dorf


# Marktstand mit einer Person dahinter, die verkauft, ankauft und Aufgaben hat.
func _add_market() -> void:
	var data: NpcData = trader_of(plan, config)
	if data == null:
		return
	# Auf dem Dorfplatz steht der Stand innerhalb des Kreises, auf dem die Leute spazieren, sonst ausserhalb.
	var radius: float = 6.4 if plan.kind == SettlementPlan.Kind.VILLAGE else _stroll_radius() + 2.4
	var stall: Node3D = _put(MARKET_SCENE, _beside_roads(radius, 5.0, STALL_ROOM, TAU), 0.0, true)
	var trader: Npc = (load(NPC_SCENE) as PackedScene).instantiate()
	trader.name = "Marktperson"
	trader.data = data.duplicate()
	if trader.data.greeting.contains("%s"):
		trader.data.greeting = tr(data.greeting) % plan.name
	trader.use_schedule = false
	trader.position = stall.position - stall.basis.z * 0.1
	trader.rotation.y = stall.rotation.y
	add_child(trader)


# Der Pferdestall am Dorfrand; seinen Platz hält der WildPlanner frei.
func _add_stable() -> void:
	var stable := (load(STABLE_SCENE) as PackedScene).instantiate() as HorseStable
	stable.name = "Stall"
	stable.stable_id = plan.id()
	stable.village = plan.name
	var offset: Vector2 = plan.stable_place - plan.center
	stable.position = Vector3(offset.x, 0.0, offset.y)
	stable.rotation.y = plan.stable_yaw
	add_child(stable)


# Vereinsleben und Dorfkern: Feuerstelle, Werkbank, Übungsposten, Vereinstafel, Knotentafel – überall dasselbe wie beim Übungsheim in Lindwil.
func _add_scout_corner() -> void:
	var radius: float = _stroll_radius() + 2.6
	var fire: Vector2 = _next_to(_beside_roads(radius, 2.6, STALL_ROOM, TAU), radius)
	var campfire := (load(FIRE_SCENE) as PackedScene).instantiate() as Campfire
	campfire.name = "Dorffeuer"
	campfire.quest_interaction_id = FIRE_ID
	campfire.position = _local(fire)
	add_child(campfire)
	_put(WORKBENCH_SCENE, _next_to(fire, radius), 0.0, true).name = "Werkbank"
	var post := (load(LESSON_SCENE) as PackedScene).instantiate() as LessonPost
	post.name = "Uebungsposten"
	var topics: Array = LessonData.TOPICS.keys()
	post.topic = topics[posmod(hash(plan.id()), topics.size())]
	var scenes: Array[String] = SCOUT_CORNER.duplicate()
	if plan.kind == SettlementPlan.Kind.VILLAGE:
		scenes.append_array(SCOUT_CORNER_VILLAGE)
	var post_place: Vector2 = _next_to(fire, radius)
	post.position = _local(post_place)
	post.rotation.y = atan2(-post_place.x, -post_place.y)
	add_child(post)
	for scene_path: String in scenes:
		_put(scene_path, _next_to(fire, radius), 0.0, true)


# Der nächste freie Platz neben «anchor»: zuerst auf demselben Kreis, dann weiter aussen (kleine Weiler sind eng).
func _next_to(anchor: Vector2, radius: float) -> Vector2:
	for wider: float in CORNER_RINGS:
		var place: Vector2 = Vector2.INF
		for step: int in 19:
			for side: float in [1.0, -1.0]:
				var candidate: Vector2 = Vector2.from_angle(anchor.angle() + side * step * 0.17) * (radius + wider)
				if place == Vector2.INF and _is_free(candidate):
					place = candidate
		if place != Vector2.INF:
			_taken.append(place)
			return place
	return _beside_roads(radius, anchor.angle(), CORNER_ROOM, TAU)


func _is_free(spot: Vector2) -> bool:
	return _road_distance(spot) > config.road_width * 0.5 + 1.2 and _wall_distance(spot) > HOUSE_ROOM and _stable_distance(spot) > 0.5 \
		and _taken.all(func(other: Vector2) -> bool: return other.distance_to(spot) >= CORNER_ROOM)


# Laub auf dem Wasser von Brunnen oder Trog, nur solange eine Aufgabe danach fragt. Gleich gedreht wie der Brunnen.
func _add_leaves(offset: Vector2, yaw: float, is_trough: bool) -> void:
	var leaves: TaskSpot = (load(LEAVES_SCENE) as PackedScene).instantiate()
	leaves.name = "dorf_brunnen"
	leaves.interaction_id = "dorf_brunnen"
	leaves.only_when_needed = true
	leaves.position = _local(offset)
	leaves.rotation.y = yaw
	if is_trough:
		leaves.get_node(^"Model").free()
		leaves.add_child((load(PROPS + "trough_leaves.glb") as PackedScene).instantiate())
	add_child(leaves)


# Unsichtbare Arbeitsstelle für Quest-Ziele «interact» bei etwas, das schon da steht (Trog, Briefkasten).
func _add_task(offset: Vector2, interaction_id: String, prompt: String, reach: float) -> void:
	var task: TaskSpot = (load(TASK_SCENE) as PackedScene).instantiate()
	task.name = interaction_id
	task.interaction_id = interaction_id
	task.prompt_text = prompt
	task.only_when_needed = true
	task.position = _local(offset)
	var shape := task.get_node(^"Interactable/CollisionShape3D") as CollisionShape3D
	shape.shape = shape.shape.duplicate()
	(shape.shape as SphereShape3D).radius = reach
	add_child(task)


## Wer in diesem Dorf verkauft (null = niemand).
static func trader_of(settlement: SettlementPlan, wildland: WildlandData) -> NpcData:
	return wildland.traders[settlement.kind] if settlement.kind < wildland.traders.size() else null


## Was dieses Dorf sucht und besser bezahlt – immer dasselbe, damit man es sich merken kann.
static func wanted_item(settlement: SettlementPlan, wildland: WildlandData) -> ItemData:
	if wildland.wanted_items.is_empty():
		return null
	return wildland.wanted_items[posmod(hash(settlement.id()), wildland.wanted_items.size())]


## Das Dorf an dieser Stelle (null = keines geladen).
static func at(tree: SceneTree, point: Vector3) -> Settlement:
	for village: Settlement in tree.get_nodes_in_group(GROUP):
		var way: Vector3 = point - village.global_position
		if Vector2(way.x, way.z).length() <= village.plan.radius:
			return village
	return null


## Was ein Laden an dieser Stelle für einen Gegenstand zahlt. Server und Ladenfenster rechnen damit.
static func sell_price(tree: SceneTree, shop: ShopData, item: ItemData, point: Vector3) -> int:
	var village: Settlement = at(tree, point)
	if village != null and village.is_wanted(shop, item):
		return ceili(item.sell_price * village.config.wanted_price_factor)
	return item.sell_price


## Zahlt dieser Laden hier mehr für den Gegenstand?
func is_wanted(shop: ShopData, item: ItemData) -> bool:
	var trader: NpcData = trader_of(plan, config)
	return trader != null and trader.id == shop.npc_id and wanted_item(plan, config) == item


func _add_house(lot: SettlementPlan.Lot, index: int) -> void:
	var data: VillageHouse = config.houses[lot.house]
	var house := Node3D.new()
	house.name = "Haus%02d" % index
	house.physics_interpolation_mode = WorldStreamer.STILL
	house.position = _local(lot.place - plan.center)
	house.rotation.y = lot.yaw
	add_child(house)
	house.add_child(data.scene.instantiate())
	if data.chimney != Vector3.ZERO:
		var smoke: Node3D = (load(SMOKE_SCENE) as PackedScene).instantiate()
		smoke.position = data.chimney
		house.add_child(smoke)
	if data.sign_scene != null:
		var sign_board: Node3D = data.sign_scene.instantiate()
		sign_board.position = data.sign_position
		house.add_child(sign_board)
	if data.is_home:
		var door: PrankDoor = (load(PRANK_DOOR_SCENE) as PackedScene).instantiate()
		door.name = "Haustuer"
		door.position = Vector3(data.door_x, 0.0, -data.half_size.y)
		door.step_height = data.door_step
		house.add_child(door)


# Vor der Gründung: eine Tafel und etwas Bauholz.
func _add_building_site() -> void:
	_building_site = Node3D.new()
	_building_site.name = "Bauplatz"
	add_child(_building_site)
	var board := PlaceNameSign.new()
	board.text = tr("Hier entsteht %s") % plan.name
	board.position = _local(_beside_roads(5.0, 0.0))
	_building_site.add_child(board)
	for prop: Array in [["sawhorse", 6.5, 0.5], ["crate", 7.0, 1.1], ["crate", 7.8, 1.25], ["wheelbarrow", 6.8, 2.0]]:
		var item: Node3D = (load(PROPS + prop[0] + ".glb") as PackedScene).instantiate()
		item.position = _local(_beside_roads(prop[1], prop[2]))
		item.rotation.y = prop[2] * 2.0
		_building_site.add_child(item)


func _add_tree(rng: RandomNumberGenerator, index: int) -> void:
	var radius: float = WildPlanner.PLAZA_RADIUS + 1.4 if plan.kind == SettlementPlan.Kind.VILLAGE else plan.radius - 3.0
	var spot: Vector2 = Vector2.INF
	for attempt: int in 12:
		var candidate: Vector2 = Vector2.from_angle(rng.randf() * TAU + index * 2.1) * radius
		if _road_distance(candidate) > 3.0 and _stable_distance(candidate) > 3.0 and _lot_distance(candidate) > 5.5:
			spot = candidate
			break
	if spot != Vector2.INF:
		_taken.append(spot)
		var tree: Node3D = _put(TREE_SCENE, spot, rng.randf() * TAU)
		tree.scale = Vector3.ONE * rng.randf_range(0.6, 0.75)
		var world: GameWorld = GameWorld.of(self)
		if world != null and world.streamer.shows_scans():
			NatureSet.main().show_placed(tree, true)


# Am Dorfeingang der Name, in der Mitte ein Wegweiser zu den Nachbarn.
func _add_signs() -> void:
	for entrance: Vector2 in plan.entrances:
		var out: Vector2 = (entrance - plan.center).normalized()
		var board := PlaceNameSign.new()
		board.text = plan.name
		board.position = _local(entrance - plan.center + out.orthogonal() * (config.road_width * 0.5 + 0.9))
		board.rotation.y = atan2(out.x, out.y)  # die Schrift (+Z) schaut den Ankommenden entgegen
		add_child(board)
	if not plan.neighbours.is_empty():
		var trail_sign: TrailSign = (load(TRAIL_SIGN_SCENE) as PackedScene).instantiate()
		trail_sign.name = "Wegweiser"
		var place: Vector2 = _beside_roads(_stroll_radius() + 1.0, 4.4)
		for neighbour: String in plan.neighbours:
			trail_sign.ways[neighbour] = plan.neighbours[neighbour] - plan.center - place
		trail_sign.position = _local(place)
		add_child(trail_sign)


func _add_people(rng: RandomNumberGenerator) -> void:
	if config.villagers.is_empty():
		return
	var count: int = 3 if plan.kind == SettlementPlan.Kind.VILLAGE else 2
	var first: int = rng.randi_range(0, config.villagers.size() - 1)
	for index: int in mini(count, config.villagers.size()):
		var data: NpcData = config.villagers[(first + index) % config.villagers.size()].duplicate()
		if data.greeting.contains("%s"):
			data.greeting = tr(data.greeting) % plan.name
		var villager: Npc = (load(NPC_SCENE) as PackedScene).instantiate()
		villager.name = "Person%d" % (index + 1)
		villager.data = data
		villager.use_schedule = false
		add_child(villager)
		var stroll := VillageStroll.new()
		stroll.name = "Spaziergang"
		stroll.setup(villager, _stroll_radius() - index * 0.9, rng.randf() * TAU, rng.randi())
		villager.add_child(stroll)


## Weiden am Dorfrand mit verschiedenen Hoftieren und ein Haustier, das zwischen den Häusern umherstreift.
func _add_animals(rng: RandomNumberGenerator) -> void:
	var kinds: Array[AnimalData] = config.alpine_animals if plan.kind == SettlementPlan.Kind.ALP else config.village_animals
	var pastures: Array[Vector2] = []
	var wanted: int = mini(rng.randi_range(config.herds_per_village.x, config.herds_per_village.y), kinds.size())
	var first: int = rng.randi_range(0, maxi(kinds.size() - 1, 0))
	for attempt: int in 40:
		if pastures.size() >= wanted:
			break
		var spot: Vector2 = Vector2.from_angle(rng.randf() * TAU) * (plan.radius - 2.0)
		var is_crowded: bool = pastures.any(func(other: Vector2) -> bool: return other.distance_to(spot) < PASTURE_RADIUS * 2.0)
		if is_crowded or _stable_distance(spot) < PASTURE_RADIUS or _road_distance(spot) < 8.0 or _lot_distance(spot) < 13.0:
			continue
		var kind: AnimalData = kinds[(first + pastures.size()) % kinds.size()]
		_add_herd("Herde%d" % (pastures.size() + 1), kind, rng.randi_range(config.herd_size.x, config.herd_size.y), spot, PASTURE_RADIUS)
		pastures.append(spot)
	if not config.village_pets.is_empty():
		_add_herd("Haustier", config.village_pets[rng.randi_range(0, config.village_pets.size() - 1)], 1, Vector2.ZERO, _stroll_radius() + 2.0)


func _add_herd(label: String, kind: AnimalData, count: int, spot: Vector2, radius: float) -> void:
	var herd := AnimalHerd.new()
	herd.name = "%s_%s" % [label, name]
	herd.data = kind
	herd.count = count
	herd.radius = radius
	herd.position = _local(spot)
	add_child(herd)


func _add_discovery() -> void:
	var spot := DiscoverySpot.new()
	spot.name = "Entdeckung"
	spot.discovery = discovery_of(plan, config)
	spot.radius = plan.radius * 0.6
	add_child(spot)


## Was man entdeckt, wenn man dieses Dorf zum ersten Mal betritt.
static func discovery_of(settlement: SettlementPlan, wildland: WildlandData) -> DiscoveryData:
	var data := DiscoveryData.new()
	data.id = settlement.id()
	data.display_name = settlement.name
	data.counter = COUNTER
	data.reward_xp = wildland.discovery_xp
	var texts: Dictionary[SettlementPlan.Kind, String] = {
		SettlementPlan.Kind.VILLAGE: "Ein Dorf mit Brunnen und Dorfplatz.",
		SettlementPlan.Kind.HAMLET: "Ein kleiner Weiler: ein paar Häuser an der Strasse.",
		SettlementPlan.Kind.ALP: "Ein Alpdorf mit Ställen und Weiden."}
	data.description = TranslationServer.translate(texts[settlement.kind])
	return data


# --------------------------------------------------------------------------------------------
# Hilfen
# --------------------------------------------------------------------------------------------

func _stroll_radius() -> float:
	return STROLL_RADIUS[plan.kind]


# Der Ursprung des Dorfes liegt auf seiner ebenen Fläche; x/z sind Meter von der Mitte.
func _local(offset: Vector2) -> Vector3:
	var on_plaza: bool = plan.kind == SettlementPlan.Kind.VILLAGE and offset.length() < WildPlanner.PLAZA_RADIUS
	return Vector3(offset.x, WildPlanner.PLAZA_LIFT if on_plaza else 0.0, offset.y)


func _put(scene_path: String, offset: Vector2, yaw: float, faces_center: bool = false) -> Node3D:
	var node: Node3D = (load(scene_path) as PackedScene).instantiate()
	node.position = _local(offset)
	if scene_path.ends_with("lw_plaza.glb"):
		node.position.y = 0.0  # das Pflaster selbst bringt seine Dicke mit
	node.rotation.y = atan2(-offset.x, -offset.y) if faces_center else yaw
	add_child(node)
	return node


# Eine Stelle in diesem Abstand von der Mitte, möglichst weit weg von den Strassen. «turn» verteilt mehrere Dinge,
# «arc» ist der Bogen, in dem gesucht wird. «room» hält Abstand zu Häusern und zu dem, was schon da steht.
func _beside_roads(radius: float, turn: float, room: float = 0.0, arc: float = 1.19) -> Vector2:
	var best: Vector2 = Vector2(radius, 0)
	var best_space: float = -INF
	for step: int in roundi(arc / 0.17):
		var candidate: Vector2 = Vector2.from_angle(turn + step * 0.17) * radius
		var space: float = minf(minf(_road_distance(candidate), _stable_distance(candidate)), 4.0)
		if room > 0.0:
			space = minf(space, _lot_distance(candidate) - 5.5)
			for other: Vector2 in _taken:
				space = minf(space, other.distance_to(candidate) - room)
		if space > best_space:
			best_space = space
			best = candidate
	_taken.append(best)
	return best


# Abstand zur nächsten Strasse, von der Mitte aus gesehen (Strassen kommen gerade herein).
func _road_distance(offset: Vector2) -> float:
	var best: float = INF
	for entrance: Vector2 in plan.entrances:
		best = minf(best, Geometry2D.get_closest_point_to_segment(offset, Vector2.ZERO, entrance - plan.center).distance_to(offset))
	return best


# Abstand zur nächsten Hauswand; vor der Haustür (−Z) zählt es DOOR_ROOM weniger.
func _wall_distance(offset: Vector2) -> float:
	var best: float = INF
	for lot: SettlementPlan.Lot in plan.lots:
		var half: Vector2 = config.houses[lot.house].half_size
		var local: Vector2 = (offset - (lot.place - plan.center)).rotated(lot.yaw)
		var space: float = (local.abs() - half).max(Vector2.ZERO).length()
		if local.y < -half.y and absf(local.x) < 1.6:
			space -= DOOR_ROOM
		best = minf(best, space)
	return best


# Abstand zum Rand des Stallplatzes.
func _stable_distance(offset: Vector2) -> float:
	return (plan.stable_place - plan.center).distance_to(offset) - WildPlanner.STABLE_RADIUS


func _lot_distance(offset: Vector2) -> float:
	var best: float = INF
	for lot: SettlementPlan.Lot in plan.lots:
		best = minf(best, (lot.place - plan.center).distance_to(offset))
	return best
