# Steuerung nach Wunsch: Tasten, Mausempfindlichkeit, Drehtempo am Gamepad, Hoch/Runter umkehren. Autoload «Controls».
#
# Grundwerte stehen in data/balancing/camera.tres und in der Eingabebelegung (Projekt → Eingabebelegung). Hier steht nur,
# was jemand auf diesem Computer daran geändert hat: user://settings.cfg, Abschnitt [controls].
#
# Umbelegen: Jede Aktion hat eine Haupttaste (ihre erste Tastatur- oder Maustaste). Ist die neue Taste schon vergeben,
# tauschen die beiden Aktionen – so bleibt nie eine Aktion ohne Taste. Gamepad-Knöpfe sind fest.
extends Node

## Tasten oder Werte haben sich geändert (Anzeigen lesen die Tastennamen neu).
signal changed

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "controls"
const MIN_FACTOR: float = 0.2
const MAX_FACTOR: float = 3.0
## Diese Aktionen kann man umbelegen, in der Reihenfolge des Fensters «Steuerung». Nicht dabei: Esc und die Mausklicks beim Bauen.
const ACTIONS: Dictionary[StringName, String] = {
	&"move_forward": "Vorwärts gehen", &"move_back": "Rückwärts gehen", &"move_left": "Nach links gehen", &"move_right": "Nach rechts gehen",
	&"sprint": "Rennen", &"jump": "Springen / auftauchen", &"dive": "Abtauchen", &"interact": "Benutzen / sprechen", &"call_horse": "Pferd rufen",
	&"switch_tool": "Beil oder Säge wechseln", &"toggle_flashlight": "Taschenlampe ein- und ausschalten",
	&"answer_yes": "Anfrage annehmen", &"answer_no": "Anfrage ablehnen",
	&"toggle_inventory": "Rucksack", &"toggle_journal": "Tagebuch", &"toggle_map": "Karte", &"toggle_profile": "Pfadi-Pass",
	&"toggle_free_look": "Umsehen, ohne zu gehen", &"toggle_minimap": "Minikarte ein- und ausblenden", &"toggle_photo": "Fotografieren",
	&"next_village": "Nächstes Dorf zeigen", &"toggle_guild": "Abteilung", &"toggle_group": "Spielgruppe", &"chat_open": "Chat",
	&"toggle_build_menu": "Baumenü", &"build_rotate": "Gebäude drehen", &"dismantle": "Gebäude abbauen",
	&"build_level_up": "Bauen: Geschoss höher", &"build_level_down": "Bauen: Geschoss tiefer",
	&"minimap_zoom_in": "Minikarte näher", &"minimap_zoom_out": "Minikarte weiter", &"toggle_key_help": "Alle Tasten anzeigen",
	&"toggle_fullscreen": "Vollbild ein- und ausschalten",
}
## Diese Tasten bleiben, wie sie sind: Esc schliesst Fenster, linke und rechte Maustaste und Mausrad bauen, klicken und zoomen.
const FIXED_KEYS: Array[Key] = [KEY_ESCAPE]
const FREE_MOUSE_BUTTONS: Array[MouseButton] = [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]

## Datei der Einstellungen (Tests nehmen eine eigene).
var settings_path: String = SETTINGS_PATH
## 1 = wie in camera.tres, 2 = doppelt so schnell.
var mouse_factor: float = 1.0
var gamepad_factor: float = 1.0
var invert_y: bool = false

# Belegung aus dem Projekt: Aktion → Kürzel der Tastatur- und Maustasten.
var _defaults: Dictionary[StringName, PackedStringArray] = {}


func _ready() -> void:
	for action: StringName in ACTIONS:
		_defaults[action] = _read_codes(action)
	load_settings()


func set_mouse_factor(value: float) -> void:
	mouse_factor = clampf(value, MIN_FACTOR, MAX_FACTOR)
	save_settings()


func set_gamepad_factor(value: float) -> void:
	gamepad_factor = clampf(value, MIN_FACTOR, MAX_FACTOR)
	save_settings()


func set_invert_y(is_inverted: bool) -> void:
	invert_y = is_inverted
	save_settings()


## Kann man diese Taste belegen?
func is_allowed(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.physical_keycode != KEY_NONE and not key.physical_keycode in FIXED_KEYS
	var mouse := event as InputEventMouseButton
	return mouse != null and mouse.button_index in FREE_MOUSE_BUTTONS


## Gibt einer Aktion eine neue Haupttaste. War sie vergeben, bekommt die andere Aktion die bisherige Taste.
## Zurück kommen die Aktionen, die dafür tauschen mussten.
func rebind(action: StringName, event: InputEvent) -> Array[StringName]:
	var swapped: Array[StringName] = []
	if not ACTIONS.has(action) or not is_allowed(event):
		return swapped
	var wanted: String = _code_of(event)
	var own: PackedStringArray = _read_codes(action)
	var old: String = own[0]
	if wanted == old:
		return swapped
	# Ist es die eigene Zweittaste (z. B. Pfeil hoch), tauschen Haupt- und Zweittaste.
	var second: int = own.find(wanted)
	if second > 0:
		own[second] = old
	own[0] = wanted
	for other: StringName in ACTIONS:
		if other == action:
			continue
		var codes: PackedStringArray = _read_codes(other)
		var place: int = codes.find(wanted)
		if place < 0:
			continue
		codes[place] = old
		_write_codes(other, codes)
		swapped.append(other)
	_write_codes(action, own)
	save_settings()
	changed.emit()
	return swapped


func is_default() -> bool:
	return is_equal_approx(mouse_factor, 1.0) and is_equal_approx(gamepad_factor, 1.0) and not invert_y \
		and ACTIONS.keys().all(func(action: StringName) -> bool: return _read_codes(action) == _defaults[action])


## Alles wie am Anfang.
func reset() -> void:
	mouse_factor = 1.0
	gamepad_factor = 1.0
	invert_y = false
	for action: StringName in ACTIONS:
		_write_codes(action, _defaults[action])
	save_settings()
	changed.emit()


func load_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)
	mouse_factor = clampf(float(file.get_value(SECTION, "mouse_factor", 1.0)), MIN_FACTOR, MAX_FACTOR)
	gamepad_factor = clampf(float(file.get_value(SECTION, "gamepad_factor", 1.0)), MIN_FACTOR, MAX_FACTOR)
	invert_y = bool(file.get_value(SECTION, "invert_y", false))
	for action: StringName in ACTIONS:
		var saved: Variant = file.get_value(SECTION, action, _defaults[action])
		# Unlesbares (von Hand geändert) gilt nicht – sonst hätte eine Aktion plötzlich keine Taste mehr.
		var is_valid: bool = saved is PackedStringArray and not (saved as PackedStringArray).is_empty() \
			and Array(saved as PackedStringArray).all(func(code: String) -> bool: return _event_of(code) != null)
		_write_codes(action, saved if is_valid else _defaults[action])
	changed.emit()


## Speichert nur Belegungen, die vom Projekt abweichen. So kommen spätere Änderungen am Projekt trotzdem an.
func save_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)  # Grafik, Ton und Chat stehen in derselben Datei
	if file.has_section(SECTION):
		file.erase_section(SECTION)
	file.set_value(SECTION, "mouse_factor", mouse_factor)
	file.set_value(SECTION, "gamepad_factor", gamepad_factor)
	file.set_value(SECTION, "invert_y", invert_y)
	for action: StringName in ACTIONS:
		var codes: PackedStringArray = _read_codes(action)
		if codes != _defaults[action]:
			file.set_value(SECTION, action, codes)
	file.save(settings_path)


# ---------------------------------------------------------------------------------------------- Kürzel: «key:69», «mouse:3»

func _read_codes(action: StringName) -> PackedStringArray:
	var codes: PackedStringArray = []
	for event: InputEvent in InputMap.action_get_events(action):
		var code: String = _code_of(event)
		if not code.is_empty():
			codes.append(code)
	return codes


# Ersetzt Tastatur und Maus einer Aktion; Gamepad-Knöpfe bleiben.
func _write_codes(action: StringName, codes: PackedStringArray) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if not _code_of(event).is_empty():
			InputMap.action_erase_event(action, event)
	for code: String in codes:
		InputMap.action_add_event(action, _event_of(code))


static func _code_of(event: InputEvent) -> String:
	if event is InputEventKey:
		return "key:%d" % (event as InputEventKey).physical_keycode
	if event is InputEventMouseButton:
		return "mouse:%d" % (event as InputEventMouseButton).button_index
	return ""


static func _event_of(code: String) -> InputEvent:
	var number: String = code.get_slice(":", 1)
	if not number.is_valid_int() or int(number) <= 0:
		return null
	if code.begins_with("key:"):
		var key := InputEventKey.new()
		key.physical_keycode = int(number) as Key
		return key
	if code.begins_with("mouse:"):
		var mouse := InputEventMouseButton.new()
		mouse.button_index = int(number) as MouseButton
		return mouse
	return null
