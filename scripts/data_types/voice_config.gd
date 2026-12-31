# Werte für die gesprochenen Dialoge. Datei: data/balancing/voices.tres. Die Stimmen selbst: data/voices/voices.json.
class_name VoiceConfig
extends Resource

## Pause zwischen zwei Absätzen.
@export_range(0.0, 3.0, 0.05, "suffix:s") var pause_seconds: float = 0.45
## So lange bleibt ein Bild einer Zwischenszene stehen, nachdem die Erzählstimme fertig ist.
@export_range(0.0, 5.0, 0.1, "suffix:s") var scene_rest_seconds: float = 1.0
## Bis hierhin ist eine Figur gleich laut, danach wird sie leiser.
@export_range(0.5, 50.0, 0.5, "suffix:m") var full_volume_distance: float = 6.0
## Weiter weg hört man sie nicht mehr.
@export_range(2.0, 100.0, 1.0, "suffix:m") var reach: float = 30.0
## Höhe des Mundes über dem Boden.
@export_range(0.0, 3.0, 0.05, "suffix:m") var mouth_height: float = 1.5
## Diese Figur spricht zur Probe, wenn man den Regler «Stimmen» bewegt.
@export var sample_npc: String = "npc_eule"
