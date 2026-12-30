# Anzeige beim Reiten, unten in der Mitte: Name des Pferdes, Gangart (vier Stufen), Ausdauer und die Tasten dazu.
# Sichtbar nur im Sattel. Liest nur – ändert nichts. Zahlen: data/balancing/riding.tres.
class_name RidingDisplay
extends Control

const STEP_COLOR: Color = Color(0.98, 0.86, 0.52)
const WANTED_COLOR: Color = Color(1.0, 1.0, 1.0, 0.55)
const EMPTY_COLOR: Color = Color(1.0, 1.0, 1.0, 0.18)
const STAMINA_COLOR: Color = Color(0.56, 0.82, 0.45)
const TIRED_COLOR: Color = Color(0.95, 0.55, 0.35)
const BACK_COLOR: Color = Color(0.09, 0.07, 0.05, 0.62)
const PADDING: float = 14.0
const TITLE_SIZE: int = 18
const KEY_SIZE: int = 14
## Halbe Breite und Höhe. Mit Touch schmaler, weil links und rechts die Daumen liegen, und ohne die Zeile mit den Tasten.
const HALF_WIDTH: float = 250.0
const HALF_WIDTH_TOUCH: float = 165.0
const HEIGHT: float = 92.0
const HEIGHT_TOUCH: float = 70.0

## Die Figur, deren Ritt gezeigt wird.
var player: Player

var _back: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_back = StyleBoxFlat.new()
	_back.bg_color = BACK_COLOR
	_back.set_corner_radius_all(10)


func _process(_delta: float) -> void:
	visible = player != null and player.is_riding()
	if visible:
		offset_right = HALF_WIDTH_TOUCH if InputMode.is_touch else HALF_WIDTH
		offset_left = -offset_right
		offset_top = offset_bottom - (HEIGHT_TOUCH if InputMode.is_touch else HEIGHT)
		queue_redraw()


func _draw() -> void:
	var riding: RidingControl = player.get_riding()
	var font: Font = get_theme_default_font()
	var width: float = size.x - PADDING * 2.0
	draw_style_box(_back, Rect2(Vector2.ZERO, size))
	draw_string(font, Vector2(PADDING, 25.0), riding.record.horse_name, HORIZONTAL_ALIGNMENT_LEFT, width * 0.5, TITLE_SIZE)
	var gait_name: String = tr("Halt") if absf(riding.speed) < 0.15 else tr(GameData.riding.gait_names[riding.gait])
	draw_string(font, Vector2(PADDING + width * 0.5, 25.0), gait_name, HORIZONTAL_ALIGNMENT_RIGHT, width * 0.5, TITLE_SIZE, STEP_COLOR)
	# Vier Stufen: ausgefüllt = so geht es gerade, heller Rand = gewünscht, grau = geht noch nicht.
	var step: float = (width - 18.0) / 4.0
	for index: int in 4:
		var box := Rect2(PADDING + index * (step + 6.0), 34.0, step, 8.0)
		var is_active: bool = absf(riding.speed) >= 0.15 and index <= riding.gait
		draw_rect(box, STEP_COLOR if is_active else WANTED_COLOR if index <= riding.wanted_gait else EMPTY_COLOR)
	draw_rect(Rect2(PADDING, 50.0, width, 7.0), EMPTY_COLOR)
	draw_rect(Rect2(PADDING, 50.0, width * riding.stamina, 7.0), TIRED_COLOR if riding.is_exhausted else STAMINA_COLOR)
	if InputMode.is_touch:  # die Knöpfe sagen es selbst
		return
	var keys: String = tr("[%s] schneller · [%s] langsamer · [%s] springen · [%s] absteigen") % [InputNames.first_key("sprint"),
		InputNames.first_key("dive"), InputNames.first_key("jump"), InputNames.first_key("interact")]
	draw_string(font, Vector2(PADDING, 78.0), keys, HORIZONTAL_ALIGNMENT_CENTER, width, KEY_SIZE, Color(1, 1, 1, 0.85))
