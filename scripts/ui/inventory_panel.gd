# Rucksack-Fenster: zeigt alle Plätze mit Gegenstand und Anzahl. Nur Anzeige – ändert nichts.
class_name InventoryPanel
extends MenuPanel

const COLUMNS: int = 6
const SLOT_SIZE := Vector2(80, 70)


func _ready() -> void:
	super()
	set_title("Rucksack")
	Server.inventory_changed.connect(func(player_id: int) -> void:
		if player_id == Server.LOCAL_PLAYER_ID and visible:
			refresh())


func refresh() -> void:
	clear_content()
	var state: PlayerState = Server.get_state(Server.LOCAL_PLAYER_ID)
	if state == null:
		return
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	add_content(grid)
	for slot: Dictionary in state.inventory.get_slots():
		grid.add_child(_make_slot(slot))


func _make_slot(slot: Dictionary) -> Control:
	var box := PanelContainer.new()
	box.custom_minimum_size = SLOT_SIZE
	if slot.is_empty():
		box.modulate = Color(1, 1, 1, 0.45)
		return box
	var item: ItemData = GameData.get_item(slot["id"])
	if item == null:
		# Gegenstand aus einem alten Spielstand, den es nicht mehr gibt: trotzdem anzeigen.
		item = ItemData.new()
		item.display_name = String(slot["id"])
		item.color = Color(0.5, 0.5, 0.5)
	box.tooltip_text = "%s\n%s" % [item.display_name, item.description]
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(column)
	var swatch := ColorRect.new()
	swatch.color = item.color
	swatch.custom_minimum_size = Vector2(0, 18)
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(swatch)
	var name_label := make_label(item.display_name, 13)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.clip_text = true
	column.add_child(name_label)
	var count_label := make_label("× %d" % slot["count"], 15)
	column.add_child(count_label)
	return box
