# Herstellungsfenster einer Werkstation: listet alle Rezepte mit Zutaten (vorhanden/benötigt).
# «Herstellen» schickt eine Anfrage an den Server; der prüft und meldet das Ergebnis.
class_name CraftingPanel
extends MenuPanel

const MISSING_COLOR := Color(0.75, 0.15, 0.1)

var _station_id: String = ""


func _ready() -> void:
	super()
	Server.inventory_changed.connect(func(player_id: int) -> void:
		if player_id == Server.LOCAL_PLAYER_ID and visible:
			refresh())


func show_station(station_id: String, station_name: String) -> void:
	_station_id = station_id
	set_title(station_name)
	refresh()


func refresh() -> void:
	clear_content()
	var inventory: Inventory = Server.get_state(Server.LOCAL_PLAYER_ID).inventory
	for recipe: RecipeData in GameData.get_recipes_for_station(_station_id):
		add_content(_make_recipe_row(recipe, inventory))


func _make_recipe_row(recipe: RecipeData, inventory: Inventory) -> Control:
	var row := HBoxContainer.new()
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	texts.add_child(make_label("%s  →  %s" % [recipe.display_name, recipe.result.describe()], 18))
	texts.add_child(make_ingredient_label(recipe.ingredients, inventory, self))
	var button := Button.new()
	button.text = "Herstellen"
	button.disabled = not inventory.has_all(recipe.ingredients)
	button.pressed.connect(_on_craft_pressed.bind(recipe))
	row.add_child(button)
	return row


## Zeile wie «2 × Holz (5) · 1 × Seil (0)». Fehlt etwas, wird die Zeile rot.
## Statisch, damit auch das Baumenü sie benutzen kann.
static func make_ingredient_label(amounts: Array[ItemAmount], inventory: Inventory, panel: MenuPanel) -> Label:
	var parts: PackedStringArray = []
	for entry: ItemAmount in amounts:
		parts.append("%s (hast %d)" % [entry.describe(), inventory.count(entry.item.id)])
	var label: Label = panel.make_label("Braucht: " + " · ".join(parts), 14)
	if not inventory.has_all(amounts):
		label.add_theme_color_override("font_color", MISSING_COLOR)
	return label


func _on_craft_pressed(recipe: RecipeData) -> void:
	if Server.request_craft(Server.LOCAL_PLAYER_ID, recipe.id).ok:
		SafetyHints.show_once(recipe.safety_hint_id)

