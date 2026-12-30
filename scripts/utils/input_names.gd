# Lesbare Namen für Tasten und Maustasten aus der Eingabebelegung (Projekt → Eingabebelegung).
# Damit stimmen Hinweise und die Steuerungsübersicht auch nach einer Umbelegung.
#
# Mit Touch gibt es keine Tasten. Dann nennen dieselben Texte den Knopf: «Benutzen» statt E, «Menü → Karte» statt M.
class_name InputNames
extends RefCounted

## Deutsche Namen für Tasten, die Godot englisch benennt.
const KEY_NAMES_DE: Dictionary = {
	"Space": "Leertaste",
	"Escape": "Esc",
	"Enter": "Eingabe",
	"Ctrl": "Strg",
	"Backspace": "Rücktaste",
	"Delete": "Entf",
	"PageUp": "Bild hoch",
	"PageDown": "Bild runter",
	"Kp Add": "Num +",
	"Kp Subtract": "Num −",
	"Up": "Pfeil hoch",
	"Down": "Pfeil runter",
	"Left": "Pfeil links",
	"Right": "Pfeil rechts",
}

## Knöpfe der Touch-Steuerung, die Texte nennen. Alles andere steht im Menü (TouchMenu.ENTRIES).
const TOUCH_NAMES: Dictionary[StringName, String] = {
	&"interact": "Benutzen", &"jump": "Springen", &"dive": "Abtauchen", &"call_horse": "Pferd rufen", &"switch_tool": "Werkzeug wechseln",
	&"toggle_flashlight": "Lampe", &"dismantle": "Abbauen", &"build_confirm": "Aufstellen", &"build_rotate": "Drehen",
	&"build_cancel": "Fertig", &"build_level_up": "Geschoss höher", &"build_level_down": "Geschoss tiefer",
	&"answer_yes": "Ja", &"answer_no": "Nein",
}

const MOUSE_BUTTON_NAMES: Dictionary = {
	MOUSE_BUTTON_LEFT: "Linksklick",
	MOUSE_BUTTON_RIGHT: "Rechtsklick",
	MOUSE_BUTTON_MIDDLE: "Mausrad-Klick",
	MOUSE_BUTTON_WHEEL_UP: "Mausrad hoch",
	MOUSE_BUTTON_WHEEL_DOWN: "Mausrad runter",
}


## Alle Tastatur- und Maus-Belegungen einer Aktion, z. B. «Tab / I».
static func describe(action: StringName) -> String:
	var names: PackedStringArray = []
	for event: InputEvent in InputMap.action_get_events(action):
		var name: String = describe_event(event)
		if not name.is_empty() and not names.has(name):
			names.append(name)
	return " / ".join(names) if not names.is_empty() else "?"


## Die vier Tasten zum Gehen, z. B. «W A S D».
static func walk_keys() -> String:
	return " ".join([key_of(&"move_forward"), key_of(&"move_left"), key_of(&"move_back"), key_of(&"move_right")])


## Setzt Tasten- oder Knopfnamen in Texte ein: «Öffne die Karte mit {key:toggle_map}.» → «… mit M.» So stimmen sie auch nach dem Umbelegen.
static func fill(text: String) -> String:
	var parts: PackedStringArray = text.split("{key:")
	var result: String = parts[0]
	for index: int in range(1, parts.size()):
		var action: String = parts[index].get_slice("}", 0)
		result += (first_key(action) if InputMap.has_action(action) else "?") + parts[index].trim_prefix(action + "}")
	return result


## Womit man die Aktion auslöst: mit Touch der Knopf, sonst die erste Taste (für kurze Hinweise wie «[E] Tafel lesen»).
static func first_key(action: StringName) -> String:
	var button: String = touch_name(action) if InputMode.is_touch else ""
	return key_of(action) if button.is_empty() else button


## Der Touch-Knopf einer Aktion, z. B. «Benutzen» oder «Menü → Karte». Leer, wenn es keinen gibt.
static func touch_name(action: StringName) -> String:
	if TouchMenu.ENTRIES.has(action):
		return "«%s → %s»" % [TranslationServer.translate("Menü"), TranslationServer.translate(TouchMenu.ENTRIES[action])]
	return "«%s»" % TranslationServer.translate(TOUCH_NAMES[action]) if TOUCH_NAMES.has(action) else ""


## Die erste Taste einer Aktion, auch wenn gerade mit Touch gespielt wird.
static func key_of(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		var name: String = describe_event(event)
		if not name.is_empty():
			return name
	return "?"


static func describe_event(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key != null:
		# Belegt ist die physische Taste (gleiche Position auf QWERTZ, QWERTY, AZERTY).
		# Angezeigt wird, was auf der Taste steht: Die Taste links unten heisst auf einer Schweizer Tastatur «Y», nicht «Z».
		var keycode: Key = key.keycode
		if key.physical_keycode != KEY_NONE:
			keycode = key.physical_keycode
			if DisplayServer.get_name() != "headless":
				keycode = DisplayServer.keyboard_get_label_from_physical(key.physical_keycode)
		var english: String = OS.get_keycode_string(keycode)
		return KEY_NAMES_DE.get(english, english)
	var mouse := event as InputEventMouseButton
	if mouse != null:
		return MOUSE_BUTTON_NAMES.get(mouse.button_index, TranslationServer.translate("Maustaste %d") % mouse.button_index)
	return ""  # Gamepad-Belegungen werden hier nicht angezeigt
