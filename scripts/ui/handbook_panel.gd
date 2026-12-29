# Das Pfadibüchlein: links die Kapitel und Seiten, rechts die Theorie. Man öffnet es im Pausenmenü, am Übungsposten und
# bei jeder Wissensfrage im Pfadipass.
class_name HandbookPanel
extends MenuPanel

const LIST_WIDTH: float = 300.0
const TEXT_SIZE: int = 18

var _page: HandbookPage
var _list: VBoxContainer
var _text: VBoxContainer


func _ready() -> void:
	panel_width = 1060.0
	super()
	set_title("Pfadibüchlein")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	add_content(row)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	row.add_child(_list)
	_text = VBoxContainer.new()
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(0, 420)
	_text.add_theme_constant_override("separation", 10)
	row.add_child(_text)


## Diese Seite aufschlagen (vom HUD, bevor das Fenster aufgeht). Unbekannt oder leer = dort weiterlesen, wo man war.
func open_page(page_id: String) -> void:
	var page: HandbookPage = GameData.get_handbook_page(page_id)
	if page != null:
		_page = page


func refresh() -> void:
	if _page == null:
		_page = GameData.get_handbook_pages()[0]
	_fill_list()
	_fill_text()


func page() -> HandbookPage:
	return _page


# Alle Kapitel, aber nur die Seiten des offenen: So passt die Liste ohne Rollen.
func _fill_list() -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var topic: String = ""
	for page: HandbookPage in GameData.get_handbook_pages():
		var is_open: bool = page.topic == _page.topic
		if page.topic != topic:
			topic = page.topic
			_add_entry(topic, page, is_open)
		if is_open:
			_add_entry("   " + tr(page.title), page, page == _page)


func _add_entry(text: String, page: HandbookPage, is_current: bool) -> void:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.disabled = is_current
	button.pressed.connect(func() -> void:
		_page = page
		refresh())
	_list.add_child(button)


func _fill_text() -> void:
	for child: Node in _text.get_children():
		_text.remove_child(child)
		child.queue_free()
	_text.add_child(make_label(_page.title, 24))
	add_page_to(_text, _page, self)


## Text, Zeichnungen und Druckknopf einer Seite in einen Behälter füllen (auch für das Kursfenster).
static func add_page_to(box: VBoxContainer, page: HandbookPage, panel: MenuPanel) -> void:
	box.add_child(panel.make_rich_label(page.text, TEXT_SIZE))
	if not page.pictures.is_empty():
		var pictures := HFlowContainer.new()
		pictures.add_theme_constant_override("h_separation", 24)
		box.add_child(pictures)
		for index: int in page.pictures.size():
			var column := VBoxContainer.new()
			var picture := LessonPicture.new()
			picture.picture = page.pictures[index]
			if page.pictures.size() == 1:
				column.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # ein einzelnes Bild (Tabelle, Gitter) bekommt die ganze Breite
			column.add_child(picture)
			column.add_child(panel.make_label(page.captions[index], 15))
			pictures.add_child(column)
	if not page.sheet.is_empty():
		var print_button := Button.new()
		print_button.text = panel.tr("%s drucken (A6)") % panel.tr(PrintSheet.title(page.sheet))
		print_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		print_button.pressed.connect(PrintSheet.open_for_printing.bind(page.sheet))
		box.add_child(print_button)
