# Eine Art Sammelpunkt, z. B. «Totholz»: was man bekommt und wie schnell es nachwächst.
# Dateien in data/gathering/. Die Sammelpunkte in der Welt verweisen darauf.
class_name GatherSourceData
extends Resource

@export var id: String = ""
## Text im Hinweis, z. B. «Totholz sammeln».
@export var prompt_text: String = ""
## Was man bekommt.
@export var item: ItemData
## Wie viel pro Sammeln.
@export_range(1, 99) var amount: int = 1
## Nach so vielen Sekunden ist der Punkt wieder verfügbar (Konzept: 5 Minuten = 300 s).
@export_range(1.0, 3600.0, 1.0, "suffix:s") var respawn_seconds: float = 300.0
