# Ein Handlungsbaustein: der Ablauf EINER Episode der endlosen Geschichte oder eines Entdeckungsortes.
# Dateien: data/story/endless/plots/*.tres. Der Geschichtenweber kombiniert ihn mit Thema, Ort und Figuren.
#
# Rollen: «opening» (erste Episode einer Geschichte), «middle», «finale» (letzte Episode),
# «discovery» (Entdeckungsort in der offenen Welt – dort gibt es keine auslösende Figur,
# also keine Schritte talk_giver/bring_giver). Regeln (geprüft in tests/unit/test_endless_story.gd):
# mindestens zwei verschiedene Zieltypen, höchstens ein Sammelschritt (collect/bring_…).
class_name StoryPlotData
extends Resource

## Eindeutiger Schlüssel, z. B. «spurensuche».
@export var id: String = ""
## Für welche Stellen der Geschichte der Baustein passt.
@export var roles: Array[String] = ["middle"]
## Titel der Episode; einer wird gewählt. Platzhalter wie im Thema (StoryThemeData).
@export var title_patterns: Array[String] = []
## Was zu Beginn erzählt wird.
@export var offer_patterns: Array[String] = []
## Was am Ende erzählt wird (vor der Überleitung des Themas).
@export var completion_patterns: Array[String] = []
## Die Schritte der Reihe nach.
@export var steps: Array[StoryPlotStep] = []
## Nur an diesen Ortsarten (StorySiteData.id); leer = überall.
@export var site_kinds: Array[String] = []
## Führen Fussspuren im Boden zum Ort? (Spurensuche)
@export var shows_tracks: bool = false
## Fähigkeiten für Entdeckungsorte (bei Episoden zählen die des Themas).
@export var reward_skills: Array[String] = []


## Braucht der Baustein eine wandernde Figur am Ort?
func needs_wanderer() -> bool:
	for step: StoryPlotStep in steps:
		if step.kind in ["talk_wanderer", "bring_wanderer"]:
			return true
	return false
