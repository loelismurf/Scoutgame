# Ein Abzeichen (Konzept 8.3). Dateien: data/badges/*.tres.
#
# Jedes Abzeichen hängt an einem Zähler («stat») des Spielers: erreicht der Zähler «amount», ist das
# Abzeichen verdient. Zähler führt der Server (Progression.add_stat), z. B.:
#   quests_completed, quest:<id>, rank, skill:<id>, good_deeds, crafted, built, gathered,
#   batzen_earned, location:<id>, knots_tied, story_chapter, jobs_done, discoveries, villages, discovery:<id>
# Neue Abzeichen brauchen keinen Code, solange es den Zähler schon gibt.
class_name BadgeData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## Bild aus assets/icons/badges/ (es gibt dort noch viele freie Motive).
@export var icon: Texture2D
@export_multiline var description: String = ""
@export_enum("geschichte", "faehigkeiten", "gute_taten", "entdeckung", "lager", "gemeinschaft", "freizeit",
	"geheim") var category: String = "geschichte"
## Name des Zählers (siehe oben).
@export var stat: String = ""
## Ab diesem Zählerstand ist das Abzeichen verdient.
@export var amount: int = 1
## Geheim: Name und Beschreibung erst nach dem Verdienen sichtbar.
@export var secret: bool = false
@export var order: int = 0
