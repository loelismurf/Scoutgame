# Die Puste in einer Runde: Wer rennt, verbraucht sie; wer trabt oder steht, holt Luft.
#
# Sie gilt nur, solange Player.stamina gesetzt ist (ChaseRound). Im übrigen Spiel rennt man ohne Pause.
# Werte: data/balancing/chase.tres, Gruppe «Puste». Gleiches Muster wie der Atem beim Tauchen (Swimmer).
class_name Stamina
extends RefCounted

## Die Puste ist gerade ausgegangen.
signal ran_out

var config: ChaseConfig
## Restliche Puste: 1 = voll, 0 = leer.
var share: float = 1.0
## Nach dem letzten Schnauf: Erst muss wieder etwas da sein (needed_share), dann kann man weiterrennen.
var is_out: bool = false


func _init(chase_config: ChaseConfig) -> void:
	config = chase_config


## Jeden Schritt aufrufen: Will die Figur rennen? Antwort: Kann sie?
func sprint(wants: bool, delta: float) -> bool:
	if wants and not is_out:
		share = maxf(share - delta / config.sprint_seconds, 0.0)
		if share <= 0.0:
			is_out = true
			ran_out.emit()
		return true
	share = minf(share + delta / config.recover_seconds, 1.0)
	if share >= config.needed_share:
		is_out = false
	return false


## Wieder ganz frisch (nach dem Schreck, wenn ein Bändeli weg ist).
func refill() -> void:
	share = 1.0
	is_out = false
