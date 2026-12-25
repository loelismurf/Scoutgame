# Eine Art Sammelpunkt, z. B. «Totholz»: was man bekommt, wie viele Schläge es braucht (HarvestStep) und
# wie schnell es nachwächst. Dateien in data/gathering/. Die Sammelpunkte in der Welt verweisen darauf.
# Beeren und Brennnesseln brauchen einen Griff, Totholz und Steinhaufen mehrere Schläge.
class_name GatherSourceData
extends HarvestStep

@export var id: String = ""
## Wo man das findet, für die Anzeige beim Gegenstand (ItemSources), z. B. «Totholz am Boden im Wald».
@export var find_text: String = ""
## Nach so vielen Sekunden ist der Punkt wieder verfügbar (Konzept: 5 Minuten = 300 s).
@export_range(1.0, 3600.0, 1.0, "suffix:s") var respawn_seconds: float = 300.0
