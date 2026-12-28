# Fotomodus (E-107): Kamera im Umkreis, Tiere erkennen, Album auf dem Computer, Zählen auf dem Server, Aufgaben.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const ME: int = Server.LOCAL_PLAYER_ID
const TEST_FOLDER: String = "user://photos_test/"

var _main: Node
var _player: Player
var _mode: PhotoMode
var _herd: AnimalHerd


func before_all() -> void:
	SaveSession.enabled = false
	PhotoAlbum.folder = TEST_FOLDER
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.get_node("Player")
	_mode = _main.get_node("PhotoMode")
	for herd: AnimalHerd in get_tree().get_nodes_in_group(AnimalHerd.GROUP):
		if herd.data.id == "animal_cow" and _herd == null:
			_herd = herd
	await wait_physics_frames(5)


func after_all() -> void:
	_mode.stop()
	for entry: Dictionary in PhotoAlbum.entries():
		PhotoAlbum.remove(entry["file"])
	DirAccess.remove_absolute(TEST_FOLDER + PhotoAlbum.INDEX)
	DirAccess.remove_absolute(TEST_FOLDER)
	PhotoAlbum.folder = PhotoAlbum.FOLDER
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


func test_camera_stays_near_and_above_ground() -> void:
	_mode.start()
	assert_true(_mode.is_active)
	var camera: Camera3D = _main.get_viewport().get_camera_3d()
	for step: int in 60:
		_mode.move_camera(Vector3(0.4, -0.3, 0.1))
	assert_lt(camera.global_position.distance_to(_player.global_position), GameData.photo.reach * 2.0 + 1.5)
	var world: GameWorld = _main.get_node("World")
	assert_gte(camera.global_position.y, world.ground_position(camera.global_position).y + GameData.photo.ground_gap - 0.05)
	_mode.stop()
	assert_false(_mode.is_active)
	assert_ne(_main.get_viewport().get_camera_3d(), camera, "danach wieder die Kamera der Figur")


func test_animals_in_the_picture_are_found() -> void:
	assert_not_null(_herd)
	Server.teleport_player(ME, WorldPosition.of(_herd.global_position + Vector3(0, 1, 0)), 0.0)
	await wait_physics_frames(20)
	_herd.update_now()
	await wait_physics_frames(2)
	var cow: Animal = _herd.animals()[0]
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.look_at_from_position(cow.global_position + Vector3(0, 1.4, 4.0), cow.global_position + Vector3(0, 0.7, 0))
	camera.make_current()
	await wait_physics_frames(2)
	assert_has(PhotoSubjects.find(camera), "animal_cow")
	camera.look_at_from_position(cow.global_position + Vector3(0, 1.4, 4.0), cow.global_position + Vector3(0, 1.4, 40.0))
	assert_does_not_have(PhotoSubjects.find(camera), "animal_cow", "hinter der Kamera")


func test_server_counts_kinds_once_and_moves_quests() -> void:
	Server.teleport_player(ME, WorldPosition.of(_herd.global_position + Vector3(0, 1, 0)), 0.0)
	await wait_physics_frames(3)
	var state: PlayerState = Server.get_state(ME)
	state.quest_log.load_from_dict({"active": {"side_tierfotos": {"step": 0, "progress": 0}}})
	for shot: int in 3:
		assert_true(Server.photos.request_photo(ME, ["animal_cow"]).ok)
	assert_eq(state.progression.get_stat(PhotoService.STAT_KINDS), 1, "jede Art zählt einmal")
	assert_eq(state.quest_log.get_step("side_tierfotos"), 1, "drei Bilder erledigen den ersten Schritt")
	assert_false(Server.photos.request_photo(ME, ["animal_duck", "quatsch", 5]).ok, "auf der Alp gibt es keine Enten")
	assert_false(Client._run_action(ME, &"photo", ["animal_cow"]).ok, "nur Listen")


func test_album_keeps_and_deletes() -> void:
	var before: int = PhotoAlbum.entries().size()
	var image := Image.create_empty(64, 36, false, Image.FORMAT_RGB8)
	var first: String = PhotoAlbum.add(image, {"place": "Lindwil", "day": 2, "time": "12:30", "animals": ["animal_cat"]})
	var second: String = PhotoAlbum.add(image, {"place": "", "day": 2, "time": "12:31", "animals": []})
	assert_ne(first, second, "gleiche Sekunde, eigener Name")
	assert_eq(PhotoAlbum.entries().size(), before + 2)
	assert_eq(PhotoAlbum.entries()[0]["file"], second, "das neueste zuerst")
	var panel: AlbumPanel = _main.get_node("HUD/Root/Menus/AlbumPanel")
	for page: String in ["fotos", "tiere"]:
		panel.page = page
		panel.refresh()
	PhotoAlbum.remove("../settings.cfg")
	PhotoAlbum.remove(first)
	assert_eq(PhotoAlbum.entries().size(), before + 1)
	assert_false(FileAccess.file_exists(TEST_FOLDER + first))


func test_every_animal_has_a_fact() -> void:
	for animal: AnimalData in GameData.get_all_animals():
		assert_ne(animal.fact, "", animal.id)
