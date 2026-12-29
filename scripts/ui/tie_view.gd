# Zeigt eine Pfadikrawatte flach ausgebreitet (Dreieck, Spitze unten). Muster: TiePattern.
class_name TieView
extends Control

const EDGE: Color = Color(0.15, 0.1, 0.05)

var pattern: Dictionary = {}:
	set(value):
		pattern = value
		queue_redraw()


func _init(start_pattern: Dictionary = {}, width: float = 96.0) -> void:
	pattern = start_pattern
	custom_minimum_size = Vector2(width, width * 0.5)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	if pattern.is_empty():
		return
	var corners := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x * 0.5, size.y)])
	var uvs := PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2(0.5, 1)])
	draw_polygon(corners, PackedColorArray([Color.WHITE]), uvs, TiePattern.texture_of(pattern))
	corners.append(corners[0])
	draw_polyline(corners, EDGE, maxf(size.x / 160.0, 1.5), true)
