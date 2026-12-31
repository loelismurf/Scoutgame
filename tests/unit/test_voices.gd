# Stimmen: Jede Figur hat eine eigene, und zu jedem gesprochenen Satz gibt es eine Aufnahme.
# Schlägt ein Test fehl, ist eine Figur oder ein Text neu: python tools/voices/make_voices.py ausführen.
extends GutTest

const VoiceLines := preload("res://tools/voices/voice_lines.gd")
const VOICES_PATH: String = "res://data/voices/voices.json"
const REFERENCE_PATH: String = "res://tools/voices/reference/%s.flac"
const HELP: String = " – python tools/voices/make_voices.py ausführen"

var _voices: Dictionary = {}
var _lines: Array[Dictionary] = []
var _figures: Array[Dictionary] = []


func before_all() -> void:
	_voices = JSON.parse_string(FileAccess.get_file_as_string(VOICES_PATH))
	var collector := VoiceLines.new()
	_lines = collector.collect()
	_figures = collector.figures()


func test_every_figure_has_its_own_voice() -> void:
	assert_gt(_figures.size(), 40)
	var seen: Dictionary = {}
	for figure: Dictionary in _figures:
		assert_true(_voices.has(figure["id"]), "«%s» hat eine Stimme%s" % [figure["name"], HELP])
		if not _voices.has(figure["id"]):
			continue
		var description: String = _voices[figure["id"]]["description"]
		assert_false(seen.has(description), "«%s» klingt nicht wie «%s»" % [figure["name"], seen.get(description, "")])
		seen[description] = figure["name"]
		assert_eq(_voices[figure["id"]]["name"], figure["name"], "Name in voices.json")
		assert_true(FileAccess.file_exists(REFERENCE_PATH % figure["id"]), "Vorlage für «%s»%s" % [figure["name"], HELP])


func test_every_line_is_recorded() -> void:
	assert_gt(_lines.size(), 1000)
	var missing: PackedStringArray = []
	for word: String in TieWords.WORDS:
		TieWords.apply(word)
		for line: Dictionary in _lines:
			var clips: Array[String] = Voices.clips_for(line["voice"], line["text"])
			if clips.is_empty() or not clips[0].begins_with(line["voice"] + "/") or not ResourceLoader.exists(Voices.FOLDER + clips[0]):
				missing.append("%s (%s): «%s»" % [line["voice"], word, String(line["text"]).left(70)])
	TieWords.apply(TieWords.DEFAULT_WORD)
	assert_eq(missing.size(), 0, "Ohne Aufnahme%s:\n%s" % [HELP, "\n".join(missing.slice(0, 10))])


func test_nothing_unreadable_is_spoken() -> void:
	var odd := RegEx.create_from_string("[{}%*×•▼\\[\\]\\n]")
	for line: Dictionary in _lines:
		assert_null(odd.search(line["spoken"]), "Eigene Fassung in data/voices/spoken_texts.json nötig: «%s»" % line["spoken"])


func test_changing_parts_are_matched() -> void:
	var farmer: NpcData = GameData.get_npc("dorf_bauer")
	assert_eq(Voices.clips_for("dorf_bauer", farmer.greeting % "Hinternusswil").size(), 1, "Dorfname im Gruss")
	assert_eq(Voices.clips_for("npc_luca", "Hast du schon 3 × Holz für mich?\n\nSo bekommst du es:\n• Sammeln").size(), 1,
		"Was niemand sagt, bleibt still")
	assert_true(Voices.clips_for("npc_luca", "Diesen Satz gibt es nicht.").is_empty())


func test_endless_story_is_told() -> void:
	var weaver: StoryWeaver = GameData.story_weaver
	for number: int in 24:
		for id: String in [StoryWeaver.episode_id(4711, number), StoryWeaver.discovery_id(4711, number)]:
			var quest: QuestData = weaver.build_quest(id)
			for text: String in [quest.offer_text, quest.completion_text]:
				assert_eq(Voices.clips_for(Voices.NARRATOR, text).size(), text.split("\n\n").size(), "«%s»" % text)


func test_wanderers_are_found_by_name() -> void:
	assert_eq(Voices.voice_of("gen_wd_4711_s0", "Alt-Pfadi «Dachs»"), "alt_pfadi_dachs")
	assert_eq(Voices.voice_of("npc_mia", "Mia"), "npc_mia")
	assert_eq(Voices.voice_of("", "Kapitel 1"), Voices.NARRATOR)
