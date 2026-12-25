# Gegenstände (Auftrag 9): Jeder hat ein Icon und ein Modell; Fenster zeigen das Icon.
extends GutTest

const ITEMS_DIR: String = "res://data/items/"


func test_every_item_has_an_icon_and_a_model() -> void:
	for item: ItemData in _all_items():
		assert_not_null(item.icon, item.id + " hat ein Icon")
		assert_not_null(item.model, item.id + " hat ein Modell")
		if item.icon != null:
			assert_eq(item.icon.get_size(), Vector2(512, 512), item.id + ": Grösse des Icons")


func test_item_models_have_no_collision() -> void:
	for item: ItemData in _all_items():
		if item.model == null:
			continue
		var model: Node = item.model.instantiate()
		assert_eq(model.find_children("*", "CollisionObject3D").size(), 0, item.id + " stösst nirgends an")
		model.free()


func test_icon_falls_back_to_a_coloured_box() -> void:
	var unknown := ItemData.new()
	unknown.color = Color.RED
	var box: Control = autofree(ItemIcon.create(unknown, 20.0))
	assert_is(box, ColorRect)
	assert_eq((box as ColorRect).color, Color.RED)
	var known: Control = autofree(ItemIcon.create(GameData.get_item("holz"), 20.0))
	assert_is(known, TextureRect)


func _all_items() -> Array[ItemData]:
	var items: Array[ItemData] = []
	for file: String in ResourceLoader.list_directory(ITEMS_DIR):
		items.append(load(ITEMS_DIR + file) as ItemData)
	assert_gt(items.size(), 20)
	return items
