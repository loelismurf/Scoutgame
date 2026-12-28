# Eine Wachstumsgrösse eines Baums (HarvestData.growth): vom Schössling bis zum ausgewachsenen Baum.
class_name GrowthStage
extends Resource

## Grösse im Vergleich zum ausgewachsenen Baum (1 = voll).
@export_range(0.05, 1.0, 0.05) var scale: float = 1.0
## Anteil am Material und an den Schlägen (0 = ein Schlag, kein Material).
@export_range(0.0, 1.0, 0.05) var yield_factor: float = 1.0
## So klein, dass man ihn anders abbaut, z. B. von Hand abbrechen (leer = HarvestData.first_step). Dann bleibt kein Stamm liegen.
@export var own_step: HarvestStep
## Stösst man an den Stamm? Kleine Bäume lassen einen durch.
@export var solid: bool = true
