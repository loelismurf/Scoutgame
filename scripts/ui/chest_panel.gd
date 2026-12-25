# Fenster der persönlichen Truhe: links die Truhe, rechts der Rucksack. Jeder Knopf ist eine Anfrage an den Server (ChestService).
class_name ChestPanel
extends MenuPanel

const LIST_HEIGHT: float = 380.0
const ICON_SIZE: float = 30.0

# Listen («withdraw», «deposit»): Beim Neuzeichnen bleiben sie dort, wohin man gerollt hat.
var _lists: Dictionary[String, ScrollContainer] = {}


func _ready() -> void:
	panel_width = 940.0
	super()
	set_title("Deine Truhe")
	Client.inventory_changed.connect(func() -> void:
		if visible:
			refresh())


func refresh() -> void:
	var places: Dictionary[String, int] = {}
	for action: String in _lists:
		places[action] = _lists[action].scroll_vertical
	clear_content()
	var state: PlayerState = Client.get_state()
	if state == null:
		return
	add_content(make_label("Nur du siehst, was darin liegt. In jeder Truhe im Tal findest du dieselben Sachen.", 15))
	var stored: Dictionary[String, int] = state.chest.get_totals()
	var carried: Dictionary[String, int] = state.inventory.get_totals()
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	columns.add_child(_make_column(tr("In der Truhe"), stored, "withdraw", tr("Alle nehmen")))
	columns.add_child(_make_column(tr("Im Rucksack"), carried, "deposit", tr("Alle einlagern")))
	add_content(columns)
	var same := Button.new()
	same.name = "DepositSame"
	same.text = "Alles einlagern, wovon schon etwas in der Truhe liegt"
	same.disabled = not carried.keys().any(func(item_id: String) -> bool: return stored.has(item_id))
	same.pressed.connect(Client.chest.bind("deposit_same"))
	add_content(same)
	if not places.is_empty():
		await get_tree().process_frame  # erst dann kennt die Liste ihre Höhe
		for action: String in places:
			_lists[action].scroll_vertical = places[action]


func _make_column(title: String, items: Dictionary[String, int], action: String, all_text: String) -> Control:
	var column := VBoxContainer.new()
	column.name = action
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(make_label(title, 18))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	_lists[action] = scroll
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if items.is_empty():
		list.add_child(make_label("Noch nichts.", 15))
	for item_id: String in items:
		var item: ItemData = GameData.get_item(item_id)
		if item == null:
			continue  # Gegenstand aus einem alten Spielstand: bleibt liegen
		var row := HBoxContainer.new()
		row.name = item_id
		var label: Label = make_label(tr("%d × %s") % [items[item_id], tr(item.display_name)], 16)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(ItemIcon.with_label(item, ICON_SIZE, label))
		row.add_child(_make_button("1", action, item_id, 1))
		if items[item_id] > 1:
			row.add_child(_make_button(all_text, action, item_id, items[item_id]))
		list.add_child(row)
	return column


func _make_button(text: String, action: String, item_id: String, amount: int) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(Client.chest.bind(action, item_id, amount))
	return button
