# Ein Knoten für das Knoten-Minispiel (Konzept 5, «Knotenkunde»). Dateien: data/knots/*.tres.
# Das Seilende wird Punkt für Punkt geführt: Die Punkte liegen auf einem Brett (Koordinaten 0–1),
# die richtige Reihenfolge steht in «order». Der Server prüft die Reihenfolge (Server.request_tie_knot).
class_name KnotData
extends Resource

## Was auf dem Brett liegt, um das der Knoten geknüpft wird.
enum Prop { NONE, POLE, RING, TWO_ROPES, TWO_POLES }

@export var id: String = ""
@export var display_name: String = ""
## Reihenfolge in der Knotenkunde (1 = zuerst). Ein Knoten ist erst nach dem vorigen lernbar.
@export var order_index: int = 1
## Wofür man ihn braucht (wird im Fenster angezeigt).
@export_multiline var use_text: String = ""
@export var prop: Prop = Prop.NONE
## Wo das Seil beginnt (0–1 auf dem Brett).
@export var rope_start: Vector2 = Vector2(0.1, 0.5)
## Die Punkte auf dem Brett (0–1).
@export var points: PackedVector2Array = PackedVector2Array()
## Kurzer Text an jedem Punkt («über», «unter», «um den Pfahl» …).
@export var point_labels: Array[String] = []
## Richtige Reihenfolge der Punkte (Indizes in «points»).
@export var order: PackedInt32Array = PackedInt32Array()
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
