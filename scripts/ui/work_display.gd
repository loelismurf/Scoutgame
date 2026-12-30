# Anzeige beim Arbeiten mit Beil und Säge (WorkGame): was zu tun ist, der Balken und wie der letzte Schlag war.
class_name WorkDisplay
extends VBoxContainer

const BAR_SIZE: Vector2 = Vector2(360, 24)
const FRAME_COLOR: Color = Color(0.16, 0.12, 0.08, 0.85)
const MISS_COLOR: Color = Color(0.62, 0.26, 0.16)
const EDGE_COLOR: Color = Color(0.88, 0.68, 0.24)
const GOOD_COLOR: Color = Color(0.38, 0.68, 0.32)
const MARK_COLOR: Color = Color(1.0, 0.97, 0.88)

var work: WorkGame

var _label: Label
var _bar: Control
var _result: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	_result = _make_label(18)
	_label = _make_label(22)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(BAR_SIZE.x, BAR_SIZE.y + 10.0)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	hide()
	work.changed.connect(_refresh)


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", MARK_COLOR)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	return label


func _process(_delta: float) -> void:
	if not visible:
		return
	if work.phase == WorkGame.Phase.SAW:
		if InputMode.is_touch:
			_label.text = tr("Ziehen: leicht drücken") if work.is_pulling else tr("Stossen: loslassen")
		else:
			_label.text = tr("Ziehen: [%s] leicht drücken") % _key() if work.is_pulling else tr("Stossen: [%s] loslassen") % _key()
	_bar.queue_redraw()


func _refresh() -> void:
	visible = work.is_active()
	if not visible:
		return
	if work.phase != WorkGame.Phase.SAW:
		_label.text = tr("Im grünen Feld zuschlagen") if InputMode.is_touch else tr("[%s] im grünen Feld: zuschlagen") % _key()
	var is_saw: bool = work.phase == WorkGame.Phase.SAW
	match work.result:
		WorkGame.Result.NONE:
			_result.text = ""
		WorkGame.Result.GOOD:
			_result.text = "Schöner Zug!" if is_saw else "Volltreffer!"
		WorkGame.Result.EDGE:
			_result.text = "Fast im Takt" if is_saw else "Gestreift"
		WorkGame.Result.MISS:
			_result.text = "Die Säge klemmt – beim Stossen nicht drücken" if is_saw else "Daneben!"
	_result.text = tr(_result.text)
	_result.modulate = [MARK_COLOR, MISS_COLOR.lightened(0.45), EDGE_COLOR.lightened(0.3), GOOD_COLOR.lightened(0.45)][work.result]
	var other: ItemData = work.other_tool()
	if other != null and not InputMode.is_touch:  # mit Touch gibt es dafür einen Knopf
		_label.text += tr("   ·   [%s] %s nehmen") % [InputNames.first_key("switch_tool"), tr(other.display_name)] if not is_saw else ""


func _key() -> String:
	return InputNames.first_key("interact")


func _draw_bar() -> void:
	var config: WorkGameConfig = Accessibility.work_game()
	_bar.draw_rect(Rect2(Vector2(-3, -3), BAR_SIZE + Vector2(6, 6)), FRAME_COLOR)
	if work.phase == WorkGame.Phase.SAW:
		# Ziehen füllt den Balken nach rechts, Stossen leert ihn wieder.
		var is_right: bool = Accessibility.is_held(&"interact") == work.is_pulling
		_bar.draw_rect(Rect2(Vector2.ZERO, BAR_SIZE), FRAME_COLOR.lightened(0.25))
		_bar.draw_rect(Rect2(0, 0, work.marker * BAR_SIZE.x, BAR_SIZE.y), GOOD_COLOR if is_right else MISS_COLOR)
	else:
		_bar.draw_rect(Rect2(Vector2.ZERO, BAR_SIZE), MISS_COLOR)
		_draw_field(config.target_width * 0.5 + config.edge_width, EDGE_COLOR)
		_draw_field(config.target_width * 0.5, GOOD_COLOR)
		for side: float in [-0.5, 0.5]:  # Rand des Zielfelds: auch ohne Farbe zu sehen
			var x: float = clampf(work.target + side * config.target_width, 0.0, 1.0) * BAR_SIZE.x
			_bar.draw_rect(Rect2(x - 1.5, -4.0, 3.0, BAR_SIZE.y + 8.0), MARK_COLOR)
	_bar.draw_rect(Rect2(work.marker * BAR_SIZE.x - 3.0, -6.0, 6.0, BAR_SIZE.y + 12.0), MARK_COLOR)


func _draw_field(half_width: float, color: Color) -> void:
	var from: float = clampf(work.target - half_width, 0.0, 1.0) * BAR_SIZE.x
	var to: float = clampf(work.target + half_width, 0.0, 1.0) * BAR_SIZE.x
	_bar.draw_rect(Rect2(from, 0, to - from, BAR_SIZE.y), color)
