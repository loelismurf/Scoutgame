# Die Einleitung beim allerersten Start (scripts/story/arrival_intro.gd). Datei: data/intro/ankunft.tres.
class_name IntroData
extends Resource

@export var shots: Array[IntroShot] = []
## Sie läuft nur, solange diese Aufgabe beim ersten Ziel steht …
@export var quest_id: String = "main_1_1"
## … und die Figur noch so nahe beim Ankunftsort ist (sonst käme sie bei jedem Laden wieder).
@export_range(1.0, 50.0, 1.0, "suffix:m") var start_radius: float = 6.0
## Überblendung zwischen zwei Einstellungen.
@export_range(0.0, 2.0, 0.1, "suffix:s") var fade_seconds: float = 0.4
## Erst nach so vielen Sekunden überspringt eine Taste (damit der letzte Tastendruck im Spiel sie nicht gleich wegklickt).
@export_range(0.0, 3.0, 0.1, "suffix:s") var skip_after_seconds: float = 0.0
