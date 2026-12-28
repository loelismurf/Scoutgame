# Die Szene wandert mit der Figur mit (WorldPosition, WorldShift): Alles bleibt an seinem Ort in der Welt, niemand merkt etwas davon,
# und auch sehr weit draussen sind die Zahlen in der Szene klein.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID
## So nah gilt ein gemerkter Punkt als «hier in der Gegend» (Meter).
const NEAR: float = 700.0

var _main: Node
var _world: GameWorld
var _player: Player


func before_each() -> void:
	SaveSession.enabled = false
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	await wait_physics_frames(2)


func after_each() -> void:
	_main.free()
	SaveSession.enabled = true


# Bringt die Figur an diese Stelle der Welt, auf den Boden.
func _go(x: float, z: float) -> void:
	_player.restore_at(_world.ground_at(WorldPosition.new(x, 0.0, z), 0.1), 0.0)
	await wait_physics_frames(3)


# Ein Dorf so weit im Osten.
func _village_near(x: float) -> SettlementPlan:
	var sampler: TerrainSampler = _world.streamer.sampler.copy_at(Vector2(x, 0.0))
	var plans: Array[SettlementPlan] = sampler.settlements_in(Rect2(-3000, -3000, 6000, 6000))
	return plans[0] if not plans.is_empty() else null


func test_home_is_never_shifted() -> void:
	assert_eq(WorldShift.origin_for(WorldPosition.new(1900, 0, -1900)), Vector2.ZERO)
	await _go(1500, 1500)
	assert_eq(WorldPosition.origin, Vector2.ZERO)
	assert_eq(_world.position, Vector3.ZERO)


func test_the_shift_has_no_flutter() -> void:
	await _go(4000, 0)
	assert_eq(WorldPosition.origin, Vector2.ZERO)
	await _go(4100, 0)
	assert_eq(WorldPosition.origin, Vector2(4096, 0))
	await _go(4000, 0)
	assert_eq(WorldPosition.origin, Vector2(4096, 0), "erst weit zurück geht es zum alten Nullpunkt")
	await _go(1000, 0)
	assert_eq(WorldPosition.origin, Vector2.ZERO)


func test_everything_keeps_its_place_in_the_world() -> void:
	await _go(3900, -3900)
	await wait_physics_frames(30)
	var before: Dictionary[Node3D, WorldPosition] = {}
	for node: Node3D in _bodies(get_tree().root):
		before[node] = WorldPosition.of(node.global_position)
	WorldShift.move_to(_world, Vector2(4096, -4096))
	var wrong: Array[String] = []
	for node: Node3D in before:
		if node.is_in_group(WorldPosition.ZERO_GROUP) or node.is_ancestor_of(_world):
			continue  # Behälter im Nullpunkt
		if WorldPosition.of(node.global_position).distance_to(before[node]) > 0.02:
			wrong.append("%s um %s" % [node.get_path(), WorldPosition.of(node.global_position).minus(before[node])])
	assert_gt(before.size(), 500)
	assert_eq(wrong.size(), 0, "\n".join(wrong.slice(0, 30)))


## Sucht in allen Skripten nach gemerkten Stellen der Szene, die beim Nachrücken stehen bleiben. Schlägt der Test an, fehlt dort
## WorldPosition.follow(self) mit shift_by(), oder die Stelle gehört in eine WorldPosition.
func test_no_script_keeps_an_old_place() -> void:
	var village: SettlementPlan = _village_near(20000.0)
	assert_not_null(village, "ein Dorf für den Test")
	await _go(20000.0 + village.center.x, village.center.y)
	await wait_physics_frames(60)
	# Weit weg vom Nullpunkt fällt ihre Gegend auf. Ohne Bild dazwischen, denn GameWorld würde gleich wieder zurückrücken.
	WorldShift.move_to(_world, WorldPosition.origin - Vector2(4096, 4096))
	var here: Vector3 = _player.global_position
	var before: Dictionary[String, Variant] = _remembered(here)
	WorldShift.move_to(_world, WorldPosition.origin + Vector2(4096, 4096))
	var after: Dictionary[String, Variant] = _remembered(here)
	assert_gt(before.size(), 20, "die Suche findet gemerkte Stellen")
	var stale: Array[String] = []
	for key: String in after:
		if before.has(key) and str(before[key]) == str(after[key]):
			stale.append("%s = %s" % [key, after[key]])
	assert_eq(stale.size(), 0, "%d von %d:\n%s" % [stale.size(), before.size(), "\n".join(stale.slice(0, 40))])


func test_walking_over_the_border_is_smooth() -> void:
	await _go(4090, 60)
	_player.restore_at(_world.ground_at(WorldPosition.new(4090, 0, 60), 0.05), -PI * 0.5)  # Blick nach Osten
	await wait_physics_frames(20)
	Input.action_press("move_forward")
	var last: WorldPosition = WorldPosition.of(_player.global_position)
	var longest: float = 0.0
	for frame: int in 240:
		await wait_physics_frames(1)
		var now: WorldPosition = WorldPosition.of(_player.global_position)
		longest = maxf(longest, now.distance_to(last))
		last = now
	Input.action_release("move_forward")
	assert_eq(WorldPosition.origin, Vector2(4096, 0), "die Szene ist nachgerückt")
	assert_gt(last.x, 4097.0, "die Figur ist weitergegangen")
	assert_lt(longest, 0.35, "kein Sprung")
	assert_almost_eq(last.y, _world.streamer.height_of(last) + _world.path_lift_at(_player.global_position), 0.3, "auf dem Boden")


func test_two_thousand_kilometres_out() -> void:
	var village: SettlementPlan = _village_near(2_048_000.0)
	assert_not_null(village)
	await _go(2_048_000.0 + village.center.x, village.center.y)
	await wait_physics_frames(60)
	assert_lt(_player.global_position.length(), WorldPosition.STEP * 2.0)
	assert_true(_player.is_on_floor(), "steht auf dem Boden")
	var coarse: Array[String] = []
	for node: Node3D in _bodies(get_tree().root):
		var is_here: bool = node.global_position.distance_to(_player.global_position) < NEAR
		var is_grid: bool = node.position.snapped(Vector3(8, 8, 8)).is_equal_approx(node.position)  # Ecken von Landstücken: immer genau
		if is_here and not node.top_level and not is_grid and node.position.length() > 20000.0:
			coarse.append(str(node.get_path()))
	assert_eq(coarse.size(), 0, "Lage neben dem Eltern-Node muss klein bleiben, sonst wird sie grob:\n%s" % "\n".join(coarse.slice(0, 30)))


func test_fish_and_weeds_stay_in_their_lake() -> void:
	await _go(-380, -128)
	var life := _world.get_node("Effects/LakeLife") as LakeLife
	for frame: int in 200:
		if life.weed_count() > 0 and life._weeds_open <= 0:
			break
		await wait_process_frames(1)
	assert_gt(life.weed_count(), 0)
	var before: WorldPosition = WorldPosition.of(life._weed_spots[0].origin)
	WorldShift.move_to(_world, Vector2(4096, -4096))
	assert_lt(WorldPosition.of(life._weed_spots[0].origin).distance_to(before), 0.01)
	for node: Node in life.get_children():
		assert_eq((node as Node3D).global_position, Vector3.ZERO, "%s wird nicht doppelt verschoben" % node.name)


func test_there_and_back_again() -> void:
	var names: Array[String] = ["GatherPoints/Steine1", "Interactables/Eule", "Interactables/Feuerschale", "LookoutLocation"]
	var before: Dictionary[String, Vector3] = {}
	for path: String in names:
		before[path] = (_world.get_node(path) as Node3D).global_position
	await _go(1_600_000, 320_000)
	await _go(4, 12)
	assert_eq(WorldPosition.origin, Vector2.ZERO)
	for path: String in names:
		assert_almost_eq((_world.get_node(path) as Node3D).global_position, before[path], Vector3.ONE * 0.001, path)


func test_a_far_place_survives_saving() -> void:
	await _go(1_600_000.25, -300_000.5)
	var saved: WorldPosition = Server.position_for_save(ME)
	var read: WorldPosition = WorldPosition.from_list(JSON.parse_string(JSON.stringify(saved.to_list())))
	assert_lt(read.distance_to(saved), 0.001)
	await _go(0, 100)
	_player.restore_at(read, 0.0)
	assert_lt(WorldPosition.of(_player.global_position).distance_to(saved), 0.001)
	assert_almost_eq(saved.x, 1_600_000.25, 0.01)


func test_a_building_far_out_stands_exactly_after_a_journey() -> void:
	await _go(1_600_000, 320_000)
	var place: WorldPosition = _world.ground_at(WorldPosition.new(1_600_003.125, 0, 320_004.0625))
	var bench: Node3D = Server.restore_building({"object_id": Uuid.v4(), "building_id": "sitzbank",
		"owner": Permissions.player_owner(Client.get_state().account_id), "position": place.to_list()})
	await _go(0, 100)
	await _go(1_600_000, 320_000)
	assert_almost_eq(bench.global_position, place.scene(), Vector3.ONE * 0.001)
	var described: Array = Server.get_buildings_data().filter(func(data: Dictionary) -> bool: return data["building_id"] == "sitzbank")
	assert_eq(described[-1]["position"], place.to_list(), "gespeichert wird die genaue Stelle")


# ---------------------------------------------------------------------------------------------- Hilfen

# Alle Node3D der Spielwelt, ohne Vorschaubilder.
func _bodies(parent: Node) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for node: Node in parent.get_children():
		if node is Viewport and (node as Viewport).own_world_3d:
			continue
		if node is Node3D:
			result.append(node as Node3D)
		result.append_array(_bodies(node))
	return result


# Alle Stellen in der Gegend von «here», die sich Skripte merken: «Objekt.Variable» → Wert.
func _remembered(here: Vector3) -> Dictionary[String, Variant]:
	var result: Dictionary[String, Variant] = {}
	var seen: Dictionary[int, bool] = {}
	_search(get_tree().root, "", here, result, seen)
	return result


func _search(value: Variant, path: String, here: Vector3, result: Dictionary[String, Variant], seen: Dictionary[int, bool]) -> void:
	match typeof(value):
		TYPE_VECTOR3:
			_note(value, path, here, result, value)
		TYPE_VECTOR2:
			_note(Vector3(value.x, here.y, value.y), path, here, result, value)
		TYPE_TRANSFORM3D:
			_note(value.origin, path, here, result, value)
		TYPE_AABB:
			_note(value.position, path, here, result, value)
		TYPE_RECT2:
			_note(Vector3(value.get_center().x, here.y, value.get_center().y), path, here, result, value)
		TYPE_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			for index: int in mini(value.size(), 40):
				_search(value[index], "%s[%d]" % [path, index], here, result, seen)
		TYPE_DICTIONARY:
			for key: Variant in value:
				_search(key, "%s{%s}" % [path, key], here, result, seen)
				_search(value[key], "%s[%s]" % [path, key], here, result, seen)
		TYPE_OBJECT:
			if not is_instance_valid(value) or seen.has((value as Object).get_instance_id()) or value == self or value is GutTest:
				return
			seen[(value as Object).get_instance_id()] = true
			var object := value as Object
			var label: String = str((object as Node).get_path()) if object is Node and (object as Node).is_inside_tree() \
				else "%s<%s>" % [path, (object.get_script() as Script).resource_path.get_file() if object.get_script() != null else object.get_class()]
			if object.get_script() != null and not (object.get_script() as Script).resource_path.begins_with("res://addons"):
				for property: Dictionary in object.get_property_list():
					if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
						_search(object.get(property.name), label + "." + property.name, here, result, seen)
			if object is Node:
				for child: Node in (object as Node).get_children():
					_search(child, "", here, result, seen)


func _note(place: Vector3, path: String, here: Vector3, result: Dictionary[String, Variant], value: Variant) -> void:
	if place.is_finite() and Vector2(place.x - here.x, place.z - here.z).length() < NEAR:
		result[path] = value
