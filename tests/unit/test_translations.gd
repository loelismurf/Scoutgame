# Übersetzungen: Alle angezeigten Texte stehen in localization/texte.csv, und Godot übersetzt sie.
# Schlägt ein Test fehl, fehlt ein neuer Text in der Tabelle: python tools/i18n/extract_texts.py ausführen.
extends GutTest

const CSV_PATH: String = "res://localization/texte.csv"

var _keys: Dictionary = {}


func before_all() -> void:
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	assert_not_null(file, "Übersetzungstabelle vorhanden")
	if file == null:
		return
	file.get_csv_line()  # Kopfzeile
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() > 1:
			_keys[row[0]] = row


func _assert_in_table(text: String, where: String) -> void:
	if text.strip_edges().is_empty():
		return
	assert_true(_keys.has(text), "«%s» (%s) steht in texte.csv" % [text.left(60), where])


func test_header_and_languages() -> void:
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	assert_eq(file.get_csv_line(), PackedStringArray(["keys", "de", "en", "fr", "it"]))
	var translations: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations")
	assert_true("res://localization/texte.de.translation" in translations, "Tabelle im Projekt eingetragen")
	assert_eq(ProjectSettings.get_setting("internationalization/locale/fallback"), "de")


func test_data_texts_are_in_the_table() -> void:
	for item: ItemData in GameData.get_all_items():
		_assert_in_table(item.display_name, item.id)
		_assert_in_table(item.description, item.id)
	for quest: QuestData in GameData.get_all_quests():
		if quest.category == "camp" and quest.id != GameData.camp_rules.teardown_quest:
			continue  # Lagermissionen: Titel aus der Lagervorlage (siehe unten)
		_assert_in_table(quest.title, quest.id)
		_assert_in_table(quest.offer_text, quest.id)
		for objective: QuestObjective in quest.objectives:
			_assert_in_table(objective.description, quest.id)
	for knot: KnotData in GameData.get_all_knots():
		_assert_in_table(knot.display_name, knot.id)
		for step: String in knot.step_texts:
			_assert_in_table(step, knot.id)
	for badge: BadgeData in GameData.get_all_badges():
		_assert_in_table(badge.display_name, badge.id)
	for skill: SkillData in GameData.get_all_skills():
		_assert_in_table(skill.display_name, skill.id)
	for template: CampTemplate in GameData.get_all_camp_templates():
		if template.source != CampTemplate.SOURCE_DATA:
			continue  # Lager aus eCamp und eigene Exporte schreiben Spieler – kein fester Text des Spiels
		_assert_in_table(template.title, template.id)
		for activity: Dictionary in template.activities:
			_assert_in_table(activity["title"], template.id)


func test_translated_code_texts_are_in_the_table() -> void:
	var pattern := RegEx.create_from_string("\\btr\\(\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")
	for path: String in _gd_files("res://scripts") + _gd_files("res://autoload"):
		if path.contains("/debug/"):
			continue
		var source: String = FileAccess.get_file_as_string(path)
		for found: RegExMatch in pattern.search_all(source):
			var text: String = found.get_string(1).c_unescape()
			_assert_in_table(text, path.get_file())


func test_translation_applies_and_falls_back() -> void:
	var previous: String = TranslationServer.get_locale()
	var test_translation := Translation.new()
	test_translation.locale = "en"
	test_translation.add_message("Schliessen", "Close")
	TranslationServer.add_translation(test_translation)
	TranslationServer.set_locale("en")
	assert_eq(tr("Schliessen"), "Close", "übersetzter Text")
	assert_eq(tr("Lager planen"), "Lager planen", "nicht übersetzt → Deutsch")
	var button := Button.new()
	assert_eq(button.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_INHERIT, "Knöpfe und Labels übersetzen selbst")
	button.free()
	TranslationServer.set_locale(previous)
	TranslationServer.remove_translation(test_translation)
	assert_eq(tr("Schliessen"), "Schliessen", "wieder Deutsch")


func _gd_files(folder: String) -> PackedStringArray:
	var files := PackedStringArray()
	for file_name: String in DirAccess.get_files_at(folder):
		if file_name.ends_with(".gd"):
			files.append(folder.path_join(file_name))
	for sub: String in DirAccess.get_directories_at(folder):
		files.append_array(_gd_files(folder.path_join(sub)))
	return files


func test_emotes_are_in_the_table_and_have_a_move() -> void:
	for emote_id: String in GameData.chat.emotes:
		_assert_in_table(GameData.chat.emotes[emote_id], emote_id)
		assert_true(FigureMoves.is_known(GameData.chat.emote_moves.get(emote_id, &"")), "%s: Bewegung" % emote_id)
