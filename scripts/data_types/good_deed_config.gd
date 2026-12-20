# Regeln des Gute-Tat-Bretts (Konzept 6.5). Datei: data/balancing/good_deeds.tres.
class_name GoodDeedConfig
extends Resource

## So viele Aufgaben hängen beim allerersten Besuch.
@export var start_count: int = 0
## So viele kommen pro neuem Tag (04:00) dazu.
@export var per_day: int = 0
## Höchstens so viele hängen gleichzeitig.
@export var max_count: int = 0
## Batzen pro guter Tat (bewusst wenig: Helfen ist kein Job).
@export var batzen_per_deed: int = 0
