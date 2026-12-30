# Fenster des Reitstalls (Stallmeister ansprechen oder Taste «Pferd rufen» neben dem eigenen Pferd). Seiten:
#   Meine Pferde      pflegen, satteln, aufsteigen, umbenennen, Reitbeteiligung ausschreiben, verkaufen
#   Kaufen / Mieten   Pferde dieses Stalls
#   Reitbeteiligung   Pferde des Stalls und Inserate anderer, bei denen man mitmachen kann
#   Sattelkammer      alles Zubehör (data/tack/)
# Links steht eine Liste, rechts das gewählte Pferd oder Stück. Jeder Knopf ist eine Anfrage an den Server (HorseService).
class_name StablePanel
extends MenuPanel

const PAGES: Dictionary[String, String] = {&"mine": "Meine Pferde", &"sale": "Kaufen", &"rent": "Mieten", &"share": "Reitbeteiligung", &"tack": "Sattelkammer"}
const INTROS: Dictionary[String, String] = {
	&"sale": "Ein eigenes Pferd gehört dir für immer. Es braucht Futter und Pflege, wenn du es reitest.",
	&"rent": "Ein Mietpferd ist schon gesattelt und gehört dir für einen Tag.",
	&"share": "Bei einer Reitbeteiligung reitest und pflegst du ein fremdes Pferd an festen Tagen. Dafür zahlst du an jedem Reittag einen Beitrag an seine Kosten. Pflegst du es vor dem Reiten ganz, zahlst du weniger."}
const ROLES: Dictionary[String, String] = {&"owned": "Dein Pferd", &"rental": "Gemietet", &"share": "Reitbeteiligung"}
const CARE: Dictionary[String, String] = {&"food": "Füttern", &"clean": "Putzen", &"hooves": "Hufe auskratzen"}
const CARE_LABELS: Dictionary[String, String] = {&"food": "Satt", &"clean": "Sauber", &"hooves": "Hufe", &"bond": "Vertrauen"}
const LIST_WIDTH: float = 380.0
const LIST_HEIGHT: float = 540.0
const ROW_ICON: int = 60
const PIECE_ICON: float = 58.0
const SMALL_TEXT: int = 15
const BAR_COLOR: Color = Color(0.32, 0.5, 0.24)
const BAR_BACK_COLOR: Color = Color(0.42, 0.33, 0.22, 0.55)

var stable: HorseStable = null
var page: String = "mine"
var category: String = "saddle"

# Gewählter Eintrag pro Seite (Pferde-ID, Angebots-Schlüssel oder Zubehör-ID)
var _chosen: Dictionary[String, String] = {}
var _offer_days: Array[int] = [1, 3]
var _offer_fee: int = 5
var _sell_asked: String = ""
var _is_queued: bool = false
var _preview: HorsePreview
var _list: VBoxContainer
var _details: VBoxContainer


func _init() -> void:
	panel_width = 980.0


func _ready() -> void:
	super()
	Client.horses_changed.connect(_refresh_soon)
	Client.progression_changed.connect(_refresh_soon)


func _exit_tree() -> void:
	if _preview != null and _preview.get_parent() == null:
		_preview.free()


func open_stable(new_stable: HorseStable) -> void:
	stable = new_stable
	page = "mine" if not _my_horses().is_empty() else "sale"
	_sell_asked = ""


## Unterwegs neben dem eigenen Pferd: nur dieses Pferd.
func open_horse(horse_id: String) -> void:
	stable = null
	page = "mine"
	_chosen["mine"] = horse_id
	_sell_asked = ""


# Mehrere Meldungen im gleichen Bild ergeben einen Neuaufbau.
func _refresh_soon() -> void:
	if visible and not _is_queued:
		_is_queued = true
		(func() -> void:
			_is_queued = false
			if visible:
				refresh()).call_deferred()


func refresh() -> void:
	var scroll: Vector2 = _scroll_positions()
	if _preview == null:
		_preview = HorsePreview.new()
	elif _preview.get_parent() != null:
		_preview.get_parent().remove_child(_preview)
	clear_content()
	set_title(tr("Reitstall %s") % stable.village if stable != null else tr("Dein Pferd"))
	if stable != null:
		_add_tabs()
	if INTROS.has(page):
		add_content(make_label(INTROS[page], SMALL_TEXT))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	add_content(columns)
	_list = _scroll_column(columns, LIST_WIDTH)
	_details = _scroll_column(columns, 0.0)
	match page:
		"mine": _show_mine()
		"tack": _show_tack()
		_: _show_offers()
	_restore_scroll.call_deferred(scroll)


func _add_tabs() -> void:
	var tabs := HBoxContainer.new()
	add_content(tabs)
	for id: String in PAGES:
		var tab: Button = _button(PAGES[id], _open_page.bind(id))
		tab.name = "Page_" + id
		tab.toggle_mode = true
		tab.button_pressed = id == page
		tabs.add_child(tab)
	var purse: Label = _line(tr("%d Batzen") % Client.get_state().progression.batzen)
	purse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tabs.add_child(purse)
	tabs.add_child(IconView.create(StatusDisplay.BATZEN_ICON, 26.0))
	_add_petting_question()


# Fremde Pferde streichelt man nicht ungefragt (HorseManners).
func _add_petting_question() -> void:
	if HorseManners.is_allowed_at(stable):
		add_content(make_label(HorseManners.ADVICE, SMALL_TEXT))
		return
	var ask: Button = _button("Darf ich die Pferde streicheln?", func() -> void:
		HorseManners.ask_at(stable)
		refresh())
	ask.name = "AskPetting"
	ask.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_content(ask)


func _open_page(id: String) -> void:
	page = id
	_sell_asked = ""
	refresh()


# --------------------------------------------------------------------------------------------
# Meine Pferde
# --------------------------------------------------------------------------------------------

func _my_horses() -> Array:
	return Client.get_horses()["mine"]


func _show_mine() -> void:
	var horses: Array = _my_horses()
	if stable == null:
		horses = horses.filter(func(data: Dictionary) -> bool: return data["id"] == _chosen.get("mine", ""))
	if horses.is_empty():
		_list.add_child(make_label("Du hast noch kein Pferd. Kaufe eines, miete eines für einen Tag oder werde Reitbeteiligung.", SMALL_TEXT))
		return
	var data: Dictionary = _pick(horses, "id")
	for horse: Dictionary in horses:
		var where: String = tr("unterwegs") if horse["out"] else tr("im Stall")
		_add_row(horse["id"], GameData.get_breed(horse["breed"]).icon, horse["name"], "%s · %s" % [tr(ROLES[horse["role"]]), where])
	var record: HorseRecord = HorseRecord.from_dict(data)
	_list.add_child(HSeparator.new())
	if data["role"] == "owned":
		_add_tack_choice(record)
	else:
		_list.add_child(make_label("Sattel und Zaum gehören zum Pferd.", SMALL_TEXT))
	_add_preview(record.look())
	_details.add_child(make_label("%s – %s" % [record.horse_name, tr(record.get_breed().display_name)], 20))
	_add_care(record, data)
	_add_horse_buttons(record, data)
	if data["role"] == "owned" and stable != null:
		_add_own_share(record)
		_add_rename(record)
	elif data["role"] == "share":
		_add_share_info(record)
	if data["role"] == "rental" or not record.share.is_empty():
		_details.add_child(_button(tr("Miete beenden") if data["role"] == "rental" else tr("Reitbeteiligung beenden"),
			Client.horse.bind("end", [record.id])))


func _add_care(record: HorseRecord, data: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	_details.add_child(grid)
	for key: String in CARE_LABELS:
		grid.add_child(_line(CARE_LABELS[key]))
		var bar: ProgressBar = _bar()
		bar.max_value = 1.0
		bar.value = record.get(key)
		bar.custom_minimum_size = Vector2(180, 20)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		if not CARE.has(key):
			grid.add_child(_line(tr("Wächst mit Pflege und Reiten.")))
			continue
		var button: Button = _button(CARE[key] if key != "food" else tr("Füttern (%d Batzen)") % GameData.riding.feed_price,
			Client.horse.bind("care", [record.id, key]))
		button.name = "Care_" + key
		button.pressed.connect(func() -> void: Events.handwork_shown.emit("horse:" + key))
		button.disabled = float(record.get(key)) >= 0.995 or data["is_ridden"]
		grid.add_child(button)
	if record.max_gait() < HorseRecord.RENNGALOPP:
		var reason: String = tr("Nur mit Halfter geht es im Schritt. Für mehr braucht es eine Trense.") if not record.has_reins() \
			else tr("Ohne Sattel geht es höchstens im Trab.") if not record.has_saddle() \
			else tr("Hungrig oder mit vollen Hufen mag es nicht galoppieren.")
		_details.add_child(make_label(reason, SMALL_TEXT))


func _add_horse_buttons(record: HorseRecord, data: Dictionary) -> void:
	var row := HBoxContainer.new()
	_details.add_child(row)
	var mount: Button = _button(tr("Aufsteigen"), func() -> void:
		Client.horse("mount", [record.id])
		close_requested.emit())
	mount.name = "Mount"
	mount.disabled = data["is_ridden"]
	row.add_child(mount)
	if data["out"]:
		var home: Button = _button(tr("In den Stall schicken"), Client.horse.bind("stable", [record.id]))
		home.disabled = data["is_ridden"]
		row.add_child(home)


# Alles eigene Zubehör, das man anlegen kann; gedrückt = angelegt.
func _add_tack_choice(record: HorseRecord) -> void:
	_list.add_child(make_label("Zubehör anlegen", 18))
	var grid := HFlowContainer.new()
	_list.add_child(grid)
	var worn: Array = record.tack.values()
	for piece: TackData in GameData.get_all_tack():
		if not piece.is_worn() or not piece.id in Client.get_state().tack:
			continue
		var button := Button.new()
		button.name = "Wear_" + piece.id
		button.toggle_mode = true
		button.button_pressed = piece.id in worn
		button.custom_minimum_size = Vector2.ONE * (PIECE_ICON + 14.0)
		button.tooltip_text = _piece_tooltip(piece)
		var icon: TextureRect = IconView.create(piece.icon, PIECE_ICON)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		button.add_child(icon)
		if not button.button_pressed:
			button.modulate = Color(1, 1, 1, 0.65)
		button.pressed.connect(Client.horse.bind("unequip" if piece.id in worn else "equip", [record.id, piece.id]))
		grid.add_child(button)
	_list.add_child(make_label("Mehr davon gibt es in der Sattelkammer.", SMALL_TEXT))


func _piece_tooltip(piece: TackData) -> String:
	return "\n".join(PackedStringArray([tr(piece.display_name)]) + piece.effect_texts())


# Eigenes Pferd: Reitbeteiligung suchen, Inserat zurückziehen oder zeigen, wer mitmacht.
func _add_own_share(record: HorseRecord) -> void:
	_details.add_child(HSeparator.new())
	_details.add_child(make_label("Reitbeteiligung", 18))
	if not record.share.is_empty():
		_details.add_child(make_label(tr("%s reitet und pflegt %s: %s. Beitrag: %d Batzen pro Reittag.") % [record.share["name"],
			record.horse_name, _days_text(record.share["days"]), record.share["fee"]], SMALL_TEXT))
		return
	if not record.offer.is_empty():
		_details.add_child(make_label(tr("Dein Inserat hängt in allen Ställen: %s, %d Batzen pro Reittag.") % [
			_days_text(record.offer["days"]), record.offer["fee"]], SMALL_TEXT))
		_details.add_child(_button(tr("Inserat zurückziehen"), Client.horse.bind("withdraw_offer", [record.id])))
		return
	_details.add_child(make_label("Suche jemanden, der dein Pferd an festen Tagen reitet und pflegt und dafür einen Beitrag zahlt.", SMALL_TEXT))
	var row := HBoxContainer.new()
	_details.add_child(row)
	for day: int in 7:
		var toggle := Button.new()
		toggle.name = "Day%d" % day
		toggle.text = _day_name(day)
		toggle.toggle_mode = true
		toggle.button_pressed = day in _offer_days
		toggle.toggled.connect(func(is_on: bool) -> void:
			_offer_days.erase(day)
			if is_on:
				_offer_days.append(day))
		row.add_child(toggle)
	var last := HBoxContainer.new()
	_details.add_child(last)
	last.add_child(_line(tr("Batzen pro Reittag")))
	var fee := SpinBox.new()
	fee.min_value = GameData.riding.share_fee_range.x
	fee.max_value = GameData.riding.share_fee_range.y
	fee.value = _offer_fee
	fee.value_changed.connect(func(value: float) -> void: _offer_fee = int(value))
	last.add_child(fee)
	var publish: Button = _button(tr("Ausschreiben"), func() -> void:
		Client.horse("offer", [record.id, Array(_offer_days), _offer_fee]))
	publish.name = "Publish"
	last.add_child(publish)


func _add_share_info(record: HorseRecord) -> void:
	_details.add_child(make_label(tr("Deine Reittage: %s. Beitrag: %d Batzen pro Reittag, mit ganzer Pflege vor dem Reiten nur %d.") % [
		_days_text(record.share["days"]), record.share["fee"], ceili(record.share["fee"] * GameData.riding.care_discount)], SMALL_TEXT))


func _add_rename(record: HorseRecord) -> void:
	_details.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	_details.add_child(row)
	var field := LineEdit.new()
	field.name = "HorseName"
	field.text = record.horse_name
	field.max_length = GameData.riding.name_max_length
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	row.add_child(_button(tr("Umbenennen"), func() -> void: Client.horse("rename", [record.id, field.text])))
	var is_asked: bool = _sell_asked == record.id
	var sell: Button = _button(tr("Wirklich verkaufen? +%d Batzen") % HorseService.sell_price(record) if is_asked else tr("Verkaufen"), func() -> void:
		if _sell_asked == record.id:
			Client.horse("sell", [record.id])
			_sell_asked = ""
		else:
			_sell_asked = record.id
			refresh())
	sell.name = "Sell"
	row.add_child(sell)


# --------------------------------------------------------------------------------------------
# Kaufen, mieten, Reitbeteiligung
# --------------------------------------------------------------------------------------------

func _show_offers() -> void:
	if stable == null:
		return
	var offers: Array[Dictionary] = HorseStock.offers(stable.stable_id, page)
	if page == "share":
		for ad: Dictionary in Client.get_horses()["offers"]:
			offers.append({"key": ad["id"], "breed": ad["breed"], "name": ad["name"], "days": ad["days"], "fee": ad["fee"],
				"price": ad["fee"], "owner": ad["owner"], "tack": ad["tack"]})
	var offer: Dictionary = _pick(offers, "key")
	for entry: Dictionary in offers:
		var breed: HorseBreed = GameData.get_breed(entry["breed"])
		var price: String = tr("%d Batzen") % entry["price"]
		if page == "share":
			price = tr("%s · %d Batzen pro Reittag") % [_days_text(entry["days"]), entry["fee"]]
		_add_row(entry["key"], breed.icon, "%s · %s" % [entry["name"], tr(breed.display_name)], price)
	var chosen_breed: HorseBreed = GameData.get_breed(offer["breed"])
	_add_preview({"breed": offer["breed"], "tack": offer.get("tack", _stable_tack() if page != "sale" else {}), "clean": 1.0})
	_details.add_child(make_label("%s – %s" % [offer["name"], tr(chosen_breed.display_name)], 20))
	_details.add_child(make_label(chosen_breed.description, SMALL_TEXT))
	_add_breed_values(chosen_breed)
	if page == "share":
		var owner_name: String = String(offer.get("owner", ""))
		_details.add_child(make_label((tr("Gehört %s.") % owner_name if not owner_name.is_empty() else tr("Gehört dem Stall.")) + " "
			+ tr("Reittage: %s. Beitrag: %d Batzen pro Reittag, mit ganzer Pflege vor dem Reiten nur %d.") % [_days_text(offer["days"]),
			offer["fee"], ceili(offer["fee"] * GameData.riding.care_discount)], SMALL_TEXT))
	_details.add_child(_offer_button(offer))


func _offer_button(offer: Dictionary) -> Button:
	var action: String = {"sale": "buy", "rent": "rent", "share": "join_share" if offer.has("owner") else "take_share"}[page]
	var text: String = {"sale": tr("Kaufen für %d Batzen"), "rent": tr("Mieten für %d Batzen"), "share": tr("Reitbeteiligung werden")}[page]
	var button: Button = _button(text % offer["price"] if page != "share" else text, func() -> void:
		Client.horse(action, [offer["key"]]))
	button.name = "Take"
	var is_mine: bool = _my_horses().any(func(horse: Dictionary) -> bool: return horse["stock_key"] == offer["key"])
	button.disabled = is_mine or (page != "share" and Client.get_state().progression.batzen < int(offer["price"]))
	return button


func _add_breed_values(breed: HorseBreed) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	_details.add_child(grid)
	var values: Dictionary[String, float] = {
		tr("Tempo"): breed.speed, tr("Ausdauer"): breed.stamina, tr("Wendigkeit"): breed.agility, tr("Sprungkraft"): breed.jump}
	for text: String in values:
		grid.add_child(_line(text))
		var bar: ProgressBar = _bar()
		bar.min_value = 0.6
		bar.max_value = 1.45
		bar.step = 0.01
		bar.show_percentage = false
		bar.value = values[text]
		bar.custom_minimum_size = Vector2(220, 14)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(bar)


func _stable_tack() -> Dictionary:
	var result: Dictionary = {}
	for tack_id: String in GameData.riding.stable_tack:
		for slot: StringName in GameData.get_tack(tack_id).slots:
			result[String(slot)] = tack_id
	return result


# --------------------------------------------------------------------------------------------
# Sattelkammer
# --------------------------------------------------------------------------------------------

func _show_tack() -> void:
	var tabs := HFlowContainer.new()
	_list.add_child(tabs)
	for id: String in TackData.CATEGORIES:
		var tab: Button = _button(TackData.CATEGORIES[id], func() -> void:
			category = id
			refresh())
		tab.name = "Category_" + id
		tab.toggle_mode = true
		tab.button_pressed = id == category
		tab.add_theme_font_size_override("font_size", SMALL_TEXT)
		tabs.add_child(tab)
	var owned: Array[String] = Client.get_state().tack
	var pieces: Array[TackData] = GameData.get_all_tack().filter(func(entry: TackData) -> bool: return entry.category == category)
	var piece: TackData = pieces[0]
	for entry: TackData in pieces:
		if entry.id == _chosen.get("tack", ""):
			piece = entry
	_chosen["tack"] = piece.id
	for entry: TackData in pieces:
		_add_row(entry.id, entry.icon, tr(entry.display_name), tr("Gehört dir") if entry.id in owned else tr("%d Batzen") % entry.price)
	if piece.is_worn():
		_add_preview(_try_on(piece))
	else:
		var icon: TextureRect = IconView.create(piece.icon, 220.0)
		_details.add_child(icon)
	_details.add_child(make_label(piece.display_name, 20))
	_details.add_child(make_label(piece.description, SMALL_TEXT))
	for text: String in piece.effect_texts():
		_details.add_child(make_label("• " + text, SMALL_TEXT))
	if piece.id in owned:
		_details.add_child(make_label(tr("Gehört dir. Anlegen kannst du es auf der Seite «Meine Pferde».") if piece.is_worn()
			else tr("Gehört dir und wirkt von selbst."), SMALL_TEXT))
		return
	var button: Button = _button(tr("Kaufen für %d Batzen") % piece.price, Client.horse.bind("buy_tack", [piece.id]))
	button.name = "BuyTack"
	button.disabled = Client.get_state().progression.batzen < piece.price
	_details.add_child(button)


# Das eigene Pferd (oder irgendeines) mit diesem Stück, damit man sieht, wie es aussieht.
func _try_on(piece: TackData) -> Dictionary:
	var look: Dictionary = {"breed": GameData.get_all_breeds()[0].id, "tack": {}, "clean": 1.0}
	for data: Dictionary in _my_horses():
		if data["role"] == "owned" and (look["tack"].is_empty() or data["id"] == _chosen.get("mine", "")):
			look = HorseRecord.from_dict(data).look()
	if piece.category != "blanket":
		look["tack"].erase(String(HorseVisual.REST_SLOT))
	for slot: StringName in piece.slots:
		look["tack"][String(slot)] = piece.id
	return look


# --------------------------------------------------------------------------------------------
# Bausteine
# --------------------------------------------------------------------------------------------

# Der gewählte Eintrag dieser Seite; gibt es ihn nicht mehr, der erste.
func _pick(entries: Array, key: String) -> Dictionary:
	for entry: Dictionary in entries:
		if entry[key] == _chosen.get(page, ""):
			return entry
	_chosen[page] = entries[0][key]
	return entries[0]


func _add_row(id: String, icon: Texture2D, title: String, below: String) -> void:
	var button := Button.new()
	button.name = "Row_" + id.validate_node_name()
	button.toggle_mode = true
	button.button_pressed = _chosen.get(page, "") == id
	button.custom_minimum_size.y = ROW_ICON + 8.0
	button.icon = icon
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", ROW_ICON)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = "%s\n%s" % [title, below]
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # schon zusammengesetzt und übersetzt
	button.add_theme_font_size_override("font_size", SMALL_TEXT)
	button.pressed.connect(func() -> void:
		_chosen[page] = id
		_sell_asked = ""
		refresh())
	_list.add_child(button)


func _add_preview(look: Dictionary) -> void:
	_details.add_child(_preview)
	_preview.show_horse(look)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button


func _bar() -> ProgressBar:
	var bar := ProgressBar.new()
	for style_name: StringName in [&"background", &"fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = BAR_COLOR if style_name == &"fill" else BAR_BACK_COLOR
		style.set_corner_radius_all(4)
		bar.add_theme_stylebox_override(style_name, style)
	return bar


func _line(text: String) -> Label:
	var label: Label = make_label(text, SMALL_TEXT)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return label


# Kurzer Wochentag, z. B. «Mo» (0 = Montag).
func _day_name(day: int) -> String:
	var clock := get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	return tr(clock.config.weekday_names[day]).left(2) if clock != null else str(day + 1)


func _days_text(days: Array) -> String:
	var names: PackedStringArray = []
	for day: Variant in days:
		names.append(_day_name(int(day)))
	return ", ".join(names)


func _scroll_column(parent: Control, width: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(width, minf(LIST_HEIGHT, get_viewport_rect().size.y - screen_margin() - 110.0))
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL if width <= 0.0 else Control.SIZE_FILL
	parent.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	return column


# Beim Neuaufbau bleibt die Liste, wo man sie hingerollt hat.
func _scroll_positions() -> Vector2:
	if not is_instance_valid(_list) or not _list.is_inside_tree():
		return Vector2.ZERO
	return Vector2((_list.get_parent() as ScrollContainer).scroll_vertical, (_details.get_parent() as ScrollContainer).scroll_vertical)


func _restore_scroll(positions: Vector2) -> void:
	if is_instance_valid(_list) and _list.is_inside_tree():
		(_list.get_parent() as ScrollContainer).scroll_vertical = int(positions.x)
		(_details.get_parent() as ScrollContainer).scroll_vertical = int(positions.y)
