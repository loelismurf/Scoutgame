# Ein Abzeichen (Konzept 8.3). Dateien: data/badges/*.tres.
#
# Jedes Abzeichen hängt an einem Zähler («stat») des Spielers: erreicht der Zähler «amount», ist das
# Abzeichen verdient. Zähler führt der Server (Progression.add_stat), z. B.:
#   quests_completed, quest:<id>, rank, skill:<id>, good_deeds, crafted, built, gathered,
#   batzen_earned, location:<id>, knots_tied, story_chapter, jobs_done, discoveries, villages, discovery:<id>
# Alle Zähler: documentation/gameplay/abzeichen.md.
#
# Abzeichen mit Aufgabenliste («tasks») sind verdient, wenn jede Aufgabe erfüllt ist; stat und amount bleiben dann leer.
# So sind die Abzeichen der vier Stufen gebaut (Spezabzeichen und Etappen).
# Neue Abzeichen brauchen keinen Code, solange es den Zähler schon gibt.
class_name BadgeData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## Bild aus assets/icons/badges/ (es gibt dort noch viele freie Motive).
@export var icon: Texture2D
@export_multiline var description: String = ""
@export_enum("geschichte", "faehigkeiten", "gute_taten", "entdeckung", "lager", "gemeinschaft", "freizeit",
	"geheim", "stufen") var category: String = "geschichte"
## Name des Zählers (siehe oben).
@export var stat: String = ""
## Ab diesem Zählerstand ist das Abzeichen verdient.
@export var amount: int = 1
## Geheim: Name und Beschreibung erst nach dem Verdienen sichtbar.
@export var secret: bool = false
@export var order: int = 0

@export_group("Stufen")
## Stufe, zu der das Abzeichen gehört: wolf, pfadi, pio oder rover (leer = allgemeiner Erfolg).
@export var stage: String = ""
## Pfad innerhalb der Stufe: spez (Spezabzeichen) oder etappe.
@export var path: String = ""
## Beziehung (Farbe) eines Spezabzeichens, siehe RELATIONS.
@export var relation: String = ""
@export var tasks: Array[BadgeTask] = []

const STAGES: Array[String] = ["wolf", "pfadi", "pio", "rover"]
const RELATIONS: Array[String] = ["koerper", "persoenlichkeit", "umwelt", "mitmenschen", "spirituelles"]


## Ist das Abzeichen mit diesen Zählerständen verdient?
func is_reached(progression: Progression) -> bool:
	if tasks.is_empty():
		return progression.get_stat(stat) >= amount
	return tasks_done(progression) == tasks.size()


## Ist es eine Etappe? Die höchste verdiente trägt man am Ärmel.
func is_step() -> bool:
	return path == "etappe"


func tasks_done(progression: Progression) -> int:
	var done: int = 0
	for task: BadgeTask in tasks:
		if progression.get_stat(task.stat) >= task.amount:
			done += 1
	return done


## Name einer Stufe für die Anzeige (noch nicht übersetzt).
static func stage_name(stage_id: String) -> String:
	return {"wolf": "Wolfstufe", "pfadi": "Pfadistufe", "pio": "Piostufe", "rover": "Roverstufe"}.get(stage_id, "")
