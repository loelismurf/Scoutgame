# Zeigt beim Spielen mit Griffen die Bedienung an. Oben alle Tasten («[1]–[4] Griff wählen …»), darunter der nächste Handgriff:
# «Griff G [1], dann [Q] zupfen». Die Taste leuchtet, sobald man sie drücken soll.
# Passt sich an Tastatur, Gamepad und Finger an. Nur Anzeige: Was dran ist, sagt SongPanel.
class_name GuitarGuide
extends VBoxContainer

enum Device { KEYS, PAD, TOUCH }

## Gamepad: Griff zurück oder weiter, alle Saiten anschlagen, die nächste Saite zupfen (Belegung in SongPanel).
const PAD_PREVIOUS: String = "LB"
const PAD_NEXT: String = "RB"
const PAD_STRUM: String = "A"
const PAD_PLUCK: String = "X"
const TEXT_COLOR: Color = Color(0.2, 0.14, 0.08)
## Der richtige Griff ist schon gewählt.
const HELD_COLOR: Color = Color(0.2, 0.42, 0.16)

var _legend: HFlowContainer
var _step: HBoxContainer
var _invitation: Label
var _chord_label: Label
var _chord_cap: KeyCap
var _then: Label
var _stroke_cap: KeyCap
var _stroke_label: Label


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_legend = HFlowContainer.new()
	_legend.add_theme_constant_override("h_separation", 20)
	_legend.add_theme_constant_override("v_separation", 4)
	add_child(_legend)
	_step = HBoxContainer.new()
	_step.add_theme_constant_override("separation", 8)
	_step.custom_minimum_size = Vector2(0, 34)
	add_child(_step)
	_invitation = _add_label(_step, 18)
	_chord_label = _add_label(_step, 20)
	_chord_cap = KeyCap.new()
	_step.add_child(_chord_cap)
	_then = _add_label(_step, 18)
	_stroke_cap = KeyCap.new()
	_step.add_child(_stroke_cap)
	_stroke_label = _add_label(_step, 20)


## Die ganze Bedienung. chord_keys und pluck_keys sind die Namen der Tasten; mit Gamepad und Touch braucht es sie nicht.
func show_legend(device: Device, chord_keys: PackedStringArray, pluck_keys: PackedStringArray, strum_key: String) -> void:
	for child: Node in _legend.get_children():
		_legend.remove_child(child)
		child.queue_free()
	_legend.visible = device != Device.TOUCH  # mit dem Finger tippt man direkt auf Griff und Saite
	match device:
		Device.KEYS:
			var ends: PackedStringArray = chord_keys if chord_keys.size() < 2 else PackedStringArray([chord_keys[0], chord_keys[-1]])
			_add_entry(ends, tr("Griff wählen"), "–")
			_add_entry(pluck_keys, tr("zupfen"))
			_add_entry([strum_key], tr("alle Saiten"))
		Device.PAD:
			_add_entry([PAD_PREVIOUS, PAD_NEXT], tr("Griff wählen"))
			_add_entry([PAD_PLUCK], tr("zupfen"))
			_add_entry([PAD_STRUM], tr("alle Saiten"))


## Kein Lied läuft: statt eines Handgriffs steht hier ein Satz.
func show_text(text: String) -> void:
	_invitation.text = text
	for part: Control in [_chord_label, _chord_cap, _then, _stroke_cap, _stroke_label]:
		part.hide()
	_invitation.show()


## Der nächste Handgriff. is_held = der Griff stimmt schon, is_now = jetzt anschlagen. Leere Tasten werden nicht gezeigt.
func show_step(chord_name: String, chord_key: String, is_held: bool, stroke_key: String, stroke_text: String, is_now: bool) -> void:
	_invitation.hide()
	_chord_label.text = (tr("✓ Griff %s") if is_held else tr("Griff %s")) % chord_name
	_chord_label.add_theme_color_override("font_color", HELD_COLOR if is_held else ChordButton.DUE_TEXT_COLOR)
	_chord_label.show()
	_chord_cap.text = chord_key
	_chord_cap.visible = not is_held and not chord_key.is_empty()
	_then.text = tr("dann")
	_then.show()
	_stroke_cap.text = stroke_key
	_stroke_cap.is_lit = is_now and is_held
	_stroke_cap.visible = not stroke_key.is_empty()
	_stroke_label.text = stroke_text
	_stroke_label.show()


func _add_entry(keys: PackedStringArray, meaning: String, between: String = "") -> void:
	var entry := HBoxContainer.new()
	entry.add_theme_constant_override("separation", 5)
	for index: int in keys.size():
		if index > 0 and not between.is_empty():
			_add_label(entry, 15).text = between
		entry.add_child(KeyCap.new(keys[index]))
	_add_label(entry, 15).text = meaning
	_legend.add_child(entry)


# Die Texte sind schon übersetzt.
func _add_label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	parent.add_child(label)
	return label
