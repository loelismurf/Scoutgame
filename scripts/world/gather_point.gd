# Von Hand gesetzter Sammelpunkt in der Welt (Totholz, Steinhaufen, Brennnesseln …). Die Bäume und Feldsteine
# der Landschaft gehören dagegen zum HarvestField.
#
# Was man bekommt und wie schnell es nachwächst, steht in der GatherSourceData (data/gathering/).
# Beim Benutzen fragt der Punkt über Client.gather den Server (request_gather); nur der Server legt
# Gegenstände in den Rucksack und ruft danach deplete() auf. Mitspieler erfahren das über WorldSync.
#
# Hinweis Konzept 8.5: Später hat jeder Spieler eigene Sammelpunkt-Zustände. Im Solo-Prototyp gibt es
# nur einen Zustand pro Punkt.
class_name GatherPoint
extends Node3D

## Alle Sammelpunkte sind in dieser Gruppe (z. B. für «alle nachwachsen lassen» im Spieltest-Modus).
const GROUP: StringName = &"gather_points"

## Art des Sammelpunkts (z. B. data/gathering/totholz.tres).
@export var source: GatherSourceData

var _available: bool = true
# Zählt jedes Leeren mit. Ein alter Nachwachs-Timer wirkt nur, wenn seither nichts passiert ist.
var _deplete_count: int = 0
# Angefangene Arbeit (0–1) bei Punkten, die mehrere Schläge brauchen. Zählt nur auf dem Server.
var _progress: float = 0.0
# Laufender Nachwachs-Timer (für den Spielstand: wie lange noch?).
var _respawn_timer: SceneTreeTimer = null

@onready var _visual: Node3D = $Visual
@onready var _interactable: Interactable = $Interactable


## Farbe des schwebenden Textes «+2 Holz».
const GAIN_TEXT_COLOR: Color = Color(1.0, 0.95, 0.6)

var _tween: Tween = null


func _ready() -> void:
	assert(source != null, "GatherPoint %s: Keine GatherSourceData zugewiesen." % name)
	_interactable.prompt_text = source.prompt_text
	if source.is_hard_work():
		_interactable.repeat_seconds = GameData.rules.hit_interval_seconds
	_interactable.interacted.connect(_on_interacted)
	Client.request_finished.connect(_on_request_finished)
	add_to_group(GROUP)


func is_available() -> bool:
	return _available


## Server: ein Schlag. «hits» = so viele braucht diese Person. Gibt true zurück, wenn es der letzte war.
func hit(hits: int) -> bool:
	_progress += 1.0 / hits
	return _progress > 0.999


## Vom Server aufgerufen: Punkt ist leer und wächst nach respawn_seconds nach.
func deplete() -> void:
	deplete_for(source.respawn_seconds)


## Leer für eine bestimmte Zeit (beim Laden eines Spielstands: die restliche Nachwachszeit).
func deplete_for(seconds: float) -> void:
	_set_available(false)
	_deplete_count += 1
	_respawn_timer = get_tree().create_timer(maxf(seconds, 0.01))
	_respawn_timer.timeout.connect(_on_respawn_timer.bind(_deplete_count))


## Sekunden bis zum Nachwachsen (0, wenn der Punkt voll ist).
func get_respawn_seconds_left() -> float:
	if _available or _respawn_timer == null:
		return 0.0
	return _respawn_timer.time_left


## Sofort wieder voll (Spieltest-Werkzeug, später evtl. Spielleitung).
func respawn_now() -> void:
	_deplete_count += 1  # laufenden Timer ungültig machen
	_set_available(true)


func _on_respawn_timer(deplete_number: int) -> void:
	if deplete_number == _deplete_count:
		_set_available(true)


func _on_interacted(user: Node3D) -> void:
	if user is Player:
		Client.gather(self)


# Antwort des Servers auf das eigene Sammeln: «+2 Holz» über dem Punkt schweben lassen.
func _on_request_finished(action: StringName, ok: bool, target: Variant) -> void:
	if action != &"gather" or not ok or target != self:
		return
	if _available:  # noch nicht fertig: nur kurz wackeln
		_shake()
	else:
		var text: String = tr("+%d %s") % [source.amount, source.item.display_name]
		FloatingText.spawn(self, global_position + Vector3.UP * 1.2, text, GAIN_TEXT_COLOR)


func _shake() -> void:
	if _tween != null:
		_tween.kill()
	_visual.scale = Vector3.ONE
	_tween = create_tween()
	_tween.tween_property(_visual, "scale", Vector3(1.06, 0.9, 1.06), 0.06)
	_tween.tween_property(_visual, "scale", Vector3.ONE, 0.12)


func _set_available(value: bool) -> void:
	_available = value
	_progress = 0.0
	_interactable.enabled = value
	# Kleine Animation: leer → schrumpft weg, nachgewachsen → wächst mit leichtem Überschwingen.
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if value:
		_visual.visible = true
		_visual.scale = Vector3.ONE * 0.01
		_tween.tween_property(_visual, "scale", Vector3.ONE, 0.45) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_property(_visual, "scale", Vector3.ONE * 0.01, 0.25) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_tween.tween_callback(_visual.hide)
