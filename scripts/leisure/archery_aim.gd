# Zielen mit dem Bogen: Spannung und Zittern. Nur Rechnung, keine Anzeige.
class_name ArcheryAim
extends RefCounted

## So viele Sekunden hält man die Sehne schon (−1 = nicht gespannt).
var held: float = -1.0

var _config: LeisureConfig
var _time: float = randf() * 20.0


func _init(config: LeisureConfig) -> void:
	_config = config


func advance(delta: float) -> void:
	_time += delta
	if held >= 0.0:
		held += delta


## Wie weit der Bogen gespannt ist (0–1).
func power() -> float:
	return clampf(held / _config.draw_seconds, 0.0, 1.0)


## Zittern: Gespannt ist die Hand am ruhigsten; wer zu lange hält, zittert stärker.
func sway() -> Vector2:
	var strength: float = _config.sway * lerpf(1.6, 0.7, power()) * (1.0 + maxf(held - _config.draw_seconds - _config.steady_seconds, 0.0) * 0.6)
	return Vector2(sin(_time * 1.7) + 0.5 * sin(_time * 4.1 + 1.3), sin(_time * 2.3 + 0.6) + 0.5 * cos(_time * 3.7)) * strength


## Wo der Pfeil landet, wenn man jetzt loslässt.
func hit_for(aim: Vector2) -> Vector2:
	return aim + sway() - Vector2(0.0, (1.0 - power()) * _config.weak_shot_drop)  # y zeigt nach oben
