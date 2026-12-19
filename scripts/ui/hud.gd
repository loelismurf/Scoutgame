# HUD (Anzeige über dem Spiel): Interaktionshinweis, Meldungsfenster, Steuerungshilfe, FPS.
#
# Das HUD zeigt nur an – es verändert nie selbst Spielzustände (siehe Technik-Kapitel 9.4).
# - Hinweis «[E] Tafel lesen»: liest jedes Bild das aktuelle Ziel des Interactors.
# - Meldungsfenster: hört auf Events.message_requested (z. B. von Infotafeln).
class_name Hud
extends CanvasLayer

## Der Interactor der Spielerfigur (in scenes/main/main.tscn zugewiesen).
@export var interactor: Interactor
## Wie lange eine Meldung sichtbar bleibt.
@export_range(1.0, 30.0, 0.5, "suffix:s") var message_duration: float = 8.0

@onready var _prompt_label: Label = %PromptLabel
@onready var _message_panel: PanelContainer = %MessagePanel
@onready var _message_title: Label = %MessageTitle
@onready var _message_text: Label = %MessageText
@onready var _message_timer: Timer = %MessageTimer
@onready var _fps_label: Label = %FpsLabel

# Name der Taste für «Benutzen», z. B. «E». Wird aus der Eingabebelegung gelesen,
# damit der Hinweis auch nach einer Umbelegung stimmt.
var _interact_key_name: String = ""


func _ready() -> void:
	_message_panel.hide()
	_prompt_label.hide()
	_interact_key_name = _find_key_name("interact")
	Events.message_requested.connect(_on_message_requested)
	_message_timer.timeout.connect(_message_panel.hide)


func _process(_delta: float) -> void:
	_update_prompt()
	_fps_label.text = "%d FPS" % Engine.get_frames_per_second()


## Ist gerade eine Meldung sichtbar? (wird auch vom automatischen Test benutzt)
func is_message_visible() -> bool:
	return _message_panel.visible


func _update_prompt() -> void:
	var target: Interactable = interactor.current_target if interactor != null else null
	_prompt_label.visible = target != null
	if target != null:
		_prompt_label.text = "[%s]  %s" % [_interact_key_name, target.prompt_text]


func _on_message_requested(title: String, text: String) -> void:
	_message_title.text = title
	_message_text.text = text
	_message_panel.show()
	_message_timer.start(message_duration)


func _find_key_name(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		var key_event := event as InputEventKey
		if key_event == null:
			continue
		# Belegt ist die physische Taste (gleiche Position auf QWERTZ, QWERTY, AZERTY).
		return OS.get_keycode_string(key_event.physical_keycode)
	return "?"
