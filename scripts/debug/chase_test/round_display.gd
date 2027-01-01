# Anzeige des Fangtests: Countdown, Zeit und Stand oben, Puste unten, dazu Laternen und Bändeli (Zöllner) und Pfeile am
# Rand zu allem, was man gerade nicht sieht. Liest nur die laufende Runde (ChaseRound.current).
class_name RoundDisplay
extends Control

## Die Runde ist fertig, und man hat kurz gesehen, was geschah: Jetzt soll das Fenster mit «Nochmals» kommen.
signal round_over

const RESULT_DELAY: float = 1.3
const TEXT_COLOR: Color = Color(1.0, 0.97, 0.88)
const DARK: Color = Color(0.05, 0.05, 0.04, 0.5)
## Heller Rand, damit man auch gelöschte Laternen vor dem dunklen Wald sieht.
const RIM: Color = Color(1.0, 0.97, 0.88, 0.6)
const BREATH_COLOR: Color = Color(0.72, 0.92, 1.0)
const TIRED_COLOR: Color = Color(1.0, 0.6, 0.4)
const LANTERN_COLOR: Color = Color(1.0, 0.72, 0.2)
const BAND_COLOR: Color = Color(0.9, 0.25, 0.2)
const BAR_SIZE: Vector2 = Vector2(240.0, 12.0)
## Abstand der Puste vom unteren Rand; Zeile, Zeichen und Zuruf vom oberen.
const BAR_BOTTOM: float = 150.0
const STATUS_TOP: float = 58.0
const SIGNS_TOP: float = 108.0
const SHOUT_TOP: float = 136.0
const LANTERNS: int = 2
## So gross ist der Kreis der Pfeile (Anteil der Bildhöhe).
const POINTER_CIRCLE: float = 0.36
const GO_SECONDS: float = 0.8

var _status: Label
var _big: Label
var _small: Label
var _shout: Label
var _hidden: Label
var _over_for: float = 0.0
var _has_told: bool = false
var _last_second: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status = _make_label(22, Control.PRESET_CENTER_TOP, STATUS_TOP)
	_big = _make_label(72, Control.PRESET_CENTER, -130.0)
	_small = _make_label(24, Control.PRESET_CENTER, -40.0)
	_shout = _make_label(24, Control.PRESET_CENTER_TOP, SHOUT_TOP)
	_hidden = _make_label(22, Control.PRESET_CENTER_BOTTOM, -BAR_BOTTOM - 44.0)
	_hidden.text = "Versteckt"
	visible = false


func _process(delta: float) -> void:
	var chase: ChaseRound = ChaseRound.current
	visible = chase != null
	if chase == null:
		_over_for = 0.0
		_has_told = false
		return
	_status.text = "%s   ·   %s" % [chase.status_text(), time_text(maxf(chase.data.time_limit - chase.seconds, 0.0))]
	_show_countdown(chase)
	_hidden.visible = chase is SmugglerRound and (chase as SmugglerRound).is_hidden
	_wait_for_result(chase, delta)
	queue_redraw()


func _show_countdown(chase: ChaseRound) -> void:
	var is_waiting: bool = chase.phase == ChaseRound.Phase.COUNTDOWN
	var is_start: bool = chase.phase == ChaseRound.Phase.PLAY and chase.seconds < GO_SECONDS
	_big.visible = is_waiting or is_start
	_small.visible = is_waiting
	_small.text = chase.data.goal_text
	_shout.visible = chase.shout_left > 0.0 and chase.phase == ChaseRound.Phase.PLAY
	_shout.text = chase.shout
	var second: int = ceili(chase.countdown) if is_waiting else 0
	_big.text = str(second) if is_waiting else "Los!"
	if second != _last_second:
		_last_second = second
		if is_waiting:
			Sounds.play(&"drum_low")
		elif is_start:
			Sounds.play(&"drum_high")


func _wait_for_result(chase: ChaseRound, delta: float) -> void:
	if chase.phase != ChaseRound.Phase.OVER:
		_over_for = 0.0
		_has_told = false
		return
	_over_for += delta
	if _over_for >= RESULT_DELAY and not _has_told:
		_has_told = true
		round_over.emit()


static func time_text(seconds: float) -> String:
	var whole: int = ceili(seconds)
	return "%d:%02d" % [whole / 60, whole % 60]


func _draw() -> void:
	var chase: ChaseRound = ChaseRound.current
	if chase == null:
		return
	_draw_breath(chase.player.stamina)
	if chase is SmugglerRound:
		_draw_signs(chase as SmugglerRound)
	if chase.phase == ChaseRound.Phase.PLAY:
		for pointer: Array in chase.pointers():
			_draw_pointer(pointer[0], pointer[1])


func _draw_breath(stamina: Stamina) -> void:
	if stamina == null:
		return
	var corner := Vector2((size.x - BAR_SIZE.x) * 0.5, size.y - BAR_BOTTOM)
	draw_rect(Rect2(corner - Vector2.ONE * 3.0, BAR_SIZE + Vector2.ONE * 6.0), DARK)
	draw_rect(Rect2(corner, Vector2(BAR_SIZE.x * stamina.share, BAR_SIZE.y)), TIRED_COLOR if stamina.is_out else BREATH_COLOR)
	if stamina.is_out:  # bis hierhin muss sie sich erholen
		var mark: float = corner.x + BAR_SIZE.x * stamina.config.needed_share
		draw_line(Vector2(mark, corner.y - 3.0), Vector2(mark, corner.y + BAR_SIZE.y + 3.0), TEXT_COLOR, 2.0)


# Links die Laternen (die zweite füllt sich mit dem Verdacht), rechts die Bändeli.
func _draw_signs(chase: SmugglerRound) -> void:
	for index: int in LANTERNS:
		var center := Vector2(size.x * 0.5 - 70.0 + index * 34.0, SIGNS_TOP)
		var is_lit: bool = chase.lanterns > index
		draw_circle(center, 13.0, DARK)
		draw_arc(center, 14.0, 0.0, TAU, 32, RIM, 2.0, true)
		if is_lit:
			draw_circle(center, 18.0, Color(LANTERN_COLOR, 0.25))
			draw_circle(center, 10.0, LANTERN_COLOR)
		elif chase.lanterns == index and chase.suspicion > 0.0:
			draw_arc(center, 11.0, -PI * 0.5, -PI * 0.5 + TAU * chase.suspicion, 24, LANTERN_COLOR, 4.0, true)
	for index: int in chase.config.bands:
		var corner := Vector2(size.x * 0.5 + 24.0 + index * 24.0, SIGNS_TOP - 12.0)
		var band := Rect2(corner, Vector2(14.0, 24.0))
		draw_rect(band, BAND_COLOR if index < chase.bands else DARK)
		draw_rect(band.grow(1.0), RIM, false, 2.0)


# Ein Pfeil auf einem Kreis um die Bildmitte, solange der Ort nicht im Bild ist.
func _draw_pointer(place: Vector3, color: Color) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or camera.is_position_in_frustum(place):
		return
	var local: Vector3 = camera.global_transform.affine_inverse() * place
	var direction := Vector2(local.x, local.z).normalized()  # vorne (−Z) ist oben im Bild
	var tip: Vector2 = size * 0.5 + direction * size.y * POINTER_CIRCLE
	var side := Vector2(-direction.y, direction.x) * 13.0
	draw_colored_polygon(PackedVector2Array([tip + direction * 22.0, tip + side, tip - side]), color)


func _make_label(font_size: int, preset: Control.LayoutPreset, top: float) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05))
	add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = top
	return label
