# Pfadi-Pass (Taste P): Pfadi-Rang mit Titel, Batzen, die zehn Fähigkeiten und das Abzeichen-Album.
# Liest den eigenen Zustand (Client.get_state().progression). Wissensfragen beantwortet man nicht hier, sondern bei der Figur, die sie
# abnimmt und unterschreibt (E-157): «Zu wem?» nennt sie und setzt einen Zeiger zu ihr. Hier steigt man auch in die nächste Stufe auf.
#
# Reiter: «Übersicht» (Fähigkeiten, Erfolge, Fischbuch) und je einer pro Stufe. Dort stehen zuerst die Etappen,
# dann die Spezabzeichen nach Beziehung. Ein Klick auf ein Abzeichen zeigt seine Aufgaben mit dem Fortschritt.
class_name ProfilePanel
extends MenuPanel

const EARNED_COLOR: Color = Color(0.18, 0.13, 0.08)
const MISSING_COLOR: Color = Color(0.45, 0.42, 0.36)
## Noch nicht verdiente Abzeichen: nur als blasser Schatten zu sehen.
const MISSING_BADGE: Color = Color(0.25, 0.2, 0.14, 0.28)
const SKILL_ICON_SIZE: float = 34.0
const BADGE_SIZE: float = 76.0
const STRIP_SIZE: Vector2 = Vector2(BADGE_SIZE + 32.0, 42.0)
const BADGE_COLUMNS: int = 5
## Höhe des Bereichs, der bei vielen Abzeichen scrollt.
const LIST_HEIGHT: float = 430.0
const DETAIL_ICON_SIZE: float = 110.0
## Name des Etappen-Pfads je Stufe und der Beziehungen (Bereiche der Spezabzeichen).
const STEP_TITLES: Dictionary[String, String] = {"wolf": "Die Spur", "pfadi": "Entwicklungspfad",
	"pio": "Unternehmungspfad", "rover": "Wegstrecke"}
const RELATION_TITLES: Dictionary[String, String] = {"koerper": "Körper", "persoenlichkeit": "Persönlichkeit",
	"umwelt": "Umwelt", "mitmenschen": "Mitmenschen", "spirituelles": "Spirituelles"}

# Gewählter Reiter ("" = Übersicht), offenes Abzeichen und offene Wissensfrage (IDs, "" = keine).
var _stage: String = ""
var _open_badge: String = ""
var _open_question: String = ""
var _scroll: ScrollContainer


func _ready() -> void:
	panel_width = 640.0
	super()
	set_title("Pfadi-Pass")
	Client.progression_changed.connect(func() -> void:
		if visible:
			refresh())


## Einen Reiter zeigen: "" = Übersicht, sonst eine Stufe aus BadgeData.STAGES.
func show_stage(stage: String) -> void:
	_stage = stage
	_open_badge = ""
	_open_question = ""
	_redraw_from_top()


## Die Aufgaben eines Stufen-Abzeichens zeigen ("" = zurück zum Album).
func show_badge(badge_id: String) -> void:
	_open_badge = badge_id
	_open_question = ""
	_redraw_from_top()


func _redraw_from_top() -> void:
	if _scroll != null:
		_scroll.scroll_vertical = 0
	refresh()


func refresh() -> void:
	# Der Pass wird auch neu gezeichnet, während man darin liest: an derselben Stelle bleiben.
	var scrolled: int = _scroll.scroll_vertical if _scroll != null else 0
	clear_content()
	var progression: Progression = Client.get_state().progression
	var pfadiname: String = Client.get_state().pfadiname
	set_title("Pfadi-Pass" + (tr(" – «%s»") % pfadiname if not pfadiname.is_empty() else ""))
	var rank_progress: Vector2i = progression.rank_progress()
	var title: String = progression.title()
	add_content(make_label(tr("Pfadi-Rang %d%s") % [progression.rank(), ("  ·  " + title) if title != "" else ""], 22))
	var bar := ProgressBar.new()
	bar.max_value = rank_progress.y
	bar.value = rank_progress.x
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	add_content(bar)
	add_content(make_label(tr("%d / %d Erfahrung bis zum nächsten Rang  ·  %d Batzen") % [rank_progress.x,
		rank_progress.y, progression.batzen], 15))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_add_stage_line(progression)
	_add_tabs()
	add_content(scroll)
	_scroll = scroll
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	if _open_badge != "":
		_fill_badge(list, progression, GameData.get_badge(_open_badge))
	elif _stage != "":
		_fill_stage(list, progression)
	else:
		_fill_overview(list, progression)
	scroll.set_deferred(&"scroll_vertical", scrolled)


# In welcher Stufe man ist, wie viele Abzeichen noch fehlen, und der Knopf zum Aufsteigen.
func _add_stage_line(progression: Progression) -> void:
	var row := HBoxContainer.new()
	var progress: Vector2i = progression.stage_progress(GameData.get_all_badges())
	var stage_name: String = tr(BadgeData.stage_name(progression.stage))
	var next: String = progression.next_stage()
	var text: Label = make_label(tr("Deine Stufe: %s  ·  %d von %d Abzeichen für den Aufstieg") % [stage_name, mini(progress.x, progress.y), progress.y]
		if not next.is_empty() else tr("Deine Stufe: %s") % stage_name, 16)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	if progression.can_rise(GameData.get_all_badges()):
		var rise := Button.new()
		rise.name = "Rise"
		rise.text = tr("Aufsteigen: %s") % tr(BadgeData.stage_name(next))
		rise.pressed.connect(Client.rise_stage)
		row.add_child(rise)
	add_content(row)


func _add_tabs() -> void:
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	for stage: String in [""] + BadgeData.STAGES:
		var tab := Button.new()
		tab.text = BadgeData.stage_name(stage) if stage != "" else "Übersicht"
		tab.toggle_mode = true
		tab.button_pressed = stage == _stage
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(show_stage.bind(stage))
		tabs.add_child(tab)
	add_content(tabs)


# Übersicht: Fähigkeiten, allgemeine Erfolge, Fischbuch.
func _fill_overview(list: VBoxContainer, progression: Progression) -> void:
	list.add_child(make_label("Fähigkeiten", 20))
	var skills := GridContainer.new()
	skills.columns = 2
	skills.add_theme_constant_override("h_separation", 24)
	for skill: SkillData in GameData.get_all_skills():
		skills.add_child(IconView.with_label(skill.icon, SKILL_ICON_SIZE, _cell(skill.display_name, EARNED_COLOR, skill.description)))
		var progress: Vector2i = progression.skill_progress(skill.id)
		var text: String = tr("Stufe %d") % progression.skill_level(skill.id)
		if progress.y > 0:
			text += tr("  (%d/%d)") % [progress.x, progress.y]
		skills.add_child(_cell(text, EARNED_COLOR, _next_unlock(skill, progression.skill_level(skill.id))))
	list.add_child(skills)

	var all_badges: Array[BadgeData] = _badges_of("", "")
	list.add_child(HSeparator.new())
	list.add_child(make_label(tr("Erfolge (%d von %d)") % [_count_earned(all_badges, progression), all_badges.size()], 20))
	var album: GridContainer = _album()
	for badge: BadgeData in all_badges:
		var earned: bool = progression.has_badge(badge.id)
		if badge.secret and not earned:
			album.add_child(_badge_view(badge, "???", "Ein geheimes Abzeichen.", false))
		else:
			album.add_child(_badge_view(badge, badge.display_name, badge.description, earned))
	list.add_child(album)
	_add_fish_book(list, progression)


func _album() -> GridContainer:
	var album := GridContainer.new()
	album.columns = BADGE_COLUMNS
	album.add_theme_constant_override("h_separation", 10)
	album.add_theme_constant_override("v_separation", 10)
	return album


func _badges_of(stage: String, path: String) -> Array[BadgeData]:
	return GameData.get_all_badges().filter(func(badge: BadgeData) -> bool:
		return badge.stage == stage and badge.path == path)


func _count_earned(badges: Array[BadgeData], progression: Progression) -> int:
	return badges.filter(func(badge: BadgeData) -> bool: return progression.has_badge(badge.id)).size()


# Album einer Stufe: Etappen, dann Spezabzeichen nach Beziehung.
func _fill_stage(list: VBoxContainer, progression: Progression) -> void:
	if not progression.is_stage_open(_stage):
		list.add_child(make_label("Diese Stufe kommt später. Ihre Abzeichen verdienst du, wenn du so weit aufgestiegen bist.", 15))
	var steps: Array[BadgeData] = _badges_of(_stage, "etappe")
	list.add_child(make_label("%s (%d/%d)" % [tr(STEP_TITLES[_stage]), _count_earned(steps, progression), steps.size()], 20))
	_add_stage_album(list, progression, steps)
	list.add_child(HSeparator.new())
	var spez: Array[BadgeData] = _badges_of(_stage, "spez")
	list.add_child(make_label("%s (%d/%d)" % [tr("Spezabzeichen"), _count_earned(spez, progression), spez.size()], 20))
	for relation: String in BadgeData.RELATIONS:
		list.add_child(make_label(RELATION_TITLES[relation], 16))
		_add_stage_album(list, progression, spez.filter(func(badge: BadgeData) -> bool: return badge.relation == relation))


func _add_stage_album(list: VBoxContainer, progression: Progression, badges: Array[BadgeData]) -> void:
	var album: GridContainer = _album()
	for badge: BadgeData in badges:
		var earned: bool = progression.has_badge(badge.id)
		var title: String = tr(badge.display_name)
		if not earned:
			title += "\n%d/%d" % [badge.tasks_done(progression), badge.tasks.size()]
		var view: VBoxContainer = _badge_view(badge, title, badge.description, earned)
		# Unsichtbarer Knopf über dem Bild: öffnet die Aufgaben (auch mit Tastatur und Gamepad).
		var picture: TextureRect = view.get_child(0)
		var button := Button.new()
		button.name = "Open"
		button.flat = true
		button.tooltip_text = badge.description
		button.set_anchors_preset(Control.PRESET_FULL_RECT)
		button.pressed.connect(show_badge.bind(badge.id))
		picture.add_child(button)
		if not earned:
			picture.modulate = Color(1, 1, 1, 0.4)
		album.add_child(view)
	list.add_child(album)


# Ein Abzeichen mit allen Aufgaben.
func _fill_badge(list: VBoxContainer, progression: Progression, badge: BadgeData) -> void:
	var back := Button.new()
	back.text = "Zurück zum Album"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(show_badge.bind(""))
	list.add_child(back)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(IconView.create(badge.icon, DETAIL_ICON_SIZE))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_child(make_label("%s (%s)" % [tr(badge.display_name), tr(BadgeData.stage_name(badge.stage))], 22))
	texts.add_child(make_label(badge.description, 15))
	var state_text: String = tr("Verdient!") if progression.has_badge(badge.id) \
		else tr("Aufgaben erfüllt: %d von %d") % [badge.tasks_done(progression), badge.tasks.size()]
	texts.add_child(make_label(state_text, 16))
	head.add_child(texts)
	list.add_child(head)
	list.add_child(HSeparator.new())
	for task: BadgeTask in badge.tasks:
		_add_task(list, progression, task)
	_add_step_quests(list, progression, badge)


# Quests, die auf diese Etappe vorbereiten (QuestData.step_badge): wo es sie gibt und was schon erledigt ist.
func _add_step_quests(list: VBoxContainer, progression: Progression, badge: BadgeData) -> void:
	var quests: Array = GameData.get_all_quests().filter(func(quest: QuestData) -> bool: return quest.step_badge == badge.id)
	if quests.is_empty():
		return
	list.add_child(HSeparator.new())
	list.add_child(make_label("Quests zu dieser Etappe", 20))
	var log: QuestLog = Client.get_state().quest_log
	var is_open: bool = progression.is_step_open(badge)
	list.add_child(make_label("Freiwillig und unabhängig von der Hauptgeschichte. Was du dabei tust, zählt auch für die Aufgaben oben." if is_open
		else "Diese Quests gibt es, sobald du die Etappe davor hast.", 14))
	for quest: QuestData in quests:
		var done: bool = log.is_completed(quest.id)
		var row := HBoxContainer.new()
		row.name = "Quest_" + quest.id
		var text: Label = make_label("%s %s" % ["✓" if done else "→" if log.is_active(quest.id) else "○", tr(quest.title)], 16)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_color_override("font_color", EARNED_COLOR if done or log.is_active(quest.id) else MISSING_COLOR)
		row.add_child(text)
		if is_open and not done and not log.is_active(quest.id):
			var ask := Button.new()
			ask.text = tr("bei %s") % tr(GameData.get_npc(quest.giver_npc_id).display_name)
			ask.pressed.connect(_guide_to.bind(quest.giver_npc_id))
			row.add_child(ask)
		list.add_child(row)


func _add_task(list: VBoxContainer, progression: Progression, task: BadgeTask) -> void:
	var value: int = mini(task.count(progression), task.amount)
	var done: bool = value >= task.amount
	var row := HBoxContainer.new()
	row.name = "Task_" + task.stat.validate_node_name()
	var text: Label = make_label(("✓ " if done else "○ ") + tr(task.text), 16)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_color_override("font_color", EARNED_COLOR if done else MISSING_COLOR)
	row.add_child(text)
	list.add_child(row)
	var question_id: String = task.question_id()
	if question_id == "":
		if task.amount > 1:
			var count: Label = make_label("%d/%d" % [value, task.amount], 16)
			count.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(count)
		return
	if not done and not progression.is_stage_open(GameData.get_badge(_open_badge).stage):
		return
	if not done:
		var ask := Button.new()
		ask.text = "Zu wem?"
		ask.name = "Ask"
		ask.pressed.connect(func() -> void:
			_open_question = question_id if _open_question != question_id else ""
			_guide_to(GameData.get_knowledge(question_id).examiner if not _open_question.is_empty() else "")
			refresh())
		row.add_child(ask)
	else:
		var signed: Label = make_label(tr("unterschrieben von %s") % _examiner_name(GameData.get_knowledge(question_id)), 13)
		signed.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(signed)
	if _open_question == question_id:
		_add_question(list, GameData.get_knowledge(question_id), done)


# Unter der Aufgabe: zu wem man damit geht. Nach der richtigen Antwort stehen dort Frage, Antwort und Erklärung.
func _add_question(list: VBoxContainer, knowledge: KnowledgeData, answered: bool) -> void:
	var margin := MarginContainer.new()
	margin.name = "Question"
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_bottom", 10)
	list.add_child(margin)
	var box := VBoxContainer.new()
	margin.add_child(box)
	if answered:
		box.add_child(make_label(knowledge.question, 17))
		box.add_child(make_label("✓ " + tr(knowledge.answers[knowledge.correct]), 16))
		box.add_child(make_label(knowledge.explanation, 15))
		return
	var examiner: NpcData = PassExam.examiner_of(knowledge)
	box.add_child(make_label(tr("Geh zu %s, %s. Dort beantwortest du die Frage und bekommst die Unterschrift.") % [
		_examiner_name(knowledge), tr(examiner.place_text)], 16))
	box.add_child(make_label("Ein blauer Zeiger führt dich hin.", 14))
	var page: HandbookPage = GameData.get_handbook_page_for(knowledge.id)
	if page != null:
		var read := Button.new()
		read.name = "Read"
		read.text = tr("Im Pfadibüchlein nachlesen: %s") % tr(page.title)
		read.flat = true
		read.alignment = HORIZONTAL_ALIGNMENT_LEFT
		read.pressed.connect(Events.handbook_requested.emit.bind(page.id))
		box.add_child(read)


func _examiner_name(knowledge: KnowledgeData) -> String:
	return tr(PassExam.examiner_of(knowledge).display_name)


# Zeiger zu dieser Figur setzen (leer = wieder weg).
func _guide_to(npc_id: String) -> void:
	var markers := get_tree().get_first_node_in_group(QuestMarkers.GROUP) as QuestMarkers
	if markers != null:
		markers.guide_to(npc_id)


# Fischbuch: gefangene Arten mit grösstem Fang; die übrigen als Schatten.
func _add_fish_book(list: VBoxContainer, progression: Progression) -> void:
	var all_fish: Array[FishData] = GameData.get_all_fish()
	list.add_child(HSeparator.new())
	list.add_child(make_label(tr("Fischbuch (%d von %d)") % [progression.get_stat("fish_species"), all_fish.size()], 20))
	var book := GridContainer.new()
	book.columns = BADGE_COLUMNS
	book.add_theme_constant_override("h_separation", 10)
	for fish: FishData in all_fish:
		var count: int = progression.get_stat("fish:" + fish.id)
		var view := VBoxContainer.new()
		view.name = "Fish_" + fish.id
		view.custom_minimum_size = Vector2(BADGE_SIZE + 32.0, 0)
		view.tooltip_text = fish.fact if count > 0 else "Diese Art hast du noch nicht gefangen."
		var picture: TextureRect = IconView.create(fish.item.icon, BADGE_SIZE)
		if count == 0:
			picture.modulate = MISSING_BADGE
		view.add_child(picture)
		var text: String = tr("%s\n%d ×, bis %d cm") % [tr(fish.item.display_name), count, progression.get_stat("fish_length:" + fish.id)] if count > 0 else "???"
		var label: Label = make_label(text, 13)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", EARNED_COLOR if count > 0 else MISSING_COLOR)
		view.add_child(label)
		book.add_child(view)
	list.add_child(book)


# Ein Abzeichen im Album: Bild mit Namen darunter, die Beschreibung erscheint beim Darüberfahren.
func _badge_view(badge: BadgeData, title: String, tooltip: String, earned: bool) -> VBoxContainer:
	var view := VBoxContainer.new()
	view.name = "Badge_" + badge.id
	view.custom_minimum_size = Vector2(BADGE_SIZE + 32.0, 0)
	view.tooltip_text = tooltip
	var picture: TextureRect = IconView.create(badge.icon, BADGE_SIZE)
	if badge.icon.get_width() > badge.icon.get_height() * 2:  # Streifen der Pfadistufe: ganze Breite, weniger hoch
		picture.custom_minimum_size = STRIP_SIZE
	if not earned:
		picture.modulate = Color(Color.BLACK, MISSING_BADGE.a) if badge.secret else MISSING_BADGE
	view.add_child(picture)
	var label: Label = make_label(title, 13)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", EARNED_COLOR if earned else MISSING_COLOR)
	view.add_child(label)
	return view


# Nächste Freischaltung einer Fähigkeit als Hinweis (Tooltip).
func _next_unlock(skill: SkillData, level: int) -> String:
	var unlocks: Dictionary[int, PackedStringArray] = GameData.unlocks_of(skill.id)
	var levels: Array[int] = unlocks.keys()
	levels.sort()
	for unlock_level: int in levels:
		if unlock_level > level:
			return tr("Stufe %d: %s") % [unlock_level, ", ".join(unlocks[unlock_level])]
	return skill.description


func _cell(text: String, color: Color, tooltip: String) -> Label:
	var label: Label = make_label(text, 15)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.add_theme_color_override("font_color", color)
	label.tooltip_text = tooltip
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	return label
