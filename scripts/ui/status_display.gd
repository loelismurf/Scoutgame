# Kleine Statusanzeige oben rechts (unter der FPS-Zahl): Energie als Balken, Batzen, Uhrzeit und Wetter.
# Wird vom HUD im Code erzeugt. Liest nur – ändert nichts.
class_name StatusDisplay
extends VBoxContainer

const LOW_COLOR: Color = Color(0.95, 0.55, 0.25)
const NORMAL_COLOR: Color = Color(0.55, 0.85, 0.4)

var _energy_bar: ProgressBar
var _energy_label: Label
var _batzen_label: Label
var _clock_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	_clock_label = _make_label()
	add_child(_clock_label)
	_energy_label = _make_label()
	add_child(_energy_label)
	_energy_bar = ProgressBar.new()
	_energy_bar.custom_minimum_size = Vector2(150, 8)
	_energy_bar.show_percentage = false
	_energy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_energy_bar)
	_batzen_label = _make_label()
	add_child(_batzen_label)
	Client.needs_changed.connect(refresh)
	Client.progression_changed.connect(refresh)
	refresh()


func _process(_delta: float) -> void:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	_clock_label.visible = clock != null
	if clock != null:
		_clock_label.text = clock.describe()


func refresh() -> void:
	var state: PlayerState = Client.get_state()
	if state == null:
		return
	var energy: NeedData = GameData.get_need("energy")
	var value: float = state.needs.value("energy")
	_energy_label.text = tr("Energie %d") % roundi(value)
	_energy_bar.max_value = energy.max_value if energy != null else 100.0
	_energy_bar.value = value
	_energy_bar.modulate = LOW_COLOR if state.needs.is_low("energy") else NORMAL_COLOR
	_batzen_label.text = tr("%d Batzen") % state.progression.batzen


func _make_label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_font_size_override("font_size", 15)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
