# Eine Tätigkeit von Hand: Welche Bewegung macht die Figur, und welches Werkzeug hält sie dabei? Dateien: data/handwork/*.tres.
#
# Neue Arbeitsstelle: ihre Kennung bei der passenden Tätigkeit unter «used_at» eintragen, mehr braucht es nicht.
# Fürs Sammeln (Melken, Scheren, Pilze …) steht dasselbe im Arbeitsschritt: HarvestStep.hand_move und hand_tool.
class_name Handwork
extends Resource

## Eindeutiger Schlüssel, z. B. «haemmern».
@export var id: String = ""
## Bewegung der Figur (FigureMoves).
@export var move: StringName = &"use"
## Werkzeug in der Hand (data/work_tools/). Es liegt am Ort bereit, im Rucksack braucht es niemand. Leer = von Hand.
@export var tool: ItemData
## So lange arbeitet die Figur. 0 = die Bewegung einmal.
@export_range(0.0, 10.0, 0.1, "suffix:s") var seconds: float = 0.0
## Wo man so arbeitet: Kennungen von Arbeitsstellen (TaskSpot.interaction_id; «abfall_bach_*» = alle, die so beginnen),
## «craft:<station_id>» beim Herstellen und «horse:<was>» bei der Pferdepflege.
@export var used_at: Array[String] = []


func fits(place: String) -> bool:
	return used_at.any(func(pattern: String) -> bool: return place.match(pattern))
