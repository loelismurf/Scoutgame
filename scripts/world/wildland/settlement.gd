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
const TRAIL_SIGN_SCENE: String = "res://scenes/world/landmarks/wegweiser.tscn"
const SMOKE_SCENE: String = "res://scenes/effects/chimney_smoke.tscn"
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
var _building_site: Node3D = null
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


# Pro Bild höchstens ein Haus, damit das Laden eines Dorfes nicht ruckelt.
func _process(delta: float) -> void:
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
		_found()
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
	var place: Vector2 = plan.lots[index].place
	for node: Node in get_tree().get_nodes_in_group(Player.LOCAL_GROUP):
		var human: Vector3 = (node as Node3D).global_position
		if Vector2(human.x, human.z).distance_to(place) < LOT_FREE_DISTANCE:
			return false
	return true


func _found() -> void:
	_is_founded = true
	if _building_site != null:
		_building_site.queue_free()
		_building_site = null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(plan.id())
	match plan.kind:
		SettlementPlan.Kind.VILLAGE:
			_put(PLACES + "lw_plaza.glb", Vector2.ZERO, 0.0)
			_put(PLACES + "lw_fountain.glb", Vector2(0, 0), rng.randf() * TAU)
			_put(MARKET_SCENE, _beside_roads(8.0, 0.4), 0.0, true)
		_:
			_put(PLACES + "alp_trough.glb", _beside_roads(3.4, 0.2), rng.randf() * TAU)
	_put(BENCH_SCENE, _beside_roads(_stroll_radius() - 2.0, 2.2), 0.0, true)
	_put(PROPS + "lantern_post.glb", _beside_roads(_stroll_radius() + 1.6, 1.3), 0.0)
	_put(PROPS + "mailbox.glb", _beside_roads(_stroll_radius() + 1.8, 3.4), 0.0, true)
	for index: int in 3 if plan.kind == SettlementPlan.Kind.VILLAGE else 1:
		_add_tree(rng, index)
	_add_signs()
	_add_people(rng)
	_add_animals(rng)
	_add_discovery()


func _add_house(lot: SettlementPlan.Lot, index: int) -> void:
	var data: VillageHouse = config.houses[lot.house]
	var house := Node3D.new()
	house.name = "Haus%02d" % index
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
		if _road_distance(candidate) > 3.0 and _lot_distance(candidate) > 5.5:
			spot = candidate
			break
	if spot != Vector2.INF:
		_put(TREE_SCENE, spot, rng.randf() * TAU).scale = Vector3.ONE * rng.randf_range(0.6, 0.75)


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
		trail_sign.destinations = plan.neighbours.duplicate()
		trail_sign.position = _local(_beside_roads(_stroll_radius() + 1.0, 4.4))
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
		if is_crowded or _road_distance(spot) < 8.0 or _lot_distance(spot) < 13.0:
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


# Eine Stelle in diesem Abstand von der Mitte, möglichst weit weg von den Strassen. «turn» verteilt mehrere Dinge.
func _beside_roads(radius: float, turn: float) -> Vector2:
	var best: Vector2 = Vector2(radius, 0)
	var best_space: float = -INF
	for step: int in 7:
		var candidate: Vector2 = Vector2.from_angle(turn + step * 0.17) * radius
		var space: float = minf(_road_distance(candidate), 4.0)
		if space > best_space:
			best_space = space
			best = candidate
	return best


# Abstand zur nächsten Strasse, von der Mitte aus gesehen (Strassen kommen gerade herein).
func _road_distance(offset: Vector2) -> float:
	var best: float = INF
	for entrance: Vector2 in plan.entrances:
		best = minf(best, Geometry2D.get_closest_point_to_segment(offset, Vector2.ZERO, entrance - plan.center).distance_to(offset))
	return best


func _lot_distance(offset: Vector2) -> float:
	var best: float = INF
	for lot: SettlementPlan.Lot in plan.lots:
		best = minf(best, (lot.place - plan.center).distance_to(offset))
	return best
