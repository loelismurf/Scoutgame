# Werte fürs Schenken und Tauschen (TradeService). Datei: data/balancing/trade.tres.
class_name TradeConfig
extends Resource

## So nah muss man beieinander stehen. Geht jemand weiter weg, ist der Tausch zu Ende.
@export_range(2.0, 50.0, 0.5, "suffix:m") var max_distance: float = 10.0
## So viele verschiedene Dinge darf eine Person auf einmal hinlegen.
@export_range(1, 24) var max_kinds: int = 8
## Erfahrung, wenn man jemandem zum ersten Mal etwas schenkt. Nur einmal pro Person, damit niemand Holz im Kreis herumreicht.
@export_range(0, 200) var first_gift_xp: int = 20
## Auf diese Fähigkeiten verteilt sich die Erfahrung (SkillData.id).
@export var first_gift_skills: Array[String] = ["team"]
