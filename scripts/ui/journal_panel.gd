# Quest-Tagebuch (Taste J): alle laufenden Quests mit Beschreibung, erledigten Schritten und dem
# aktuellen Ziel; darunter die erlebten Geschichten der endlosen Geschichte und die abgeschlossenen Quests.
# Künftige Schritte bleiben verborgen (keine Spoiler).
# Liest nur – ändert nichts am Spielstand.
class_name JournalPanel
extends MenuPanel

const DONE_COLOR: Color = Color(0.35, 0.45, 0.3)
const CURRENT_COLOR: Color = Color(0.18, 0.13, 0.08)
## Gemalte Seiten; mit jedem Kapitel der Geschichte schlägt das Tagebuch die nächste auf.
const PAGES: Array[Texture2D] = [preload("res://assets/textures/ui/logbook_page_01.png"),
	preload("res://assets/textures/ui/logbook_page_02.png"), preload("res://assets/textures/ui/logbook_page_03.png")]
## Platz für die Verzierung oben und die Zeichnung unten auf der Seite.
const PAGE_TOP: float = 62.0
const PAGE_BOTTOM: float = 190.0
const PAGE_SIDE: float = 34.0

var _page: StyleBoxTexture


func _ready() -> void:
	super()
	set_title("Tagebuch")
	_page = StyleBoxTexture.new()
	_page.content_margin_left = PAGE_SIDE
	_page.content_margin_right = PAGE_SIDE
	_page.content_margin_top = PAGE_TOP
	_page.content_margin_bottom = PAGE_BOTTOM
	add_theme_stylebox_override("panel", _page)


func refresh() -> void:
	clear_content()
	_page.texture = PAGES[Client.get_state().progression.get_stat("story_chapter") % PAGES.size()]
	var quest_log: QuestLog = Client.get_state().quest_log
	var active_ids: Array[String] = quest_log.get_active_ids()
	if active_ids.is_empty():
		add_content(make_label("Keine laufenden Aufgaben. Figuren mit einem «!» haben etwas für dich.", 16))
	for quest_id: String in active_ids:
		_add_active_quest(GameData.get_quest(quest_id), quest_log)

	# Vor «Erledigt», weil diese Liste mit der Zeit lang wird.
	_add_chronicle(Client.get_state())

	var completed_ids: Array[String] = quest_log.get_completed_ids()
	if not completed_ids.is_empty():
		add_content(HSeparator.new())
		add_content(make_label("Erledigt", 20))
		for quest_id: String in completed_ids:
			var quest: QuestData = GameData.get_quest(quest_id)
			add_content(_colored(make_label("✓  " + quest.title, 15), DONE_COLOR))


func _add_active_quest(quest: QuestData, quest_log: QuestLog) -> void:
	add_content(make_label(quest.title, 20))
	add_content(make_label(quest.description, 14))
	var step: int = quest_log.get_step(quest.id)
	for index: int in range(mini(step + 1, quest.objectives.size())):
		var objective: QuestObjective = quest.objectives[index]
		if index < step:
			add_content(_colored(make_label("✓  " + objective.description, 15), DONE_COLOR))
		else:
			var text: String = "→  " + objective.description
			var required: int = objective.get_required_amount()
			if required > 1:
				text += tr(" (%d/%d)") % [quest_log.get_progress(quest.id), required]
			add_content(_colored(make_label(text, 16), CURRENT_COLOR))


# Erlebte Geschichten: Die endlose Geschichte hat keine Liste «Erledigt» (ihre Quests sind erfunden und
# werden nicht einzeln gespeichert). Stattdessen: Zähler und die Titel der letzten Geschichten, neueste zuerst.
# Wie viele Titel bleiben, steht in data/story/endless/weaver.tres (chronicle_size).
func _add_chronicle(state: PlayerState) -> void:
	var chronicle: Array[String] = state.story_thread.chronicle
	var stories: int = state.progression.get_stat("stories_completed")
	var places: int = state.progression.get_stat("places_discovered")
	if chronicle.is_empty() and stories == 0 and places == 0:
		return
	add_content(HSeparator.new())
	add_content(make_label("Erlebte Geschichten", 20))
	add_content(make_label(tr("Abgeschlossene Geschichten: %d · Entdeckte Orte: %d") % [stories, places], 14))
	for index: int in range(chronicle.size() - 1, -1, -1):
		add_content(_colored(make_label("✓  " + chronicle[index], 15), DONE_COLOR))


func _colored(label: Label, color: Color) -> Label:
	label.add_theme_color_override("font_color", color)
	return label
