# Anleitung in wenigen Karten: beim ersten Start nach der Einleitung, später im Pausenmenü («Wie geht das?»).
class_name GuidePanel
extends MenuPanel

const DATA: GuideData = preload("res://data/intro/anleitung.tres")
const ICON_SIZE: float = 120.0

var _page: int = 0


func _ready() -> void:
	panel_width = 720.0
	super()


## Beim Öffnen immer von vorne.
func refresh() -> void:
	show_page(0)


func page() -> int:
	return _page


func show_page(index: int) -> void:
	_page = clampi(index, 0, DATA.pages.size() - 1)
	var card: GuidePage = DATA.pages[_page]
	set_title(card.title)
	clear_content()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.custom_minimum_size = Vector2(0, 230)
	add_content(row)
	var picture := TextureRect.new()
	picture.texture = card.icon
	picture.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(picture)
	var text: Label = make_label(InputNames.fill(tr(card.text)), 19)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	add_content(buttons)
	var back := Button.new()
	back.text = "Zurück"
	back.disabled = _page == 0
	back.pressed.connect(func() -> void: show_page(_page - 1))
	buttons.add_child(back)
	var place: Label = make_label("%d / %d" % [_page + 1, DATA.pages.size()], 16)
	place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buttons.add_child(place)
	var next := Button.new()
	if _page < DATA.pages.size() - 1:
		next.text = "Weiter"
		next.pressed.connect(func() -> void: show_page(_page + 1))
	else:
		next.text = "Los geht es!"
		next.pressed.connect(close_requested.emit)
	buttons.add_child(next)
	next.grab_focus.call_deferred()
