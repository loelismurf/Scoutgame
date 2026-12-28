# Werte für das Arbeiten mit Beil und Säge (WorkGame). Datei: data/balancing/work_game.tres.
class_name WorkGameConfig
extends Resource

@export_group("Beil: im richtigen Moment zuschlagen")
## So lange braucht der Balken von einem Ende zum anderen.
@export_range(0.3, 5.0, 0.05, "suffix:s") var sweep_seconds: float = 1.2
## Breite des Zielfelds und des Rands auf jeder Seite (Anteil des ganzen Balkens).
@export_range(0.02, 0.8, 0.01) var target_width: float = 0.2
@export_range(0.0, 0.4, 0.01) var edge_width: float = 0.08
## Zwischen diesen Stellen liegt die Mitte des Zielfelds, bei jedem Schlag woanders (0 = links, 1 = rechts).
@export var target_range: Vector2 = Vector2(0.25, 0.85)
## So viel zählt ein Schlag am Rand (ein guter zählt 1, daneben 0).
@export_range(0.0, 1.0, 0.05) var edge_quality: float = 0.4

@export_group("Säge: ziehen und stossen")
## Tempo der Säge (1 = wie die Bewegung im Modell, ein Zug hin und her in 1.5 s).
@export_range(0.2, 3.0, 0.05) var saw_speed: float = 1.0
## Richtig gedrückt während dieses Anteils eines Zugs: ab x zählt der Zug etwas, ab y ganz.
@export var saw_share: Vector2 = Vector2(0.6, 0.85)

@export_group("Beide")
## Drückt man so lange nichts, legt die Figur das Werkzeug weg.
@export_range(1.0, 60.0, 0.5, "suffix:s") var idle_seconds: float = 8.0
