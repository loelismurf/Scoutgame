# Baumenü: listet alle Baupläne mit Kosten. «Bauen» schliesst das Menü und startet die Vorschau
# (BuildPlacer an der Spielerfigur). Gebaut wird erst, wenn man in der Vorschau klickt.
class_name BuildMenuPanel
extends MenuPanel

## Wird gesendet, wenn ein Bauplan gewählt wurde. Das HUD startet damit die Vorschau.
signal building_chosen(building: BuildingData)


func _ready() -> void:
	super()
	set_title("Bauen")


func refresh() -> void:
	clear_content()
	var inventory: Inventory = Server.get_state(Server.LOCAL_PLAYER_ID).inventory
	add_content(make_label("Gebaut werden darf nur in einer Bauzone.", 14))
	var buildings: Array = GameData.get_all_buildings()
	buildings.sort_custom(func(a: BuildingData, b: BuildingData) -> bool: return a.display_name < b.display_name)
	for building: BuildingData in buildings:
		add_content(_make_row(building, inventory))


func _make_row(building: BuildingData, inventory: Inventory) -> Control:
	var row := HBoxContainer.new()
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	texts.add_child(make_label(building.display_name, 18))
	texts.add_child(make_label(building.description, 14))
	texts.add_child(CraftingPanel.make_ingredient_label(building.costs, inventory, self))
	var button := Button.new()
	button.text = "Bauen"
	button.disabled = not inventory.has_all(building.costs)
	button.pressed.connect(building_chosen.emit.bind(building))
	row.add_child(button)
	return row
