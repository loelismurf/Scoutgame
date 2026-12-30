# Ein laufendes Lied: welche Töne kommen, welche wurden getroffen. Nur Rechnung, keine Anzeige.
# Hier der einfache Modus (vier Saiten); mit Griffen: GuitarPlay.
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
	results.resize(event_count())
	results.fill(Hit.NONE)


func advance(delta: float) -> void:
	time += delta


## So viele Töne (oder Anschläge) hat das Lied.
func event_count() -> int:
	return song.notes.size()


func seconds_of(index: int) -> float:
	return song.seconds_of(index)


func is_over() -> bool:
	return event_count() == 0 or time > seconds_of(event_count() - 1) + 1.2


## Eine Saite wurde angeschlagen. Gibt die Nummer des getroffenen Tons zurück (−1 = daneben).
func strike(string_index: int) -> int:
	var index: int = find_open(string_index)
	if index >= 0:
		mark_hit(index)
	return index


## Der offene Ton auf dieser Saite, der jetzt am besten passt (−1 = keiner nah genug).
func find_open(lane: int) -> int:
	var best: int = -1
	var best_error: float = _config.hit_window
	for index: int in event_count():
		var error: float = absf(seconds_of(index) - time)
		if _lane_of(index) == lane and results[index] == Hit.NONE and error <= best_error:
			best = index
			best_error = error
	return best


func mark_hit(index: int) -> void:
	results[index] = Hit.PERFECT if absf(seconds_of(index) - time) <= _config.perfect_window else Hit.GOOD


## Ist gerade der richtige Moment für diesen Ton?
func is_now(index: int) -> bool:
	return absf(seconds_of(index) - time) <= _config.hit_window


## Ist dieser Ton vorbei, ohne dass er getroffen wurde?
func is_missed(index: int) -> bool:
	return results[index] == Hit.NONE and time > seconds_of(index) + _config.hit_window


func hit_count() -> int:
	return results.size() - results.count(Hit.NONE)


func share() -> float:
	return float(hit_count()) / maxi(results.size(), 1)


func _lane_of(index: int) -> int:
	return int(song.notes[index].y)
