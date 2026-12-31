# Sammelt alles, was im Spiel gesprochen wird: wer (Stimme) sagt welchen Absatz. Neue Figuren und Texte in data/ und scenes/
# kommen von selbst dazu. Benutzt von tools/voices/collect_lines.tscn (Vertonung) und tests/unit/test_voices.gd.
#
# Ein Eintrag: voice (Schlüssel in data/voices/voices.json), text (Absatz, wie ihn das Spiel anzeigt; «*» steht für wechselnde Teile)
# und spoken (was die Stimme sagt, ohne Tasten, Dorfnamen und Ähnliches; eigene Fassungen: data/voices/spoken_texts.json).
extends RefCounted

const NARRATOR: String = "erzaehler"
const SPOKEN_PATH: String = "res://data/voices/spoken_texts.json"
const SCENES_DIR: String = "res://scenes"
const INTRO_FILES: Array[String] = ["res://data/intro/", "res://data/story/scenes/"]
## Höchstens so viele Fassungen eines Musters der endlosen Geschichte (z. B. jede Figur einmal). Sonst wird das Fundstück allgemein genannt.
const MAX_VERSIONS: int = 24
## Sätze, die der Server für jede Figur zusammensetzt (server.gd, _reminder_for_quest): Muster → was die Stimme sagt.
const SERVER_LINES: Dictionary[String, String] = {
	"Hast du schon * × * für mich?": "Hast du schon alles für mich beisammen?",
	"Wir sind noch an «*». Als Nächstes: *": "Wir sind noch an einer Aufgabe. Was als Nächstes kommt, steht im Tagebuch.",
}
## So heissen wechselnde Teile der endlosen Geschichte, wenn sie nicht einzeln gesprochen werden.
const GENERAL_WORDS: Dictionary[String, String] = {
	"zum_ort": "zu einem Ort im Tal", "beim_ort": "an einem Ort im Tal", "Beim_ort": "An einem Ort im Tal",
	"Ort": "Dieser Ort", "ort": "diesen Ort", "fund": "den Fund", "fund_dativ": "dem Fund",
}

var _spoken: Dictionary = {}
# Stimme → {Absatz → gesprochener Text}
var _lines: Dictionary[String, Dictionary] = {}


## Alle Zeilen als Liste von {"voice", "text", "spoken"}.
func collect() -> Array[Dictionary]:
	_spoken = JSON.parse_string(FileAccess.get_file_as_string(SPOKEN_PATH))
	_lines.clear()
	_collect_npcs()
	_collect_quests()
	_collect_scenes()
	_collect_narrator()
	_collect_endless_story()
	var result: Array[Dictionary] = []
	for voice: String in _lines:
		for text: String in _lines[voice]:
			result.append({"voice": voice, "text": text, "spoken": _lines[voice][text]})
	return result


## Alle Figuren mit dem, was das Werkzeug für eine neue Stimme braucht: id, name, model (Dateiname) oder face (Gesicht der Spielfigur).
func figures() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for npc: NpcData in GameData.get_all_npcs():
		result.append(_figure(npc.id, npc))
	var config: StoryWeaverConfig = GameData.story_weaver.config
	for index: int in config.wanderer_names.size():
		result.append({"id": voice_of_name(config.wanderer_names[index]), "name": config.wanderer_names[index], "face": -1,
			"model": _file_name(config.wanderer_models[index % config.wanderer_models.size()])})
	return result


## Schlüssel der Stimme für wandernde Figuren: «Alt-Pfadi «Dachs»» → «alt_pfadi_dachs».
static func voice_of_name(display_name: String) -> String:
	var result: String = display_name.to_lower().replace("ä", "ae").replace("ö", "oe").replace("ü", "ue")
	return RegEx.create_from_string("[^a-z0-9]+").sub(result, "_", true).trim_prefix("_").trim_suffix("_")


func _figure(id: String, npc: NpcData) -> Dictionary:
	return {"id": id, "name": npc.display_name, "model": _file_name(npc.model), "face": npc.look.face if npc.look != null else -1}


func _file_name(model: PackedScene) -> String:
	return model.resource_path.get_file().get_basename() if model != null else ""


# ---------------------------------------------------------------------------------------------- Figuren und Quests

func _collect_npcs() -> void:
	for npc: NpcData in GameData.get_all_npcs():
		_add(npc.id, npc.greeting)
		if npc.can_accompany:
			_add(npc.id, npc.accompany_text)
			_add(npc.id, npc.dismiss_text)
		if npc.schedule != null:
			for entry: NpcScheduleEntry in npc.schedule.entries:
				_add(npc.id, entry.say)
	# Fragen für den Pfadi-Pass stellt die Figur, die unterschreibt.
	for badge: BadgeData in GameData.get_all_badges():
		for task: BadgeTask in badge.tasks:
			var knowledge: KnowledgeData = GameData.get_knowledge(task.question_id()) if not task.question_id().is_empty() else null
			if knowledge != null:
				_add(knowledge.examiner, knowledge.question)
				_add(knowledge.examiner, knowledge.explanation)


func _collect_quests() -> void:
	for quest: QuestData in GameData.get_all_quests():
		if quest.category == "daily":
			continue  # Zettel am Gute-Tat-Brett sagt niemand
		_add(quest.giver_npc_id if not quest.giver_npc_id.is_empty() else NARRATOR, quest.offer_text)
		var people: Array[String] = _people_of(quest)
		for npc_id: String in people:
			for text: String in SERVER_LINES:
				_add_line(npc_id, text, SERVER_LINES[text])
		for index: int in quest.objectives.size():
			var objective: QuestObjective = quest.objectives[index]
			var own_npc: String = _npc_of(objective)
			_add(own_npc if objective is TalkObjective else NARRATOR, objective.done_text)
			if objective is KnotExamObjective:
				_add(own_npc, (objective as KnotExamObjective).practice_text)
			# Wer etwas geliefert bekommt, fragt selbst danach. Sonst erinnert jede Figur der Aufgabe (server.gd, _reminder_for_quest).
			var receiver: String = _receiver_at(quest, index)
			for npc_id: String in (people if receiver.is_empty() else [receiver] as Array[String]):
				_add(npc_id, objective.reminder)
		if not quest.objectives.is_empty():
			var last: String = _npc_of(quest.objectives[-1])
			_add(last if not last.is_empty() else NARRATOR, quest.completion_text)


func _people_of(quest: QuestData) -> Array[String]:
	var result: Array[String] = []
	for npc: NpcData in GameData.get_all_npcs():
		if quest.involves(npc.id):
			result.append(npc.id)
	return result


func _npc_of(objective: QuestObjective) -> String:
	return String(objective.get("npc_id")) if "npc_id" in objective else ""


func _receiver_at(quest: QuestData, index: int) -> String:
	var objective: QuestObjective = quest.objectives[index]
	if objective is DeliverObjective:
		return _npc_of(objective)
	var next := quest.objectives[index + 1] as DeliverObjective if index + 1 < quest.objectives.size() else null
	return next.npc_id if objective is CollectObjective and next != null and next.item == (objective as CollectObjective).item else ""


# Figuren, die in einer Szene etwas Eigenes sagen (Npc.says).
func _collect_scenes() -> void:
	for path: String in _files_in(SCENES_DIR):
		if not path.ends_with(".tscn") or not FileAccess.get_file_as_string(path).contains("\nsays = "):
			continue
		var state: SceneState = (load(path) as PackedScene).get_state()
		for node: int in state.get_node_count():
			var values: Dictionary = {}
			for property: int in state.get_node_property_count(node):
				values[String(state.get_node_property_name(node, property))] = state.get_node_property_value(node, property)
			if values.has("says") and values.get("data") is NpcData:
				_add((values["data"] as NpcData).id, values["says"])


func _files_in(folder: String) -> Array[String]:
	var result: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		result.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		result.append_array(_files_in(folder.path_join(sub)))
	return result


# ---------------------------------------------------------------------------------------------- Erzählstimme

func _collect_narrator() -> void:
	for chapter: StoryChapterData in GameData.get_story_chapters():
		_add(NARRATOR, chapter.completion_text)
	for folder: String in INTRO_FILES:
		for file: String in ResourceLoader.list_directory(folder):
			var intro := load(folder + file) as IntroData
			if intro != null:
				for shot: IntroShot in intro.shots:
					_add(NARRATOR, shot.text)


func _collect_endless_story() -> void:
	var weaver: StoryWeaver = GameData.story_weaver
	var givers: Array[String] = []
	for id: String in weaver.config.givers:
		givers.append(GameData.get_npc(id).display_name)
	var all_finds: Array[String] = []
	for theme: StoryThemeData in weaver.themes:
		all_finds.append_array(theme.keepsakes)
	for theme: StoryThemeData in weaver.themes:
		for pattern: String in theme.intro_patterns + theme.teaser_patterns + theme.finale_patterns:
			_add_pattern(pattern, givers, weaver.config.wanderer_names, theme.keepsakes)
	for plot: StoryPlotData in weaver.plots:
		for pattern: String in plot.offer_patterns + plot.completion_patterns:
			_add_pattern(pattern, givers, weaver.config.wanderer_names, all_finds)
	for wanderer: String in weaver.config.wanderer_names:
		for greeting: String in weaver.config.wanderer_greetings:
			_add(voice_of_name(wanderer), greeting)
		for text: String in SERVER_LINES:
			_add_line(voice_of_name(wanderer), text, SERVER_LINES[text])


# Ein Muster mit {giver}, {wanderer} und {fund}: Namen und Fundstücke werden einzeln gesprochen, Orte und Richtungen allgemein.
func _add_pattern(original: String, givers: Array[String], wanderers: Array[String], finds: Array[String]) -> void:
	for pattern: String in _tie_versions(original):
		_add_pattern_version(pattern, givers, wanderers, finds)


func _add_pattern_version(pattern: String, givers: Array[String], wanderers: Array[String], finds: Array[String]) -> void:
	var versions: Array[Dictionary] = [{}]
	versions = _multiply(versions, pattern, "giver", givers)
	versions = _multiply(versions, pattern, "wanderer", wanderers)
	var find_word: String = "fund_dativ" if pattern.contains("{fund_dativ}") else "fund"
	if versions.size() * finds.size() <= MAX_VERSIONS:
		versions = _multiply(versions, pattern, find_word, finds)
	for values: Dictionary in versions:
		if values.has("fund_dativ"):
			values["fund_dativ"] = StoryWeaver.dative(values["fund_dativ"])
		var text: String = _any_placeholder().sub(pattern.format(values), "*", true)
		var spoken: String = String(_spoken.get(pattern, pattern)).format(values)
		_add_line(NARRATOR, text, _without_places(spoken))


func _multiply(versions: Array[Dictionary], pattern: String, word: String, choices: Array[String]) -> Array[Dictionary]:
	if not pattern.contains("{%s}" % word):
		return versions
	var result: Array[Dictionary] = []
	for version: Dictionary in versions:
		for choice: String in choices:
			var next: Dictionary = version.duplicate()
			next[word] = choice
			result.append(next)
	return result


func _without_places(text: String) -> String:
	return text.replace(", {richtung},", "").replace(", {richtung}", "").format(GENERAL_WORDS)


static func _any_placeholder() -> RegEx:
	return RegEx.create_from_string("\\{\\w+\\}")


# ---------------------------------------------------------------------------------------------- Zeilen

# Ein Text aus den Daten: in allen drei Fassungen der Krawatte und Absatz für Absatz, wie ihn das Spiel zusammensetzt.
func _add(voice: String, text: String) -> void:
	if voice.is_empty() or text.strip_edges().is_empty():
		return
	for version: String in _tie_versions(text):
		for paragraph: String in version.split("\n\n", false):
			_add_line(voice, paragraph.replace("%s", "*"), spoken_text(paragraph))


# Kommt die Krawatte vor, gibt es den Text dreimal (Foulard, Krawatte, Schleifchen).
func _tie_versions(text: String) -> Array:
	return (TieWords.get_texts()[text] as Dictionary).values() if TieWords.get_texts().has(text) else [text]


func _add_line(voice: String, text: String, spoken: String) -> void:
	if not _lines.has(voice):
		_lines[voice] = {}
	_lines[voice][text] = spoken


## Was die Stimme zu einem angezeigten Absatz sagt: ohne Tasten und ohne Namen, die erst im Spiel feststehen.
func spoken_text(text: String) -> String:
	if _spoken.has(text):
		return _spoken[text]
	var result: String = RegEx.create_from_string(" \\(\\{key:\\w+\\}\\)| mit \\{key:\\w+\\}").sub(text, "", true)
	result = RegEx.create_from_string("Mit \\{key:\\w+\\}").sub(result, "Auf Knopfdruck", true)
	for word: String in [" in %s", " von %s", " aus %s", " {name}", ", {name}"]:
		result = result.replace(word, "")
	return result
