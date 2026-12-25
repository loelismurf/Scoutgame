# Bild eines Gegenstands für Fenster und Listen. Ohne Bild erscheint ein Kästchen in der Platzhalterfarbe.
# Zeigt man mit der Maus darauf, steht dort, was es ist und woher man es bekommt (ItemSources).
class_name ItemIcon
extends RefCounted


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
	return view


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
