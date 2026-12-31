# Eine kleine Filmszene im Spiel: Kamerafahrten mit je einem Satz, dann geht es weiter. Jede Taste überspringt sie.
# Bilder und Texte: IntroData (data/intro/ankunft.tres, data/story/scenes/*.tres).
#
# Reine Darstellung auf dem eigenen Computer: Die Figur bleibt, wo sie ist, die Welt läuft weiter.
class_name Cutscene
extends CanvasLayer

signal finished

const GAME_THEME: Theme = preload("res://assets/ui/game_theme.tres")
const BAR_HEIGHT: float = 90.0
const DEFAULT_FOV: float = 60.0

## Was erzählt wird: Einstellungen mit je einem Satz.
var data: IntroData
var player: Player
## Von hier aus sind die Kamerapunkte gemessen (StorySceneData.anchor). null = Punkte der Welt.
var anchor: Node3D = null
var _camera: Camera3D
var _text: Label
var _cover: ColorRect
var _shot: int = -1
var _time: float = 0.0
var _seconds: float = 0.0
var _is_over: bool = false


func _ready() -> void:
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
	if is_press and event.is_pressed() and not event.is_echo() and (_shot > 0 or _time >= data.skip_after_seconds):
		finish()


func _process(delta: float) -> void:
	if _is_over:
		return
	_time += delta
	var shot: IntroShot = data.shots[_shot]
	if _time >= _seconds:
		_next_shot()
		return
	_place_camera(shot, _time / _seconds)
	# Weiche Blende am Anfang und am Ende jeder Einstellung (die letzte geht ohne Blende ins Spiel über).
	var edge: float = minf(_time, INF if shot.ends_at_player else _seconds - _time)
	_cover.color.a = 1.0 - clampf(edge / maxf(data.fade_seconds, 0.01), 0.0, 1.0)


## Beendet die Einleitung sofort und gibt das Spiel frei.
func finish() -> void:
	if _is_over:
		return
	_is_over = true
	Voices.stop()
	_player_camera().make_current()
	Events.cutscene_toggled.emit(false)
	finished.emit()
	queue_free()


## Nummer der laufenden Einstellung (für Tests).
func current_shot() -> int:
	return _shot


## So lange bleibt die laufende Einstellung stehen (für Tests).
func current_seconds() -> float:
	return _seconds


func _next_shot() -> void:
	_shot += 1
	_time = 0.0
	if _shot >= data.shots.size():
		finish()
		return
	var shot: IntroShot = data.shots[_shot]
	_text.text = _fill(shot.text)
	# Braucht die Erzählstimme länger als geplant, wartet das Bild auf sie.
	var spoken: float = Voices.narrate(shot.text)
	_seconds = maxf(shot.seconds, spoken + Voices.CONFIG.scene_rest_seconds) if spoken > 0.0 else shot.seconds
	if not shot.sound.is_empty():
		Sounds.play_at(shot.sound, _view(shot.to_target, shot.from_position).origin)
	_place_camera(shot, 0.0)
	_camera.make_current()


# «{name}» im Text ist der eigene Pfadiname.
func _fill(text: String) -> String:
	var state: PlayerState = Client.get_state()
	return tr(text).replace("{name}", state.pfadiname if state != null else "")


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


## Ein Punkt der Szene (x, z) in der geladenen Welt; seine Höhe zählt ab dem Boden.
static func scene_point(point: Vector3, from: Node3D) -> Vector3:
	return from.global_transform * Vector3(point.x, 0, point.z) if from != null else WorldPosition.scene_of(point)


func _view(position: Vector3, target: Vector3) -> Transform3D:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var eye: Vector3 = world.ground_position(scene_point(position, anchor), position.y)
	return Transform3D(Basis.IDENTITY, eye).looking_at(world.ground_position(scene_point(target, anchor), target.y))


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
	skip.text = tr("Antippen: überspringen") if InputMode.is_touch else tr("Beliebige Taste: überspringen")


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
