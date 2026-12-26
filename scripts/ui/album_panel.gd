# Fotoalbum: eigene Bilder ansehen und löschen, dazu das Naturkunde-Album mit allen Tierarten.
# Die Bilder liegen nur auf diesem Computer (PhotoAlbum).
class_name AlbumPanel
extends MenuPanel

const COLUMNS: int = 4
const PER_PAGE: int = 8
const THUMB: Vector2 = Vector2(196, 110)
const LARGE: Vector2 = Vector2(800, 450)

## «fotos» oder «tiere».
var page: String = "fotos"

var _open_file: String = ""
var _first: int = 0
var _asks_delete: bool = false


func _init() -> void:
	panel_width = 880.0


func refresh() -> void:
	clear_content()
	set_title("Fotoalbum")
	var tabs := HBoxContainer.new()
	add_content(tabs)
	_button(tabs, "Meine Bilder", func() -> void: _show_page("fotos"), page != "fotos")
	_button(tabs, "Naturkunde-Album", func() -> void: _show_page("tiere"), page != "tiere")
	_button(tabs, "Fotografieren", func() -> void:
		close_requested.emit()
		Events.photo_mode_requested.emit())
	if page == "tiere":
		_show_animals()
	elif _open_file.is_empty():
		_show_photos()
	else:
		_show_large()


func _show_page(id: String) -> void:
	page = id
	_open_file = ""
	refresh()


func _show_photos() -> void:
	var all: Array[Dictionary] = PhotoAlbum.entries()
	if all.is_empty():
		add_content(make_label(tr("Noch keine Bilder. Mit %s nimmst du die Kamera hervor.") % InputNames.first_key("toggle_photo")))
		return
	_first = clampi(_first, 0, maxi(all.size() - 1, 0) / PER_PAGE * PER_PAGE)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	add_content(grid)
	for entry: Dictionary in all.slice(_first, _first + PER_PAGE):
		var thumb := Button.new()
		thumb.custom_minimum_size = THUMB
		thumb.expand_icon = true
		thumb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		thumb.icon = _texture(entry["file"], THUMB)
		thumb.tooltip_text = _caption(entry)
		thumb.pressed.connect(func() -> void:
			_open_file = entry["file"]
			refresh())
		grid.add_child(thumb)
	if all.size() > PER_PAGE:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		add_content(row)
		_button(row, "Neuere", _turn.bind(-PER_PAGE), _first > 0)
		_button(row, "Ältere", _turn.bind(PER_PAGE), _first + PER_PAGE < all.size())
	add_content(make_label(tr("%d von %d Bildern. Sie liegen nur auf diesem Computer.") % [all.size(), GameData.photo.album_size], 14))


func _turn(step: int) -> void:
	_first += step
	refresh()


func _show_large() -> void:
	var entry: Dictionary = {}
	for candidate: Dictionary in PhotoAlbum.entries():
		if candidate["file"] == _open_file:
			entry = candidate
	if entry.is_empty():
		_show_page.call_deferred("fotos")
		return
	var picture := TextureRect.new()
	picture.texture = _texture(_open_file, LARGE * 1.5)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = LARGE
	add_content(picture)
	add_content(make_label(_caption(entry), 16))
	var row := HBoxContainer.new()
	add_content(row)
	_button(row, "Zurück", func() -> void: _show_page("fotos"))
	_button(row, "Ordner öffnen", func() -> void: OS.shell_open(ProjectSettings.globalize_path(PhotoAlbum.folder)))
	_button(row, "Wirklich löschen?" if _asks_delete else "Löschen", func() -> void:
		if _asks_delete:
			PhotoAlbum.remove(_open_file)
			_open_file = ""
		_asks_delete = not _asks_delete
		refresh())
	_asks_delete = _asks_delete and not _open_file.is_empty()


func _show_animals() -> void:
	var animals: Array[AnimalData] = GameData.get_all_animals()
	var progression: Progression = Client.get_state().progression
	add_content(make_label(tr("%d von %d Tierarten fotografiert. Steh still, dann kommst du näher heran.") % [
		progression.get_stat(PhotoService.STAT_KINDS), animals.size()], 16))
	for animal: AnimalData in animals:
		var has_photo: bool = progression.get_stat(PhotoService.EVENT + animal.id) > 0
		add_content(make_label("%s  %s" % ["✓" if has_photo else "○", tr(animal.display_name)], 18))
		var text: String = tr(animal.fact) if has_photo else tr("Noch kein Bild.")
		if not has_photo and animal.from_hour != animal.to_hour:
			text += " " + tr("Unterwegs von %d bis %d Uhr.") % [animal.from_hour, animal.to_hour]
		add_content(make_label(text, 14))


func _caption(entry: Dictionary) -> String:
	var parts: PackedStringArray = []
	var place: String = str(entry.get("place", ""))
	parts.append(tr(place) if not place.is_empty() else tr("Im offenen Land"))
	parts.append(tr("Tag %d, %s Uhr") % [int(entry.get("day", 1)), str(entry.get("time", ""))])
	for id: Variant in entry.get("animals", []):
		var animal: AnimalData = GameData.get_animal(str(id))
		if animal != null:
			parts.append(tr(animal.display_name))
	return "  ·  ".join(parts)


func _texture(file: String, room: Vector2) -> Texture2D:
	var image: Image = PhotoAlbum.load_image(file)
	if image == null or image.is_empty():
		return null
	var scale_factor: float = minf(1.0, maxf(room.x / image.get_width(), room.y / image.get_height()))
	image.resize(maxi(roundi(image.get_width() * scale_factor), 1), maxi(roundi(image.get_height() * scale_factor), 1), Image.INTERPOLATE_LANCZOS if scale_factor > 0.5 else Image.INTERPOLATE_TRILINEAR)
	return ImageTexture.create_from_image(image)


func _button(parent: Control, text: String, action: Callable, enabled: bool = true) -> void:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.pressed.connect(action)
	parent.add_child(button)
