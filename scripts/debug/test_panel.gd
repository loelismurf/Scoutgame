# Testfenster der Testwelt (Taste F10 oder Pausenmenü): oben die Vorbereitungen («Gitarre», «Angeln» …), darunter alle Gegenstände.
# Das HUD baut es nur in der Testwelt ein. Was die Knöpfe tun, steht in TestWorld.
class_name TestPanel
extends MenuPanel

## F10 wurde gedrückt – das HUD öffnet oder schliesst das Fenster.
signal toggle_requested

const KEY: Key = KEY_F10
const SETUP_COLUMNS: int = 3
const ITEM_COLUMNS: int = 8
const ITEM_SIZE := Vector2(98, 92)
const ICON_SIZE: float = 54.0

var player: Player


func _ready() -> void:
	panel_width = ITEM_COLUMNS * (ITEM_SIZE.x + 6.0) + 24.0
	super()
	set_title("Testwelt")


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY:
		toggle_requested.emit()
		get_viewport().set_input_as_handled()


func refresh() -> void:
	clear_content()
	add_content(make_label("Hier ist alles offen, und nichts wird gespeichert. F10 öffnet und schliesst dieses Fenster.", 15))
	var setups := GridContainer.new()
	setups.columns = SETUP_COLUMNS
	setups.add_theme_constant_override("h_separation", 8)
	setups.add_theme_constant_override("v_separation", 8)
	add_content(setups)
	for setup: TestSetup in TestWorld.get_setups():
		var button: Button = _make_button(setup.display_name, run.bind(setup))
		button.name = "Setup_" + setup.id
		button.tooltip_text = InputNames.fill(setup.hint)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 44.0
		setups.add_child(button)

	add_content(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_content(row)
	var hint: Label = make_label("Gegenstände: Ein Klick legt sie in den Rucksack.", 15)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hint)
	row.add_child(_make_button("+%d Batzen" % TestWorld.CONFIG.batzen_step, TestWorld.give_batzen.bind(player.player_id)))
	row.add_child(_make_button("Rucksack leeren", TestWorld.empty_backpack.bind(player.player_id)))
	var grid := GridContainer.new()
	grid.columns = ITEM_COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	add_content(grid)
	var items: Array = GameData.get_all_items()
	items.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.display_name.naturalnocasecmp_to(b.display_name) < 0)
	for item: ItemData in items:
		grid.add_child(_make_item_button(item))


## Fenster zu und los.
func run(setup: TestSetup) -> void:
	close_requested.emit()
	TestWorld.run(player, setup)


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button


func _make_item_button(item: ItemData) -> Button:
	var button: Button = _make_button("", TestWorld.give.bind(player.player_id, item))
	button.name = "Item_" + item.id
	button.theme_type_variation = &"PictureButton"
	button.custom_minimum_size = ITEM_SIZE
	button.tooltip_text = "%d × %s" % [TestWorld.amount_of(item), item.display_name]
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var picture: Control = ItemIcon.create(item, ICON_SIZE)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(picture)
	var label: Label = make_label(item.display_name, 13)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)
	return button
