# Werte für Anfragen von Person zu Person (AskService). Datei: data/balancing/asks.tres.
class_name AskConfig
extends Resource

## So lange kann man antworten.
@export_range(5.0, 120.0, 1.0, "suffix:s") var answer_seconds: float = 30.0
## So lange muss man nach einer Anfrage warten, bis man wieder fragen darf.
@export_range(0.0, 120.0, 1.0, "suffix:s") var pause_seconds: float = 10.0
