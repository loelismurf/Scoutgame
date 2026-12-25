# Ein Knoten für das Knoten-Minispiel (Konzept 5, «Knotenkunde»). Dateien: data/knots/*.tres.
# Die Seile haben einen festen Weg (KnotRope). Jeder Schritt führt ein Seilende auf diesem Weg weiter bis zum
# nächsten Punkt. Die richtige Reihenfolge der Punkte steht in «order», der Server prüft sie (Server.request_tie_knot).
# Die Wege zeichnet tools/data/make_knot_data.py; tests/unit/test_knot_shapes.gd prüft jede Kreuzung.
class_name KnotData
extends Resource

## Was auf dem Brett liegt, um das der Knoten geknüpft wird.
enum Prop { NONE, POLE, TWO_POLES }

## Grösse des Bretts in Bretteinheiten.
const BOARD_SIZE: Vector2 = Vector2(150, 100)
## Schritt ohne Seilende: Der ganze Knoten wird festgezogen (Wert in «step_ropes»).
const TIGHTEN: int = -1

@export var id: String = ""
@export var display_name: String = ""
## Reihenfolge in der Knotenkunde (1 = zuerst). Ein Knoten ist erst nach dem vorigen lernbar.
@export var order_index: int = 1
## Wofür man ihn braucht (wird im Fenster angezeigt).
@export_multiline var use_text: String = ""
@export var prop: Prop = Prop.NONE
## Dicke der Stange(n) in Bretteinheiten.
@export var prop_width: float = 22.0
@export var ropes: Array[KnotRope] = []
## Die Punkte zum Anklicken (Bretteinheiten).
@export var points: PackedVector2Array = PackedVector2Array()
## Kurzer Text an jedem Punkt («hinten herum», «durch die Schlaufe» …).
@export var point_labels: Array[String] = []
## Richtige Reihenfolge der Punkte (Indizes in «points»).
@export var order: PackedInt32Array = PackedInt32Array()
## Welches Seil jeder Schritt bewegt (Index in «ropes»), TIGHTEN = festziehen.
@export var step_ropes: PackedInt32Array = PackedInt32Array()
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
	return TIGHTEN in step_ropes.slice(0, done)


## Die Stangen: Rechteck in Bretteinheiten und Höhe, von hinten nach vorne.
func get_poles() -> Array[Dictionary]:
	var middle: Vector2 = BOARD_SIZE * 0.5
	var upright := Rect2(middle.x - prop_width * 0.5, -5, prop_width, BOARD_SIZE.y + 10)
	match prop:
		Prop.POLE:
			return [{"rect": upright, "height": 0.0}]
		Prop.TWO_POLES:
			var cross := Rect2(-5, middle.y - prop_width * 0.5, BOARD_SIZE.x + 10, prop_width)
			return [{"rect": upright, "height": -1.0}, {"rect": cross, "height": 1.0}]
	return []
