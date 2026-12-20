# Ein Schritt in einem Handlungsbaustein (StoryPlotData). Der Geschichtenweber macht daraus ein
# oder zwei Quest-Ziele (scripts/quests/objectives/).
#
# Arten:
#   talk_giver      → Ziel «talk» bei der Figur, die die Geschichte ausgelöst hat
#   talk_wanderer   → Ziel «talk» bei der wandernden Figur am Ort
#   go_to_site      → Ziel «go_to» zum neuen Ort
#   interact_site   → Ziel «interact» an der Arbeitsstelle des Ortes
#   collect         → Ziel «collect» (Gegenstand im Rucksack haben)
#   bring_giver     → «collect» + «deliver» an die auslösende Figur
#   bring_wanderer  → «collect» + «deliver» an die wandernde Figur
class_name StoryPlotStep
extends Resource

@export_enum("talk_giver", "talk_wanderer", "go_to_site", "interact_site", "collect", "bring_giver",
	"bring_wanderer") var kind: String = "go_to_site"
## Text im Quest-Tracker; einer wird gewählt. Platzhalter wie im Thema, dazu {menge} und {gegenstand}.
@export var description_patterns: Array[String] = []
## Nur collect/bring: einer dieser Gegenstände wird verlangt …
@export var items: Array[ItemData] = []
## … in dieser Menge (zufällig dazwischen).
@export_range(1, 20) var amount_min: int = 1
@export_range(1, 20) var amount_max: int = 3
## Nur interact_site: Diesen Gegenstand findet man dabei (leer = nichts).
@export var grant_item: ItemData
