# Gemalte 2D-Bilder (Grafik-Auftrag 14): Alles, was in Fenstern ein Bild zeigt, hat auch eins.
extends GutTest

const ICON_DIRS: Array[String] = ["res://assets/icons/badges/", "res://assets/icons/map/", "res://assets/icons/logo/",
		"res://assets/icons/buildings/", "res://assets/icons/stages/"]


func test_skills_badges_and_weather_have_pictures() -> void:
	for skill: SkillData in GameData.get_all_skills():
		assert_not_null(skill.icon, "Fähigkeit %s" % skill.id)
	var used: Dictionary[Texture2D, String] = {}
	for badge: BadgeData in GameData.get_all_badges():
		assert_not_null(badge.icon, "Abzeichen %s" % badge.id)
		assert_false(used.has(badge.icon), "%s und %s haben dasselbe Bild" % [badge.id, used.get(badge.icon, "")])
		used[badge.icon] = badge.id
	for file: String in ResourceLoader.list_directory("res://data/weather/"):
		assert_not_null((load("res://data/weather/" + file) as WeatherData).icon, file)


func test_every_emote_has_a_picture() -> void:
	for emote_id: String in GameData.chat.emotes:
		assert_true(GameData.chat.emote_icons.has(emote_id), emote_id)


func test_day_phases() -> void:
	var config := load(WorldClock.CONFIG_PATH) as TimeConfig
	assert_eq(config.phase_hours.size(), config.phase_icons.size())
	assert_eq(config.phase_icon(12.0), config.phase_icons[1], "Mittag")
	assert_eq(config.phase_icon(23.0), config.phase_icons[-1], "Nacht")
	assert_eq(config.phase_icon(2.0), config.phase_icons[-1], "nach Mitternacht immer noch Nacht")
	assert_eq(config.phase_icon(config.phase_hours[0]), config.phase_icons[0], "Morgen")


func test_map_icons_belong_to_places() -> void:
	for place: String in GameData.map.label_icons:
		assert_true(GameData.map.labels.has(place), "%s steht auf der Karte" % place)


func test_logo_parts_can_be_drawn() -> void:
	var parts: LogoParts = GameData.logo_parts
	for index: int in range(1, parts.patterns.size()):  # 0 = einfarbig
		var pieces: Array[PackedVector2Array] = LogoView.pattern_pieces(parts.patterns[index], Vector2(100, 100))
		assert_false(pieces.is_empty(), "Muster «%s»" % parts.patterns[index])
		for piece: PackedVector2Array in pieces:
			assert_false(Geometry2D.triangulate_polygon(piece).is_empty(), "Form im Muster «%s»" % parts.patterns[index])
	for symbol: String in parts.symbols:
		assert_true(symbol.length() == 1 or parts.symbol_pictures.has(symbol), "Symbol «%s» hat ein Bild" % symbol)


# In 4K zeichnet Godot die Oberfläche dreimal so gross: Ein Symbol von 80 Punkten braucht 240 Bildpunkte.
func test_icons_are_sharp_enough_for_4k() -> void:
	for folder: String in ICON_DIRS:
		for file: String in ResourceLoader.list_directory(folder):
			assert_gte((load(folder + file) as Texture2D).get_width(), 256, folder + file)
	assert_gte((load("res://assets/textures/ui/title.webp") as Texture2D).get_width(), 3840, "Hintergrund des Startmenüs")


func test_icons_have_transparent_corners() -> void:
	for folder: String in ICON_DIRS:
		for file: String in ResourceLoader.list_directory(folder):
			var image: Image = (load(folder + file) as Texture2D).get_image()
			if image.is_compressed():
				image.decompress()
			assert_lt(image.get_pixel(0, 0).a, 0.05, folder + file)
