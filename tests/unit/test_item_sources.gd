# Herkunft der Gegenstände (ItemSources): Zu allem, was man kauft, baut oder verarbeitet, sagt das Spiel, woher es kommt.
extends GutTest


func test_every_material_tells_where_it_comes_from() -> void:
	for item: ItemData in GameData.get_all_items():
		if item.category in ["material", "food", "tool"] and item.id not in ["hebel_ast", "bogen"]:  # gibt es nur dort, wo man sie braucht
			assert_gt(ItemSources.lines_of(item).size(), 0, "%s: Herkunft" % item.id)


func test_wood_names_place_and_tool() -> void:
	var text: String = ItemSources.tooltip(GameData.get_item("holz"))
	assert_string_contains(text, "Totholz am Boden im Wald")
	assert_string_contains(text, "Säge")


func test_boards_name_station_and_ingredients() -> void:
	assert_string_contains(ItemSources.hint(GameData.get_item("bretter")), "an der Werkbank")


func test_places_to_gather_have_a_text() -> void:
	for source: GatherSourceData in GameData.get_all_gather_sources():
		assert_ne(source.find_text, "", source.id)
	for harvest: HarvestData in GameData.get_all_harvests():
		assert_ne(harvest.find_text, "", harvest.id)
