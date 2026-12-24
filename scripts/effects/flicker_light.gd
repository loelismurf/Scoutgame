# Licht eines Feuers: flackert leicht um seine eingestellte Helligkeit.
class_name FlickerLight
extends OmniLight3D

## Stärke des Flackerns (Anteil der Helligkeit).
@export_range(0.0, 1.0, 0.01) var flicker: float = 0.16

var _base_energy: float = 1.0
var _time: float = 0.0


func _ready() -> void:
	_base_energy = light_energy
	_time = randf() * 100.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var wave: float = 0.5 * sin(_time * 8.3) + 0.3 * sin(_time * 13.7 + 1.3) + 0.2 * sin(_time * 23.1)
	light_energy = _base_energy * (1.0 + flicker * wave)
