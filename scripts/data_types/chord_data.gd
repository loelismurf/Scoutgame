# Ein Gitarrengriff (data/chords/*.tres). Geschrieben von tools/songs/import_songs.py aus tools/songs/griffe.txt.
class_name ChordData
extends Resource

@export var id: String = ""
## So steht er über dem Text, z. B. «F#m». Schweizer Schreibweise: H und B.
@export var chord_name: String = ""
@export var order: int = 0
## Bund je Saite, von der tiefen E- zur hohen e-Saite: 0 = leere Saite, -1 = klingt nicht.
@export var frets: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])


func is_muted(string_index: int) -> bool:
	return frets[string_index] < 0
