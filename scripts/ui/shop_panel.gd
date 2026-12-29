# Laden-Fenster: kaufen und verkaufen (Konzept 8.6). Preise stehen bei den Gegenständen (data/items/),
# das Sortiment beim Laden (data/shops/). Jeder Knopfdruck ist eine Anfrage an den Server.
class_name ShopPanel
extends MenuPanel

const ICON_SIZE: float = 34.0
const GARMENT_SIZE: float = 52.0

var _shop: ShopData


func _ready() -> void:
	panel_width = 600.0
	super()
	Client.inventory_changed.connect(_refresh_if_visible)
	Client.progression_changed.connect(_refresh_if_visible)


func show_shop(shop_id: String) -> void:
	_shop = GameData.get_shop(shop_id)
	refresh()


func refresh() -> void:
	clear_content()
	if _shop == null:
		return
	set_title(_shop.display_name)
	var state: PlayerState = Client.get_state()
	var purse: Label = make_label(tr("Du hast %d Batzen.") % state.progression.batzen, 17)
	purse.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_content(IconView.with_label(StatusDisplay.BATZEN_ICON, ICON_SIZE, purse))

	add_content(make_label("Kaufen", 20))
	var buy_grid := _make_grid()
	for item: ItemData in _shop.items_for_sale:
		buy_grid.add_child(ItemIcon.with_label(item, ICON_SIZE, _cell(item.display_name, item.description)))
		buy_grid.add_child(_cell(tr("%d Batzen") % item.buy_price, ""))
		var button := Button.new()
		button.name = "Buy_" + item.id
		button.text = "Kaufen"
		var is_unlocked: bool = state.progression.is_unlocked(item)
		button.disabled = state.progression.batzen < item.buy_price or not is_unlocked
		if not is_unlocked:
			button.text = "Noch nicht"
			button.tooltip_text = item.needs_text
		button.pressed.connect(Client.buy.bind(_shop.id, item.id, 1))
		buy_grid.add_child(button)
	add_content(buy_grid)

	_add_garments(state)
	add_content(HSeparator.new())
	add_content(make_label("Verkaufen", 20))
	var here: Vector3 = (get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D).global_position
	_add_wanted_line(here)
	var sell_grid := _make_grid()
	var any: bool = false
	for slot: Dictionary in state.inventory.get_slots():
		if slot.is_empty():
			continue
		var item: ItemData = GameData.get_item(slot["id"])
		if not _shop.buys(item) or _listed(sell_grid, item.id):
			continue
		any = true
		var label: Label = _cell(tr("%s (× %d)") % [item.display_name, state.inventory.count(item.id)], item.description)
		var entry := ItemIcon.with_label(item, ICON_SIZE, label)
		entry.set_meta(&"item_id", item.id)
		sell_grid.add_child(entry)
		sell_grid.add_child(_cell(tr("%d Batzen") % Settlement.sell_price(get_tree(), _shop, item, here), ""))
		var button := Button.new()
		button.text = "Verkaufen"
		button.pressed.connect(Client.sell.bind(_shop.id, item.id, 1))
		sell_grid.add_child(button)
	if any:
		add_content(sell_grid)
	else:
		add_content(make_label("Du hast nichts dabei, was dieser Laden ankauft.", 15))


# Kleider zum Kaufen. Was man schon hat, lässt sich hier gleich anziehen.
func _add_garments(state: PlayerState) -> void:
	if _shop.garments_for_sale.is_empty():
		return
	add_content(HSeparator.new())
	add_content(make_label("Kleider", 20))
	var grid := _make_grid()
	var worn: Array = Client.wearable_look().garments.values()
	for garment: GarmentData in _shop.garments_for_sale:
		var is_owned: bool = state.wardrobe.has(garment.id)
		grid.add_child(IconView.with_label(garment.icon, GARMENT_SIZE, _cell(garment.display_name, "")))
		grid.add_child(_cell(tr("%d Batzen") % garment.price if not is_owned else tr("Gehört dir"), ""))
		var button := Button.new()
		button.name = "Garment_" + garment.id
		button.text = "Anziehen" if is_owned else "Kaufen"
		button.disabled = garment.id in worn if is_owned else state.progression.batzen < garment.price
		button.pressed.connect(_put_on.bind(garment) if is_owned else Client.buy_garment.bind(_shop.id, garment.id))
		grid.add_child(button)
	add_content(grid)


func _put_on(garment: GarmentData) -> void:
	var look: CharacterLook = ClientProfile.get_look()
	look.wear(garment.slot, garment.id)
	ClientProfile.set_look(look)
	Events.look_changed.emit()
	refresh()


# In einem Dorf im offenen Land: was hier gesucht ist und mehr bringt als anderswo.
func _add_wanted_line(here: Vector3) -> void:
	var village: Settlement = Settlement.at(get_tree(), here)
	if village == null:
		return
	var item: ItemData = Settlement.wanted_item(village.plan, village.config)
	if item == null or not village.is_wanted(_shop, item):
		return
	var text: Label = make_label(tr("In %s gesucht: %s für %d statt %d Batzen.") % [village.plan.name, tr(item.display_name),
		Settlement.sell_price(get_tree(), _shop, item, here), item.sell_price], 15)
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_content(ItemIcon.with_label(item, ICON_SIZE, text))


func _refresh_if_visible() -> void:
	if visible:
		refresh()


func _make_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	return grid


func _listed(grid: GridContainer, item_id: String) -> bool:
	for child: Node in grid.get_children():
		if child.get_meta(&"item_id", "") == item_id:
			return true
	return false


func _cell(text: String, tooltip: String) -> Label:
	var label: Label = make_label(text, 15)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.tooltip_text = tooltip
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	return label
