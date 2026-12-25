# Liste der Tastenhinweise. Datei: data/balancing/key_hints.tres.
class_name KeyHintConfig
extends Resource

## Hinweise in der Reihenfolge, in der sie kommen. Einer, der noch nicht passt, wird übersprungen und kommt später.
@export var hints: Array[KeyHintData] = []
## Pause zwischen zwei Hinweisen.
@export_range(0.0, 60.0, 0.5, "suffix:s") var pause_seconds: float = 3.0
