# Fenster zum Schenken und Tauschen (E-166). Jeder Knopf ist eine Anfrage an den Server (TradeService); hier wird nur angezeigt.
#   Schenken: open_gift(…) aus dem Gruppenfenster. Die andere Person sagt Ja oder Nein (AskCard).
#   Tauschen: Das Fenster geht bei beiden von selbst auf (Hud), sobald die Einladung angenommen ist. Wer es schliesst, beendet den Tausch.
class_name TradePanel
extends MenuPanel

const LIST_HEIGHT: float = 230.0
const TABLE_HEIGHT: float = 150.0
const ICON_SIZE: float = 30.0

# Schenken: an wen (0 = das Fenster zeigt einen Tausch).
var _gift_to: int = 0
var _gift_name: String = ""
var _bag_scroll: ScrollContainer


func _ready() -> void:
	panel_width = 860.0
	super()
	for changed: Signal in [Client.inventory_changed, Client.trade_changed]:
		changed.connect(func() -> void:
			if visible:
				refresh())
	visibility_changed.connect(_on_visibility_changed)


## Vor dem Öffnen: Etwas aus dem Rucksack verschenken.
func open_gift(player_id: int, player_name: String) -> void:
	_gift_to = player_id
	_gift_name = player_name


## Vor dem Öffnen: Den laufenden Tausch zeigen.
func open_trade() -> void:
	_gift_to = 0


func refresh() -> void:
	var rolled: int = _bag_scroll.scroll_vertical if is_instance_valid(_bag_scroll) else 0
	clear_content()
	var state: PlayerState = Client.get_state()
	var trade: Dictionary = Client.get_trade()
	if state == null or (_gift_to == 0 and trade.is_empty()):
		return
	if _gift_to != 0:
		set_title(tr("%s etwas schenken") % _gift_name)
		add_content(make_label(tr("Wähl aus, was du verschenken möchtest. %s kann Ja oder Nein sagen.") % _gift_name, 16))
	else:
		set_title(tr("Tauschen mit %s") % trade["partner_name"])
		_add_table(trade)
	add_content(make_label(tr("Dein Rucksack"), 18))
	_add_bag(state, trade)
	if rolled > 0:
		await get_tree().process_frame  # erst dann kennt die Liste ihre Höhe
		if is_instance_valid(_bag_scroll):
			_bag_scroll.scroll_vertical = rolled


# Was auf dem Tisch liegt: links das Eigene, rechts das der anderen Person, darunter bestätigen.
func _add_table(trade: Dictionary) -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	columns.add_child(_make_side("Mine", tr("Du gibst"), trade["mine"], true, trade["i_confirmed"]))
	columns.add_child(_make_side("Theirs", tr("%s gibt") % trade["partner_name"], trade["theirs"], false, trade["they_confirmed"]))
	add_content(columns)
	var confirm := Button.new()
	confirm.name = "Confirm"
	confirm.text = tr("Warte auf %s …") % trade["partner_name"] if trade["i_confirmed"] else tr("Einverstanden")
	confirm.disabled = trade["i_confirmed"] or ((trade["mine"] as Dictionary).is_empty() and (trade["theirs"] as Dictionary).is_empty())
	confirm.pressed.connect(func() -> void: Client.trade("confirm", [int(trade["revision"])]))
	add_content(confirm)
	add_content(make_label("Getauscht wird erst, wenn beide einverstanden sind. Ändert jemand etwas, müssen beide nochmals bestätigen.", 14))


func _make_side(node_name: String, title: String, items: Dictionary, is_mine: bool, is_confirmed: bool) -> Control:
	var column := VBoxContainer.new()
	column.name = node_name
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(make_label("%s  %s" % [title, tr("✓ einverstanden") if is_confirmed else ""], 18))
	var list: VBoxContainer = _make_list(column, TABLE_HEIGHT)
	if items.is_empty():
		list.add_child(make_label("Noch nichts.", 15))
	for item_id: String in items:
		var row: HBoxContainer = _make_row(item_id, items[item_id])
		if row == null:
			continue
		if is_mine:
			row.add_child(_make_button(tr("Zurücknehmen"), "offer", [item_id, 0]))
		list.add_child(row)
	return column


func _add_bag(state: PlayerState, trade: Dictionary) -> void:
	var list: VBoxContainer = _make_list(null, LIST_HEIGHT)
	_bag_scroll = list.get_parent()
	_bag_scroll.name = "Bag"
	add_content(_bag_scroll)
	var carried: Dictionary[String, int] = state.inventory.get_totals()
	for item_id: String in carried:
		var item: ItemData = GameData.get_item(item_id)
		var laid: int = int((trade.get("mine", {}) as Dictionary).get(item_id, 0)) if _gift_to == 0 else 0
		var left: int = carried[item_id] - laid
		if item == null or item.is_personal or left <= 0:
			continue
		var row: HBoxContainer = _make_row(item_id, left)
		for amount: int in ([1, left] if left > 1 else [1]):
			var text: String = tr("Alle") if amount > 1 else "1"
			if _gift_to != 0:
				row.add_child(_make_button(text, "gift", [_gift_to, item_id, amount]))
			else:
				row.add_child(_make_button(text, "offer", [item_id, laid + amount]))
		list.add_child(row)
	if list.get_child_count() == 0:
		list.add_child(make_label("Du hast nichts dabei, was du weggeben kannst.", 15))


func _make_list(parent: Control, height: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, height)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if parent != null:
		parent.add_child(scroll)
	return list


func _make_row(item_id: String, amount: int) -> HBoxContainer:
	var item: ItemData = GameData.get_item(item_id)
	if item == null:
		return null
	var row := HBoxContainer.new()
	row.name = item_id
	var label: Label = make_label(tr("%d × %s") % [amount, tr(item.display_name)], 16)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ItemIcon.with_label(item, ICON_SIZE, label))
	return row


func _make_button(text: String, action: String, args: Array) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(Client.trade.bind(action, args))
	return button


# Fenster zu (oder ein anderes auf): Der Tausch ist zu Ende.
func _on_visibility_changed() -> void:
	if not visible and _gift_to == 0 and is_inside_tree() and not Client.get_trade().is_empty():
		Client.trade("cancel")
