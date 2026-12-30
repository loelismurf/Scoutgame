# Quest-Tagebuch (Taste J). Von oben nach unten:
# – «Zuerst: Start-Quests»: was man am Anfang macht, teils mehrere gleichzeitig (die Ausbildung, TutorialConfig), als nummerierte Liste.
#   Auch was noch kommt, steht schon da (QuestData.summary). Ist alles erledigt, verschwindet der Abschnitt.
# – «Hauptgeschichte» und «Allgemeine Quests»: was gerade läuft, mit erledigten Schritten und dem aktuellen Ziel.
# – die erlebten Geschichten der endlosen Geschichte und die abgeschlossenen Quests.
# Ausser bei den Start-Quests bleiben künftige Schritte verborgen (keine Spoiler).
# Liest nur – ändert nichts am Spielstand.
class_name JournalPanel
extends MenuPanel

const DONE_COLOR: Color = Color(0.35, 0.45, 0.3)
const CURRENT_COLOR: Color = Color(0.18, 0.13, 0.08)
const LATER_COLOR: Color = Color(0.42, 0.34, 0.24)
const TUTORIAL: TutorialConfig = preload("res://data/balancing/tutorial.tres")
## Gemalte Seiten; mit jedem Kapitel der Geschichte schlägt das Tagebuch die nächste auf.
const PAGES: Array[Texture2D] = [preload("res://assets/textures/ui/logbook_page_01.png"),
	preload("res://assets/textures/ui/logbook_page_02.png"), preload("res://assets/textures/ui/logbook_page_03.png")]
## Platz für die Verzierung oben und die Zeichnung unten auf der Seite.
const PAGE_TOP: float = 62.0
const PAGE_BOTTOM: float = 130.0
const PAGE_SIDE: float = 34.0
## Heller Schleier hinter dem Text, damit man ihn auch über der Zeichnung gut liest.
const VEIL_COLOR: Color = Color(0.98, 0.9, 0.73, 0.62)

var _page: StyleBoxTexture


func _ready() -> void:
	panel_width = 800.0
	frame_extra = PAGE_TOP + PAGE_BOTTOM - 50.0  # der übliche Rahmen braucht rund 50
	super()
	set_title("Tagebuch")
	_page = StyleBoxTexture.new()
	_page.content_margin_left = PAGE_SIDE
	_page.content_margin_right = PAGE_SIDE
	_page.content_margin_top = PAGE_TOP
	_page.content_margin_bottom = PAGE_BOTTOM
	add_theme_stylebox_override("panel", _page)
	var veil := StyleBoxFlat.new()
	veil.bg_color = VEIL_COLOR
	veil.set_corner_radius_all(14)
	veil.content_margin_left = 10.0
	veil.content_margin_right = 4.0
	veil.shadow_color = Color(VEIL_COLOR, 0.3)
	veil.shadow_size = 10
	_frame_scroll.add_theme_stylebox_override("panel", veil)


func refresh() -> void:
	clear_content()
	_page.texture = PAGES[Client.get_state().progression.get_stat("story_chapter") % PAGES.size()]
	var quest_log: QuestLog = Client.get_state().quest_log
	var start_ids: Array[String] = []
	if not quest_log.is_completed(TUTORIAL.end_quest):
		start_ids = TUTORIAL.get_quest_ids()
		_add_start_quests(start_ids, quest_log)
	var story: Array[QuestData] = []
	var steps: Array[QuestData] = []
	var general: Array[QuestData] = []
	for quest_id: String in quest_log.get_active_ids():
		if quest_id not in start_ids:
			var quest: QuestData = GameData.get_quest(quest_id)
			(story if quest.category == "main" else general if quest.step_badge.is_empty() else steps).append(quest)
	if not story.is_empty():
		_add_heading("Hauptgeschichte", "So geht die Geschichte weiter.")
		for quest: QuestData in story:
			_add_active_quest(quest, quest_log)
	if not steps.is_empty():
		_add_heading("Für deine Etappe", "Freiwillig. Was du dabei tust, zählt für die Aufgaben im Pfadi-Pass.")
		for quest: QuestData in steps:
			_add_active_quest(quest, quest_log)
	_add_heading("Allgemeine Quests", "Freiwillig und in beliebiger Reihenfolge.")
	for quest: QuestData in general:
		_add_active_quest(quest, quest_log)
	if general.is_empty():
		add_content(make_label("Zurzeit keine. Figuren mit einem «!» haben etwas für dich.", 16))

	# Vor «Erledigt», weil diese Liste mit der Zeit lang wird.
	_add_chronicle(Client.get_state())

	var completed_ids: Array[String] = quest_log.get_completed_ids().filter(func(quest_id: String) -> bool: return quest_id not in start_ids)
	if not completed_ids.is_empty():
		add_content(HSeparator.new())
		add_content(make_label("Erledigt", 20))
		for quest_id: String in completed_ids:
			var quest: QuestData = GameData.get_quest(quest_id)
			add_content(_colored(make_label("✓  " + quest.title, 15), DONE_COLOR))


# Abschnitt mit Titel und einem Satz dazu; ein Strich trennt ihn vom Abschnitt darüber.
func _add_heading(title: String, hint: String) -> void:
	if _content.get_child_count() > 0:
		add_content(HSeparator.new())
	add_content(make_label(title, 24))
	add_content(_colored(make_label(hint, 14), LATER_COLOR))


# Alles, was man zuerst machen muss: erledigt ✓, jetzt dran (mit allen Schritten) und was danach kommt.
func _add_start_quests(quest_ids: Array[String], quest_log: QuestLog) -> void:
	var done: int = quest_ids.filter(quest_log.is_completed).size()
	_add_heading(tr("Zuerst: Start-Quests (%d von %d)") % [done, quest_ids.size()], "Von oben nach unten. Was gleichzeitig läuft, machst du in beliebiger Reihenfolge. Danach steht dir die ganze Welt offen.")
	for index: int in quest_ids.size():
		var quest: QuestData = GameData.get_quest(quest_ids[index])
		var title: String = "%d. %s" % [index + 1, tr(quest.title)]
		if quest_log.is_completed(quest.id):
			add_content(_colored(make_label("✓  " + title, 16), DONE_COLOR))
		elif quest_log.is_active(quest.id):
			_add_active_quest(quest, quest_log, title)
		else:
			add_content(_colored(make_label("○  %s – %s" % [title, tr(quest.summary)], 16), LATER_COLOR))


func _add_active_quest(quest: QuestData, quest_log: QuestLog, title: String = "") -> void:
	add_content(make_label(quest.title if title.is_empty() else title, 20))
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
