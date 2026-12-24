# Atemanzeige beim Tauchen: eine Reihe Luftblasen über der Bildmitte unten. Mit dem Atem platzt eine nach der anderen.
# Sichtbar nur, solange der Atem nicht voll ist. Wird vom HUD im Code erzeugt. Liest nur – ändert nichts.
# Wie lange der Atem reicht, steht in data/balancing/player.tres (breath_seconds).
class_name BreathDisplay
extends Control

const BUBBLES: int = 10
const BUBBLE_RADIUS: float = 9.0
const BUBBLE_GAP: float = 24.0
const FULL_COLOR: Color = Color(0.72, 0.92, 1.0)
const WARNING_COLOR: Color = Color(1.0, 0.6, 0.4)
const BLINKS_PER_SECOND: float = 2.0

## Die Figur, deren Atem gezeigt wird.
var player: Player

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(BUBBLE_GAP * BUBBLES, BUBBLE_RADIUS * 3.0)
	visible = false


func _process(delta: float) -> void:
	_time += delta
	visible = player != null and player.get_swimmer().breath_share() < 0.999
	if visible:
		queue_redraw()


func _draw() -> void:
	var swimmer: Swimmer = player.get_swimmer()
	var left: float = swimmer.breath_share() * BUBBLES
	var is_low: bool = swimmer.breath_share() < swimmer.config.breath_warning_share
	var color: Color = WARNING_COLOR if is_low else FULL_COLOR
	if is_low:
		color.a = 0.65 + 0.35 * cos(_time * TAU * BLINKS_PER_SECOND)
	for i: int in BUBBLES:
		var center := Vector2(size.x * 0.5 + (i - (BUBBLES - 1) * 0.5) * BUBBLE_GAP, size.y * 0.5)
		draw_circle(center, BUBBLE_RADIUS + 1.5, Color(0.05, 0.12, 0.16, 0.45))
		var fill: float = clampf(left - i, 0.0, 1.0)
		if fill <= 0.0:
			draw_arc(center, BUBBLE_RADIUS, 0.0, TAU, 20, Color(1, 1, 1, 0.25), 1.0, true)
			continue
		var radius: float = BUBBLE_RADIUS * lerpf(0.45, 1.0, fill)
		draw_circle(center, radius, Color(color, color.a * 0.45))
		draw_arc(center, radius, 0.0, TAU, 24, color, 2.0, true)
		draw_circle(center + Vector2(-0.35, -0.35) * radius, radius * 0.22, Color(1, 1, 1, color.a))
