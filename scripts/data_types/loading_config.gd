# Einstellungen des Ladebilds (scripts/ui/loading_screen.gd). Datei: data/balancing/loading.tres.
class_name LoadingConfig
extends Resource

## So weit rund um die Figur muss die Landschaft fertig sein, bevor das Ladebild verschwindet. Weiter weg entsteht sie danach.
@export_range(50.0, 1000.0, 10.0, "suffix:m") var ready_distance: float = 300.0
## Länger wartet das Ladebild nach dem Öffnen der Welt nie (für sehr langsame Computer).
@export_range(1.0, 120.0, 1.0, "suffix:s") var max_wait_seconds: float = 30.0
## Szenen in diesen Ordnern tauchen erst später im Spiel auf. Ihre Shader werden schon beim Laden vorbereitet (ShaderWarmup).
@export var warm_folders: Array[String] = []
## Länger dauert das nach dem Laden dieser Szenen nie.
@export_range(1.0, 120.0, 1.0, "suffix:s") var max_warm_seconds: float = 30.0
## So lange blendet das Ladebild aus.
@export_range(0.0, 3.0, 0.1, "suffix:s") var fade_seconds: float = 0.6
## Nach so vielen Sekunden kommt der nächste Tipp.
@export_range(1.0, 30.0, 0.5, "suffix:s") var tip_seconds: float = 6.0
## Tipps unter dem Balken, in zufälliger Reihenfolge.
@export_multiline var tips: Array[String] = []
## Dazu diese, wenn man mit Tastatur spielt. {key:toggle_key_help} nennt die Taste.
@export_multiline var key_tips: Array[String] = []
