# Die versunkene Glocke im Birkensee: Über der Inschrift liegt Schlamm. Wischt man ihn weg, wölkt er auf, die Schrift
# kommt zum Vorschein, die Glocke wiegt sich und klingt dumpf. Danach bleibt sie sauber (nach dem Tagebuch der Figur).
class_name SunkenBell
extends TaskSpot

## Schwingen der Glocke: grösster Ausschlag (Grad), Dauer und Zahl der Schwünge.
@export var swing_degrees: float = 5.0
@export var swing_seconds: float = 4.0
@export var swings: float = 4.0
@export var wipe_seconds: float = 1.6

@onready var _model: Node3D = $Bell
@onready var _mud: Node3D = $Bell/Mud
@onready var _carving: Label3D = $Bell/Carving
@onready var _silt: GPUParticles3D = $Silt


func _show_done(done: bool, animate: bool) -> void:
	if _tween != null:
		_tween.kill()
	_model.rotation.z = 0.0
	if not animate or not done:
		_mud.visible = not done
		_carving.modulate.a = 1.0 if done else 0.0
		return
	_silt.restart()
	EffectLayer.burst_at(self, EffectLayer.BUBBLES, _mud.global_position)
	Sounds.play_at(&"church_bell", global_position)
	_tween = create_tween().set_parallel()
	# Der Schlamm rutscht Fladen um Fladen weg.
	for index: int in _mud.get_child_count():
		var lump := _mud.get_child(index) as Node3D
		var start: float = wipe_seconds * 0.6 * index / _mud.get_child_count()
		_tween.tween_property(lump, "scale", Vector3.ONE * 0.01, wipe_seconds * 0.4).set_delay(start)
		_tween.tween_property(lump, "position", lump.position + Vector3(0.12, -0.3, 0.05), wipe_seconds * 0.4).set_delay(start)
	_tween.tween_property(_carving, "modulate:a", 1.0, wipe_seconds)
	_tween.tween_method(_swing, 0.0, 1.0, swing_seconds)
	_tween.chain().tween_callback(_mud.hide)


# share 0–1: Die Glocke pendelt aus.
func _swing(share: float) -> void:
	_model.rotation.z = deg_to_rad(swing_degrees) * sin(share * swings * TAU) * (1.0 - share) * (1.0 - share)
