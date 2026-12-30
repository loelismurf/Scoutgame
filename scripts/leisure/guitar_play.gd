# Ein laufendes Lied mit Griffen (fortgeschrittener Modus): Links hält man den Griff, rechts zupft man eine Saite oder
# schlägt alle an. Es zählt nur, wenn Griff, Saite und Zeitpunkt stimmen. Nur Rechnung, keine Anzeige.
class_name GuitarPlay
extends SongPlay

const STRING_COUNT: int = 6

## Beim letzten Versuch stimmte der Zeitpunkt, aber nicht der Griff.
var was_wrong_chord: bool = false


func event_count() -> int:
	return song.strokes.size()


func seconds_of(index: int) -> float:
	return song.to_seconds(song.strokes[index].x)


## Diesen Griff braucht der Anschlag.
func chord_of(index: int) -> String:
	return song.chord_at(song.strokes[index].x)


func is_strum(index: int) -> bool:
	return int(song.strokes[index].y) == SongData.STRUM


## Eine Saite gezupft, während die linke Hand chord_id greift. Gibt den getroffenen Anschlag zurück (−1 = daneben).
func pluck(string_index: int, chord_id: String) -> int:
	return _play(string_index, chord_id)


## Alle Saiten angeschlagen.
func strum(chord_id: String) -> int:
	return _play(SongData.STRUM, chord_id)


## Der nächste offene Anschlag, der noch zu treffen ist (−1 = keiner mehr).
func next_open() -> int:
	for index: int in event_count():
		if results[index] == Hit.NONE and not is_missed(index):
			return index
	return -1


func _play(wanted: int, chord_id: String) -> int:
	was_wrong_chord = false
	var index: int = find_open(wanted)
	if index >= 0 and chord_of(index) != chord_id:
		was_wrong_chord = true
		return -1
	if index >= 0:
		mark_hit(index)
	return index


func _lane_of(index: int) -> int:
	return int(song.strokes[index].y)
