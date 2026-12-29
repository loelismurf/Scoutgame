# Figuren des Dorfes (Auftrag 10): Jede hat ein Modell mit demselben Skelett und denselben Bewegungen.
extends GutTest

const NPC_SCENE: PackedScene = preload("res://scenes/npc/npc.tscn")
const WAYS: Array[StringName] = [FigureAnimator.IDLE, FigureAnimator.WALK, FigureAnimator.JOG, FigureAnimator.RUN, FigureAnimator.JUMP, FigureAnimator.LEAP, FigureAnimator.LAND]
const BONES: Array[String] = ["Hips", "Head", "LeftHand", "RightHand", "RightLowerArm", "RightFoot"]


func test_every_figure_has_skeleton_and_moves() -> void:
	for data: NpcData in GameData.get_all_npcs():
		assert_true(data.model != null or data.look != null, "%s hat ein Modell oder sieht aus wie eine Spielfigur" % data.id)
		if data.model != null:
			_check_model(data.model, data.id)


func test_wanderers_have_a_model_for_each_name() -> void:
	var config: StoryWeaverConfig = load("res://data/story/endless/weaver.tres") as StoryWeaverConfig
	assert_eq(config.wanderer_models.size(), config.wanderer_names.size(), "Modelle in der Reihenfolge der Namen")
	for model: PackedScene in config.wanderer_models:
		_check_model(model, model.resource_path)


func test_figure_faces_the_walking_direction() -> void:
	var npc: Npc = _npc("npc_luca")
	assert_almost_eq(npc.get_node("Visual").rotation_degrees.y, 180.0, 0.1, "Modell schaut nach −Z, die Figur geht nach +Z")
	var tall: float = npc.figure_text.global_position.y
	assert_between(tall, 1.7, 2.6, "Name steht knapp über dem Kopf")


func test_staff_is_upright_and_touches_the_ground() -> void:
	var npc: Npc = _npc("npc_eule")
	await wait_physics_frames(3)
	var held := npc.find_child("HeldRightHand", true, false) as HandItem
	assert_not_null(held, "Eule hält ihren Wanderstock")
	if held == null:
		return
	var staff := held.get_child(0) as Node3D
	assert_gt(staff.global_basis.y.normalized().y, 0.97, "senkrecht")
	var box: AABB = _bounds(staff)
	assert_almost_eq(box.position.y, 0.0, 0.08, "Spitze am Boden")


func test_hand_can_be_emptied() -> void:
	var npc: Npc = _npc("npc_luca")
	var model := npc.get_node("Visual/Model") as Node3D
	assert_not_null(HandItem.give(model, GameData.get_item("fackel")))
	assert_not_null(model.find_child("HoldRightHand", true, false), "Unterarm gehoben")
	assert_null(HandItem.give(model, null))
	assert_null(model.find_child("H*RightHand", true, false), "nichts bleibt zurück")


func test_player_figure_has_all_moves() -> void:
	_check_model(load("res://assets/models/characters/player.glb") as PackedScene, "Spielfigur")


func test_moves_in_data_exist() -> void:
	for data: NpcData in GameData.get_all_npcs():
		if data.schedule == null:
			continue
		for entry: NpcScheduleEntry in data.schedule.entries:
			assert_true(entry.move.is_empty() or FigureMoves.is_known(entry.move), "%s: %s" % [data.id, entry.move])
	for item: ItemData in GameData.get_all_items():
		assert_true(item.work_move.is_empty() or FigureMoves.is_known(item.work_move), item.id)
	for source: GatherSourceData in GameData.get_all_gather_sources():
		assert_true(FigureMoves.is_known(source.hand_move), source.id)


func _npc(id: String) -> Npc:
	var npc: Npc = NPC_SCENE.instantiate()
	npc.data = GameData.get_npc(id)
	npc.use_schedule = false
	add_child_autofree(npc)
	return npc


func _check_model(scene: PackedScene, label: String) -> void:
	var model: Node = scene.instantiate()
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	assert_not_null(skeleton, "%s: Skelett" % label)
	for bone: String in BONES:
		assert_gte(skeleton.find_bone(bone), 0, "%s: Knochen %s" % [label, bone])
	var player := model.get_node("AnimationPlayer") as AnimationPlayer
	for move: StringName in WAYS + FigureMoves.LOOPS + FigureMoves.GESTURES + FigureMoves.IN_WATER:
		assert_true(player.has_animation(move), "%s: Bewegung %s" % [label, move])
		if player.has_animation(move):
			var repeats: bool = player.get_animation(move).loop_mode != Animation.LOOP_NONE
			assert_eq(repeats, move in FigureMoves.LOOPS + FigureMoves.IN_WATER or move in WAYS and move not in FigureAnimator.IN_FLIGHT, "%s: %s endlos?" % [label, move])
	model.free()


func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var part: AABB = mesh.global_transform * mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	return box
