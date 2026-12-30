# Grosses Banner oben in der Mitte, wenn eine Quest abgeschlossen ist:
# «Aufgabe erledigt!», der Quest-Titel und die Belohnung. Blendet ein, bleibt kurz, blendet aus.
# Dasselbe Banner meldet einen neu entdeckten Ort: «Entdeckt!», Name und ein, zwei Sätze dazu.
class_name QuestBanner
extends VBoxContainer

## So lange bleibt das Banner voll sichtbar.
@export_range(0.5, 15.0, 0.5, "suffix:s") var visible_seconds: float = 3.5

## Mit Touch: weiter oben und schmaler, damit rechts darunter die kurzen Meldungen Platz haben (halbe Breite, Abstand oben).
const HALF_WIDTH_TOUCH: float = 230.0
const TOP_TOUCH: float = 92.0

var _heading: Label
var _title: Label
var _rewards: Label
var _tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	_heading = _make_label(22, Color(1.0, 0.82, 0.2))
	_title = _make_label(34, Color(1.0, 0.97, 0.9))
	_rewards = _make_label(18, Color(1.0, 0.97, 0.9))
	modulate.a = 0.0
	Client.quest_completed.connect(show_quest)
	Client.discovered.connect(show_discovery)
	_place(offset_right, offset_top)
	InputMode.changed.connect(_place.bind(offset_right, offset_top))


# Die Werte für den PC stehen in hud.tscn.
func _place(half_width: float, top: float) -> void:
	var height: float = offset_bottom - offset_top
	offset_right = HALF_WIDTH_TOUCH if InputMode.is_touch else half_width
	offset_left = -offset_right
	offset_top = TOP_TOUCH if InputMode.is_touch else top
	offset_bottom = offset_top + height
	for label: Label in [_title, _rewards]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if InputMode.is_touch else TextServer.AUTOWRAP_OFF


## Zeigt das Banner für eine Quest (auch für Tests und die Bildertour).
func show_quest(quest: QuestData) -> void:
	_heading.text = "Aufgabe erledigt!"
	_title.text = quest.title
	var rewards: PackedStringArray = []
	for garment: GarmentData in quest.reward_garments:
		if not quest.repeatable:  # sonst gibt es das Stück nur beim ersten Mal, und der Server meldet es
			rewards.append(tr(garment.display_name))
	for reward: ItemAmount in quest.reward_items:
		rewards.append(reward.describe())
	_rewards.text = tr("Belohnung: %s") % ", ".join(rewards) if not rewards.is_empty() else ""
	_fade_in_and_out(visible_seconds)


## Zeigt das Banner für einen neu entdeckten Ort (etwas länger, damit man die Beschreibung lesen kann).
func show_discovery(discovery: DiscoveryData) -> void:
	_heading.text = "Entdeckt!"
	_title.text = discovery.display_name
	_rewards.text = discovery.description
	_fade_in_and_out(visible_seconds + 2.0)


func _fade_in_and_out(seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.3)
	_tween.tween_interval(seconds)
	_tween.tween_property(self, "modulate:a", 0.0, 0.8)


func is_showing() -> bool:
	return modulate.a > 0.0


func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.04))
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	return label

