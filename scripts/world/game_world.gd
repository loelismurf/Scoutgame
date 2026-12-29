# Wurzel einer Spielwelt (z. B. scenes/world/tannental.tscn).
#
# Die Welt hat zwei Schichten:
# - Spielobjekte (Figuren, Schilder, Sammelstellen, Quest-Orte, Gebäude der Spieler): immer
#   geladen, feste Namen – Netzwerk, Speichern und Quests finden sie über ihren Pfad.
# - Landschaft (Boden, Wege, Bäume, Häuser): wird vom WorldStreamer in Zonen geladen und entladen.
#
# Spielobjekte in der Gruppe «snap_to_ground» werden beim Start auf den Boden gesetzt; an ihrer Stelle
# wachsen keine Bäume. Mit der Meta-Angabe «ground_offset» steht ein Objekt höher (z. B. auf einer Plattform),
# mit «keep_clear_radius» bleibt eine grössere Fläche frei (z. B. ein Gipfel mit Steinmann).
#
# Die Welt hat keinen Rand. Geht die eigene Figur weit weg, rückt die ganze Szene nach (WorldShift): Dann steht dieser Node nicht mehr im
# Nullpunkt, und Stellen aus data/ müssen über WorldPosition.scene_of() in die Szene umgerechnet werden.
class_name GameWorld
extends Node3D

const GROUP: StringName = &"game_world"
## Hier beginnt ein neues Abenteuer (Marker3D in der Weltszene; seine Blickrichtung gilt auch für die Figur).
const ARRIVAL_GROUP: StringName = &"arrival_point"
## Nur wer so nah am Boden ist (Meter), steht auf dem Weg und nicht auf einem Steg darüber.
const PATH_LIFT_REACH: float = 0.3
const SNAP_GROUP: StringName = &"snap_to_ground"
## So viel Platz bleibt um ein Spielobjekt frei von Bäumen und Büschen.
const KEEP_CLEAR_RADIUS: float = 3.0
## Figuren, die tiefer als so im Boden stecken, werden nach oben geholt …
const STUCK_TOLERANCE: float = 0.3
## … aber nur bis zu dieser Tiefe; darunter greift die Rücksetzung der Figur (fall_reset_height).
const UNSTUCK_DEPTH: float = 6.0

@export var streamer: WorldStreamer
## Sonne und Umgebung: das Grafikprofil stellt Schatten und Effekte ein (Autoload Graphics).
@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment

## Dichter Kleinkram am Boden rund um die Kamera.
var cover: GroundCover

var _own_environment: bool = false
## Absperrungen des Übungsgeländes.
var _tutorial_border: TutorialBorder


func _enter_tree() -> void:
	WorldPosition.origin = Vector2.ZERO  # jede Welt beginnt im Tannental


func _ready() -> void:
	add_to_group(GROUP)
	cover = GroundCover.new()
	cover.name = "GroundCover"
	cover.streamer = streamer
	add_child(cover)
	Graphics.register_world(self)  # Sichtweite und Bewuchs stehen fest, bevor die ersten Zonen entstehen
	streamer.set_land(SaveSession.land_of_save(streamer.world_data.wildland))  # noch vor dem Laden, sonst entstünde das erste Stück Welt doppelt
	streamer.prepare()
	var keep_clear: Array[Vector3] = []
	for node: Node in get_tree().get_nodes_in_group(SNAP_GROUP):
		if not is_ancestor_of(node):
			continue
		var object: Node3D = node as Node3D
		var lift: float = float(object.get_meta(&"ground_offset", 0.0))
		object.global_position = streamer.ground_position(object.global_position, lift)
		var clear_radius: float = float(object.get_meta(&"keep_clear_radius", KEEP_CLEAR_RADIUS))
		keep_clear.append(Vector3(object.global_position.x, object.global_position.z, clear_radius))
	streamer.start(keep_clear)
	_tutorial_border = TutorialBorder.new()
	_tutorial_border.name = "TutorialBorder"
	add_child(_tutorial_border)
	_tutorial_border.setup(self)


func _exit_tree() -> void:
	Graphics.unregister_world(self)
	WorldPosition.origin = Vector2.ZERO


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	if player != null:
		bring_near(WorldPosition.of(player.global_position))


## Rückt die Szene nach, wenn diese Stelle der Welt weit von ihrem Nullpunkt liegt. Vor einem Sprung der eigenen Figur dorthin aufrufen,
## dann steht sie danach genau.
func bring_near(place: WorldPosition) -> void:
	WorldShift.move_to(self, WorldShift.origin_for(place))


## Die Umgebung dieser Welt (eigene Kopie, damit die gespeicherte Szene unverändert bleibt).
func get_environment() -> Environment:
	if world_environment == null:
		return null
	if not _own_environment:
		world_environment.environment = world_environment.environment.duplicate()
		_own_environment = true
	return world_environment.environment


## Wie fertig ist die Landschaft bis «distance» Meter um die Figur? 0–1 (für das Ladebild).
func ready_share(distance: float) -> float:
	var share: float = streamer.loaded_share(distance)
	return share if share < 1.0 or not cover.is_busy() else 0.99


## Welches Land rund ums Tannental liegt: aus dem Spielstand oder vom Server.
func set_land(key: LandKey) -> void:
	streamer.set_land(key)


## Nur auf dem Server: Hier war jemand. Das Land ringsum bleibt ab jetzt für immer so (LandBook).
func remember_land(place: WorldPosition) -> void:
	if streamer.land.book != null and _planner() != null:
		streamer.land.book.remember(place, _planner())


## Punkt auf dem Boden (für Tests, Teleport, Spawn).
func ground_position(position: Vector3, lift: float = 0.0) -> Vector3:
	return streamer.ground_position(position, lift)


## Dasselbe für eine Stelle der Welt, auch weit weg von der Szene.
func ground_at(place: WorldPosition, lift: float = 0.0) -> WorldPosition:
	return WorldPosition.new(place.x, streamer.height_of(place) + lift, place.z)


## So viel höher als «position» liegt die gezeichnete Wegfläche. 0 abseits der Wege und über dem Boden (Brücke, Haus).
func path_lift_at(position: Vector3) -> float:
	var lift: float = streamer.path_lift_at(position.x, position.z)
	if lift > 0.0 and absf(position.y - streamer.height_at(position.x, position.z)) > PATH_LIFT_REACH:
		return 0.0
	return lift


func _planner() -> WildPlanner:
	return streamer.sampler.planner if streamer.sampler != null else null


## Die Gegend an dieser Stelle als Entdeckung, z. B. «Blauweiher» im Seenland (null = rund ums Tannental).
func region_discovery_at(place: WorldPosition) -> DiscoveryData:
	return _planner().regions.discovery_at(place.x, place.z) if _planner() != null else null


## Entdeckung zu einer Gegend, z. B. «gegend_2_-1» (null = gibt es nicht).
func region_discovery(id: String) -> DiscoveryData:
	var cell: Vector2i = LandRegions.cell_of(id)
	return _planner().regions.discovery_of(cell) if _planner() != null and cell != LandRegions.NO_CELL else null


## Entdeckung zu einem Dorf im offenen Land, z. B. «dorf_3_-2» (null = gibt es nicht).
func village_discovery(id: String) -> DiscoveryData:
	var planner: WildPlanner = _planner()
	var plan: SettlementPlan = planner.settlement_by_id(id, WorldPosition.origin) if planner != null else null
	return Settlement.discovery_of(plan, planner.config) if plan != null else null


func _physics_process(_delta: float) -> void:
	for character: Node3D in _characters():
		_keep_inside(character)


## So tief liegt dieser Punkt unter dem Spiegel eines Sees (Meter); 0 oder kleiner = nicht im Wasser.
func water_depth_at(position: Vector3) -> float:
	if StoryInstances.is_instance_position(position):
		return -INF
	return streamer.sampler.lake_level_at(position.x, position.z) - position.y


## Wasserspiegel des Sees an diesem Ort; −INF, wenn hier kein See ist.
func water_level_at(position: Vector3) -> float:
	return -INF if StoryInstances.is_instance_position(position) else streamer.sampler.lake_level_at(position.x, position.z)


## Die Welt, in der dieser Knoten steht (null = es gibt keine, z. B. im Schaukasten).
static func of(node: Node) -> GameWorld:
	return node.get_tree().get_first_node_in_group(GROUP) as GameWorld if node.is_inside_tree() else null


## Sorgt dafür, dass eine Figur immer Boden unter den Füssen hat. Steckt sie bis UNSTUCK_DEPTH Meter darin (Sprung an einen Ort, alter
## Spielstand), kommt sie nach oben. Noch tiefer gilt sie als aus der Welt gefallen – dann setzt die Figur sich selbst zurück.
func _keep_inside(character: Node3D) -> void:
	var position: Vector3 = character.global_position
	position = _hold_in_tutorial(character, position)
	streamer.ensure_loaded_at(position)  # Boden sofort da – auch nach einem Sprung an einen fernen Ort
	var ground: float = _ground_below(position)
	if position.y < ground - STUCK_TOLERANCE and position.y > ground - UNSTUCK_DEPTH:
		position.y = ground + 0.05
		if character is CharacterBody3D:
			(character as CharacterBody3D).velocity.y = 0.0
	if not position.is_equal_approx(character.global_position):
		character.global_position = position


# In der Ausbildung ist am Rand des Tannentals Schluss (data/balancing/tutorial.tres). Story-Instanzen und wer schon
# weit draussen ist (alter Spielstand), bleiben, wo sie sind.
func _hold_in_tutorial(character: Node3D, position: Vector3) -> Vector3:
	var config: TutorialConfig = TutorialBorder.CONFIG
	var place: WorldPosition = WorldPosition.of(position)
	var distance: float = maxf(absf(place.x), absf(place.z))
	if distance <= config.limit or distance > config.limit + config.reach or StoryInstances.is_instance_position(position):
		return position
	var is_own: bool = character.is_in_group(Player.LOCAL_GROUP)
	var state: PlayerState = Client.get_state() if is_own else Server.get_state(Server.find_player_id(character))
	if state == null or not config.holds(state.quest_log):
		return position
	if is_own:
		_tutorial_border.remind()
	return WorldPosition.new(clampf(place.x, -config.limit, config.limit), position.y, clampf(place.z, -config.limit, config.limit)).scene()


# Höhe des Bodens; über einem Keller zählt der Kellerboden.
func _ground_below(position: Vector3) -> float:
	var ground: float = streamer.height_at(position.x, position.z)
	if position.y > ground - STUCK_TOLERANCE:
		return ground
	var plot: HomePlot = HomePlot.at(get_tree(), position, 0.0)
	if plot != null and plot.is_dug(HomeGrid.cell_of(plot.cells(), position.x - plot.global_position.x, position.z - plot.global_position.z)):
		return plot.global_position.y + HomeGrid.floor_y(HomeGrid.CELLAR)
	return ground


func _characters() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for node: Node in get_tree().get_nodes_in_group(Player.LOCAL_GROUP):
		result.append(node as Node3D)
	if Network.is_server():
		for player_id: int in Server.get_player_ids():
			var node: Node3D = Server.get_player_node(player_id)
			if node != null and node.is_inside_tree() and not result.has(node):
				result.append(node)
	return result
