# Anzeige beim Angeln: was gerade zu tun ist, im Kampf die Spannung der Schnur und wie nah der Fisch ist, am Schluss der Fang.
class_name FishingDisplay
extends VBoxContainer

const BAR_SIZE: Vector2 = Vector2(320, 22)
const PICTURE_SIZE: float = 96.0
const FRAME_COLOR: Color = Color(0.16, 0.12, 0.08, 0.85)
const GOOD_COLOR: Color = Color(0.36, 0.66, 0.78)
const BAD_COLOR: Color = Color(0.62, 0.26, 0.16)
const MARK_COLOR: Color = Color(1.0, 0.97, 0.88)
const NEAR_COLOR: Color = Color(0.95, 0.75, 0.3)

var fishing: Fishing

var _picture: TextureRect
var _label: Label
var _bar: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	_picture = IconView.create(null, PICTURE_SIZE)
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_picture)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", MARK_COLOR)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(BAR_SIZE.x, BAR_SIZE.y + 14.0)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	hide()
	fishing.phase_changed.connect(_on_phase_changed)


func _process(_delta: float) -> void:
	if _bar.visible:
		_bar.queue_redraw()


func _on_phase_changed(phase: Fishing.Phase) -> void:
	visible = phase != Fishing.Phase.OFF
	_bar.visible = phase == Fishing.Phase.FIGHT
	_picture.visible = phase == Fishing.Phase.SHOW and not fishing.last_catch.is_empty()
	if _picture.visible:
		_picture.texture = GameData.get_fish(String(fishing.last_catch.id)).item.icon
	var key: String = InputNames.first_key("interact")
	match phase:
		Fishing.Phase.CASTING, Fishing.Phase.WAITING:
			_label.text = tr("Warte, bis der Schwimmer untergeht …") if InputMode.is_touch \
				else tr("Warte, bis der Schwimmer untergeht …   [%s] einholen") % key
		Fishing.Phase.BITE:
			_label.text = tr("Biss!") if InputMode.is_touch else tr("Biss!   [%s]") % key
		Fishing.Phase.FIGHT:
			_label.text = tr("Halten: einholen  ·  loslassen: Schnur geben") if InputMode.is_touch \
				else tr("[%s] halten: einholen  ·  loslassen: Schnur geben") % key
		Fishing.Phase.SHOW:
			_label.text = _describe(fishing.last_catch)


func _describe(caught: Dictionary) -> String:
	if caught.is_empty():
		return ""
	var fish: FishData = GameData.get_fish(String(caught.id))
	var text: String = tr("%s, %d cm!") % [tr(fish.item.display_name), int(caught.length)]
	if bool(caught.is_new):
		text += "  " + tr("Neu im Fischbuch!")
	elif bool(caught.is_record):
		text += "  " + tr("Dein grösster bisher!")
	if not bool(caught.kept):
		text += "\n" + tr("Noch zu klein – du setzt ihn sorgfältig zurück.")
	return text


func _draw_bar() -> void:
	if fishing.fight == null:
		return
	var good: Vector2 = Accessibility.leisure().good_tension
	_bar.draw_rect(Rect2(Vector2(-3, -3), BAR_SIZE + Vector2(6, 6)), FRAME_COLOR)
	_bar.draw_rect(Rect2(Vector2.ZERO, BAR_SIZE), BAD_COLOR)
	_bar.draw_rect(Rect2(good.x * BAR_SIZE.x, 0, (good.y - good.x) * BAR_SIZE.x, BAR_SIZE.y), GOOD_COLOR)
	for edge: float in [good.x, good.y]:  # Rand des guten Bereichs: auch ohne Farbe zu sehen
		_bar.draw_rect(Rect2(edge * BAR_SIZE.x - 1.5, -4.0, 3.0, BAR_SIZE.y + 8.0), MARK_COLOR)
	var x: float = clampf(fishing.fight.tension, 0.0, 1.0) * BAR_SIZE.x
	_bar.draw_rect(Rect2(x - 3.0, -5.0, 6.0, BAR_SIZE.y + 10.0), MARK_COLOR)
	_bar.draw_rect(Rect2(0, BAR_SIZE.y + 6.0, BAR_SIZE.x, 6.0), FRAME_COLOR)
	_bar.draw_rect(Rect2(0, BAR_SIZE.y + 6.0, BAR_SIZE.x * clampf(fishing.fight.progress, 0.0, 1.0), 6.0), NEAR_COLOR)
