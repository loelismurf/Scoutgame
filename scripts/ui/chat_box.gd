# Chatfenster unten links: die letzten Nachrichten, Eingabe (Enter), Kanalwahl, Schnellchat und Emotes.
# Nachrichten in der Umgebung erscheinen zusätzlich als Sprechblase über der Figur.
# Alles geht als Anfrage an den Server (Client.chat) – gefiltert und verteilt wird dort.
# Zeilen mit «/» am Anfang sind Befehle (ChatCommands), sie gehen auch vor dem Einstieg und mit «nur Schnellchat».
# Mit Touch stehen die letzten Zeilen oben links, und das Eingabefeld liegt zuoberst: Unten sind der Stick und die Bildschirmtastatur.
# Eigene Einstellungen (Kanäle ausblenden, «nur Schnellchat») liegen in user://settings.cfg, Abschnitt [chat].
class_name ChatBox
extends VBoxContainer

const VISIBLE_LINES: int = 8
const LINE_SECONDS: float = 25.0
const BUBBLE_SECONDS: float = 6.0
const EMOTE_ICON_SIZE: int = 40
const SETTINGS_PATH: String = "user://settings.cfg"
const CHANNEL_NAMES: Dictionary = {"local": "Umgebung", "group": "Gruppe", "department": "Abteilung", "subgroup": "Kleingruppe", "system": "Info"}
const CHANNEL_COLORS: Dictionary = {
	"local": Color(1, 1, 1), "group": Color(0.7, 1.0, 0.65), "department": Color(1.0, 0.85, 0.45),
	"subgroup": Color(0.6, 0.9, 1.0),
}

## Offen = Eingabe sichtbar, Steuerung der Figur pausiert. Öffnen/Schliessen (Enter/Esc) steuert das HUD.
var is_open: bool = false
var channel: String = "local"
var hidden_channels: Array[String] = []
var quick_only: bool = false

var _lines: VBoxContainer
var _input_row: HBoxContainer
var _channel_button: Button
var _input: LineEdit
var _quick_box: HFlowContainer
var _settings_menu: MenuButton
var _close_button: Button
# Label → Zeitpunkt (s), zu dem es eingeblendet wurde; dazu Absender/Text für Wiederholungen
var _line_info: Dictionary = {}
var _clock: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_load_settings()
	_lines = VBoxContainer.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.alignment = BoxContainer.ALIGNMENT_END
	_lines.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_lines)
	_build_quick_box()
	_build_input_row()
	place(0.0)
	_set_open(false)
	Client.chat_received.connect(_on_chat_received)


## Platz auf dem Bildschirm. top: So weit unten beginnen mit Touch die Zeilen, solange der Chat zu ist (unter den Aufgaben).
func place(top: float) -> void:
	var is_touch: bool = InputMode.is_touch
	var config: TouchConfig = InputMode.TOUCH_CONFIG
	set_anchors_preset(Control.PRESET_TOP_LEFT if is_touch else Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_END if is_touch else Control.GROW_DIRECTION_BEGIN
	alignment = BoxContainer.ALIGNMENT_BEGIN if is_touch else BoxContainer.ALIGNMENT_END
	_close_button.visible = is_touch
	z_index = -1 if is_touch and not is_open else 0  # hinter den Fenstern
	move_child(_input_row, 0 if is_touch else -1)
	move_child(_lines, -1 if is_touch else 0)
	if not is_touch:
		offset_left = 16.0
		offset_right = 560.0
		offset_top = -330.0
		offset_bottom = -48.0
		return
	var free: Rect2 = TouchControls.safe_area(get_parent() as Control)
	offset_left = free.position.x + 16.0
	offset_top = free.position.y + 12.0 if is_open else top
	offset_right = free.end.x - 16.0 if is_open else offset_left + 420.0
	offset_bottom = maxf(free.size.y * config.above_keyboard, offset_top) if is_open else offset_top
	size.y = 0.0 if not is_open else size.y  # schrumpft auf die sichtbaren Zeilen


func open() -> void:
	_set_open(true)


func close() -> void:
	_set_open(false)


func _set_open(open_now: bool) -> void:
	if open_now == is_open and _input_row.visible == open_now:
		return
	is_open = open_now
	_input_row.visible = open_now
	_quick_box.visible = open_now and not _can_write()
	_input.placeholder_text = tr("Nachricht … (Enter senden, /hilfe zeigt Befehle)") if _can_write() \
		else tr("Nur Schnellchat und Befehle (/hilfe)") if quick_only else tr("Freier Chat erst nach dem Einstieg (/hilfe zeigt Befehle)")
	Events.menu_toggled.emit(open_now)
	if open_now:
		if _can_write() or not InputMode.is_touch:  # sonst verdeckt die Bildschirmtastatur den Schnellchat
			_input.grab_focus.call_deferred()
		_refresh_visibility()
	else:
		_input.release_focus()
		_input.clear()
	_refresh_visibility()


func _process(delta: float) -> void:
	_clock += delta
	_refresh_visibility()


# Zeilen blenden nach einer Weile aus – ausser das Chatfenster ist offen.
func _refresh_visibility() -> void:
	var first_shown: int = _lines.get_child_count() - InputMode.TOUCH_CONFIG.chat_lines if InputMode.is_touch and not is_open else 0
	for label: Label in _lines.get_children():
		label.visible = label.get_index() >= first_shown
		var age: float = _clock - float(_line_info.get(label, {}).get("time", 0.0))
		label.modulate.a = 1.0 if is_open else clampf((LINE_SECONDS - age) / 3.0, 0.0, 1.0)


func _build_input_row() -> void:
	_input_row = HBoxContainer.new()
	_channel_button = Button.new()
	_channel_button.tooltip_text = tr("Kanal wechseln")
	_channel_button.pressed.connect(_next_channel)
	_input_row.add_child(_channel_button)
	_input = LineEdit.new()
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.max_length = GameData.chat.max_length
	_input.text_submitted.connect(_on_submitted)
	_input_row.add_child(_input)
	var quick := Button.new()
	quick.text = tr("Schnellchat")
	quick.pressed.connect(func() -> void: _quick_box.visible = not _quick_box.visible)
	_input_row.add_child(quick)
	_settings_menu = MenuButton.new()
	_settings_menu.text = "⚙"
	_settings_menu.tooltip_text = tr("Kanäle und Schnellchat-Modus")
	_settings_menu.flat = false
	_settings_menu.about_to_popup.connect(_fill_settings_menu)
	_settings_menu.get_popup().id_pressed.connect(_on_setting_pressed)
	_input_row.add_child(_settings_menu)
	_close_button = Button.new()  # am PC schliesst Esc
	_close_button.text = "Schliessen"
	_close_button.pressed.connect(close)
	_input_row.add_child(_close_button)
	add_child(_input_row)
	_update_channel_button()


func _build_quick_box() -> void:
	_quick_box = HFlowContainer.new()
	for index: int in GameData.chat.quick_phrases.size():
		var button := Button.new()
		button.text = tr(GameData.chat.quick_phrases[index])
		button.pressed.connect(func() -> void:
			Client.chat("quick", channel, index)
			close())
		_quick_box.add_child(button)
	for emote_id: String in GameData.chat.emotes:
		var button := Button.new()
		var meaning: String = tr(GameData.chat.emotes[emote_id])
		if GameData.chat.emote_icons.has(emote_id):
			button.theme_type_variation = &"PictureButton"  # heller Knopf für Bilder (game_theme.tres)
			button.icon = GameData.chat.emote_icons[emote_id]
			button.add_theme_constant_override("icon_max_width", EMOTE_ICON_SIZE)
			button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			button.tooltip_text = meaning
		else:
			button.text = "* %s *" % meaning
		button.pressed.connect(func() -> void:
			Client.chat("emote", "", emote_id)
			close())
		_quick_box.add_child(button)
	add_child(_quick_box)


func _on_submitted(text: String) -> void:
	if text.strip_edges().is_empty():
		close()
		return
	if ChatCommands.is_command(text):
		for line: String in ChatCommands.run(text):
			show_info(line)
	elif _can_write():
		Client.chat("text", channel, text)
	else:
		show_info(tr("Im Moment gehen nur der Schnellchat und Befehle."))
	close()


func _next_channel() -> void:
	var channels: Array[String] = ChatService.CHANNELS
	channel = channels[(channels.find(channel) + 1) % channels.size()]
	_update_channel_button()
	_input.grab_focus()


func _update_channel_button() -> void:
	_channel_button.text = "%s ▸" % tr(CHANNEL_NAMES[channel])


func _fill_settings_menu() -> void:
	var popup: PopupMenu = _settings_menu.get_popup()
	popup.clear()
	var index: int = 0
	for channel_id: String in ChatService.CHANNELS:
		popup.add_check_item(tr("%s anzeigen") % tr(CHANNEL_NAMES[channel_id]), index)
		popup.set_item_checked(index, not channel_id in hidden_channels)
		index += 1
	popup.add_separator()
	popup.add_check_item(tr("Nur Schnellchat"), 10)
	popup.set_item_checked(popup.get_item_index(10), quick_only)


func _on_setting_pressed(id: int) -> void:
	if id == 10:
		quick_only = not quick_only
	else:
		var channel_id: String = ChatService.CHANNELS[id]
		if channel_id in hidden_channels:
			hidden_channels.erase(channel_id)
		else:
			hidden_channels.append(channel_id)
	_save_settings()
	_set_open(true)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	hidden_channels.assign(config.get_value("chat", "hidden_channels", []))
	quick_only = bool(config.get_value("chat", "quick_only", false))


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)  # andere Abschnitte (Grafik) behalten
	config.set_value("chat", "hidden_channels", hidden_channels)
	config.set_value("chat", "quick_only", quick_only)
	config.save(SETTINGS_PATH)


# --- Nachrichten anzeigen ---------------------------------------------------------------------

## Zeile vom Spiel selbst, nur für diese Person.
func show_info(text: String) -> void:
	_on_chat_received({"channel": ChatService.KIND_SYSTEM, "kind": ChatService.KIND_SYSTEM, "text": text})


## Text, wie er im Chat steht (übersetzt Schnellchat und Emotes).
static func describe(entry: Dictionary) -> String:
	var name: String = String(entry.get("name", "?"))
	match String(entry.get("kind", "")):
		ChatService.KIND_EMOTE:
			return "%s %s." % [name, TranslationServer.translate(String(GameData.chat.emotes.get(entry["text"], "")))]
		ChatService.KIND_QUICK:
			return "%s: %s" % [name, TranslationServer.translate(String(entry["text"]))]
		ChatService.KIND_SYSTEM:
			return String(entry["text"])
	return "%s: %s" % [name, String(entry.get("text", ""))]


func _on_chat_received(entry: Dictionary) -> void:
	var channel_id: String = String(entry.get("channel", "local"))
	if channel_id in hidden_channels:
		return
	var text: String = describe(entry)
	var repeat: int = int(entry.get("repeat", 1))
	if repeat > 1:
		for label: Label in _lines.get_children():
			var info: Dictionary = _line_info.get(label, {})
			if info.get("from") == entry.get("from") and info.get("text") == text:
				label.text = "[%s] %s (×%d)" % [tr(CHANNEL_NAMES[channel_id]), text, repeat]
				info["time"] = _clock
				return
	var label := Label.new()
	label.text = "[%s] %s" % [tr(CHANNEL_NAMES[channel_id]), text]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", CHANNEL_COLORS.get(channel_id, Color.WHITE))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.add_child(label)
	_line_info[label] = {"time": _clock, "from": entry.get("from"), "text": text}
	while _lines.get_child_count() > VISIBLE_LINES:
		var oldest: Node = _lines.get_child(0)
		_line_info.erase(oldest)
		_lines.remove_child(oldest)
		oldest.queue_free()
	if channel_id == "local":
		_show_bubble(entry)


## Letzte Zeilen als Text (für Tests).
func get_lines() -> PackedStringArray:
	var result: PackedStringArray = []
	for label: Label in _lines.get_children():
		result.append(label.text)
	return result


func _show_bubble(entry: Dictionary) -> void:
	var figure: Node3D = _figure_of(int(entry.get("from", -1)))
	if figure == null:
		return
	var text: String = describe(entry)
	var words: String = text.substr(text.find(": ") + 2)
	if String(entry.get("kind")) == ChatService.KIND_EMOTE:
		_show_emote(figure, String(entry["text"]))
		words = "* %s *" % TranslationServer.translate(String(GameData.chat.emotes.get(entry["text"], "")))
	var above: FigureText = FigureText.of(figure)
	if above != null:
		above.say(words, BUBBLE_SECONDS)


func _show_emote(figure: Node3D, emote_id: String) -> void:
	var move: StringName = GameData.chat.emote_moves.get(emote_id, &"")
	if move.is_empty():
		return
	if figure is Player:
		(figure as Player).show_move(move)
	elif figure is RemotePlayer:
		(figure as RemotePlayer).show_move(move)


func _figure_of(player_id: int) -> Node3D:
	if player_id == Client.my_id():
		return get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Node3D
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	return sync.get_avatar(player_id) if sync != null else null


func _can_write() -> bool:
	return not quick_only and _free_chat_allowed()


func _free_chat_allowed() -> bool:
	var state: PlayerState = Client.get_state()
	return state == null or Server.chat.can_free_chat(state)

