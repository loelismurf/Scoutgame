# Ein Entdeckungsort, z. B. «Alter Hochsitz» oder «Gipfel des Grauhorns» (Konzept 2: Entdeckerfreude).
# Dateien in data/discoveries/. In der Welt steht dazu ein DiscoverySpot (scripts/world/discovery_spot.gd).
#
# Wer den Ort zum ersten Mal betritt, bekommt Erfahrung und ein Banner «Entdeckt!». Jeder Ort zählt pro
# Spieler nur einmal (Zähler «discovery:<id>» im Fortschritt, Zähler «discoveries» für die Abzeichen).
class_name DiscoveryData
extends Resource

@export var id: String = ""
## Name im Banner und auf der Karte.
@export var display_name: String = ""
## Ein, zwei Sätze, die beim Entdecken erscheinen – was gibt es hier zu sehen oder zu erfahren?
@export_multiline var description: String = ""
## Erfahrung beim ersten Besuch (Richtwert: 20, schwer erreichbare Orte mehr).
@export_range(0, 200) var reward_xp: int = 20
## Diese Fähigkeiten bekommen die Erfahrung (IDs aus data/skills/).
@export var reward_skills: Array[String] = ["orientierung"]
## Zähler im Fortschritt, der dabei um eins steigt: «discoveries» (Orte im Tannental) oder «villages» (Dörfer).
@export var counter: String = "discoveries"
## Geräusch zum Banner (ID aus data/sounds/).
@export var sound: StringName = &"discovery"
