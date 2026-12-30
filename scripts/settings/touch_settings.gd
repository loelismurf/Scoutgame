# Was jemand auf diesem Gerät an der Touch-Steuerung geändert hat (Fenster «Steuerung»): Touch ein oder aus, Grösse und
# Deckkraft der Knöpfe, Tempo beim Umsehen, Seiten vertauscht. Gespeichert in user://settings.cfg, Abschnitt [touch].
#
# Grundwerte stehen in data/balancing/touch.tres; die Werte hier kommen als Faktor dazu. Zugriff: InputMode.settings.
class_name TouchSettings
extends RefCounted

signal changed

## AUTO = ein Finger zeigt die Knöpfe, eine Taste oder die Maus blendet sie aus.
enum Mode { AUTO, ON, OFF }

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "touch"
const SIZE_RANGE: Vector2 = Vector2(0.8, 1.3)
## Ganz durchsichtig geht nicht, sonst findet man die Knöpfe nicht mehr.
const OPACITY_RANGE: Vector2 = Vector2(0.3, 1.0)
const LOOK_RANGE: Vector2 = Vector2(0.2, 3.0)

## Datei der Einstellungen (Tests nehmen eine eigene).
var path: String = SETTINGS_PATH
var mode: Mode = Mode.AUTO
var button_scale: float = 1.0
var opacity: float = 1.0
var look_factor: float = 1.0
## Knöpfe links, Stick rechts.
var is_swapped: bool = false


func set_mode(value: Mode) -> void:
	mode = value
	_store()


func set_button_scale(value: float) -> void:
	button_scale = clampf(value, SIZE_RANGE.x, SIZE_RANGE.y)
	_store()


func set_opacity(value: float) -> void:
	opacity = clampf(value, OPACITY_RANGE.x, OPACITY_RANGE.y)
	_store()


func set_look_factor(value: float) -> void:
	look_factor = clampf(value, LOOK_RANGE.x, LOOK_RANGE.y)
	_store()


func set_swapped(value: bool) -> void:
	is_swapped = value
	_store()


## Alles wie am Anfang.
func reset() -> void:
	mode = Mode.AUTO
	button_scale = 1.0
	opacity = 1.0
	look_factor = 1.0
	is_swapped = false
	_store()


func load_settings() -> void:
	var file := ConfigFile.new()
	file.load(path)
	mode = clampi(int(file.get_value(SECTION, "mode", Mode.AUTO)), Mode.AUTO, Mode.OFF) as Mode
	if OS.has_feature("mobile"):
		mode = Mode.AUTO  # ohne Touch wäre das Spiel dort nicht bedienbar
	button_scale = clampf(float(file.get_value(SECTION, "button_scale", 1.0)), SIZE_RANGE.x, SIZE_RANGE.y)
	opacity = clampf(float(file.get_value(SECTION, "opacity", 1.0)), OPACITY_RANGE.x, OPACITY_RANGE.y)
	look_factor = clampf(float(file.get_value(SECTION, "look_factor", 1.0)), LOOK_RANGE.x, LOOK_RANGE.y)
	is_swapped = bool(file.get_value(SECTION, "is_swapped", false))
	changed.emit()


func _store() -> void:
	var file := ConfigFile.new()
	file.load(path)  # Grafik, Ton, Tasten und Chat stehen in derselben Datei
	for key: String in ["mode", "button_scale", "opacity", "look_factor", "is_swapped"]:
		file.set_value(SECTION, key, get(key))
	file.save(path)
	changed.emit()
