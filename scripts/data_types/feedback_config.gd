# Rückmeldungen: Arten und Grenzen. Datei: data/balancing/feedback.tres.
class_name FeedbackConfig
extends Resource

## Art → Beschriftung im Fenster.
@export var kinds: Dictionary[String, String] = {}
@export var min_length: int = 5
@export var max_length: int = 1000
@export var pause_seconds: float = 20.0
## Grösser wird die Datei nicht.
@export var max_file_bytes: int = 2000000
