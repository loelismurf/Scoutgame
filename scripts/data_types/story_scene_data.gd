# Eine Filmszene mitten in der Geschichte (data/story/scenes/*.tres): Sie kommt, sobald eine Aufgabe bei einem
# bestimmten Ziel ankommt. Gespielt wird sie von StoryScenes, die Bilder stehen in shots (IntroData).
class_name StorySceneData
extends IntroData

## Sobald quest_id bei diesem Ziel ankommt (0 = erstes Ziel, 99 = Aufgabe erledigt).
@export var step: int = 1
## Wovon place und die Kamerapunkte gemessen sind: das eigene Ding dieser Gruppe, z. B. «baptism_sites» (dreht sich mit).
## Leer = Punkte der Welt.
@export var anchor: StringName = &""
## Nur für wen in der Nähe ist: Mitte und Umkreis (in einer Spielgruppe kann jemand anderswo sein).
@export var place: Vector3
@export_range(5.0, 200.0, 1.0, "suffix:m") var within: float = 40.0
