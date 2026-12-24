# Pfadiheim Falkennest: Aussenseite wechselt mit der Geschichte, der Raum ist begehbar.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const PLAYER_ID: int = Server.LOCAL_PLAYER_ID
const ROOF_QUEST: String = "main_2_1"

var _main: Node
var _player: Player


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_player.restore_transform(Vector3(0, 0.3, -18), 0.0)
	await wait_physics_frames(15)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


# Läuft mit gedrückter Vorwärts-Taste zu einem Punkt (nur waagrecht gemessen).
func _walk_to(target: Vector3) -> bool:
	var rig: CameraRig = _player.get_node("CameraRig")
	var arrived: bool = false
	for frame: int in 240:
		var way: Vector3 = target - _player.global_position
		way.y = 0.0
		if way.length() < 0.2:
			arrived = true
			break
		rig.snap_to_target(atan2(-way.x, -way.z))
		Input.action_press("move_forward")
		await get_tree().physics_frame
	Input.action_release("move_forward")
	return arrived


func test_player_walks_in_and_out() -> void:
	assert_true(await _walk_to(Vector3(0, 0, -23.4)), "durch die offene Tür")
	var floor_height: float = _player.global_position.y
	assert_true(await _walk_to(Vector3(2.2, 0, -25.0)), "am Tisch vorbei")
	assert_almost_eq(_player.global_position.y, floor_height, 0.05, "der Boden ist eben")
	assert_false(await _walk_to(Vector3(8, 0, -25.0)), "die Wand hält")
	assert_true(await _walk_to(Vector3(0, 0, -23.4)))
	assert_true(await _walk_to(Vector3(0, 0, -19)), "wieder hinaus")


# Die Treppe steht (von vorne) rechts neben der Tür, der Nähtisch oben in der Dachstube.
func test_stairs_lead_to_the_upper_room_and_back() -> void:
	assert_true(await _walk_to(Vector3(0, 0, -23.4)))
	assert_true(await _walk_to(Vector3(4.2, 0, -23.1)), "der Weg zur Treppe ist frei")
	assert_true(await _walk_to(Vector3(4.2, 0, -28.6)), "die Treppe hinauf")
	assert_almost_eq(_player.global_position.y, 3.1, 0.1, "auf dem Boden der Dachstube")
	assert_true(await _walk_to(Vector3(2.6, 0, -28.3)), "zum Nähtisch")
	assert_true(await _walk_to(Vector3(0, 0, -25)), "quer durch die Dachstube")
	assert_true(await _walk_to(Vector3(2.8, 0, -28.2)))
	assert_true(await _walk_to(Vector3(4.2, 0, -28.6)))
	assert_true(await _walk_to(Vector3(4.2, 0, -23.1)), "wieder hinunter")
	assert_almost_eq(_player.global_position.y, 0.12, 0.1)


func test_outside_follows_the_story() -> void:
	var variant: QuestVariant = _main.find_child("Outside", true, false) as QuestVariant
	assert_true(variant.before.visible, "am Anfang verfallen")
	assert_false(variant.after.visible)
	var quest_log: QuestLog = Server.get_state(PLAYER_ID).quest_log
	var before: Dictionary = quest_log.to_dict()
	quest_log.load_from_dict({"active": {}, "completed": [ROOF_QUEST]})
	Client.quests_changed.emit()
	assert_true(variant.after.visible, "Dach geflickt: renoviert")
	assert_false(variant.before.visible)
	quest_log.load_from_dict(before)
	Client.quests_changed.emit()
	assert_true(variant.before.visible)
