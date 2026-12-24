# Ein laufendes Lied: welche Töne kommen, welche wurden getroffen. Nur Rechnung, keine Anzeige.
class_name SongPlay
extends RefCounted

enum Hit { NONE, GOOD, PERFECT }

## Vorlauf, bevor der erste Ton kommt (Sekunden).
const LEAD_SECONDS: float = 2.0

var song: SongData
var time: float = -LEAD_SECONDS
## Je Ton: noch offen (NONE) oder wie gut getroffen.
var results: Array[Hit] = []

var _config: LeisureConfig


func _init(song_data: SongData, config: LeisureConfig) -> void:
	song = song_data
	_config = config
	results.resize(song.notes.size())
	results.fill(Hit.NONE)


func advance(delta: float) -> void:
	time += delta


func is_over() -> bool:
	return time > song.length_seconds() + 1.2


## Eine Saite wurde angeschlagen. Gibt die Nummer des getroffenen Tons zurück (−1 = daneben).
func strike(string_index: int) -> int:
	var best: int = -1
	var best_error: float = _config.hit_window
	for index: int in song.notes.size():
		var error: float = absf(song.seconds_of(index) - time)
		if int(song.notes[index].y) == string_index and results[index] == Hit.NONE and error <= best_error:
			best = index
			best_error = error
	if best >= 0:
		results[best] = Hit.PERFECT if best_error <= _config.perfect_window else Hit.GOOD
	return best


## Ist dieser Ton vorbei, ohne dass er getroffen wurde?
func is_missed(index: int) -> bool:
	return results[index] == Hit.NONE and time > song.seconds_of(index) + _config.hit_window


func hit_count() -> int:
	return results.size() - results.count(Hit.NONE)


func share() -> float:
	return float(hit_count()) / maxi(results.size(), 1)
