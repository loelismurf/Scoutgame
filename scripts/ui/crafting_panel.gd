# Herstellungsfenster einer Werkstation: listet alle Rezepte mit Zutaten (vorhanden/benötigt).
# «Herstellen» schickt eine Anfrage an den Server; der prüft und meldet das Ergebnis.
class_name CraftingPanel
extends MenuPanel

const MISSING_COLOR := Color(0.75, 0.15, 0.1)
const ICON_SIZE: float = 48.0
## An einem Feuer kann man auch Musik machen.
const FIRE_STATION: String = "feuerstelle"

var _station_id: String = ""
var _last_recipe: RecipeData = null
# Was das Fenster geöffnet hat, falls es noch eigene Knöpfe mitbringt (Campfire: «Feuer löschen», Feuerwache).
var _source: Node = null


func _ready() -> void:
	super()
	Client.inventory_changed.connect(func() -> void:
		if visible:
			refresh())
	Client.fires_changed.connect(func() -> void:
		if visible and _has_side_actions():
			refresh())
	Client.request_finished.connect(_on_request_finished)


## source: wahlweise ein Knoten mit side_actions() und side_info() für zusätzliche Knöpfe (siehe Campfire).
func show_station(station_id: String, station_name: String, source: Node = null) -> void:
	_station_id = station_id
	_source = source
	set_title(station_name)
	refresh()


func refresh() -> void:
	clear_content()
	if _has_side_actions():
		_add_side_actions()
	var inventory: Inventory = Client.get_state().inventory
	for recipe: RecipeData in GameData.get_recipes_for_station(_station_id):
		add_content(_make_recipe_row(recipe, inventory))
	if _station_id == FIRE_STATION:
		add_content(_make_music_button(inventory))


func _has_side_actions() -> bool:
	return is_instance_valid(_source) and _source.has_method(&"side_actions")


# Nach einem Klick schliesst sich das Fenster: Das Feuer ist aus oder jemand anders passt auf.
func _add_side_actions() -> void:
	var info: String = _source.call(&"side_info")
	if not info.is_empty():
		add_content(make_label(info, 15))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	add_content(row)
	for action: Dictionary in _source.call(&"side_actions"):
		var button := Button.new()
		button.name = "SideAction%d" % row.get_child_count()
		button.text = action["text"]
		button.pressed.connect(func() -> void:
			close_requested.emit()
			(action["run"] as Callable).call())
		row.add_child(button)


func _make_music_button(inventory: Inventory) -> Button:
	var button := Button.new()
	button.name = "MusicButton"
	button.text = "Gitarre spielen"
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.disabled = inventory.count(GameData.leisure.guitar.id) == 0
	button.tooltip_text = "Dafür brauchst du eine Gitarre. Es gibt sie im Dorfladen." if button.disabled else ""
	button.pressed.connect(Events.songs_requested.emit)
	return button


func _make_recipe_row(recipe: RecipeData, inventory: Inventory) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(ItemIcon.create(recipe.result.item, ICON_SIZE))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	texts.add_child(make_label(tr("%s  →  %s") % [recipe.display_name, recipe.result.describe()], 18))
	texts.add_child(make_ingredient_label(recipe.ingredients, inventory, self))
	var unlocked: bool = Client.get_state().progression.has_skill(recipe.required_skill, recipe.required_level)
	if not unlocked:
		var need: Label = make_label(tr("Braucht %s (du: %d)") % [GameData.skill_text(recipe.required_skill, recipe.required_level),
			Client.get_state().progression.skill_level(recipe.required_skill)], 14)
		need.add_theme_color_override("font_color", MISSING_COLOR)
		texts.add_child(need)
	var button := Button.new()
	button.text = "Herstellen"
	button.disabled = not unlocked or not inventory.has_all(recipe.ingredients)
	button.pressed.connect(_on_craft_pressed.bind(recipe))
	row.add_child(button)
	return row


## Zeile wie «2 × Holz (5) · 1 × Seil (0)». Fehlt etwas, wird die Zeile rot.
## Statisch, damit auch das Baumenü sie benutzen kann.
static func make_ingredient_label(amounts: Array[ItemAmount], inventory: Inventory, panel: MenuPanel) -> Label:
	var parts: PackedStringArray = []
	for entry: ItemAmount in amounts:
		parts.append(TranslationServer.translate("%s (hast %d)") % [entry.describe(), inventory.count(entry.item.id)])
	var label: Label = panel.make_label("Braucht: " + " · ".join(parts), 14)
	# Woher bekommt man die Zutaten? Für jede, die noch fehlt, eine Zeile.
	var sources: PackedStringArray = []
	for entry: ItemAmount in amounts:
		if inventory.count(entry.item.id) < entry.amount:
			sources.append("%s: %s" % [TranslationServer.translate(entry.item.display_name), " / ".join(ItemSources.lines_of(entry.item))])
	label.tooltip_text = "\n".join(sources)
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	if not inventory.has_all(amounts):
		label.add_theme_color_override("font_color", MISSING_COLOR)
	return label


func _on_craft_pressed(recipe: RecipeData) -> void:
	_last_recipe = recipe
	Client.craft(recipe.id)


# Antwort des Servers (im Solo-Spiel sofort, im Netzwerk etwas später).
func _on_request_finished(action: StringName, ok: bool, _target: Variant) -> void:
	if action == &"craft" and ok and _last_recipe != null:
		SafetyHints.show_once(_last_recipe.safety_hint_id)

