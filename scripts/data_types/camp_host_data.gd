# Gastgeber offener Lager (Entscheid E-146): Leute im Land, die Lager für alle machen, die keine Abteilung haben, z. B. die
# Fuchsenrüti. Dateien: data/camps/hosts/. Welche Lager sie anbieten, steht in den Vorlagen (data/camps/templates/, Feld «host»).
#
# Anders als beim eigenen Lager plant man nichts und bringt nichts mit: Platz, Zelte, Essen und Programm kommen vom Gastgeber.
class_name CampHostData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## Leitet die Lager: Bei dieser Figur (oder an der Lagertafel mit derselben host_id) kann man mitmachen.
@export var leader_npc: String = ""
## Wer dabei ist (für die Lagerchronik).
@export var participants: Array[String] = []
## Erst nach dieser Aufgabe darf man mit (leer = immer).
@export var required_quest: String = ""
## Nur für Leute ohne eigene Abteilung.
@export var only_without_department: bool = true

@export_group("Orte")
## Bauplan des Lagerplatzes, und wo er steht: Ost–West (x), Nord–Süd (y) in Metern, Drehung in Grad (z).
@export var site_building: String = ""
@export var site_place: Vector3 = Vector3.ZERO
## Dasselbe für den Taufplatz am letzten Abend (E-144). Drehung 0 = das Lager liegt im Süden davon.
@export var baptism_building: String = ""
@export var baptism_place: Vector3 = Vector3.ZERO

@export_group("Abschluss")
## Aufgabe nach dem letzten Programmpunkt: abbauen und sich verabschieden.
@export var closing_quest: String = ""
@export var completion_xp: int = 100
@export var completion_batzen: int = 0
@export var completion_skills: Array[String] = []

@export_group("Texte")
## Steht zuoberst im Fenster.
@export_multiline var welcome: String = ""
## Wenn man die Ausbildung noch nicht fertig hat.
@export_multiline var too_early: String = ""
## Wenn man schon eine Abteilung hat.
@export_multiline var has_department: String = ""


## Lage eines der festen Plätze in der Szene (Höhe 0, den Boden sucht der Server).
static func placed(place: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(place.z)), WorldPosition.new(place.x, 0.0, place.y).scene())
