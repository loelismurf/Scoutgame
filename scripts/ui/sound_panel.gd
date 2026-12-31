# Fenster «Ton»: Regler für Gesamtlautstärke, Stimmen, Effekte, Umgebung, Musik und Oberfläche. Stimmen auf 0 = niemand spricht.
# Jede Änderung gilt sofort und wird gespeichert (Autoload Sounds, user://settings.cfg).
class_name SoundPanel
extends MenuPanel

const ROWS: Dictionary[StringName, String] = {
	&"Master": "Gesamt", &"Voices": "Stimmen", &"Effects": "Schritte und Arbeit", &"Ambience": "Wind, Wasser und Tiere", &"Music": "Musik am Lagerfeuer", &"Interface": "Knöpfe und Meldungen",
}
## Dieses Geräusch zeigt beim Loslassen, wie laut es jetzt ist.
const SAMPLES: Dictionary[StringName, StringName] = {
	&"Master": &"notice", &"Effects": &"chop_wood", &"Ambience": &"bird_finch", &"Music": &"guitar_g", &"Interface": &"ui_click",
}


func _ready() -> void:
	super()
	set_title("Ton")


func refresh() -> void:
	clear_content()
	for bus: StringName in ROWS:
		add_content(_make_row(bus))


func _make_row(bus: StringName) -> Control:
	var row := HBoxContainer.new()
	var name_label: Label = make_label(ROWS[bus], 16)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.custom_minimum_size = Vector2(230, 0)
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.name = bus
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.set_value_no_signal(Sounds.get_volume(bus))
	row.add_child(slider)
	var value_label: Label = make_label(tr("%d %%") % roundi(slider.value * 100.0), 15)
	value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	value_label.custom_minimum_size = Vector2(56, 0)
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float) -> void:
		Sounds.set_volume(bus, value)
		value_label.text = tr("%d %%") % roundi(value * 100.0))
	slider.drag_ended.connect(func(_changed: bool) -> void: _play_sample(bus))
	return row


# Vogel und Axt klingen sonst an einem Ort in der Welt; hier spielt sie der Regler ohne Ort.
func _play_sample(bus: StringName) -> void:
	if bus == Voices.BUS:
		Voices.play_sample()
	else:
		Sounds.play(SAMPLES[bus])
