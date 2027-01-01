# HUD (Anzeige über dem Spiel): Hinweise, Meldungen, Quest-Anzeige und die Menüfenster.
#
# Das HUD zeigt nur an – es verändert nie selbst Spielzustände (siehe Technik-Kapitel 9.4).
# Aktionen in Fenstern (Quest annehmen, Herstellen …) gehen als Anfrage an den Server.
#
# Menüfenster: Es ist immer höchstens eines offen. Beim Öffnen/Schliessen wird
# Events.menu_toggled gesendet – Figur und Kamera pausieren dann ihre Steuerung.
class_name Hud
extends CanvasLayer

## Abstand der Meldungen zur Minikarte und, wenn sie ausgeblendet ist, zum unteren Rand (Bildpunkte).
const NOTIFICATION_GAP: float = 12.0
const NOTIFICATION_BOTTOM: float = 90.0
const TUTORIAL: TutorialConfig = preload("res://data/balancing/tutorial.tres")
## So weit unter dem oberen Rand steht die Karte mit Anfragen anderer Personen.
const ASK_TOP: float = 96.0
## Bildrate, Uhrzeit und Energie oben rechts: Abstand zum Rand und Höhe der Zeile mit der Bildrate.
const STATUS_TOP: float = 12.0
const FPS_ROW: float = 28.0
## Halbe Breite des Hinweises unten in der Mitte («Tafel lesen»). Mit Touch schmaler: Daneben liegt «Springen». Lange Texte machen ihn breiter.
const PROMPT_HALF: float = 220.0
const FEED_WIDTH_TOUCH: float = 290.0
## Hinweise für Neue mit Touch: unter dem Kompass.
const HINT_TOP_TOUCH: float = 60.0
const PROMPT_HALF_TOUCH: float = 130.0

## Die Spielerfigur (in scenes/main/main.tscn zugewiesen).
@export var player: Player
## Der Interactor der Spielerfigur (für den Hinweis «[E] …»).
@export var interactor: Interactor
## Wie lange eine Meldung (Infotafel) sichtbar bleibt.
@export_range(1.0, 30.0, 0.5, "suffix:s") var message_duration: float = 8.0

@onready var _prompt_label: Label = %PromptLabel
@onready var _message_panel: PanelContainer = %MessagePanel
@onready var _message_title: Label = %MessageTitle
@onready var _message_text: Label = %MessageText
@onready var _message_timer: Timer = %MessageTimer
@onready var _fps_label: Label = %FpsLabel
@onready var _controls_label: Label = $Root/ControlsLabel
@onready var _quest_tracker: QuestTracker = $Root/QuestTracker
@onready var _inventory_panel: InventoryPanel = %InventoryPanel
@onready var _dialog_panel: DialogPanel = %DialogPanel
@onready var _crafting_panel: CraftingPanel = %CraftingPanel
@onready var _build_menu_panel: BuildMenuPanel = %BuildMenuPanel
@onready var _journal_panel: JournalPanel = %JournalPanel
@onready var _pause_menu_panel: PauseMenuPanel = %PauseMenuPanel
@onready var _graphics_panel: GraphicsPanel = %GraphicsPanel
@onready var _profile_panel: ProfilePanel = %ProfilePanel
@onready var _shop_panel: ShopPanel = %ShopPanel

# Name der Taste für «Benutzen», z. B. «E». Wird aus der Eingabebelegung gelesen,
# damit der Hinweis auch nach einer Umbelegung stimmt.
var _interact_key_name: String = ""
# Das gerade offene Menüfenster oder null.
var _open_panel: MenuPanel = null
# Läuft ein Gespräch? Es endet erst, wenn alle Fenster zu sind (Dialog → Laden → zu).
var _is_talking: bool = false
var _knot_panel: KnotPanel
var _prank_panel: PrankPanel
var _lesson_panel: LessonPanel
var _handbook_panel: HandbookPanel
var _guide_panel: GuidePanel
var _fire_panel: FirePanel
var _map_panel: MapPanel
var _camp_panel: CampPanel
var _open_camp_panel: OpenCampPanel
var _guild_panel: GuildPanel
var _project_panel: ProjectPanel
var _group_panel: GroupPanel
var _look_panel: LookPanel
var _sound_panel: SoundPanel
var _songbook_panel: SongbookPanel
var _archery_panel: ArcheryPanel
var _song_panel: SongPanel
var _home_panel: HomePanel
var _book_panel: BookPanel
var _chest_panel: ChestPanel
var _trade_panel: TradePanel
var _stable_panel: StablePanel
var _controls_panel: ControlsPanel
var _settings_panel: SettingsPanel
var _album_panel: AlbumPanel
var _accessibility_panel: AccessibilityPanel
var _feedback_panel: FeedbackPanel
# Nur in der Testwelt, sonst null.
var _test_panel: TestPanel = null
var _chat_box: ChatBox
var _village_guide: VillageGuide
var _key_hints: KeyHints
var _status_display: StatusDisplay
var _minimap: Minimap
# Umsehen, ohne zu gehen (Taste V): Mauszeiger frei, Figur steht still.
var _is_free_look: bool = false


func _ready() -> void:
	_message_panel.hide()
	_prompt_label.hide()
	_update_key_names()
	Controls.changed.connect(_update_key_names)
	Events.message_requested.connect(_on_message_requested)
	Events.dialog_requested.connect(_on_dialog_requested)
	Events.crafting_requested.connect(_on_crafting_requested)
	_message_timer.timeout.connect(_message_panel.hide)
	_build_menu_panel.building_chosen.connect(_on_building_chosen)
	for panel: MenuPanel in [_inventory_panel, _dialog_panel, _crafting_panel, _build_menu_panel,
			_journal_panel, _pause_menu_panel, _graphics_panel, _profile_panel, _shop_panel]:
		panel.close_requested.connect(close_panel)
	_pause_menu_panel.profile_requested.connect(open_panel.bind(_profile_panel))
	_dialog_panel.shop_requested.connect(func(shop_id: String) -> void:
		_shop_panel.show_shop(shop_id)
		open_panel(_shop_panel))
	_add_status_display()
	_add_minigame_panels()
	_add_minimap()
	_chat_box = ChatBox.new()
	_chat_box.name = "ChatBox"
	_fps_label.get_parent().add_child(_chat_box)
	_add_ask_card()
	_add_key_hints()
	if TestWorld.is_active:
		_add_test_panel()
	Graphics.settings_changed.connect(_place_corner)
	Graphics.minimap_toggled.connect(_place_corner)
	InputMode.changed.connect(func() -> void:
		if InputMode.is_touch:  # Fenster, die schon da sind; neue bereitet InputMode vor
			TouchScroll.prepare_all(self)
			set_free_look(false)
			_controls_label.hide()
		_place_key_hints()
		_place_corner())
	InputMode.settings.changed.connect(_place_corner)
	_message_panel.get_parent().resized.connect(_place_corner)
	_place_corner()
	_quest_tracker.minimum_size_changed.connect(_place_chat)
	Events.menu_toggled.connect(func(_is_open: bool) -> void: _place_chat())
	Events.cutscene_toggled.connect(func(is_running: bool) -> void: visible = not is_running)


# Anfragen anderer Personen: oben in der Mitte, unter dem Kompass.
func _add_ask_card() -> void:
	var card := AskCard.new()
	card.name = "AskCard"
	card.add_theme_stylebox_override("panel", _message_panel.get_theme_stylebox("panel"))
	_message_panel.get_parent().add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.offset_top = ASK_TOP


## Die Anleitung öffnen (beim ersten Start, nach der Einleitung).
func open_guide() -> void:
	open_panel(_guide_panel)


# Testfenster (F10), siehe scripts/debug/test_world.gd.
func _add_test_panel() -> void:
	_test_panel = TestPanel.new()
	_test_panel.name = "TestPanel"
	_test_panel.player = player
	_profile_panel.get_parent().add_child(_test_panel)
	_test_panel.close_requested.connect(close_panel)
	_test_panel.toggle_requested.connect(_toggle_panel.bind(_test_panel))
	_pause_menu_panel.tests_requested.connect(open_panel.bind(_test_panel))
	_add_round_display()


# Fangtest (E-173): Anzeige während der Runde und das Fenster danach, siehe scripts/debug/chase_test/.
func _add_round_display() -> void:
	var display := RoundDisplay.new()
	display.name = "RoundDisplay"
	_message_panel.get_parent().add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var result := RoundPanel.new()
	result.name = "RoundPanel"
	_profile_panel.get_parent().add_child(result)
	display.round_over.connect(open_panel.bind(result))
	result.close_requested.connect(close_panel)
	result.again_requested.connect(func() -> void:
		ChaseRound.current.again()
		close_panel())
	# Zu, egal wie (Knopf, Esc, F10): Wer nicht «Nochmals» will, ist fertig.
	result.hidden.connect(func() -> void:
		if ChaseRound.current != null and ChaseRound.current.phase == ChaseRound.Phase.OVER:
			ChaseRound.stop_current())


## Testwelt, gleich nach dem Laden: die gewünschte Vorbereitung («--testwelt=gitarre»), sonst das Testfenster.
func open_tests() -> void:
	var setup: TestSetup = TestWorld.get_setup(TestWorld.first_setup_id)
	if setup != null:
		_test_panel.run(setup)
	else:
		open_panel(_test_panel)


## Ab jetzt Tastenhinweise für Neue zeigen (main.gd, sobald man spielen kann).
func start_key_hints() -> void:
	_key_hints.start()


# Bildrate (nur auf Wunsch, Fenster «Grafik»), Uhrzeit und Energie stehen oben rechts. Mit Touch liegt die Minikarte darüber,
# damit unten beide Daumen Platz haben (E-159).
func _place_corner() -> void:
	_place_minimap()
	# Die Karte lässt den Stick frei: rechts, mit vertauschten Seiten links.
	_map_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if _is_map_left() else Control.SIZE_SHRINK_END
	_prompt_label.offset_right = PROMPT_HALF_TOUCH if InputMode.is_touch else PROMPT_HALF
	_prompt_label.offset_left = -_prompt_label.offset_right
	var top: float = STATUS_TOP
	if InputMode.is_touch and Graphics.show_minimap:
		top += _minimap.offset_top + _minimap.size.y * _minimap.scale.y
	var side: float = _minimap.offset_right if InputMode.is_touch else -16.0
	_fps_label.visible = Graphics.show_fps
	_place_right(_fps_label, top, 120.0, side)
	_place_right(_status_display, top + FPS_ROW if Graphics.show_fps else top, 184.0, side)
	_place_notifications()
	_place_chat()


# Mit Touch stehen die letzten Chatzeilen unter den Aufgaben. Ist der Chat offen, liegt er über ihnen, und sie machen Platz.
func _place_chat() -> void:
	var free: Rect2 = TouchControls.safe_area(_quest_tracker.get_parent() as Control)
	_quest_tracker.offset_left = free.position.x + 16.0  # neben dem Kamera-Loch
	_quest_tracker.visible = not (InputMode.is_touch and _chat_box.is_open)
	_chat_box.place(_quest_tracker.offset_top + _quest_tracker.get_combined_minimum_size().y + 12.0)


# Setzt eine Anzeige an den rechten Rand, ohne ihre Höhe zu ändern.
func _place_right(display: Control, top: float, width: float, side: float) -> void:
	var height: float = display.offset_bottom - display.offset_top
	display.offset_top = top
	display.offset_bottom = top + height
	display.offset_right = side
	display.offset_left = side - width


# Hinweise unten links. F1 blendet stattdessen die Zeile mit allen Tasten ein.
func _add_key_hints() -> void:
	_controls_label.hide()
	_key_hints = KeyHints.new()
	_key_hints.name = "KeyHints"
	_key_hints.player = player
	_key_hints.add_theme_stylebox_override("panel", _prompt_label.get_theme_stylebox("normal"))
	_controls_label.get_parent().add_child(_key_hints)
	_place_key_hints()


# Mit Touch oben in der Mitte: Unten links liegt der Stick.
func _place_key_hints() -> void:
	if InputMode.is_touch:
		_key_hints.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
		_key_hints.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_key_hints.grow_vertical = Control.GROW_DIRECTION_END
		_key_hints.offset_top = HINT_TOP_TOUCH
		return
	_key_hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE)
	_key_hints.grow_horizontal = Control.GROW_DIRECTION_END
	_key_hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_key_hints.offset_left = 16.0
	_key_hints.offset_top = -46.0  # wächst nach oben, so hoch wie der Text
	_key_hints.offset_bottom = -46.0


## Das Chatfenster (für Tests).
func get_chat_box() -> ChatBox:
	return _chat_box


func _process(_delta: float) -> void:
	_update_prompt()
	_fps_label.text = tr("%d FPS") % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if _chat_box.is_open:
		if event.is_action_pressed("release_mouse") or event.is_action_pressed("ui_cancel"):
			_chat_box.close()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("chat_open") and (_open_panel == null or _open_panel.lets_walk) and not player.is_building():
		_chat_box.open()
	elif event.is_action_pressed("toggle_key_help"):
		_controls_label.visible = not _controls_label.visible
	elif event.is_action_pressed("toggle_inventory"):
		_toggle_panel(_inventory_panel)
	elif event.is_action_pressed("toggle_journal"):
		_toggle_panel(_journal_panel)
	elif event.is_action_pressed("toggle_profile"):
		_toggle_panel(_profile_panel)
	elif event.is_action_pressed("toggle_map"):
		_toggle_map()
	elif event.is_action_pressed("toggle_minimap"):
		Graphics.set_show_minimap(not Graphics.show_minimap)
	elif event.is_action_pressed("toggle_free_look") and (_is_free_look or (_open_panel == null and not player.is_building())):
		set_free_look(not _is_free_look)
	elif event.is_action_pressed("release_mouse") and _is_free_look:
		set_free_look(false)
	elif event.is_action_pressed("toggle_photo") and _open_panel == null and not player.is_building():
		set_free_look(false)
		Events.photo_mode_requested.emit()
	elif event.is_action_pressed("next_village"):
		_village_guide.toggle()
	elif event.is_action_pressed("toggle_guild"):
		_toggle_panel(_guild_panel)
	elif event.is_action_pressed("toggle_group"):
		_toggle_panel(_group_panel)
	elif event.is_action_pressed("toggle_build_menu") and _home_placer().is_active():
		_home_placer().stop()
		_open_build_menu()
	elif event.is_action_pressed("toggle_build_menu") and not player.is_building():
		if _open_panel in [_build_menu_panel, _home_panel]:
			close_panel()
		else:
			_open_build_menu()
	elif event.is_action_pressed("release_mouse") and _open_panel != null:
		close_panel()
	elif event.is_action_pressed("release_mouse") and not player.is_building():
		# Im Baumodus bricht Esc das Bauen ab (BuildPlacer) – sonst öffnet es das Pausenmenü.
		open_panel(_pause_menu_panel)
	else:
		return
	get_viewport().set_input_as_handled()


# Energie, Batzen, Uhrzeit oben rechts unter der FPS-Anzeige; Atemvorrat unten in der Mitte (nur beim Tauchen).
func _add_status_display() -> void:
	var status := StatusDisplay.new()
	_status_display = status
	status.z_index = -1  # bei grosser Schrift hinter den Fenstern
	status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	status.offset_left = -200.0
	status.offset_right = -16.0
	status.offset_top = 40.0
	status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps_label.get_parent().add_child(status)
	var breath := BreathDisplay.new()
	breath.name = "BreathDisplay"
	breath.player = player
	breath.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	breath.offset_left = -140.0
	breath.offset_right = 140.0
	breath.offset_top = -170.0
	breath.offset_bottom = -140.0
	_fps_label.get_parent().add_child(breath)
	var riding := RidingDisplay.new()
	riding.name = "RidingDisplay"
	riding.player = player
	riding.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	riding.offset_bottom = -20.0  # Breite und Höhe setzt die Anzeige selbst
	_fps_label.get_parent().add_child(riding)
	var boat := BoatDisplay.new()
	boat.name = "BoatDisplay"
	boat.player = player
	boat.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	boat.offset_left = -270.0
	boat.offset_right = 270.0
	boat.offset_top = -120.0
	boat.offset_bottom = -20.0
	boat.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_fps_label.get_parent().add_child(boat)
	var fishing := FishingDisplay.new()
	fishing.name = "FishingDisplay"
	fishing.fishing = player.fishing
	fishing.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	fishing.offset_left = -320.0
	fishing.offset_right = 320.0
	fishing.offset_top = -240.0
	fishing.offset_bottom = -110.0
	_fps_label.get_parent().add_child(fishing)
	var work := WorkDisplay.new()
	work.name = "WorkDisplay"
	work.work = player.work_game
	work.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	work.offset_left = -320.0
	work.offset_right = 320.0
	work.offset_top = -280.0
	work.offset_bottom = -148.0
	_fps_label.get_parent().add_child(work)


# Knotenfenster, Karte, Kompass, Aussehen und weitere Fenster. Im Code erzeugt, damit hud.tscn klein bleibt.
func _add_minigame_panels() -> void:
	var menus: Node = _profile_panel.get_parent()
	_knot_panel = KnotPanel.new()
	_knot_panel.name = "KnotPanel"
	menus.add_child(_knot_panel)
	_prank_panel = PrankPanel.new()
	_prank_panel.name = "PrankPanel"
	menus.add_child(_prank_panel)
	_lesson_panel = LessonPanel.new()
	_lesson_panel.name = "LessonPanel"
	menus.add_child(_lesson_panel)
	_handbook_panel = HandbookPanel.new()
	_handbook_panel.name = "HandbookPanel"
	menus.add_child(_handbook_panel)
	_guide_panel = GuidePanel.new()
	_guide_panel.name = "GuidePanel"
	menus.add_child(_guide_panel)
	_fire_panel = FirePanel.new()
	_fire_panel.name = "FirePanel"
	menus.add_child(_fire_panel)
	_map_panel = MapPanel.new()
	_map_panel.name = "MapPanel"
	_add_side_panel(_map_panel)
	_camp_panel = CampPanel.new()
	_camp_panel.name = "CampPanel"
	menus.add_child(_camp_panel)
	_open_camp_panel = OpenCampPanel.new()
	_open_camp_panel.name = "OpenCampPanel"
	menus.add_child(_open_camp_panel)
	_guild_panel = GuildPanel.new()
	_guild_panel.name = "GuildPanel"
	menus.add_child(_guild_panel)
	_project_panel = ProjectPanel.new()
	_project_panel.name = "ProjectPanel"
	menus.add_child(_project_panel)
	_group_panel = GroupPanel.new()
	_group_panel.name = "GroupPanel"
	menus.add_child(_group_panel)
	_look_panel = LookPanel.new()
	_look_panel.name = "LookPanel"
	menus.add_child(_look_panel)
	_sound_panel = SoundPanel.new()
	_sound_panel.name = "SoundPanel"
	menus.add_child(_sound_panel)
	_songbook_panel = SongbookPanel.new()
	_songbook_panel.name = "SongbookPanel"
	menus.add_child(_songbook_panel)
	_add_bottom_panels()
	_home_panel = HomePanel.new()
	_home_panel.name = "HomePanel"
	menus.add_child(_home_panel)
	_book_panel = BookPanel.new()
	_book_panel.name = "BookPanel"
	menus.add_child(_book_panel)
	_chest_panel = ChestPanel.new()
	_chest_panel.name = "ChestPanel"
	menus.add_child(_chest_panel)
	_trade_panel = TradePanel.new()
	_trade_panel.name = "TradePanel"
	menus.add_child(_trade_panel)
	_stable_panel = StablePanel.new()
	_stable_panel.name = "StablePanel"
	menus.add_child(_stable_panel)
	_controls_panel = ControlsPanel.new()
	_controls_panel.name = "ControlsPanel"
	menus.add_child(_controls_panel)
	_settings_panel = SettingsPanel.new()
	_settings_panel.name = "SettingsPanel"
	menus.add_child(_settings_panel)
	_album_panel = AlbumPanel.new()
	_album_panel.name = "AlbumPanel"
	menus.add_child(_album_panel)
	_accessibility_panel = AccessibilityPanel.new()
	_accessibility_panel.name = "AccessibilityPanel"
	menus.add_child(_accessibility_panel)
	_feedback_panel = FeedbackPanel.new()
	_feedback_panel.name = "FeedbackPanel"
	menus.add_child(_feedback_panel)
	_home_panel.element_chosen.connect(func(element: HomeElementData) -> void:
		close_panel()
		_home_placer().start_piece(element))
	_home_panel.demolish_chosen.connect(func() -> void:
		close_panel()
		_home_placer().start_demolish())
	_home_panel.move_chosen.connect(func(plot: HomePlot) -> void:
		close_panel()
		_home_placer().start_stake(plot.data(), plot))
	_home_panel.objects_chosen.connect(func() -> void:
		close_panel()
		open_panel(_build_menu_panel))
	Events.home_requested.connect(func(plot: Node3D) -> void:
		_home_panel.open_plot(plot as HomePlot)
		open_panel(_home_panel))
	Events.book_requested.connect(func(book_id: String) -> void:
		_book_panel.show_book(book_id)
		open_panel(_book_panel))
	Events.chest_requested.connect(open_panel.bind(_chest_panel))
	Client.trade_changed.connect(_on_trade_changed)
	_group_panel.gift_requested.connect(func(player_id: int, player_name: String) -> void:
		_trade_panel.open_gift(player_id, player_name)
		open_panel(_trade_panel))
	Events.stable_requested.connect(func(stable: Node3D) -> void:
		_stable_panel.open_stable(stable as HorseStable)
		open_panel(_stable_panel))
	Events.horse_care_requested.connect(func(horse_id: String) -> void:
		_stable_panel.open_horse(horse_id)
		open_panel(_stable_panel))
	Events.look_requested.connect(open_panel.bind(_look_panel))
	_connect_submenu(_pause_menu_panel, _pause_menu_panel.controls_requested, _controls_panel)
	_connect_submenu(_pause_menu_panel, _pause_menu_panel.settings_requested, _settings_panel)
	_connect_submenu(_settings_panel, _settings_panel.graphics_requested, _graphics_panel)
	_connect_submenu(_settings_panel, _settings_panel.sound_requested, _sound_panel)
	_connect_submenu(_settings_panel, _settings_panel.accessibility_requested, _accessibility_panel)
	_connect_submenu(_settings_panel, _settings_panel.songbook_requested, _songbook_panel)
	_pause_menu_panel.feedback_requested.connect(open_panel.bind(_feedback_panel))
	_pause_menu_panel.album_requested.connect(open_panel.bind(_album_panel))
	_pause_menu_panel.guide_requested.connect(open_panel.bind(_guide_panel))
	_pause_menu_panel.look_requested.connect(open_panel.bind(_look_panel))
	for panel: MenuPanel in [_knot_panel, _prank_panel, _lesson_panel, _handbook_panel, _guide_panel, _fire_panel, _map_panel, _camp_panel, _open_camp_panel, _guild_panel, _project_panel, _group_panel,
			_look_panel, _sound_panel, _song_panel, _archery_panel, _home_panel, _book_panel, _chest_panel, _trade_panel, _stable_panel, _controls_panel, _settings_panel, _album_panel, _accessibility_panel, _songbook_panel, _feedback_panel]:
		panel.close_requested.connect(close_panel)
	Events.songs_requested.connect(func() -> void:
		_song_panel.take_guitar(player)
		open_panel(_song_panel))
	Events.archery_requested.connect(func(archery_range: Node3D) -> void:
		open_panel(_archery_panel)
		_archery_panel.open_range(archery_range as ArcheryRange, player))
	Events.fire_requested.connect(func(fire: Node3D) -> void:
		_fire_panel.open_fire(fire as Campfire)
		open_panel(_fire_panel))
	Events.lessons_requested.connect(func(topic: String) -> void:
		_lesson_panel.open_topic(topic)
		open_panel(_lesson_panel))
	Events.handbook_requested.connect(func(page_id: String) -> void:
		_handbook_panel.open_page(page_id)
		open_panel(_handbook_panel))
	Events.prank_requested.connect(func(door: PrankDoor) -> void:
		_prank_panel.open_door(door)
		open_panel(_prank_panel))
	_prank_panel.started.connect(func(move: StringName, seconds: float) -> void: player.perform(move, null, seconds))
	Events.knots_requested.connect(func() -> void:
		_knot_panel.end_exam()
		open_panel(_knot_panel))
	Events.knot_exam_requested.connect(func(knot_id: String) -> void:
		_knot_panel.start_exam(knot_id)
		open_panel(_knot_panel))
	Events.camp_requested.connect(open_panel.bind(_camp_panel))
	Events.open_camps_requested.connect(func(host_id: String) -> void:
		_open_camp_panel.open_host(host_id)
		open_panel(_open_camp_panel))
	Events.project_requested.connect(func(project_site: Node3D) -> void:
		_project_panel.open_site(project_site as BuildProject)
		open_panel(_project_panel))
	Events.guild_requested.connect(func(page: String) -> void:
		_guild_panel.page = page
		open_panel(_guild_panel))
	var compass := CompassStrip.new()
	compass.name = "CompassStrip"
	compass.set_anchors_preset(Control.PRESET_CENTER_TOP)
	compass.offset_left = -210.0
	compass.offset_right = 210.0
	compass.offset_top = 12.0
	compass.offset_bottom = 66.0
	_fps_label.get_parent().add_child(compass)


# Fenster, das zu einem anderen gehört: «Zurück» führt eine Stufe hoch, Esc und «Schliessen» direkt ins Spiel.
func _connect_submenu(parent: MenuPanel, request: Signal, panel: MenuPanel) -> void:
	request.connect(open_panel.bind(panel))
	panel.show_back_button()
	panel.back_requested.connect(open_panel.bind(parent))


# Die Karte liegt rechts, damit man beim Gehen die Figur sieht.
func _add_side_panel(panel: MenuPanel) -> void:
	var side := MarginContainer.new()
	side.name = "SideMenus"
	side.set_anchors_preset(Control.PRESET_FULL_RECT)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("margin_right", 12)
	side.add_theme_constant_override("margin_left", 12)
	_profile_panel.get_parent().get_parent().add_child(side)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_child(panel)
	Events.map_toggled.connect(func(_is_open: bool) -> void: _place_notifications())
	Events.cutscene_toggled.connect(func(is_running: bool) -> void:
		if is_running and _open_panel == panel:
			close_panel())


# Bogen- und Liederfenster liegen unten in der Mitte, damit Scheibe und Figur frei bleiben.
func _add_bottom_panels() -> void:
	var bottom := MarginContainer.new()
	bottom.name = "BottomMenus"
	bottom.set_anchors_preset(Control.PRESET_FULL_RECT)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("margin_bottom", 24)
	_profile_panel.get_parent().get_parent().add_child(bottom)
	_archery_panel = ArcheryPanel.new()
	_archery_panel.name = "ArcheryPanel"
	_song_panel = SongPanel.new()
	_song_panel.name = "SongPanel"
	for panel: MenuPanel in [_archery_panel, _song_panel]:
		panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		panel.size_flags_vertical = Control.SIZE_SHRINK_END
		bottom.add_child(panel)


# Minikarte und der Wegweiser zum nächsten Dorf (Taste N).
func _add_minimap() -> void:
	_village_guide = VillageGuide.new()
	_village_guide.name = "VillageGuide"
	add_child(_village_guide)
	var waypoints := WaypointLayer.new()
	waypoints.name = "Waypoints"
	var figure_texts := FigureTextLayer.new()
	figure_texts.name = "FigureTexts"
	for layer: Control in [waypoints, figure_texts]:
		_fps_label.get_parent().add_child(layer)
		_fps_label.get_parent().move_child(layer, 0)  # hinter allen Anzeigen und Fenstern
	var minimap := Minimap.new()
	_minimap = minimap
	minimap.name = "Minimap"
	_fps_label.get_parent().add_child(minimap)
	minimap.map_requested.connect(_toggle_map)


# Am PC unten rechts, mit Touch kleiner oben rechts: Unten liegen dort die Knöpfe (TouchControls).
func _place_minimap() -> void:
	var root: Control = _minimap.get_parent()
	if InputMode.is_touch:
		var touch: TouchConfig = TouchControls.CONFIG
		var free: Rect2 = TouchControls.safe_area(root)
		_minimap.set_compact(touch.minimap_scale)
		_minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
		_minimap.position += Vector2(free.end.x - root.size.x - touch.corner_margin, free.position.y + touch.corner_margin)
		return
	_minimap.set_compact(1.0)
	_minimap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 14)
	# Über der Tastenzeile, damit sich die Texte in schmalen Fenstern nicht überdecken.
	_minimap.position.y -= _controls_label.size.y


func _is_map_left() -> bool:
	return InputMode.is_touch and InputMode.settings.is_swapped


# Kurze Meldungen und Tipps stehen immer über der Minikarte, mit Touch über den Knöpfen.
func _place_notifications() -> void:
	var feed: Control = _fps_label.get_parent().get_node("NotificationFeed")
	var is_map_open: bool = _open_panel == _map_panel
	if InputMode.is_touch and not is_map_open:
		var touch: TouchConfig = TouchControls.CONFIG
		feed.offset_bottom = -touch.margin - TouchControls.scaled(touch.jump_size + touch.extra_size) - touch.gap * 2.0
		feed.offset_right = _status_display.offset_right - _status_display.size.x - NOTIFICATION_GAP
		feed.offset_left = feed.offset_right - FEED_WIDTH_TOUCH  # schmal, damit die Bildmitte frei bleibt
		return
	feed.offset_bottom = _minimap.offset_top - NOTIFICATION_GAP if Graphics.show_minimap and not is_map_open else -NOTIFICATION_BOTTOM
	var aside: float = _map_panel.size.x + NOTIFICATION_GAP if is_map_open and not _is_map_left() else 0.0
	feed.offset_right = -16.0 - aside
	feed.offset_left = feed.offset_right - 400.0


# Zeile mit allen Tasten (F1) und die Taste für «Benutzen» – auch nach einer Umbelegung richtig.
func _update_key_names() -> void:
	_interact_key_name = InputNames.key_of("interact")
	var keys: Array[String] = []
	for action: StringName in [&"sprint", &"jump", &"interact", &"dive", &"toggle_inventory", &"toggle_journal", &"toggle_map",
			&"next_village", &"toggle_free_look", &"toggle_minimap", &"toggle_build_menu", &"release_mouse", &"toggle_key_help"]:
		keys.append(InputNames.key_of(action))
	_controls_label.text = tr("%s gehen · %s rennen · %s springen · %s benutzen · %s abtauchen · %s Rucksack · %s Tagebuch · %s Karte · %s nächstes Dorf · %s umsehen · %s Minikarte · %s Bauen · %s Menü · %s ausblenden") \
		% ([InputNames.walk_keys()] + keys)


## Ist gerade eine Meldung sichtbar? (wird auch vom automatischen Test benutzt)
func is_message_visible() -> bool:
	return _message_panel.visible


## Das offene Menüfenster oder null (für Tests).
func get_open_panel() -> MenuPanel:
	return _open_panel


## Umsehen, ohne zu gehen: Der Mauszeiger ist frei, rechte Maustaste halten dreht die Kamera.
func set_free_look(is_active: bool) -> void:
	if _is_free_look == is_active:
		return
	_is_free_look = is_active
	Events.free_look_changed.emit(is_active)


func open_panel(panel: MenuPanel) -> void:
	set_free_look(false)
	if _open_panel != null and _open_panel != panel:
		_open_panel.hide()
		if _open_panel.lets_walk != panel.lets_walk:
			_tell_open(_open_panel, false)
	_open_panel = panel
	panel.refresh()
	panel.show()
	_tell_open(panel, true)


# Ein Tausch geht bei beiden von selbst auf und wieder zu.
func _on_trade_changed() -> void:
	var is_trading: bool = not Client.get_trade().is_empty()
	if is_trading and _open_panel != _trade_panel:
		_trade_panel.open_trade()
		open_panel(_trade_panel)
	elif is_trading:
		_trade_panel.open_trade()
		_trade_panel.refresh()
	elif _open_panel == _trade_panel:
		close_panel()


func close_panel() -> void:
	if _open_panel == null:
		return
	var closed: MenuPanel = _open_panel
	_open_panel.hide()
	_open_panel = null
	if _is_talking:
		_is_talking = false
		Client.end_talk()
		Voices.end_dialog()
	_tell_open(closed, false)


# Die Karte hält die Figur nicht an, alle anderen Fenster schon.
func _tell_open(panel: MenuPanel, is_open: bool) -> void:
	if panel.lets_walk:
		Events.map_toggled.emit(is_open)
	else:
		Events.menu_toggled.emit(is_open)


func _toggle_panel(panel: MenuPanel) -> void:
	if _open_panel == panel:
		close_panel()
	else:
		open_panel(panel)


# Die Karte liegt am Anfang noch im Estrich (TutorialConfig.map_quest).
func _toggle_map() -> void:
	var state: PlayerState = Client.get_state()
	if state != null and not TUTORIAL.has_map(state.quest_log):
		Events.system_message.emit(tr(TUTORIAL.no_map_message))
		return
	_toggle_panel(_map_panel)


func _update_prompt() -> void:
	if _is_free_look:
		_prompt_label.visible = true
		_prompt_label.text = tr("Umsehen  ·  rechte Maustaste halten: Kamera drehen  ·  [%s]  weitergehen") % InputNames.first_key("toggle_free_look")
		return
	if player != null and player.is_building():
		_prompt_label.visible = true
		if _home_placer().is_active():
			_prompt_label.text = _home_placer().prompt()
			return
		if InputMode.is_touch:  # was zu tun ist, steht auf den Knöpfen
			var placer := player.get_node("BuildPlacer") as BuildPlacer
			_prompt_label.text = tr(placer.get_building().display_name if placer.problem().is_empty() else placer.problem())
			return
		_prompt_label.text = tr("Klick: bauen  ·  %s: drehen  ·  Rechtsklick/Esc: abbrechen") % InputNames.first_key("build_rotate")
		var hint: String = (player.get_node("BuildPlacer") as BuildPlacer).problem()
		if not hint.is_empty():  # warum es hier nicht geht
			_prompt_label.text = "%s\n%s" % [tr(hint), _prompt_label.text]
		return
	var target: Interactable = interactor.current_target if interactor != null else null
	_prompt_label.visible = target != null and _open_panel == null
	if target != null and InputMode.is_touch:
		_prompt_label.text = target.prompt_text  # Der Knopf «Benutzen» liegt unter dem Daumen, eine Taste gibt es nicht.
	elif target != null:
		_prompt_label.text = tr("[%s]  %s") % [_interact_key_name, target.prompt_text]
		if target.get_parent() is WaitingHorse:
			_prompt_label.text += tr("   ·   [%s]  Pflegen und satteln") % InputNames.first_key("call_horse")
		if player != null and player.get_dismantle_target() != null:
			_prompt_label.text += tr("   ·   [%s]  Abbauen") % InputNames.first_key("dismantle")


func _on_message_requested(title: String, text: String) -> void:
	_message_title.text = title
	_message_text.text = InputNames.fill(tr(text))
	_message_panel.show()
	_message_timer.start(message_duration)
	Voices.tell(title, text)


func _on_dialog_requested(talk: TalkResult) -> void:
	_is_talking = true
	if message_duration - _message_timer.time_left > 0.5:  # ein älterer Hinweis soll nicht hinter dem Gespräch hängen
		_message_panel.hide()
	_dialog_panel.show_talk(talk)
	open_panel(_dialog_panel)
	Voices.say(talk.npc_id, talk.npc_name, talk.text)


func _on_crafting_requested(station_id: String, station_name: String, source: Node) -> void:
	_crafting_panel.show_station(station_id, station_name, source)
	open_panel(_crafting_panel)


func _home_placer() -> HomePlacer:
	return player.get_node("HomePlacer") as HomePlacer


# Auf dem eigenen Grundstück öffnet die Bautaste das Heim-Fenster, sonst das Baumenü.
func _open_build_menu() -> void:
	var plot: HomePlot = HomePlot.at(get_tree(), player.global_position, 6.0)
	if plot != null and HomeService.may_build(plot, Client.get_state().account_id):
		Events.home_requested.emit(plot)
	else:
		open_panel(_build_menu_panel)


func _on_building_chosen(building: BuildingData) -> void:
	close_panel()
	if building is HomePlotData:
		_home_placer().start_stake(building as HomePlotData)
		return
	(player.get_node("BuildPlacer") as BuildPlacer).start(building)

