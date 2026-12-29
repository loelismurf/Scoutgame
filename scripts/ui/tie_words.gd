# Wie die Pfadikrawatte im Spiel heisst: Foulard, Krawatte oder Schleifchen – je nach Abteilung sagt man anders.
#
# Gewählt wird beim Gestalten der Figur, gemerkt im Profil dieses Rechners. Alle Texte mit dem Wort stehen in drei Fassungen in
# localization/tie_words.json (geschrieben von tools/i18n/extract_texts.py nach den Regeln in tools/i18n/tie_rules.json, damit
# Artikel und Endungen stimmen). Die gewählte Fassung kommt als Übersetzung vor die normale deutsche: So nehmen sie
# alle Fenster, Dialoge und Schilder von selbst.
class_name TieWords
extends RefCounted

const WORDS: Array[String] = ["foulard", "krawatte", "schleifchen"]
const DEFAULT_WORD: String = "krawatte"
const PATH: String = "res://localization/tie_words.json"
const LOCALE: String = "de"
const TRANSLATIONS_SETTING: String = "internationalization/locale/translations"

static var _texts: Dictionary = {}
static var _applied: String = ""


static func get_word() -> String:
	var word: String = ClientProfile.get_tie_word()
	return word if word in WORDS else DEFAULT_WORD


static func team_name(word: String) -> String:
	match word:
		"foulard": return TranslationServer.translate("Team Foulard")
		"schleifchen": return TranslationServer.translate("Team Schleifchen")
	return TranslationServer.translate("Team Krawatte")


## Wählt ein Wort und zeigt es sofort überall.
static func choose(word: String) -> void:
	if not word in WORDS:
		return
	ClientProfile.set_tie_word(word)
	apply(word)


## Setzt das Wort in alle Texte ein. Ohne Angabe das aus dem Profil.
static func apply(word: String = get_word()) -> void:
	if word == _applied:
		return
	_applied = word
	var own := Translation.new()
	own.locale = LOCALE
	var texts: Dictionary = get_texts()
	for text: String in texts:
		own.add_message(text, texts[text][word])
	# Bei «de» gilt die erste Übersetzung, die den Text kennt, bei «de_CH» oder «de_DE» die letzte. Darum steht die eigene
	# vor und nach der Tabelle.
	TranslationServer.clear()
	TranslationServer.add_translation(own)
	for path: String in ProjectSettings.get_setting(TRANSLATIONS_SETTING):
		TranslationServer.add_translation(load(path) as Translation)
	TranslationServer.add_translation(own.duplicate() as Translation)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.propagate_notification(Node.NOTIFICATION_TRANSLATION_CHANGED)


## Text → {foulard, krawatte, schleifchen}.
static func get_texts() -> Dictionary:
	if _texts.is_empty():
		_texts = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _texts
