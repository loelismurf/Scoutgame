# Einleitung beim allerersten Start: drei Kamerafahrten mit je einem Satz, dann steht man am Bahnhof mit Blick aufs Dorf.
# Jede Taste überspringt sie. Bilder und Texte: data/intro/ankunft.tres.
#
# Reine Darstellung auf dem eigenen Computer: Die Figur steht schon am Ankunftsort (SaveSession), die Welt läuft weiter.
class_name ArrivalIntro
extends CanvasLayer

signal finished

const DATA: IntroData = preload("res://data/intro/ankunft.tres")
const GAME_THEME: Theme = preload("res://assets/ui/game_theme.tres")
const BAR_HEIGHT: float = 90.0
const DEFAULT_FOV: float = 60.0

var player: Player
var _camera: Camera3D
var _text: Label
var _cover: ColorRect
var _shot: int = -1
var _time: float = 0.0
var _is_over: bool = false


## Ist das ein ganz neues Abenteuer? (erstes Ziel noch offen, Figur steht noch am Ankunftsort)
static func should_play(own_player: Player) -> bool:
	var state: PlayerState = Client.get_state()
	if state == null or own_player == null:
		return false
	var log: QuestLog = state.quest_log
	var arrival: Node3D = own_player.get_tree().get_first_node_in_group(GameWorld.ARRIVAL_GROUP) as Node3D
	return arrival != null and DATA.quest_id in log.get_active_ids() and log.get_step(DATA.quest_id) == 0 \
		and own_player.global_position.distance_to(arrival.global_position) <= DATA.start_radius


func _ready() -> void:
	name = "ArrivalIntro"
	layer = 40
	_build()
	_camera = Camera3D.new()
	_camera.far = _player_camera().far
	add_child(_camera)
	Events.cutscene_toggled.emit(true)
	_next_shot()


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var is_press: bool = event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	if is_press and event.is_pressed() and not event.is_echo():
		finish()


func _process(delta: float) -> void:
	if _is_over:
		return
	_time += delta
	var shot: IntroShot = DATA.shots[_shot]
	if _time >= shot.seconds:
		_next_shot()
		return
	_place_camera(shot, _time / shot.seconds)
	# Weiche Blende am Anfang und am Ende jeder Einstellung (die letzte geht ohne Blende ins Spiel über).
	var edge: float = minf(_time, INF if shot.ends_at_player else shot.seconds - _time)
	_cover.color.a = 1.0 - clampf(edge / maxf(DATA.fade_seconds, 0.01), 0.0, 1.0)


## Beendet die Einleitung sofort und gibt das Spiel frei.
func finish() -> void:
	if _is_over:
		return
	_is_over = true
	_player_camera().make_current()
	Events.cutscene_toggled.emit(false)
	finished.emit()
	queue_free()


## Nummer der laufenden Einstellung (für Tests).
func current_shot() -> int:
	return _shot


func _next_shot() -> void:
	_shot += 1
	_time = 0.0
	if _shot >= DATA.shots.size():
		finish()
		return
	_text.text = DATA.shots[_shot].text
	_place_camera(DATA.shots[_shot], 0.0)
	_camera.make_current()


func _place_camera(shot: IntroShot, share: float) -> void:
	var start: Transform3D = _view(shot.from_position, shot.from_target)
	var end: Transform3D = _view(shot.to_position, shot.to_target)
	var weight: float = share
	if shot.ends_at_player:
		end = _player_camera().global_transform
		weight = smoothstep(0.0, 1.0, share)
		_camera.fov = lerpf(DEFAULT_FOV, _player_camera().fov, weight)
	else:
		_camera.fov = DEFAULT_FOV
	_camera.global_transform = start.interpolate_with(end, weight)


func _view(position: Vector3, target: Vector3) -> Transform3D:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var eye: Vector3 = world.ground_position(position, position.y)
	return Transform3D(Basis.IDENTITY, eye).looking_at(world.ground_position(target, target.y))


func _player_camera() -> Camera3D:
	return player.get_node("CameraRig/SpringArm3D/Camera3D") as Camera3D


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = GAME_THEME
	add_child(root)
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_cover)
	for preset: Control.LayoutPreset in [Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.custom_minimum_size = Vector2(0, BAR_HEIGHT)
		bar.grow_vertical = Control.GROW_DIRECTION_END if preset == Control.PRESET_TOP_WIDE else Control.GROW_DIRECTION_BEGIN
		bar.set_anchors_preset(preset)
		root.add_child(bar)
	_text = _make_label(22, Control.PRESET_BOTTOM_WIDE, HORIZONTAL_ALIGNMENT_CENTER, root)
	_text.offset_top = -BAR_HEIGHT
	_text.offset_left = 60.0
	_text.offset_right = -60.0
	var skip: Label = _make_label(15, Control.PRESET_TOP_WIDE, HORIZONTAL_ALIGNMENT_RIGHT, root)
	skip.offset_bottom = BAR_HEIGHT
	skip.offset_right = -24.0
	skip.text = "Beliebige Taste: überspringen"


func _make_label(font_size: int, preset: Control.LayoutPreset, alignment: HorizontalAlignment, root: Control) -> Label:
	var label := Label.new()
	label.set_anchors_preset(preset)
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	root.add_child(label)
	return label
