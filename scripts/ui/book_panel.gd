# Bilderbuch-Fenster: links das Bild, rechts der Text, blättern mit den Knöpfen. Ohne Buch (Regal benutzt) zeigt es die Auswahl.
class_name BookPanel
extends MenuPanel

## ID aus data/heim/books.json; "" = Auswahl.
var book_id: String = ""
var page_index: int = 0


func _init() -> void:
	panel_width = 760.0


func show_book(id: String) -> void:
	book_id = id
	page_index = 0


func refresh() -> void:
	clear_content()
	var book: Dictionary = GameData.homes.books.get(book_id, {})
	if book.is_empty():
		_show_shelf()
		return
	set_title(tr(book.title))
	var page: Dictionary = book.pages[page_index]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_content(row)
	var picture := PicturePage.new()
	picture.custom_minimum_size = Vector2(420, 300)
	picture.clip_contents = true
	picture.page = page
	row.add_child(picture)
	var text: Label = make_label(tr(page.text), 20)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	add_content(buttons)
	_add_button(buttons, "Zurückblättern", page_index > 0, turn_page.bind(-1))
	var number: Label = make_label(tr("Seite %d von %d") % [page_index + 1, book.pages.size()], 16)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	buttons.add_child(number)
	_add_button(buttons, "Umblättern", page_index < book.pages.size() - 1, turn_page.bind(1))
	_add_button(buttons, "Anderes Buch", true, func() -> void:
		show_book("")
		refresh())


func turn_page(step: int) -> void:
	page_index = clampi(page_index + step, 0, GameData.homes.books[book_id].pages.size() - 1)
	refresh()


func _show_shelf() -> void:
	set_title("Bücherregal")
	add_content(make_label("Welches Buch möchtest du anschauen?"))
	var grid := GridContainer.new()
	grid.columns = 2
	add_content(grid)
	for id: String in GameData.homes.books:
		_add_button(grid, GameData.homes.books[id].title, true, func() -> void:
			show_book(id)
			refresh())


func _add_button(parent: Control, text: String, enabled: bool, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if parent is GridContainer else Control.SIZE_FILL
	button.pressed.connect(action)
	parent.add_child(button)
