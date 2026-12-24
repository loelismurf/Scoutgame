# Der Kampf mit dem Fisch: Taste halten = Schnur einholen, Spannung steigt; loslassen = sie sinkt.
# Zu viel Spannung reisst die Schnur, zu wenig lässt den Fisch davonschwimmen. Nur Rechnung, keine Anzeige.
class_name FishFight
extends RefCounted

enum Result { RUNNING, LANDED, SNAPPED, ESCAPED }

const START_TENSION: float = 0.45
## So schnell wechseln die Stösse des Fischs (pro Sekunde).
const PULSE_SPEED: float = 2.1

## Spannung der Schnur (0 = locker, 1 = reisst).
var tension: float = START_TENSION
## Wie nah der Fisch ist (1 = gelandet).
var progress: float = 0.0

var _config: LeisureConfig
var _strength: float
var _slack: float = 0.0
var _time: float = 0.0


func _init(config: LeisureConfig, strength: float) -> void:
	_config = config
	_strength = strength


func advance(delta: float, is_reeling: bool) -> Result:
	_time += delta
	# Zwei Wellen übereinander: Der Fisch zieht in unregelmässigen Stössen.
	var pull: float = maxf(sin(_time * PULSE_SPEED) + 0.6 * sin(_time * PULSE_SPEED * 2.3 + 1.0), 0.0) * _strength * _config.fish_pull
	var change: float = _config.tension_rise if is_reeling else -_config.tension_fall
	tension = maxf(tension + (change + pull) * delta, 0.0)
	if tension >= 1.0:
		return Result.SNAPPED
	_slack = _slack + delta if tension <= 0.02 else 0.0
	if _slack > _config.slack_seconds:
		return Result.ESCAPED
	if is_good():
		progress += delta / seconds_needed(_config, _strength)
	return Result.LANDED if progress >= 1.0 else Result.RUNNING


## Ist die Spannung im guten Bereich?
func is_good() -> bool:
	return tension >= _config.good_tension.x and tension <= _config.good_tension.y


static func seconds_needed(config: LeisureConfig, strength: float) -> float:
	return config.land_seconds * (1.0 + strength)
