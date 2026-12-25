# Die Glut im Feuer-Minispiel: Pusten macht sie heller, sonst wird sie dunkler. Im guten Bereich wächst das Feuer.
# Reine Rechnung ohne Grafik. Man kann nichts verlieren: Geschafftes bleibt, es dauert nur länger.
class_name FireEmbers
extends RefCounted

var glow: float
## 0 = nur Glut, 1 = das Feuer brennt.
var progress: float = 0.0

var _data: FireGameData


func _init(data: FireGameData) -> void:
	_data = data
	glow = data.glow_start


func update(delta: float, is_blowing: bool) -> void:
	glow = clampf(glow + (_data.glow_rise if is_blowing else -_data.glow_fall) * delta, 0.0, 1.0)
	if is_good():
		progress = minf(progress + delta / _data.hold_seconds, 1.0)


func is_good() -> bool:
	return glow >= _data.good_glow.x and glow <= _data.good_glow.y


func is_burning() -> bool:
	return progress >= 1.0
