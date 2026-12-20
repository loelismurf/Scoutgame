# Regeln für Spielgruppen, Gruppenquests, Koop-Missionen und NPC-Begleiter (Konzept Balancing 6:
# Gruppenvorteil höchstens ca. 20 %). Datei: data/balancing/groups.tres.
class_name GroupConfig
extends Resource

@export_group("Spielgruppen")
@export var max_size: int = 6
## Einladen nur, wer in dieser Entfernung (m) steht.
@export var invite_radius: float = 30.0
## Einzelaktionen (ansprechen, benutzen) zählen für Gruppenmitglieder in dieser Entfernung (m).
@export var share_radius: float = 30.0
## Teamwork-Bonus auf XP von Gruppenquests nach Anzahl Anwesender: [allein, 2, 3, ab 4].
@export var teamwork_bonus: Array[float] = [0.0, 0.10, 0.15, 0.20]

@export_group("NPC-Begleiter")
## Gehgeschwindigkeit der Begleiter (m/s) – etwas langsamer als die Spielfigur.
@export var companion_speed: float = 3.6
## Abstand hinter der Spielfigur beim Folgen (m).
@export var companion_follow_distance: float = 2.2
## Weiter weg als das: Begleiter holt auf (erscheint hinter der Spielfigur).
@export var companion_catch_up_distance: float = 40.0

@export_group("Koop-Mission Seilbrücke")
## Material für die Seilbrücke (Gegenstand → Menge).
@export var bridge_costs: Dictionary = {"seil": 4, "holz": 6}
## Diesen Knoten muss man können (Knotenkunde).
@export var bridge_knot: String = "mastwurf"
## So lange hält jemand das Seil am anderen Ufer (Sekunden).
@export var hold_seconds: float = 60.0
## So lange steht die Übungsbrücke, dann wird sie wieder abgebaut (Minuten, «Leave no trace»).
@export var bridge_minutes: float = 20.0
