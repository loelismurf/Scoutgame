# Rucksack-Fenster: zeigt alle Plätze mit Gegenstand und Anzahl. Darunter Knöpfe zum Essen
# (Anfrage an den Server – das Fenster selbst ändert nichts).
class_name InventoryPanel
extends MenuPanel

const COLUMNS: int = 10
const SLOT_SIZE := Vector2(100, 104)
const ICON_SIZE: float = 54.0


func _ready() -> void:
	super()
	set_title("Rucksack")
	Client.inventory_changed.connect(func() -> void:
		if visible:
			refresh())


func refresh() -> void:
	clear_content()
	var state: PlayerState = Client.get_state()
	if state == null:
		return
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	add_content(grid)
	for slot: Dictionary in state.inventory.get_slots():
		grid.add_child(_make_slot(slot))
	_add_food_buttons(state)
	_add_lamp_button(state)


# Für jedes Essen im Rucksack ein Knopf «… essen (+Energie)».
func _add_food_buttons(state: PlayerState) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	var seen: Dictionary = {}
	for slot: Dictionary in state.inventory.get_slots():
		var item: ItemData = GameData.get_item(slot.get("id", ""))
		if item == null or item.energy <= 0 or seen.has(item.id):
			continue
		seen[item.id] = true
		var button := Button.new()
		button.text = tr("%s essen (+%d)") % [item.display_name, item.energy]
		button.pressed.connect(Client.eat.bind(item.id))
		row.add_child(button)
	if row.get_child_count() > 0:
		add_content(make_label(tr("Energie %d – etwas essen?") % roundi(state.needs.value("energy")), 15))
		add_content(row)


# Wer eine Taschenlampe hat, kann sie auch hier einschalten.
func _add_lamp_button(state: PlayerState) -> void:
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	var has_lamp: bool = state.inventory.get_slots().any(func(slot: Dictionary) -> bool:
		var item: ItemData = GameData.get_item(slot.get("id", ""))
		return item != null and item.beam != null)
	if player == null or not has_lamp:
		return
	var button := Button.new()
	if InputMode.is_touch:
		button.text = tr("Taschenlampe ausschalten") if player.has_light() else tr("Taschenlampe einschalten")
	else:
		button.text = tr("Taschenlampe ausschalten (%s)" if player.has_light() else "Taschenlampe einschalten (%s)") % InputNames.first_key("toggle_flashlight")
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(func() -> void:
		player.toggle_lamp()
		refresh())
	add_content(button)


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
	box.tooltip_text = ItemSources.tooltip(item)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(column)
	column.add_theme_constant_override("separation", 0)
	column.add_child(ItemIcon.create(item, ICON_SIZE))
	var name_label := make_label(item.display_name, 13)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.clip_text = true
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	var count_label := make_label(tr("× %d") % slot["count"], 15)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(count_label)
	return box
