# Dauerndes Geräusch an einem festen Ort (Feuer, Wasserfall). Als Knoten in die Szene legen und «sound_id» setzen.
class_name SoundSource
extends AudioStreamPlayer3D

## ID aus data/sounds/, z. B. «fire».
@export var sound_id: StringName = &""


func _ready() -> void:
	var sound: SoundData = Sounds.find(sound_id)
	if sound == null:
		push_warning("SoundSource: Geräusch «%s» fehlt." % sound_id)
		return
	stream = sound.streams[0]
	Sounds.prepare(self, sound)
	visibility_changed.connect(_update)
	_update()


# Ein gelöschtes Feuer ist unsichtbar und darum auch still.
func _update() -> void:
	if is_visible_in_tree() and not playing:
		play(randf() * stream.get_length())
	elif not is_visible_in_tree():
		stop()
