# Texte in der Welt: Über Figuren stehen sie nur in der Nähe und nie durch Wände, Schilder nur so weit weg, wie man sie lesen kann.
extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const CONFIG: WorldTextConfig = preload("res://data/balancing/world_text.tres")
## Diese Figur steht den ganzen Tag am selben Ort, 20 m vom Bahnhof entfernt.
const NEIGHBOUR: String = "World/Interactables/Gubler"

var _main: Node
var _world: GameWorld
var _player: Player
var _layer: FigureTextLayer
var _neighbour: Npc


func before_all() -> void:
	SaveSession.enabled = false
	Server.reset()
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_world = _main.get_node("World")
	_player = _main.get_node("Player")
	_layer = get_tree().get_first_node_in_group(FigureTextLayer.GROUP) as FigureTextLayer
	_neighbour = _main.get_node(NEIGHBOUR)
	await wait_physics_frames(5)


func after_all() -> void:
	SaveSession.enabled = true
	remove_child(_main)
	_main.free()
	Server.reset()


# Stellt die eigene Figur so weit südlich von Herrn Gubler hin, mit Blick zu ihm.
func _stand_away(meters: float) -> void:
	_player.restore_transform(_world.ground_position(_neighbour.global_position + Vector3(0, 0, meters)) + Vector3.UP * 0.1, 0.0)
	await wait_seconds(1.0)


func test_1_name_is_visible_from_the_start_of_the_game() -> void:
	var start := get_tree().get_first_node_in_group(GameWorld.ARRIVAL_GROUP) as Node3D
	_player.restore_transform(start.global_position, start.global_rotation.y)
	await wait_seconds(1.0)
	assert_has(_layer.shown(), _neighbour.figure_text, "vom Bahnhof aus liest man «Herr Gubler»")
	assert_almost_eq(_neighbour.figure_text.opacity, 1.0, 0.01)


func test_2_nobody_further_away_has_a_text() -> void:
	for text: FigureText in _layer.shown():
		assert_lte(text.distance, CONFIG.figure_distance + FigureTextLayer.EDGE_METERS, text.title)
	await _stand_away(CONFIG.figure_distance + 4.0)
	assert_does_not_have(_layer.shown(), _neighbour.figure_text, "ein paar Meter weiter ist der Name weg")


func test_3_activity_is_only_shown_close_by() -> void:
	_neighbour.figure_text.activity = "geht spazieren"
	await _stand_away(CONFIG.activity_distance + 4.0)
	assert_eq(_neighbour.figure_text.activity_opacity, 0.0, "von weitem steht nur der Name da")
	assert_has(_layer.shown(), _neighbour.figure_text)
	await _stand_away(CONFIG.activity_distance - 3.0)
	assert_eq(_neighbour.figure_text.activity_opacity, 1.0)
	_neighbour.figure_text.activity = ""


func test_4_walls_hide_the_text() -> void:
	await _stand_away(8.0)
	assert_has(_layer.shown(), _neighbour.figure_text)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 30, 0.5)
	shape.shape = box
	wall.add_child(shape)
	_main.add_child(wall)
	wall.global_position = _neighbour.global_position + Vector3(0, 0, 3)
	await wait_seconds(1.5)
	assert_does_not_have(_layer.shown(), _neighbour.figure_text, "hinter der Wand")
	wall.free()
	await wait_seconds(1.0)
	assert_has(_layer.shown(), _neighbour.figure_text, "ohne Wand wieder da")


func test_5_hidden_in_cutscenes_and_for_absent_figures() -> void:
	Events.cutscene_toggled.emit(true)
	await wait_process_frames(2)
	assert_eq(_layer.shown().size(), 0, "in Filmszenen und auf Fotos")
	Events.cutscene_toggled.emit(false)
	_neighbour.set_away(&"story", true)
	await wait_seconds(0.5)
	assert_does_not_have(_layer.shown(), _neighbour.figure_text)
	_neighbour.set_away(&"story", false)


func test_6_speech_ends_by_itself() -> void:
	_neighbour.figure_text.say("Grüezi!", 0.3)
	_neighbour.figure_text.say("Schöner Tag heute.", 0.6)
	await wait_seconds(0.4)
	assert_eq(_neighbour.figure_text.speech, "Schöner Tag heute.", "das Ende des ersten Satzes löscht den zweiten nicht")
	await wait_seconds(0.4)
	assert_eq(_neighbour.figure_text.speech, "")


func test_7_signs_disappear_when_they_are_too_small_to_read() -> void:
	var small := WorldLabel.new()
	small.font_size = 32
	small.pixel_size = 0.004
	add_child_autofree(small)
	assert_almost_eq(small.visibility_range_end, 0.128 * CONFIG.sign_reach, 0.01)
	small.font_size = 64
	small.update_reach()
	assert_almost_eq(small.visibility_range_end, 0.256 * CONFIG.sign_reach, 0.01, "doppelt so gross, doppelt so weit")
	assert_true(small.font.get(&"generate_mipmaps"), "sonst flimmert sie")


# Ein Label3D ohne WorldLabel wäre von überall zu sehen und würde in der Ferne flimmern.
func test_8_every_text_in_the_world_has_a_reach() -> void:
	for node: Node in _main.find_children("*", "Label3D", true, false):
		assert_true(node is WorldLabel or node is FloatingText, "%s benutzt WorldLabel" % node.get_path())
	for path: String in _scenes_in("res://scenes"):
		var content: String = FileAccess.get_file_as_string(path)
		if content.contains("type=\"Label3D\""):
			assert_string_contains(content, "res://scripts/world/world_label.gd", path)


func _scenes_in(folder: String) -> Array[String]:
	var result: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			result.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		result.append_array(_scenes_in(folder.path_join(inner)))
	return result
