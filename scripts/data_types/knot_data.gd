# Ein Knoten für das Knoten-Minispiel (Konzept 5, «Knotenkunde»). Dateien: data/knots/*.tres.
# Die Seile haben einen festen Weg (KnotRope). Jeder Schritt führt ein Seilende auf diesem Weg weiter bis zum
# nächsten Punkt. Die richtige Reihenfolge der Punkte steht in «order», der Server prüft sie (Server.request_tie_knot).
# Die Wege zeichnet tools/data/make_knot_data.py; tests/unit/test_knot_shapes.gd prüft jede Kreuzung.
class_name KnotData
extends Resource

## Was auf dem Brett liegt, um das der Knoten geknüpft wird.
## POLE = senkrecht, TWO_POLES = rechtwinklig gekreuzt, PARALLEL und THREE = nebeneinander, CROSSED = schief gekreuzt,
## RAIL = waagrecht.
enum Prop { NONE, POLE, TWO_POLES, PARALLEL, CROSSED, THREE, RAIL }

## Grösse des Bretts in Bretteinheiten.
const BOARD_SIZE: Vector2 = Vector2(150, 100)
## Schritt ohne Seilende: Der ganze Knoten wird festgezogen (Wert in «step_ropes»).
const TIGHTEN: int = -1
## Drehung der beiden schief gekreuzten Stangen (Grad, nach links und rechts).
const CROSSED_DEGREES: float = 18.0
## Abstand der Stangenmitten bei PARALLEL und THREE.
const PARALLEL_GAP: float = 17.0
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
## Bei diesem Schritt (Nummer ab 0) zieht sich alles zusammen, z. B. beim Würgen eines Bundes. -1 = nur beim Festziehen.
@export var tighten_step: int = -1
## Bis zu welchem Punkt seines Wegs das Seil nach dem Schritt reicht.
@export var step_reaches: PackedInt32Array = PackedInt32Array()
## Anleitung zu jedem Schritt (gleich viele wie «order»).
@export var step_texts: Array[String] = []
## Belohnung beim Knüpfen (weniger bei häufiger Wiederholung in derselben Woche).
@export var reward_xp: int = 20
@export var reward_skills: Array[String] = ["handwerk"]


## Stimmt die geführte Reihenfolge?
func is_correct(sequence: PackedInt32Array) -> bool:
	return sequence == order


## Ist dieser Punkt der richtige als Nächstes (nach «done» richtigen Schritten)?
func is_next(done: int, point_index: int) -> bool:
	return done < order.size() and order[done] == point_index


## Bis wohin ein Seil nach «done» Schritten reicht.
func reach_after(rope_index: int, done: int) -> int:
	var reach: int = ropes[rope_index].start_reach
	for step: int in done:
		if step_ropes[step] == rope_index:
			reach = step_reaches[step]
	return reach


## Ist der Knoten nach «done» Schritten festgezogen?
func is_tight_after(done: int) -> bool:
	return TIGHTEN in step_ropes.slice(0, done) or (tighten_step >= 0 and done > tighten_step)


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
