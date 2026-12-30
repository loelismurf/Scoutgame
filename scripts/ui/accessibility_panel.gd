# Fenster «Bedienungshilfen»: grössere Schrift, entspannte Minispiele, Haltetasten als Umschalter (Autoload Accessibility).
class_name AccessibilityPanel
extends MenuPanel


func _ready() -> void:
	panel_width = 620.0
	super()
	set_title("Bedienungshilfen")


func refresh() -> void:
	clear_content()
	add_content(make_label("Grösse von Schrift und Fenstern", 18))
	var sizes := HBoxContainer.new()
	add_content(sizes)
	for size_choice: float in Accessibility.CONFIG.text_sizes:
		var button := Button.new()
		button.text = tr("%d %%") % roundi(size_choice * 100.0)
		button.disabled = is_equal_approx(size_choice, Accessibility.text_size)
		button.pressed.connect(func() -> void:
			Accessibility.set_text_size(size_choice)
			refresh.call_deferred())
		sizes.add_child(button)
	add_content(HSeparator.new())
	_switch("Relaxed", "Entspannte Minispiele", "Angeln, Lieder, Bogen, Feuer, Fällen und Sägen laufen langsamer und verzeihen mehr. Die Belohnung bleibt gleich.",
		Accessibility.relaxed, Accessibility.set_relaxed)
	_switch("ToggleHolds", "Umschalten statt halten" if InputMode.is_touch else "Haltetasten umschalten", "Rennen, Abtauchen und Arbeiten: einmal drücken schaltet ein, nochmals drücken schaltet aus.",
		Accessibility.toggle_holds, Accessibility.set_toggle_holds)
	add_content(HSeparator.new())
	add_content(make_label(tr("Grösse und Seite der Knöpfe ändern: Fenster «Steuerung».") if InputMode.is_touch \
		else tr("Tasten belegen und das Maustempo ändern: Fenster «Steuerung»."), 14))


func _switch(node_name: String, title: String, text: String, is_on: bool, action: Callable) -> void:
	var box := CheckBox.new()
	box.name = node_name
	box.text = title
	box.button_pressed = is_on
	box.toggled.connect(action)
	add_content(box)
	add_content(make_label(text, 14))
