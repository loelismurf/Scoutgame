# Herstellungsfenster einer Werkstation (Werkbank, Nähtisch, Feuerstelle, Backofen): alle Rezepte als kleine Bilder wie im
# Baumenü. Wie die Bilder und das Feld darunter funktionieren, steht in TilePanel. Ein Klick aufs Bild stellt es her: Das ist
# eine Anfrage an den Server, der prüft und das Ergebnis meldet.
class_name CraftingPanel
extends TilePanel

## An einem Feuer kann man auch Musik machen.
const FIRE_STATION: String = "feuerstelle"

var _station_id: String = ""
var _last_recipe: RecipeData = null
# Was das Fenster geöffnet hat, falls es noch eigene Knöpfe mitbringt (Campfire: «Feuer löschen», Feuerwache).
var _source: Node = null


func _ready() -> void:
	super()
	Client.inventory_changed.connect(_update_if_visible)
	Client.progression_changed.connect(_update_if_visible)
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
	add_tiles(GameData.get_recipes_for_station(_station_id))
	if _station_id == FIRE_STATION:
		add_content(_make_music_button(Client.get_state().inventory))


## Reichen Zutaten und Können? Der Server prüft es beim Herstellen noch einmal.
func can_start(entry: Resource) -> bool:
	var recipe := entry as RecipeData
	var state: PlayerState = Client.get_state()
	return state.progression.has_skill(recipe.required_skill, recipe.required_level) and state.inventory.has_all(recipe.ingredients)


func _start_text() -> String:
	return "Herstellen"


func _hint() -> String:
	if InputMode.is_touch:
		return "Tippe auf ein Bild: Dann siehst du, was es braucht, und kannst es herstellen."
	return "Fahr mit der Maus über ein Bild oder tippe auf «i»: Dann siehst du, was es braucht. Ein Klick aufs Bild stellt es her."


func _picture_of(entry: Resource) -> Control:
	return ItemIcon.create((entry as RecipeData).result.item, ICON_SIZE)


# Was entsteht, nicht wie man es macht: «Angelrute» statt «Angelrute machen», «4 × Bretter».
func _title_of(entry: Resource) -> String:
	var result: ItemAmount = (entry as RecipeData).result
	return result.item.display_name if result.amount == 1 else result.describe()


func _fill_info(entry: Resource) -> void:
	var recipe := entry as RecipeData
	var inventory: Inventory = Client.get_state().inventory
	var item: ItemData = recipe.result.item
	_info.add_child(make_label(recipe.display_name, 19))
	if not item.description.is_empty():
		_info.add_child(make_label(item.description, 14))
	_info.add_child(make_label(tr("Ergibt %s (hast %d)") % [recipe.result.describe(), inventory.count(item.id)], 14))
	var needed: Dictionary = amounts_by_id(recipe.ingredients)
	var owned: Dictionary = {}
	for item_id: String in needed:
		owned[item_id] = inventory.count(item_id)
	_info.add_child(make_materials(needed, owned))
	_add_skill(recipe.required_skill, recipe.required_level)
	# Woher bekommt man, was noch fehlt?
	for ingredient: ItemAmount in recipe.ingredients:
		if inventory.count(ingredient.item.id) < ingredient.amount:
			_info.add_child(make_label("%s: %s" % [tr(ingredient.item.display_name), " / ".join(ItemSources.lines_of(ingredient.item))], 13))


func _start(entry: Resource) -> void:
	_last_recipe = entry as RecipeData
	Client.craft(_last_recipe.id)


func _update_if_visible() -> void:
	if visible and _info != null:
		update_tiles()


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


# Antwort des Servers (im Solo-Spiel sofort, im Netzwerk etwas später).
func _on_request_finished(action: StringName, ok: bool, _target: Variant) -> void:
	if action == &"craft" and ok and _last_recipe != null:
		SafetyHints.show_once(_last_recipe.safety_hint_id)

