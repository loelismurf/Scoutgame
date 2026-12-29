# Ein Knoten für das Knoten-Minispiel (Konzept 5, «Knotenkunde»). Dateien: data/knots/*.tres.
# Die Seile haben einen festen Weg (KnotRope). Jeder Schritt führt ein Seilende auf diesem Weg weiter bis zum
# nächsten Punkt. Die richtige Reihenfolge der Punkte steht in «order», der Server prüft sie (Server.request_tie_knot).
# Die Wege zeichnet tools/data/make_knot_data.py; tests/unit/test_knot_shapes.gd prüft jede Kreuzung.
class_name KnotData
extends Resource

## Was auf dem Brett liegt, um das der Knoten geknüpft wird.
## POLE = senkrecht, TWO_POLES = rechtwinklig gekreuzt, PARALLEL und THREE = nebeneinander, CROSSED = schief gekreuzt,
## RAIL = waagrecht, TRUNK = Baumstamm von oben gesehen (Mitte: prop_center, Dicke: prop_width).
enum Prop { NONE, POLE, TWO_POLES, PARALLEL, CROSSED, THREE, RAIL, TRUNK }

## Grösse des Bretts in Bretteinheiten.
const BOARD_SIZE: Vector2 = Vector2(150, 100)
## Schritt ohne Seilende: Der Knoten wird zusammengezogen (Wert in «step_ropes»).
const TIGHTEN: int = -1
## Drehung der beiden schief gekreuzten Stangen (Grad, nach links und rechts).
const CROSSED_DEGREES: float = 18.0
## Abstand der Stangenmitten bei PARALLEL und THREE.
const PARALLEL_GAP: float = 23.0
const THREE_GAP: float = 24.0

@export var id: String = ""
@export var display_name: String = ""
## Platz in der Liste der Knotenkunde (1 = zuoberst).
@export var order_index: int = 1
## Diese Knoten muss man schon können (IDs). Leer = jederzeit lernbar.
@export var needs: Array[String] = []
## Wofür man ihn braucht (wird im Fenster angezeigt).
@export_multiline var use_text: String = ""
@export var prop: Prop = Prop.NONE
## Dicke der Stange(n) in Bretteinheiten.
@export var prop_width: float = 22.0
## Mitte der senkrechten Stange (Bretteinheiten von links), nur bei POLE.
@export var prop_x: float = 75.0
## Mitte des Baumstamms (Bretteinheiten), nur bei TRUNK.
@export var prop_center: Vector2 = Vector2(75, 50)
## Bund (verbindet Stangen) statt Knoten: steht in der Knotenkunde in einer eigenen Gruppe.
@export var is_lashing: bool = false
@export var ropes: Array[KnotRope] = []
## Die Punkte zum Anklicken (Bretteinheiten).
@export var points: PackedVector2Array = PackedVector2Array()
## Kurzer Text an jedem Punkt («hinten herum», «durch die Schlaufe» …).
@export var point_labels: Array[String] = []
## Richtige Reihenfolge der Punkte (Indizes in «points»).
@export var order: PackedInt32Array = PackedInt32Array()
## Welches Seil jeder Schritt bewegt (Index in «ropes»), TIGHTEN = festziehen.
@export var step_ropes: PackedInt32Array = PackedInt32Array()
## Wie fest der Knoten nach jedem Schritt ist: 0 = locker, 1, 2, … = Stufe in KnotRope.tight_paths.
@export var step_layouts: PackedInt32Array = PackedInt32Array()
## Schritte mit derselben Nummer darf man in beliebiger Reihenfolge machen. Nur jedes Seil für sich geht der Reihe nach:
## Beim Spierenstich darf also Rot oder Blau zuerst kommen, aber niemand steckt das Ende durch eine Schlaufe, die es noch nicht gibt.
@export var step_groups: PackedInt32Array = PackedInt32Array()
## So viele Schritte müssen gemacht sein, bevor der Punkt dieses Schritts erscheint (0 = von Anfang an da).
@export var step_shown_from: PackedInt32Array = PackedInt32Array()
## Bis zu welchem Punkt seines Wegs das Seil nach dem Schritt reicht.
@export var step_reaches: PackedInt32Array = PackedInt32Array()
## Anleitung zu jedem Schritt (gleich viele wie «order»).
@export var step_texts: Array[String] = []
## Belohnung beim Knüpfen (weniger bei häufiger Wiederholung in derselben Woche).
@export var reward_xp: int = 20
@export var reward_skills: Array[String] = ["handwerk"]


## Stimmt die geführte Reihenfolge? «sequence» = die gewählten Punkte.
func is_correct(sequence: PackedInt32Array) -> bool:
	var done := PackedInt32Array()
	for point_index: int in sequence:
		if not is_next(done, point_index):
			return false
		done.append(point_index)
	return done.size() == order.size()


## Darf dieser Punkt als Nächstes kommen? «done» = die schon gewählten Punkte.
func is_next(done: PackedInt32Array, point_index: int) -> bool:
	var step: int = order.find(point_index)
	return step >= 0 and _can_do(done, step)


## Der nächste Schritt (Nummer ab 0), -1 = fertig. Sind mehrere möglich, geht es mit dem Seil weiter, das in dieser Gruppe
## schon angefangen ist, sonst mit dem ersten.
func next_step(done: PackedInt32Array) -> int:
	var first: int = -1
	for step: int in order.size():
		if not _can_do(done, step):
			continue
		if not done.is_empty() and _is_same_part(step, order.find(done[-1])):
			return step
		if first < 0:
			first = step
	return first


# Alle früheren Gruppen fertig, und in der eigenen Gruppe alle früheren Schritte desselben Seils?
func _can_do(done: PackedInt32Array, step: int) -> bool:
	if order[step] in done:
		return false
	for earlier: int in step:
		if order[earlier] not in done and (step_groups[earlier] != step_groups[step] or _is_same_part(earlier, step)):
			return false
	return true


func _is_same_part(a: int, b: int) -> bool:
	return step_groups[a] == step_groups[b] and step_ropes[a] == step_ropes[b]


## Bis wohin ein Seil reicht, wenn die Punkte «done» gewählt sind.
func reach_after(rope_index: int, done: PackedInt32Array) -> int:
	var reach: int = ropes[rope_index].start_reach
	for step: int in order.size():
		if step_ropes[step] == rope_index and order[step] in done:
			reach = maxi(reach, step_reaches[step])
	return reach


## Wie fest der Knoten ist, wenn die Punkte «done» gewählt sind (0 = locker).
func layout_after(done: PackedInt32Array) -> int:
	var layout: int = 0
	for step: int in order.size():
		if order[step] in done:
			layout = maxi(layout, step_layouts[step])
	return layout


## Ist der Punkt gerade auf dem Brett? Gewählte sind weg, manche erscheinen erst, wenn der Knoten so weit ist.
func is_point_shown(done: PackedInt32Array, point_index: int) -> bool:
	return point_index not in done and done.size() >= step_shown_from[order.find(point_index)]


## Die Stangen von hinten nach vorne: Rechteck in Bretteinheiten, Höhe und Drehung um die Brettmitte (Bogenmass).
func get_poles() -> Array[Dictionary]:
	var middle: Vector2 = BOARD_SIZE * 0.5
	var rail := Rect2(-5, middle.y - prop_width * 0.5, BOARD_SIZE.x + 10, prop_width)
	match prop:
		Prop.POLE:
			return [_pole(_upright(prop_x), 0.0)]
		Prop.RAIL:
			return [_pole(Rect2(rail.position.x, 42 - prop_width * 0.5, rail.size.x, prop_width), 0.0)]
		Prop.TWO_POLES:
			return [_pole(_upright(middle.x), -1.0), _pole(rail, 1.0)]
		Prop.PARALLEL:
			return [_pole(_upright(middle.x - PARALLEL_GAP * 0.5), 0.0), _pole(_upright(middle.x + PARALLEL_GAP * 0.5), 0.0)]
		Prop.THREE:
			return [_pole(_upright(middle.x - THREE_GAP), 0.0), _pole(_upright(middle.x), 0.0), _pole(_upright(middle.x + THREE_GAP), 0.0)]
		Prop.CROSSED:
			return [_pole(_upright(middle.x), -1.0, deg_to_rad(-CROSSED_DEGREES)), _pole(_upright(middle.x), 1.0, deg_to_rad(CROSSED_DEGREES))]
	return []


func _upright(x: float) -> Rect2:
	return Rect2(x - prop_width * 0.5, -25, prop_width, BOARD_SIZE.y + 50)


func _pole(rect: Rect2, height: float, turn: float = 0.0) -> Dictionary:
	return {"rect": rect, "height": height, "turn": turn}


## Liegt dieser Punkt des Bretts auf der Stange?
static func is_on_pole(pole: Dictionary, point: Vector2) -> bool:
	var middle: Vector2 = BOARD_SIZE * 0.5
	return (pole.rect as Rect2).has_point((point - middle).rotated(-float(pole.turn)) + middle)
