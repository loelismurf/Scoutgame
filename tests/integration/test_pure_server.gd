# Der reine Server baut nichts zum Anschauen auf (LaunchMode.is_pure_server), kennt aber dieselbe Welt wie alle, die mitspielen.
# «Fertig, wenn»: gleiche Bäume, gleiche Höhen, gleiche Wände wie bei einem Programm mit Bild.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const AVATAR: PackedScene = preload("res://scenes/player/remote_player.tscn")
const ROOT: String = "user://test_saves/pure_server"
const GUEST: int = 77
const ZONE: Vector2i = Vector2i(2, 2)

var _main: Node = null
# Der echte Server startet eCamp in Docker. Ein Test darf das nicht: Er würde die Container des Entwicklers neu anlegen.
var _ecamp: EcampConfig = load(EcampLink.CONFIG_PATH)
var _starts_ecamp: bool = false


func before_each() -> void:
	SaveStore.delete_recursive(ROOT)
	SaveSession.root_override = ROOT
	Server.reset()
	_starts_ecamp = _ecamp.autostart_dedicated
	_ecamp.autostart_dedicated = false
	LaunchMode.is_pure_server = true
	Network.mode = Network.Mode.DEDICATED


func after_each() -> void:
	if _main != null:
		remove_child(_main)
		_main.free()
		_main = null
	_ecamp.autostart_dedicated = _starts_ecamp
	LaunchMode.is_pure_server = false
	Network.mode = Network.Mode.SOLO
	Server.reset()


func after_all() -> void:
	SaveSession.root_override = ""
	SaveStore.delete_recursive(ROOT)


func _start() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await wait_physics_frames(3)


# Alle abbaubaren Objekte einer berechneten Zone: Kennung → Lage.
func _spots(result: Dictionary) -> Dictionary[String, Transform3D]:
	var spots: Dictionary[String, Transform3D] = {}
	for key: String in result.spot_ids:
		var ids: PackedStringArray = result.spot_ids[key]
		for index: int in ids.size():
			spots[ids[index]] = result.scatter[key][index]
	return spots


## Mit vollem Gras, gescannten Pflanzen und allem Zubehör entstehen dieselben Bäume und derselbe Boden wie auf dem Server.
func test_same_trees_and_ground_as_with_pictures() -> void:
	var data: WorldData = load("res://data/world/tannental.tres")
	var scanned: NatureSet = load("res://data/world/nature_scans.tres")
	for zone: Vector2i in [ZONE, Vector2i(1, 2), Vector2i(7, -3)]:
		var sampler := TerrainSampler.new(data, WildPlanner.new(data, LandKey.new()))
		var seen: Dictionary = ZoneBuilder.build(sampler, zone, true, 1.0, 16.0, scanned.extra_layers)
		var bare: Dictionary = ZoneBuilder.build(sampler, zone, true, 0.0, 64.0, [] as Array[ScatterLayer], false)
		assert_gt(_spots(bare).size(), 0, "%s: es gibt etwas zum Abbauen" % zone)
		assert_eq_deep(_spots(bare), _spots(seen))
		assert_eq(bare.colliders, seen.colliders, "%s: Stämme" % zone)
		assert_eq(bare.collider_ids, seen.collider_ids, "%s: Kennungen der Stämme" % zone)
		assert_eq(bare.terrain.vertices, seen.terrain.vertices, "%s: Höhen" % zone)
		assert_eq(bare.collision, seen.collision, "%s: Kollision" % zone)
		assert_false(bare.has("paths") or bare.has("buffers"), "%s: nichts zum Zeichnen" % zone)


func test_nothing_to_look_at() -> void:
	await _start()
	for path: NodePath in _main.SCREEN_ONLY:
		assert_false(_main.has_node(path), "%s fehlt" % path)
	var landscape: WorldStreamer = _main.get_node("World/Landscape")
	assert_gt(landscape.find_children("*", "CollisionShape3D", true, false).size(), 50, "Boden und Stämme")
	assert_eq(landscape.find_children("Terrain", "MeshInstance3D", true, false).size(), 0, "kein gezeichneter Boden")
	assert_eq(landscape.find_children("Bewuchs*", "Node3D", true, false).size(), 0, "kein gezeichneter Wald")
	assert_eq(_main.find_children("*", "Animal", true, false).size(), 0, "keine Tiere")
	assert_eq(_main.get_node("World/Interactables").find_children("*", "AnimationPlayer", true, false).size(), 0, "keine Bewegungen")
	assert_gt(get_tree().get_nodes_in_group(Npc.GROUP).size(), 10, "die Leute sind trotzdem da")


## Eine Figur ist dort nur ein Körper; alles, was ihr Aussehen betrifft, darf trotzdem ankommen.
func test_avatar_is_only_a_body() -> void:
	var avatar := AVATAR.instantiate() as RemotePlayer
	avatar.setup(GUEST, "Dachs", 10.0)
	add_child_autofree(avatar)
	avatar.set_target(Vector3(3.0, 1.0, 4.0), 0.5)
	avatar.show_look(CharacterLook.new().to_dict())
	avatar.show_move(FigureMoves.GATHER)
	avatar.show_lamp(null)
	avatar.set_horse({"id": "h1", "look": {"breed": "freiberger", "tack": {}}, "name": "Nero"})
	assert_false(avatar.has_node(^"Visual"))
	assert_true(avatar.has_position())
	assert_eq(avatar.global_position, Vector3(3.0, 1.0, 4.0))
	assert_eq(avatar.get_yaw(), 0.5)


## Streiche (E-174): Der Server schickt jemanden aus dem Haus und entscheidet, zeigt ihn aber selbst nicht.
func test_guest_can_ring_and_is_chased() -> void:
	await _start()
	var world: GameWorld = _main.get_node("World")
	var sync: PlayerSync = _main.get_node("PlayerSync")
	assert_true(sync.server_add_player(GUEST, "Dachs", ""))
	world.streamer.ensure_loaded_at(Vector3(-48.0, 0.0, 110.0))  # Lindwil
	await wait_physics_frames(3)
	var door: PrankDoor = null
	for other: PrankDoor in get_tree().get_nodes_in_group(PrankDoor.PRANK_DOORS):
		if other.get_parent().name == "HausWest":
			door = other
	assert_not_null(door)
	sync.get_avatar(GUEST).set_target(world.ground_position(door.step_place(), 0.05), 0.0)
	await wait_physics_frames(3)
	assert_true(Server.pranks.request_play(GUEST, door, "klingeln").ok)
	var bodies: Dictionary = (_main.get_node("PrankWorld") as PrankWorld)._bodies
	assert_true(await wait_until(func() -> bool: return bodies.size() == 1, 8.0), "jemand kommt heraus")
	assert_true(await wait_until(func() -> bool: return not Server.pranks.view_for(GUEST)["debt"].is_empty(), 12.0), "und erwischt, wer stehen bleibt")
	assert_eq((_main.get_node("PrankWorld") as PrankWorld)._figures.size(), 0, "gezeichnet wird nichts")


## Fällen geht wie sonst: Der Server zählt mit und nimmt den Stamm weg, zeichnet aber keinen liegenden Baum.
func test_guest_can_fell_a_tree() -> void:
	var hit_interval: float = GameData.rules.hit_interval_seconds
	GameData.rules.hit_interval_seconds = 0.0
	await _start()
	var world: GameWorld = _main.get_node("World")
	var sync: PlayerSync = _main.get_node("PlayerSync")
	var field: HarvestField = _main.get_node("World/Harvest")
	assert_true(sync.server_add_player(GUEST, "Dachs", ""))
	world.streamer.ensure_loaded_at(Vector3(-40.0, 0.0, 0.0))  # Fuchsenwald
	var tree: HarvestSpot = null
	for spot: HarvestSpot in field.spots_near(Vector3(-40.0, 0.0, 0.0), 80.0):
		if spot.data.fallen_step != null:
			tree = spot
			break
	assert_not_null(tree, "im Wald steht ein Baum")
	assert_false(tree.shape.disabled, "man stösst an den Stamm")
	sync.server_teleport(GUEST, WorldPosition.of(world.ground_position(tree.place() + Vector3(0.0, 0.0, 1.0), 0.1)), 0.0)
	Server.get_state(GUEST).inventory.add("beil", 1)
	for blow: int in 60:
		if field.phase_of(tree.id) != HarvestField.Phase.STANDING:
			break
		Server.request_harvest(GUEST, tree.id)
	GameData.rules.hit_interval_seconds = hit_interval
	assert_eq(field.phase_of(tree.id), HarvestField.Phase.FALLEN, "der Baum liegt")
	assert_gt(Server.get_state(GUEST).inventory.count("holz"), 0)
	await wait_physics_frames(2)
	assert_true(tree.shape.disabled, "kein unsichtbarer Stamm mehr")
	assert_true(field._visuals.is_empty(), "nichts zum Anschauen")
