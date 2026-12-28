# Minikarte mit Zoom und Wegweiser zum nächsten Dorf (Taste N).
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const CONFIG: MinimapConfig = preload("res://data/map/minimap.tres")

var _main: Node
var _world: GameWorld
var _player: Player
var _minimap: Minimap
var _guide: VillageGuide


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	_minimap = _main.find_child("Minimap", true, false) as Minimap
	_guide = VillageGuide.of(self)
	await wait_physics_frames(5)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)


func _put(x: float, z: float) -> void:
	_player.restore_transform(_world.ground_position(Vector3(x, 0, z)) + Vector3.UP * 0.1, 0.0)


func test_zoom_has_limits_and_draws_the_surroundings() -> void:
	assert_true(_minimap.visible)
	for i: int in 20:
		if _minimap.is_ready():
			break
		await wait_seconds(0.25)
	assert_true(_minimap.is_ready(), "das Bild entsteht im Hintergrund")
	var before: float = _minimap.radius_m()
	await _press(&"minimap_zoom_out")
	assert_gt(_minimap.radius_m(), before, "weiter")
	for i: int in 12:
		_minimap.change_zoom(1)
	assert_eq(_minimap.radius_m(), CONFIG.radii[-1])
	for i: int in 12:
		await _press(&"minimap_zoom_in")
	assert_eq(_minimap.radius_m(), CONFIG.radii[0], "näher bis zum Anschlag")


func test_places_on_the_minimap() -> void:
	var here := Vector2(100, 50)
	var middle := Vector2.ONE * CONFIG.size * 0.5
	assert_eq(_minimap.to_minimap(here, here), middle)
	assert_lt(_minimap.to_minimap(here + Vector2(0, -20), here).y, middle.y, "Norden ist oben")
	assert_gt(_minimap.to_minimap(here + Vector2(20, 0), here).x, middle.x, "Osten ist rechts")


func test_guide_shows_the_nearest_village() -> void:
	_put(0, -100)
	await _press(&"next_village")
	assert_true(_guide.is_active)
	assert_eq(_guide.village.name, "Lindwil", "vom Pfadiheim aus")
	assert_almost_eq(_guide.bearing(), 180.0, 5.0, "Lindwil liegt im Süden")
	assert_string_contains(_guide.describe(), "Lindwil")
	_put(0, 112)
	_guide.search()
	assert_not_null(_guide.village, "es gibt weitere Dörfer")
	assert_ne(_guide.village.name, "Lindwil", "in Lindwil: das nächste andere Dorf")
	var nearest: float = INF
	for village: VillageGuide.Village in _guide.villages_near(Vector2(0, 112)):
		if village.name != "Lindwil":
			nearest = minf(nearest, village.center.distance_to(Vector2(0, 112)))
	assert_almost_eq(_guide.distance(), nearest, 5.0)
	assert_string_contains(_guide.describe(), "Unbekanntes Dorf", "der Name kommt erst beim Besuch")
	await _press(&"next_village")
	assert_false(_guide.is_active)
	assert_null(_guide.village)


func test_minimap_hides_behind_menus() -> void:
	Events.menu_toggled.emit(true)
	await wait_process_frames(2)
	assert_false(_minimap.visible)
	Events.menu_toggled.emit(false)
	await wait_process_frames(2)
	assert_true(_minimap.visible)


func test_only_the_nearest_target_gets_a_pointer() -> void:
	var markers: QuestMarkers = _main.get_node("QuestMarkers")
	var layer: WaypointLayer = get_tree().get_first_node_in_group(WaypointLayer.GROUP) as WaypointLayer
	var stations: Array[Node3D] = []
	stations.assign(get_tree().get_nodes_in_group(CraftingStation.GROUP).slice(0, 3))
	assert_gt(stations.size(), 1, "es gibt mehrere Werkplätze")
	markers._goals = [stations]
	for station: Node3D in stations:
		_player.global_position = station.global_position + Vector3(1, 0.2, 0)
		markers._find_nearest()
		assert_eq(markers.pointer_targets(), [station] as Array[Node3D], "der Zeiger wechselt zum nächsten")
	await wait_process_frames(2)
	assert_eq(layer.pointers().size(), 1, "und steht einmal auf dem Bildschirm")
	markers._goals = [[stations[0]], [stations[1]]]
	markers._find_nearest()
	assert_eq(markers.pointer_targets().size(), 2, "zwei Aufgaben, zwei Zeiger")
	assert_eq(QuestMarkers._by_importance(["side_feuerholz", "main_1_2"] as Array[String]), ["main_1_2", "side_feuerholz"] as Array[String])
	markers.refresh()


func test_distance_moves_in_calm_steps() -> void:
	assert_eq(WaypointLayer.distance_text(3.0), "", "wer davor steht, braucht keine Zahl")
	assert_eq(WaypointLayer.distance_text(14.4), "14 m")
	assert_eq(WaypointLayer.distance_text(133.0), "135 m")
	assert_eq(WaypointLayer.distance_text(486.0), "490 m")
	assert_eq(WaypointLayer.distance_text(1840.0), "1.8 km")


func test_offers_are_only_visible_nearby() -> void:
	var markers: QuestMarkers = _main.get_node("QuestMarkers")
	markers.refresh()
	assert_gt(markers.offers().size(), 0)
	for label: Label3D in markers._offers:
		assert_false(label.fixed_size, "wird mit der Entfernung kleiner")
		assert_eq(label.visibility_range_end, CONFIG.offer_distance)
