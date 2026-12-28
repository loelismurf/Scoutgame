# Welches Geräusch zu welchem Ereignis gehört, soweit es nicht an einem Ort in der Welt klingt:
# Fenster und Knöpfe, Antworten des Servers, neue Aufgaben, Abzeichen und Kapitel. Kind des Autoloads Sounds.
class_name SoundReactions
extends Node

## Anfrage an den Server (Client.request_finished) → Geräusch, wenn sie geklappt hat.
const ON_SUCCESS: Dictionary[StringName, StringName] = {
	&"craft": &"craft_done", &"buy": &"coins", &"sell": &"coins", &"buy_garment": &"coins", &"eat": &"eat", &"door": &"door", &"knot": &"craft_done",
}
## Bei diesen Anfragen hört man auch, wenn es nicht geht.
const ON_REFUSED: Array[StringName] = [&"craft", &"buy", &"sell", &"buy_garment", &"eat", &"build"]

var _active_quests: Array[String] = []
var _badge_count: int = 0
var _chapter: int = 0
## Erst nach dem ersten Stand des Spielers melden, sonst klingt beim Laden alles auf einmal.
var _knows_state: bool = false


func _ready() -> void:
	Client.request_finished.connect(_on_request_finished)
	Client.quest_completed.connect(func(_quest: QuestData) -> void: Sounds.play(&"quest_done"))
	Client.discovered.connect(func(discovery: DiscoveryData) -> void: Sounds.play(discovery.sound))
	Client.quests_changed.connect(_on_progress)
	Client.progression_changed.connect(_on_progress)
	Events.menu_toggled.connect(func(is_open: bool) -> void: Sounds.play(&"ui_open" if is_open else &"ui_close"))
	Events.map_toggled.connect(func(is_open: bool) -> void: Sounds.play(&"ui_open" if is_open else &"ui_close"))
	Events.system_message.connect(func(_text: String) -> void: Sounds.play(&"notice"))


# Knöpfe: Ein Klick auf irgendeinen Knopf klingt, ohne dass jedes Fenster etwas dafür tun muss.
func _input(event: InputEvent) -> void:
	var target: Control = null
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		target = get_viewport().gui_get_hovered_control()
	elif event.is_action_pressed("ui_accept"):
		target = get_viewport().gui_get_focus_owner()
	if target is BaseButton and target.is_visible_in_tree():
		Sounds.play(&"ui_refused" if (target as BaseButton).disabled else &"ui_click")


func _on_request_finished(action: StringName, ok: bool, _target: Variant) -> void:
	if ok and ON_SUCCESS.has(action):
		Sounds.play(ON_SUCCESS[action])
	elif not ok and action in ON_REFUSED:
		Sounds.play(&"ui_refused")


func _on_progress() -> void:
	var state: PlayerState = Client.get_state()
	if state == null:
		_knows_state = false
		return
	var active: Array[String] = state.quest_log.get_active_ids()
	var badges: int = state.progression.badges.size()
	var chapter: int = state.progression.get_stat("story_chapter")
	if _knows_state:
		if chapter > _chapter:
			Sounds.play(&"chapter")
		elif badges > _badge_count:
			Sounds.play(&"badge")
		elif active.any(func(id: String) -> bool: return id not in _active_quests):
			Sounds.play(&"quest_new")
	_active_quests = active
	_badge_count = badges
	_chapter = chapter
	_knows_state = true
