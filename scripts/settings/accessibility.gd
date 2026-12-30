# Autoload «Accessibility»: grössere Schrift, entspannte Minispiele, Haltetasten als Umschalter (Konzept 4, Barrierefreiheit).
#
# Einstellungen dieses Computers: user://settings.cfg, Abschnitt [accessibility]. Zahlen: data/balancing/accessibility.tres.
# Belohnungen sind mit und ohne «Entspannt» gleich.
extends Node

signal changed

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "accessibility"
const CONFIG: AccessibilityConfig = preload("res://data/balancing/accessibility.tres")
const WORK_GAME: WorkGameConfig = preload("res://data/balancing/work_game.tres")
## Diese Tasten hält man normalerweise gedrückt.
const HOLD_ACTIONS: Array[StringName] = [&"sprint", &"dive", &"interact"]

var settings_path: String = SETTINGS_PATH
var text_size: float = 1.0
var relaxed: bool = false
var toggle_holds: bool = false

# Umschalter: Aktion → gerade eingeschaltet?
var _on: Dictionary[StringName, bool] = {}
var _leisure: LeisureConfig
var _fire: FireGameData
var _work: WorkGameConfig


func _ready() -> void:
	load_settings()
	Events.menu_toggled.connect(func(_is_open: bool) -> void: release_all())


func _input(event: InputEvent) -> void:
	if not toggle_holds or event.is_echo():
		return
	for action: StringName in HOLD_ACTIONS:
		if event.is_action_pressed(action):
			_on[action] = not _on.get(action, false)


## Statt Input.is_action_pressed für Tasten, die man lange hält.
func is_held(action: StringName) -> bool:
	return _on.get(action, false) if toggle_holds else Input.is_action_pressed(action)


## Einen Umschalter ausschalten, z. B. wenn die Figur stehen bleibt.
func release(action: StringName) -> void:
	_on[action] = false


func release_all() -> void:
	_on.clear()


func set_text_size(value: float) -> void:
	text_size = clampf(value, CONFIG.text_sizes[0], CONFIG.text_sizes[-1])
	_apply()


func set_relaxed(is_on: bool) -> void:
	relaxed = is_on
	_apply()


func set_toggle_holds(is_on: bool) -> void:
	toggle_holds = is_on
	release_all()
	_apply()


## Werte für Angeln, Bogen und Lieder, passend zur Einstellung.
func leisure() -> LeisureConfig:
	if not relaxed:
		return GameData.leisure
	if _leisure == null:
		_leisure = GameData.leisure.duplicate() as LeisureConfig
		_leisure.tension_rise *= CONFIG.fish_speed
		_leisure.tension_fall *= CONFIG.fish_speed
		_leisure.fish_pull *= CONFIG.fish_speed
		_leisure.good_tension = CONFIG.fish_good_tension
		_leisure.hit_window *= CONFIG.song_window
		_leisure.perfect_window *= CONFIG.song_window
		_leisure.sway *= CONFIG.bow_sway
		_leisure.steady_seconds *= CONFIG.bow_steady
	return _leisure


func fire_game() -> FireGameData:
	if not relaxed:
		return GameData.fire_game
	if _fire == null:
		_fire = GameData.fire_game.duplicate() as FireGameData
		_fire.glow_rise *= CONFIG.fire_speed
		_fire.glow_fall *= CONFIG.fire_speed
		_fire.good_glow = CONFIG.fire_good_glow
	return _fire


## Werte für das Arbeiten mit Beil und Säge.
func work_game() -> WorkGameConfig:
	if not relaxed:
		return WORK_GAME
	if _work == null:
		_work = WORK_GAME.duplicate() as WorkGameConfig
		_work.sweep_seconds /= CONFIG.work_speed
		_work.saw_speed *= CONFIG.work_speed
		_work.target_width *= CONFIG.work_width
	return _work


func song_speed() -> float:
	return CONFIG.song_speed if relaxed else 1.0


func load_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)
	text_size = clampf(float(file.get_value(SECTION, "text_size", first_text_size(_screen_height_mm()))), CONFIG.text_sizes[0], CONFIG.text_sizes[-1])
	relaxed = bool(file.get_value(SECTION, "relaxed", false))
	toggle_holds = bool(file.get_value(SECTION, "toggle_holds", false))
	_show()


## Schriftgrösse, solange niemand eine gewählt hat: auf kleinen Bildschirmen grösser. 0 mm = kein Handy oder unbekannt.
static func first_text_size(screen_height_mm: float) -> float:
	var touch: TouchConfig = InputMode.TOUCH_CONFIG
	return touch.small_screen_text if screen_height_mm > 0.0 and screen_height_mm <= touch.small_screen_mm else 1.0


# Höhe des quer gehaltenen Bildschirms. Nur auf Handy und Tablet, am PC sitzt man weiter weg.
func _screen_height_mm() -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var pixels: Vector2i = DisplayServer.screen_get_size()
	return mini(pixels.x, pixels.y) / float(maxi(DisplayServer.screen_get_dpi(), 1)) * 25.4


func _apply() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)  # andere Einstellungen stehen in derselben Datei
	file.set_value(SECTION, "text_size", text_size)
	file.set_value(SECTION, "relaxed", relaxed)
	file.set_value(SECTION, "toggle_holds", toggle_holds)
	file.save(settings_path)
	_show()


func _show() -> void:
	get_tree().root.content_scale_factor = text_size
	changed.emit()
