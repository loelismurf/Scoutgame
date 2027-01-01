# Eine Runde für die Testwelt: Was wird gespielt, und wo? Dateien: data/testing/rounds/*.tres, gestartet über TestSetup.round_data.
# Alle Orte sind Stellen im Tannental (x nach Osten, y nach Süden auf der Karte, in Metern). Die Höhe kommt vom Boden.
class_name RoundData
extends Resource

enum Kind {
	## Kiwi rennt weg, man muss dreimal einholen.
	HARE,
	## Ein Bündel ins Versteck bringen, ein Zöllner passt auf.
	SMUGGLER,
}

@export var id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.HARE
## Steht während des Countdowns gross im Bild.
@export var goal_text: String = ""
## Nach so vielen Sekunden ist die Runde vorbei.
@export_range(10.0, 900.0, 5.0, "suffix:s") var time_limit: float = 180.0

## Wer spielt dagegen? Name und Aussehen.
@export var opponent: NpcData

@export_group("Ort")
## Hier beginnt die eigene Figur.
@export var start: Vector2 = Vector2.ZERO
## Mitte des Spielfelds.
@export var center: Vector2 = Vector2.ZERO
## Kiwi bleibt in diesem Umkreis. Wer weit darüber hinausgeht, beendet die Runde.
@export_range(10.0, 300.0, 1.0, "suffix:m") var radius: float = 40.0
## Hier beginnt die Gegenseite. Der Zöllner geht diese Punkte der Reihe nach ab.
@export var opponent_points: Array[Vector2] = []
## Ziel (nur Schmuggler).
@export var goal: Vector2 = Vector2.ZERO
## Gebüsche zum Verstecken und Heuballen, die die Sicht verdecken.
@export var bushes: Array[Vector2] = []
@export var bales: Array[Vector2] = []
