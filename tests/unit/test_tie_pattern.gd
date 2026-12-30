# Pfadikrawatte: Muster prüfen und zeichnen, Vorlagen, Editor und das gewählte Wort (Foulard, Krawatte, Schleifchen).
extends GutTest

const PROFILE: String = "user://profile_tie_test.json"
const RULES: String = "res://tools/i18n/tie_rules.json"


func before_each() -> void:
	ClientProfile.path_override = PROFILE


func after_each() -> void:
	ClientProfile.delete()
	ClientProfile.path_override = ""
	TieWords.apply(TieWords.DEFAULT_WORD)


func _pattern(changes: Dictionary = {}) -> Dictionary:
	var pattern: Dictionary = TiePattern.plain(Color.RED)
	pattern.merge(changes, true)
	return pattern


func test_foreign_patterns_are_refused() -> void:
	assert_eq(TiePattern.checked(_pattern()), _pattern())
	for wrong: Variant in [null, "rot", {}, _pattern({"layout": -1}), _pattern({"layout": TiePattern.LAYOUTS.size()}), _pattern({"layout": NAN}),
			_pattern({"colors": ["ff0000"]}), _pattern({"colors": ["ff0000", "res://icon.png"]}), _pattern({"symbol": 99}),
			_pattern({"stripes": [{"color": "ffffff", "width": 0}]}), _pattern({"stripes": [7]}), _pattern({"stripes": range(9)}),
			_pattern({"cells": {"-1": "ffffff"}}), _pattern({"cells": {"9999": "ffffff"}}), _pattern({"cells": {"3": 5}})]:
		assert_eq(TiePattern.checked(wrong), {}, str(wrong))
	assert_false(TiePattern.checked(_pattern({"text": "Telefon"})).has("text"), "Unbekanntes fällt weg")


func test_picture_shows_base_stripes_symbol_and_painted_cells() -> void:
	var size: Vector2i = TiePattern.IMAGE_SIZE
	var cell: int = TiePattern.cell_at(Vector2(0.0, 0.2))
	var image: Image = TiePattern.draw(_pattern({"layout": 1, "colors": ["ff0000", "0000ff"], "stripes": [{"color": "ffffff", "width": 2}],
		"cells": {str(cell): "00ff00"}}))
	var at := func(x: float, y: float) -> Color: return image.get_pixel(int((x + 1.0) / 2.0 * size.x), int(y * size.y))
	assert_eq(at.call(-0.3, 0.3), Color.RED)
	assert_eq(at.call(0.3, 0.3), Color.BLUE)
	assert_eq(at.call(-0.66, 0.3), Color.WHITE, "Streifen am Rand")
	assert_eq(at.call(0.01, 0.2), Color.GREEN, "gemaltes Feld liegt oben")
	for symbol: int in range(1, TiePattern.SYMBOLS.size()):
		var inside: int = 0
		for index: int in 400:
			@warning_ignore("integer_division")
			inside += int(TiePattern.is_in_symbol(symbol, Vector2(index % 20, index / 20) / 9.5 - Vector2.ONE))
		assert_between(inside, 60, 300, TiePattern.SYMBOLS[symbol])


func test_templates_are_usable() -> void:
	var names: Array[String] = []
	for template: Dictionary in GameData.tie_templates:
		assert_false(TiePattern.checked(template).is_empty(), str(template.get("name")))
		assert_false(String(template["name"]) in names, "doppelt: " + template["name"])
		names.append(template["name"])
	assert_gte(names.size(), 32, "sechs freie und alle 26 Kantone")


func test_editor_makes_one_or_two_patterns() -> void:
	var ties: Dictionary = {"members": _pattern(), "leaders": {}}
	var editor := TieEditor.new(ties)
	add_child_autofree(editor)
	assert_eq(editor.get_pattern(), _pattern())
	var template: Dictionary = GameData.tie_templates[0]
	editor.use_template(template)
	assert_eq(ties["members"], TiePattern.checked(template))
	assert_eq(ties["leaders"], {}, "alle dieselbe")
	editor.set_own_for_leaders(true)
	assert_false((ties["leaders"] as Dictionary).is_empty(), "die Leitenden beginnen mit demselben Muster")
	editor.set_own_for_leaders(false)
	assert_eq(ties["leaders"], {})


func test_chosen_word_is_shown_everywhere() -> void:
	assert_eq(TieWords.get_word(), "krawatte")
	var before: String = TranslationServer.get_locale()
	for locale: String in ["de", "de_CH", "de_DE", "en"]:        # en: Es gibt nur Deutsch, also dasselbe
		TranslationServer.set_locale(locale)
		for word: String in TieWords.WORDS:
			TieWords.choose(word)
			assert_eq(ClientProfile.get_tie_word(), word)
			for text: String in TieWords.get_texts():
				if tr(text) != TieWords.get_texts()[text][word]:
					fail_test("%s, %s: %s" % [locale, word, tr(text)])
		assert_eq(tr("Weiter"), "Weiter", "andere Texte bleiben")
	TranslationServer.set_locale(before)
	TieWords.choose("halsband")
	assert_eq(TieWords.get_word(), "schleifchen", "fremdes Wort ändert nichts")


# Kommt ein neuer Text mit «Krawatte» ins Spiel, muss er in alle Fassungen (tools/i18n/tie_rules.json).
func test_no_text_misses_the_chosen_word() -> void:
	var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RULES))
	var file := FileAccess.open("res://localization/texte.csv", FileAccess.READ)
	var word := RegEx.create_from_string("(?i)krawatte|foulard|schleifchen|halstuch|halstücher")
	var missing: Array[String] = []
	while not file.eof_reached():
		var text: String = file.get_csv_line()[0]
		if word.search(text) != null and not TieWords.get_texts().has(text) and not text in rules.get("behalten", []):
			missing.append(text)
	assert_eq(missing, [] as Array[String])
