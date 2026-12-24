# Pfadi-Pass (Taste P): Pfadi-Rang mit Titel, Batzen, die zehn Fähigkeiten und das Abzeichen-Album.
# Liest nur den eigenen Zustand (Client.get_state().progression) – ändert nichts.
class_name ProfilePanel
extends MenuPanel

const EARNED_COLOR: Color = Color(0.18, 0.13, 0.08)
const MISSING_COLOR: Color = Color(0.45, 0.42, 0.36)
## Noch nicht verdiente Abzeichen: nur als blasser Schatten zu sehen.
const MISSING_BADGE: Color = Color(0.25, 0.2, 0.14, 0.28)
const SKILL_ICON_SIZE: float = 34.0
const BADGE_SIZE: float = 76.0
const BADGE_COLUMNS: int = 5
## Höhe des Bereichs, der bei vielen Abzeichen scrollt.
const LIST_HEIGHT: float = 430.0


func _ready() -> void:
	panel_width = 640.0
	super()
	set_title("Pfadi-Pass")
	Client.progression_changed.connect(func() -> void:
		if visible:
			refresh())


func refresh() -> void:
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
	add_content(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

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

	var all_badges: Array[BadgeData] = GameData.get_all_badges()
	list.add_child(HSeparator.new())
	list.add_child(make_label(tr("Abzeichen (%d von %d)") % [progression.badges.size(), all_badges.size()], 20))
	var album := GridContainer.new()
	album.columns = BADGE_COLUMNS
	album.add_theme_constant_override("h_separation", 10)
	album.add_theme_constant_override("v_separation", 10)
	for badge: BadgeData in all_badges:
		var earned: bool = progression.has_badge(badge.id)
		if badge.secret and not earned:
			album.add_child(_badge_view(badge, "???", "Ein geheimes Abzeichen.", false))
		else:
			album.add_child(_badge_view(badge, badge.display_name, badge.description, earned))
	list.add_child(album)
	_add_fish_book(list, progression)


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
	for index: int in skill.unlock_levels.size():
		if skill.unlock_levels[index] > level and index < skill.unlock_texts.size():
			return tr("Stufe %d: %s") % [skill.unlock_levels[index], skill.unlock_texts[index]]
	return skill.description


func _cell(text: String, color: Color, tooltip: String) -> Label:
	var label: Label = make_label(text, 15)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.add_theme_color_override("font_color", color)
	label.tooltip_text = tooltip
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	return label
