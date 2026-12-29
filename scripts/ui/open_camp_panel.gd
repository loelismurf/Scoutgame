# Fenster der offenen Lager eines Gastgebers (E-146), z. B. an der Lagertafel der Fuchsenrüti: Lager ansehen, mitmachen,
# und im Lager sehen, was noch kommt. Alles geht als Anfrage an den Server (Client.camp); das Fenster zeigt nur den Zustand.
class_name OpenCampPanel
extends MenuPanel

const GOOD: Color = Color(0.25, 0.5, 0.2)

var _host: CampHostData = null
var _wants_to_quit: bool = false


func _ready() -> void:
	panel_width = 760.0
	super._ready()
	Client.needs_changed.connect(_refresh_if_visible)
	Client.quests_changed.connect(_refresh_if_visible)


func open_host(host_id: String) -> void:
	_host = GameData.get_camp_host(host_id)
	_wants_to_quit = false
	refresh()


func _refresh_if_visible() -> void:
	if visible:
		refresh()


func refresh() -> void:
	clear_content()
	var state: PlayerState = Client.get_state()
	if state == null or _host == null:
		return
	set_title(tr("Offene Lager – %s") % tr(_host.display_name))
	if state.camp.host() == _host:
		_show_running(state)
		return
	add_content(make_label(_host.welcome, 17))
	var problem: String = CampService.join_problem(state, _host, Client.get_department() != null)
	if not problem.is_empty():
		add_content(HSeparator.new())
		add_content(make_label(problem, 16))
	for template: CampTemplate in GameData.get_open_camps(_host.id):
		add_content(HSeparator.new())
		add_content(_camp_row(state, template, problem.is_empty()))


func _camp_row(state: PlayerState, template: CampTemplate, can_join: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(make_label("%s – «%s»" % [tr(template.title), tr(template.motto)], 19))
	for block: Dictionary in template.suggested_program:
		info.add_child(make_label(CampPanel.block_line("·", template, block), 15))
	if state.progression.get_stat("camp:" + template.id) > 0:
		var done := make_label("✓ Da warst du schon dabei. Nochmals geht immer.", 14)
		done.add_theme_color_override("font_color", GOOD)
		info.add_child(done)
	var join := Button.new()
	join.name = "Join"
	join.text = "Mitmachen"
	join.disabled = not can_join
	join.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	join.pressed.connect(func() -> void:
		Client.camp("join", [template.id])
		close_requested.emit())
	row.add_child(join)
	return row


func _show_running(state: PlayerState) -> void:
	var template: CampTemplate = state.camp.template()
	add_content(make_label("%s – «%s»" % [tr(template.title), tr(template.motto)], 19))
	add_content(make_label("Du bist dabei! Der Lagerplatz liegt gleich westlich vom Dorf. Die Programmpunkte stehen im Tagebuch (J).", 16))
	for line: String in CampPanel.progress_lines(state):
		add_content(make_label(line, 16))
	add_content(HSeparator.new())
	if _wants_to_quit:
		add_content(make_label("Wirklich gehen? Das Lager ist dann für dich vorbei. Verlieren tust du nichts, und mitmachen darfst du jederzeit wieder.", 15))
	var quit := Button.new()
	quit.name = "Quit"
	quit.text = "Ja, nach Hause gehen" if _wants_to_quit else "Lager vorzeitig verlassen"
	quit.pressed.connect(_on_quit_pressed)
	add_content(quit)


func _on_quit_pressed() -> void:
	if not _wants_to_quit:
		_wants_to_quit = true
		refresh()
		return
	Client.camp("quit", [])
	close_requested.emit()
