# Eine Einstellung der Einleitung: Die Kamera gleitet von A nach B, dazu steht unten ein Satz.
# Alle Orte sind Weltpunkte; y zählt ab dem Boden an dieser Stelle.
class_name IntroShot
extends Resource

@export_multiline var text: String = ""
@export_range(1.0, 20.0, 0.5, "suffix:s") var seconds: float = 6.0
## Geräusch zu Beginn (Namen wie in Sounds, z. B. «owl»). Leer = keines.
@export var sound: StringName = &""
@export_group("Kamera")
@export var from_position: Vector3
@export var from_target: Vector3
@export var to_position: Vector3
@export var to_target: Vector3
## Am Schluss hinter der Figur landen, statt bei to_position (für die letzte Einstellung).
@export var ends_at_player: bool = false
