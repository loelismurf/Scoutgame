# Anzeige im Kanu, unten in der Mitte: nächste Boje, Zeit der Runde und die Tasten. Liest nur.
class_name BoatDisplay
extends PanelContainer

const TEXT_COLOR: Color = Color(1.0, 0.97, 0.88)

var player: Player

var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.09, 0.07, 0.05, 0.62)
	back.set_corner_radius_all(10)
	back.set_content_margin_all(12)
	add_theme_stylebox_override("panel", back)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 17)
	_label.add_theme_color_override("font_color", TEXT_COLOR)
	add_child(_label)
	visible = false


func _process(_delta: float) -> void:
	var control: BoatControl = player.get_boat_control() if player != null else null
	visible = control != null
	if not visible:
		return
	var dock: BoatDock = BoatDock.find(get_tree(), Client.get_own_boat().get("dock", ""))
	var count: int = dock.course.size() if dock != null else 0
	var text: String = tr("Rundkurs: Fahr zur Boje 1 mit der Fahne, dann läuft die Zeit.")
	if control.next_buoy > 0 and count > 0:
		var seconds: int = int(control.lap_seconds)
		text = tr("Nächste Boje: %d von %d · %d:%02d") % [control.next_buoy % count + 1, count, floori(seconds / 60.0), seconds % 60]
	if not control.is_driver:
		text = tr("Du paddelst vorne mit. Zu zweit seid ihr schneller.") + "\n" + text
	var hint: String = tr("Beim Steg gibst du das Kanu zurück.") if InputMode.is_touch \
		else tr("[%s] aussteigen, beim Steg gibst du das Kanu zurück") % InputNames.first_key("interact")
	_label.text = text + "\n" + hint
