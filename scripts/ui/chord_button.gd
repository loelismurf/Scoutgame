# Knopf für einen Gitarrengriff: Name, Taste und das Griffbild wie im Liederbuch (senkrecht die Saiten, Punkte = Finger).
class_name ChordButton
extends Button

const PICTURE_TOP: float = 38.0
const FRETS_SHOWN: int = 4
const KEY_SIZE: int = 14
const INK: Color = Color(0.96, 0.91, 0.78)
const DUE_COLOR: Color = Color(0.86, 0.46, 0.2)
## Dieselbe Farbe, dunkler: als Schrift auf hellem Grund (GuitarGuide).
const DUE_TEXT_COLOR: Color = Color(0.66, 0.29, 0.08)

var chord: ChordData
## Taste, die diesen Griff wählt. Leer = keine.
var key_name: String
## Nur mit der Tastatur steht die Taste auf dem Knopf.
var shows_key: bool = true:
	set(value):
		if value != shows_key:
			shows_key = value
			queue_redraw()
## Dieser Griff kommt als Nächstes: Rahmen in Farbe.
var is_due: bool = false:
	set(value):
		if value != is_due:
			is_due = value
			queue_redraw()


func _init(shown_chord: ChordData, shown_key: String) -> void:
	chord = shown_chord
	toggle_mode = true
	if InputMode.is_touch:
		action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS  # der Griff gilt, sobald der Finger liegt
	focus_mode = Control.FOCUS_NONE  # sonst löst die Leertaste den Knopf aus statt die Saiten
	custom_minimum_size = Vector2(74, 104)
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	key_name = shown_key
	tooltip_text = "%s · %s" % [chord.chord_name, key_name]


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var has_key: bool = shows_key and not key_name.is_empty()
	var name_size: int = 19
	if has_key:
		var cap: Vector2 = KeyCap.size_of(font, key_name, KEY_SIZE)
		KeyCap.draw_on(self, font, key_name, Vector2(size.x - cap.x * 0.5 - 5.0, 17.0), KEY_SIZE)
		# Lange Namen wie «Dsus4» kleiner schreiben, damit sie neben der Taste Platz haben.
		var room: float = size.x - cap.x - 16.0
		name_size = mini(name_size, int(name_size * room / font.get_string_size(chord.chord_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x))
	draw_string(font, Vector2(8, 24), chord.chord_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, INK)
	var left: float = 14.0
	var gap := Vector2((size.x - 2.0 * left) / 5.0, (size.y - PICTURE_TOP - 12.0) / FRETS_SHOWN)
	# Griffe weit oben am Hals: Das Bild beginnt beim tiefsten gegriffenen Bund.
	var highest: int = 0
	var lowest: int = 99
	for fret: int in chord.frets:
		highest = maxi(highest, fret)
		if fret > 0:
			lowest = mini(lowest, fret)
	var first: int = lowest if highest > FRETS_SHOWN else 1
	for row: int in FRETS_SHOWN + 1:
		var y: float = PICTURE_TOP + 6.0 + row * gap.y
		draw_line(Vector2(left, y), Vector2(size.x - left, y), INK, 3.0 if row == 0 and first == 1 else 1.0)
	if first > 1:
		draw_string(font, Vector2(1, PICTURE_TOP + 6.0 + gap.y), str(first), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
	for index: int in chord.frets.size():
		var x: float = left + index * gap.x
		draw_line(Vector2(x, PICTURE_TOP + 6.0), Vector2(x, PICTURE_TOP + 6.0 + FRETS_SHOWN * gap.y), INK, 1.0)
		var fret: int = chord.frets[index]
		if fret > 0:
			draw_circle(Vector2(x, PICTURE_TOP + 6.0 + (fret - first + 0.5) * gap.y), 4.0, INK)
		else:
			draw_string(font, Vector2(x - 3.0, PICTURE_TOP + 3.0), "x" if fret < 0 else "o", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, INK)
	if is_due:
		draw_rect(Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0), DUE_COLOR, false, 3.0)
