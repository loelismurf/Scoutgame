# Lesbare Namen für Tasten und Maustasten aus der Eingabebelegung (Projekt → Eingabebelegung).
# Damit stimmen Hinweise und die Steuerungsübersicht auch nach einer Umbelegung.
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


## Nur die erste Taste (für kurze Hinweise wie «[E] Tafel lesen»).
static func first_key(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		var name: String = describe_event(event)
		if not name.is_empty():
			return name
	return "?"


static func describe_event(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key != null:
		# Belegt ist die physische Taste (gleiche Position auf QWERTZ, QWERTY, AZERTY).
		var keycode: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		var english: String = OS.get_keycode_string(keycode)
		return KEY_NAMES_DE.get(english, english)
	var mouse := event as InputEventMouseButton
	if mouse != null:
		return MOUSE_BUTTON_NAMES.get(mouse.button_index, TranslationServer.translate("Maustaste %d") % mouse.button_index)
	return ""  # Gamepad-Belegungen werden hier nicht angezeigt
