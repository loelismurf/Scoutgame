# Ein Lied für die Lagerfeuer-Gitarre (data/songs/*.tres). Geschrieben von tools/songs/import_songs.py aus den Textdateien
# in tools/songs/lieder/ (Anleitung: documentation/gameplay/lieder-importieren.md).
class_name SongData
extends Resource

## Anschlag über alle Saiten (in strokes statt einer Saitennummer).
const STRUM: int = -1

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var order: int = 0
## Schläge pro Minute.
@export_range(40, 200) var tempo: int = 90
## Einfacher Modus: x = Schlag (0 = Anfang), y = Saite (0 = G, 1 = D, 2 = A, 3 = E), z = Halbtöne über der leeren Saite.
## Leer = das Lied gibt es nur mit Griffen.
@export var notes: PackedVector3Array = PackedVector3Array()
@export_range(0, 100) var reward_xp: int = 15

@export_group("Rondo")
## true = steht nur im Rondo; false = Grundlied, das alle von Anfang an spielen können.
@export var in_songbook: bool = false
@export var page: int = 0
## true = nur für Leute, die das gedruckte Rondo besitzen (Antwort im Profil, E-161).
@export var needs_printed_book: bool = false
## true = nur bei «Mit Griffen» wählbar; notes klingt dort als leise Melodie zu getroffenen Anschlägen.
@export var chords_only: bool = false
## Mit Griffen: x = Schlag, y = Saite (0 = tiefe E-Saite … 5 = hohe e-Saite) oder STRUM.
@export var strokes: PackedVector2Array = PackedVector2Array()
## Griffe (ChordData.id) und der Schlag, ab dem sie gelten.
@export var chord_ids: PackedStringArray = PackedStringArray()
@export var chord_beats: PackedFloat32Array = PackedFloat32Array()
## Textzeilen und der Schlag, ab dem sie gesungen werden.
@export var lyrics: PackedStringArray = PackedStringArray()
@export var lyric_beats: PackedFloat32Array = PackedFloat32Array()
## Woher das Lied kommt und warum wir es verwenden dürfen.
@export var source: String = ""
@export var rights: String = ""


## Kann man das Lied in diesem Modus spielen?
func is_playable(with_chords: bool) -> bool:
	return not strokes.is_empty() if with_chords else not notes.is_empty() and not chords_only


## Zeitpunkt eines Tons in Sekunden ab dem ersten Schlag.
func seconds_of(note_index: int) -> float:
	return to_seconds(notes[note_index].x)


func length_seconds() -> float:
	return seconds_of(notes.size() - 1) if not notes.is_empty() else 0.0


func to_seconds(beat: float) -> float:
	return beat * 60.0 / tempo


## Welcher Griff gilt bei diesem Schlag? Leer = noch keiner.
func chord_at(beat: float) -> String:
	var index: int = _last_before(chord_beats, beat)
	return chord_ids[index] if index >= 0 else ""


## Nummer der Textzeile bei diesem Schlag (−1 = vor der ersten).
func lyric_at(beat: float) -> int:
	return _last_before(lyric_beats, beat)


## Alle Griffe dieses Lieds, jeder einmal, in der Reihenfolge, in der sie vorkommen.
func used_chords() -> Array[String]:
	var result: Array[String] = []
	for chord_id: String in chord_ids:
		if not chord_id in result:
			result.append(chord_id)
	return result


static func _last_before(beats: PackedFloat32Array, beat: float) -> int:
	for index: int in range(beats.size() - 1, -1, -1):
		if beats[index] <= beat + 0.001:
			return index
	return -1
