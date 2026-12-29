# Von Hand gesetzter Sammelpunkt in der Welt (Totholz, Steinhaufen, Brennnesseln …). Die Bäume und Feldsteine
# der Landschaft gehören dagegen zum HarvestField.
#
# Was man bekommt und wie schnell es nachwächst, steht in der GatherSourceData (data/gathering/).
# Beim Benutzen fragt der Punkt über Client.gather den Server (request_gather); nur der Server legt
# Gegenstände in den Rucksack und ruft danach deplete() auf. Mitspieler erfahren das über WorldSync.
#
# Aussehen: Unter «Visual» steht ein Modell aus tools/blender/gathering/ mit bis zu drei Objekten:
#   Full (voll), Depleted (abgesammelt, z. B. geschnittene Nesseln) und Base (immer sichtbar).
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
# Das gäbe der eigene letzte Schlag (für den Text «+2 Holz»).
var _asked_amount: int = 0
# Laufender Nachwachs-Timer (für den Spielstand: wie lange noch?).
var _respawn_timer: SceneTreeTimer = null

# Teil, der beim Sammeln verschwindet. Ohne Objekt «Full» ist es das ganze Aussehen.
@onready var _full: Node3D = _find_state(&"Full", $Visual)
# Teil, der nur im abgesammelten Zustand zu sehen ist (kann fehlen).
@onready var _depleted: Node3D = _find_state(&"Depleted", null)
@onready var _interactable: Interactable = $Interactable


# Fester Arbeitsplatz, z. B. der Melkschemel (kann fehlen): Dorthin rückt die Figur, −Z = Blickrichtung.
@onready var _work_place := get_node_or_null("WorkPlace") as Node3D


## Farbe des schwebenden Textes «+2 Holz».
const GAIN_TEXT_COLOR: Color = Color(1.0, 0.95, 0.6)

var _tween: Tween = null


func _ready() -> void:
	assert(source != null, "GatherPoint %s: Keine GatherSourceData zugewiesen." % name)
	_interactable.prompt_text = source.prompt_text
	_interactable.user_move = &""  # siehe Player.work_on
	if source.is_hard_work():
		_interactable.repeat_seconds = GameData.rules.hit_interval_seconds
	_interactable.interacted.connect(_on_interacted)
	Client.request_finished.connect(_on_request_finished)
	add_to_group(GROUP)
	if _depleted != null:
		_depleted.visible = false


func is_available() -> bool:
	return _available


## Server: ein Schlag. «hits» = so viele gute braucht diese Person, quality 0–1: wie gut er war. true = es war der letzte.
func hit(hits: float, quality: float = 1.0) -> bool:
	_progress += quality / maxf(roundf(hits), 1.0)
	return _progress > 0.999


## So viel gibt es hier mit diesem Werkzeug (null = von Hand).
func amount_with(tool: ItemData) -> int:
	return roundi(source.amount * (1.0 + (tool.bonus_yield if tool != null else 0.0)))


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


## Wie viel ist da (0–1)? Nimmt bei der Arbeit ab und wächst danach langsam nach, z. B. die Wolle des Schafs.
func share_left() -> float:
	if _available:
		return clampf(1.0 - _progress, 0.0, 1.0)
	return clampf(1.0 - get_respawn_seconds_left() / maxf(source.respawn_seconds, 0.01), 0.0, 1.0)


## Sofort wieder voll (Spieltest-Werkzeug, später evtl. Spielleitung).
func respawn_now() -> void:
	_deplete_count += 1  # laufenden Timer ungültig machen
	_set_available(true)


func _on_respawn_timer(deplete_number: int) -> void:
	if deplete_number == _deplete_count:
		_set_available(true)


func _on_interacted(user: Node3D) -> void:
	if user is Player:
		(user as Player).work_on(source, global_position, _strike, is_available, _work_place)


# Der eigene Schlag oder Griff sitzt: beim Server melden.
func _strike(quality: float, tool_id: String) -> void:
	_asked_amount = amount_with(GameData.get_item(tool_id) if not tool_id.is_empty() else null)
	Client.gather(self, quality, tool_id)


# Antwort des Servers auf das eigene Sammeln: «+2 Holz» über dem Punkt schweben lassen.
func _on_request_finished(action: StringName, ok: bool, target: Variant) -> void:
	if action != &"gather" or not ok or target != self:
		return
	if _available:  # noch nicht fertig: nur kurz wackeln
		_shake()
	else:
		Sounds.play(&"pick_up")
		var text: String = tr("+%d %s") % [_asked_amount, source.item.display_name]
		FloatingText.spawn(self, global_position + Vector3.UP * 1.2, text, GAIN_TEXT_COLOR)


func _shake() -> void:
	if _tween != null:
		_tween.kill()
	_full.scale = Vector3.ONE
	_tween = create_tween()
	_tween.tween_property(_full, "scale", Vector3(1.06, 0.9, 1.06), 0.06)
	_tween.tween_property(_full, "scale", Vector3.ONE, 0.12)


func _set_available(value: bool) -> void:
	_available = value
	_progress = 0.0
	_interactable.enabled = value
	# Kleine Animation: leer → «Full» schrumpft weg und gibt «Depleted» frei,
	# nachgewachsen → wächst mit leichtem Überschwingen und verdeckt es wieder.
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if value:
		_full.visible = true
		_full.scale = Vector3.ONE * 0.01
		_tween.tween_property(_full, "scale", Vector3.ONE, 0.45) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _depleted != null:
			_tween.tween_callback(_depleted.hide)
	else:
		if _depleted != null:
			_depleted.visible = true
		_tween.tween_property(_full, "scale", Vector3.ONE * 0.01, 0.25) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_tween.tween_callback(_full.hide)


# Sucht im Modell das Objekt eines Zustands (Namen aus dem Blender-Skript).
func _find_state(state: StringName, fallback: Node3D) -> Node3D:
	var node := $Visual.find_child(state, true, false) as Node3D
	return node if node != null else fallback
