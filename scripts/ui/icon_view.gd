# Bild in fester Grösse für Fenster und Anzeigen, scharf auch wenn es klein gezeigt wird.
class_name IconView
extends RefCounted


## Neues Bild, «size» Pixel breit und hoch. Klicks gehen an das Element dahinter.
static func create(texture: Texture2D, size: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.custom_minimum_size = Vector2(size, size)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


## Bild und Beschriftung nebeneinander.
static func with_label(texture: Texture2D, size: float, label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.tooltip_text = label.tooltip_text
	if texture != null:
		row.add_child(create(texture, size))
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row
