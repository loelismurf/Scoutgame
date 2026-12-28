# Zeichnet den Nebel über alles, was auf der Karte noch niemand entdeckt hat. Pro Block (ExploredMap.CHUNK) gibt es ein kleines Bild mit
# einem Rand von einem Feld, damit der weiche Übergang auch zwischen zwei Blöcken stimmt.
class_name FogLayer
extends RefCounted

const SIDE: int = ExploredMap.CHUNK + 2
## So viele Bilder bleiben höchstens im Speicher, dann entstehen die sichtbaren neu (auf einmal sieht man rund 300).
const KEPT_PICTURES: int = 1500

# Block → [Bild, Stand der neun Blöcke, aus denen es entstand]
var _pictures: Dictionary[Vector2i, Array] = {}
var _source: ExploredMap = null


## canvas: hierhin; view: sichtbarer Teil der Welt; scale: Bildpunkte pro Meter; origin: wo view.position auf canvas liegt.
func draw(canvas: CanvasItem, explored: ExploredMap, view: Rect2, scale: float, origin: Vector2, color: Color) -> void:
	if explored != _source or _pictures.size() > KEPT_PICTURES:
		_pictures.clear()
		_source = explored
	var side: float = ExploredMap.CHUNK_METERS
	var world: Vector2 = WorldPosition.origin
	for z: int in range(floori((view.position.y + world.y) / side), ceili((view.end.y + world.y) / side)):
		for x: int in range(floori((view.position.x + world.x) / side), ceili((view.end.x + world.x) / side)):
			var chunk := Vector2i(x, z)
			var area: Rect2 = ExploredMap.rect_of(chunk * ExploredMap.CHUNK, Vector2i.ONE * ExploredMap.CHUNK)
			var from: Vector2 = (origin + (area.position - view.position) * scale).round()
			var to: Vector2 = (origin + (area.end - view.position) * scale).round()
			var rect := Rect2(from, to - from)
			var state: int = _state_of(explored, chunk)
			if state == 0:
				canvas.draw_rect(rect, color)
				continue
			if not _pictures.has(chunk) or _pictures[chunk][1] != state:
				var image: Image = explored.fog_image(chunk * ExploredMap.CHUNK - Vector2i.ONE, Vector2i.ONE * SIDE)
				_pictures[chunk] = [ImageTexture.create_from_image(image), state]
			canvas.draw_texture_rect_region(_pictures[chunk][0], rect, Rect2(1, 1, ExploredMap.CHUNK, ExploredMap.CHUNK), color, false, false)


# Neuster Stand im Block und in seinen Nachbarn; 0 = nirgends etwas entdeckt.
func _state_of(explored: ExploredMap, chunk: Vector2i) -> int:
	var newest: int = 0
	for z: int in range(-1, 2):
		for x: int in range(-1, 2):
			newest = maxi(newest, explored.chunk_version(chunk + Vector2i(x, z)))
	return newest
