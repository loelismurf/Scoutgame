# Bild eines Gegenstands für Fenster und Listen. Ohne Bild erscheint ein Kästchen in der Platzhalterfarbe.
# Zeigt man mit der Maus darauf, steht dort, was es ist und woher man es bekommt (ItemSources).
# Bessere Werkzeuge tragen unten rechts Sterne: einer für Stufe 2, zwei für Stufe 3.
class_name ItemIcon
extends RefCounted

const STAR_COLOR: Color = Color(1.0, 0.82, 0.25)


## Neues Bild, «size» Pixel breit und hoch. Klicks gehen auch an das Element dahinter.
static func create(item: ItemData, size: float) -> Control:
	var view: Control
	if item.icon != null:
		view = IconView.create(item.icon, size)
	else:
		var swatch := ColorRect.new()
		swatch.color = item.color
		view = swatch
	view.custom_minimum_size = Vector2(size, size)
	view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	view.mouse_filter = Control.MOUSE_FILTER_PASS
	view.tooltip_text = ItemSources.tooltip(item)
	if item.level() > 1:
		view.add_child(_stars(item.level() - 1, size))
	return view


static func _stars(count: int, size: float) -> Label:
	var label := Label.new()
	label.text = "★".repeat(count)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", maxi(roundi(size * 0.3), 11))
	label.add_theme_color_override("font_color", STAR_COLOR)
	label.add_theme_color_override("font_outline_color", Color(0.25, 0.16, 0.05))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return label


## Bild und Beschriftung nebeneinander.
static func with_label(item: ItemData, size: float, label: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.tooltip_text = ItemSources.tooltip(item)
	row.add_child(create(item, size))
	label.tooltip_text = row.tooltip_text
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row
