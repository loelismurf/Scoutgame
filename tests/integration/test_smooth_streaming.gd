# Flüssiges Nachladen (E-110): Kollision nur in der Nähe, nahe Bäume erst bei Bedarf, nichts Unbewegliches wird interpoliert.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")

var _main: Node
var _streamer: WorldStreamer


func before_each() -> void:
	SaveSession.enabled = false
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_streamer = (_main.get_node("World") as GameWorld).streamer
	await wait_physics_frames(2)


func after_each() -> void:
	_main.free()
	SaveSession.enabled = true


func test_ground_is_solid_right_where_someone_arrives() -> void:
	var place := Vector3(-300, 0, 300)
	_streamer.ensure_loaded_at(place)
	var zone: Node3D = _zone_node(place)
	assert_true((zone.get_node("Collision") as ZoneCollision).is_complete(), "Boden und Stämme sofort da")
	assert_not_null(zone.get_node_or_null("Collision/Ground"))


func test_landscape_is_not_interpolated() -> void:
	var zone: Node3D = _zone_node((_main.get_node("Player") as Player).global_position)
	var checked: int = 0
	for node: Node in zone.get_meta(&"landscape"):
		checked += 1
		assert_eq(node.physics_interpolation_mode, Node.PHYSICS_INTERPOLATION_MODE_OFF, "%s steht still" % node.name)
	assert_gt(checked, 2)


func test_near_trees_match_their_far_picture() -> void:
	_streamer.set_scanned_nature(true)
	var forest := Vector3(-118, 0, -45)
	(_main.get_node("Player") as Player).restore_transform((_main.get_node("World") as GameWorld).ground_position(forest, 0.2), 0.0)
	_streamer.ensure_loaded_at(forest)
	var zone: Node3D = _zone_node(forest)
	for i: int in 600:
		if _near_groups(zone).size() > 5:
			break
		await wait_process_frames(1)
	var groups: Array[Node] = _near_groups(zone)
	assert_gt(groups.size(), 0, "nahe Bäume sind da")
	for group: Node3D in groups:
		var far := group.get_node(group.visibility_parent) as MultiMeshInstance3D
		var near_count: int = 0
		for child: MultiMeshInstance3D in group.get_children():
			if child.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and child.get_meta(&"stage_begin") == 0.0:
				near_count += child.multimesh.instance_count
		assert_eq(near_count, far.multimesh.instance_count, "gleich viele Bäume nah und fern")


func test_far_picture_stays_until_near_trees_exist() -> void:
	_streamer.set_scanned_nature(true)
	var covered_seen: int = 0
	var waiting_seen: int = 0
	var holes: int = 0
	for i: int in 90:  # während die Welt nachlädt: Jedes Fernbild ohne nahe Bäume muss auch ganz nah zu sehen sein
		await wait_process_frames(1)
		var covered: Dictionary = {}
		for group: Node3D in _near_groups(_streamer):
			covered[group.get_node(group.visibility_parent)] = true
		for far: MultiMeshInstance3D in _streamer.find_children("Fern_*", "MultiMeshInstance3D", true, false):
			covered_seen += int(covered.has(far))
			waiting_seen += int(not covered.has(far))
			holes += int((far.visibility_range_begin > 0.0) != covered.has(far))
	assert_eq(holes, 0, "kein Loch im Wald und keine doppelten Bäume")
	assert_gt(covered_seen, 0, "nahe Bäume sind gekommen")
	assert_gt(waiting_seen, 0, "zeitweise gab es erst das Fernbild")


func test_placed_trees_follow_the_profile() -> void:
	_streamer.set_scanned_nature(true)
	var swapped: Array[Node] = _main.get_node("World").find_children("Scan", "Node3D", true, false)
	assert_gt(swapped.size(), 0, "die alte Buche zeigt den Scan")
	var tree: Node = swapped[0].get_parent()
	assert_false((tree.get_node("Model") as Node3D).visible)
	_streamer.set_scanned_nature(false)
	assert_true((tree.get_node("Model") as Node3D).visible, "wieder gemalt")
	assert_false((tree.get_node("Scan") as Node3D).visible)


func test_felled_tree_stays_felled_when_details_arrive_later() -> void:
	var spot := HarvestSpot.new()
	spot.transform = Transform3D(Basis.IDENTITY, Vector3(10, 0, 10))
	spot.draw(0.0)
	spot.set_solid(false)
	var late := MultiMesh.new()
	late.transform_format = MultiMesh.TRANSFORM_3D
	late.mesh = BoxMesh.new()
	late.instance_count = 1
	late.set_instance_transform(0, Transform3D.IDENTITY)
	spot.add_drawing(late, 0, Vector3(10, 0, 10))
	if DisplayServer.get_name() != "headless":  # ohne Fenster merkt sich Godot die Lagen eines MultiMesh nicht
		assert_lt(late.get_instance_transform(0).basis.get_scale().x, 0.01, "unsichtbar")
	var trunk := CollisionShape3D.new()
	spot.set_shape(trunk)
	assert_true(trunk.disabled, "man läuft hindurch")
	trunk.free()


func _near_groups(zone: Node3D) -> Array[Node]:
	return zone.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return not (node as Node3D).visibility_parent.is_empty())


func _zone_node(place: Vector3) -> Node3D:
	var zone: Vector2i = _streamer.world_data.zone_of(place)
	return _streamer.get_node("Zone_%d_%d" % [zone.x, zone.y])
