# Ein Lied für die Lagerfeuer-Gitarre (data/songs/*.tres). Alle Melodien sind selbst geschrieben.
class_name SongData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var order: int = 0
## Schläge pro Minute.
@export_range(40, 200) var tempo: int = 90
## Töne: x = Schlag (0 = Anfang), y = Saite (0 = G, 1 = D, 2 = A, 3 = E), z = Halbtöne über der leeren Saite.
@export var notes: PackedVector3Array = PackedVector3Array()
@export_range(0, 100) var reward_xp: int = 15


## Zeitpunkt eines Tons in Sekunden ab dem ersten Schlag.
func seconds_of(note_index: int) -> float:
	return notes[note_index].x * 60.0 / tempo


func length_seconds() -> float:
	return seconds_of(notes.size() - 1) if not notes.is_empty() else 0.0
