# Tastenhinweise für den Anfang: immer nur einer, unten links, und nur, bis man es einmal gemacht hat.
# Was man schon kennt, merkt sich dieser Computer (ClientProfile). Alle Tasten auf einmal zeigt F1 (hud.gd).
# Hinweise und Reihenfolge: data/balancing/key_hints.tres.
class_name KeyHints
extends PanelContainer

const CONFIG: KeyHintConfig = preload("res://data/balancing/key_hints.tres")

var player: Player
var _label: Label
var _known: Array[String] = []
var _current: KeyHintData = null
var _shown_seconds: float = 0.0
var _practiced: float = 0.0
var _pause: float = 0.0


func _ready() -> void:
	hide()
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	add_child(_label)


## Beginnt mit den Hinweisen, die man noch nicht kennt.
func start() -> void:
	_known = ClientProfile.get_known_hints()
	set_process(true)


func current_id() -> String:
	return _current.id if _current != null else ""


func _process(delta: float) -> void:
	visible = _current != null and not InputMode.is_touch
	if InputMode.is_touch:  # Tasten gibt es dort keine, und unten links liegt der Stick
		return
	if _current == null:
		_pause -= delta
		if _pause <= 0.0:
			_show_next()
		return
	_shown_seconds += delta
	for action: StringName in _current.actions:
		if Input.is_action_pressed(action):
			_practiced += delta
			if _practiced >= _current.practice_seconds:
				_finish()
			return
	if _current.max_seconds > 0.0 and _shown_seconds >= _current.max_seconds:
		_finish()


func _show_next() -> void:
	for hint: KeyHintData in CONFIG.hints:
		if not hint.id in _known and _fits(hint):
			_current = hint
			_shown_seconds = 0.0
			_practiced = 0.0
			_label.text = tr(hint.text) % _keys(hint)
			show()
			return


func _fits(hint: KeyHintData) -> bool:
	var state: PlayerState = Client.get_state()
	if state == null:
		return false
	if not hint.needs_quest.is_empty() and not hint.needs_quest in state.quest_log.get_active_ids():
		return false
	if hint.needs_items and state.inventory.get_slots().all(func(slot: Dictionary) -> bool: return slot.is_empty()):
		return false
	if not hint.needs_item.is_empty() and state.inventory.count(hint.needs_item) <= 0:
		return false
	return not hint.needs_water or player.is_swimming()


func _keys(hint: KeyHintData) -> String:
	var names: PackedStringArray = []
	for action: StringName in hint.actions:
		names.append(InputNames.first_key(action))
	return " ".join(names)


func _finish() -> void:
	_known.append(_current.id)
	ClientProfile.remember_hint(_current.id)
	_current = null
	_pause = CONFIG.pause_seconds
	hide()
