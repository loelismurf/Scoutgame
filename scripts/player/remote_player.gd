# Figur eines ANDEREN Spielers (auf dem Server und bei allen Clients). Keine Kamera, keine Eingabe.
#
# Der Körper springt sofort an die gemeldete Stelle – so prüft der Server mit der echten Position
# (Reichweite, Quest-Orte). Nur das Aussehen («Visual») gleitet weich hinterher, damit die Figur
# trotz 15 Meldungen pro Sekunde flüssig läuft. Gleit-Wert: remote_smoothing in network.tres.
class_name RemotePlayer
extends CharacterBody3D

## Weiter als so viele Meter: nicht gleiten, sondern springen (z. B. nach Zurücksetzen).
const SNAP_DISTANCE: float = 8.0

var peer_id: int = 0
var display_name: String = ""

var _smoothing: float = 10.0
var _target_yaw: float = 0.0
var _has_position: bool = false
var _name_height: float = 0.0

@onready var _visual: PlayerVisual = $Visual
@onready var _animator: FigureAnimator = $Visual/Animator
@onready var _name_label: Label3D = $Visual/NameLabel


func _ready() -> void:
	add_to_group(HomePlot.VISITOR_GROUP)
	_visual.top_level = true
	_name_height = _name_label.position.y
	Events.cutscene_toggled.connect(func(is_running: bool) -> void: _name_label.visible = not is_running)
	visible = false  # erst zeigen, wenn die erste Position bekannt ist


func setup(new_peer_id: int, new_name: String, smoothing: float) -> void:
	peer_id = new_peer_id
	display_name = new_name
	_smoothing = smoothing
	name = "Peer%d" % peer_id
	if is_node_ready():
		_name_label.text = new_name
	else:
		ready.connect(func() -> void: _name_label.text = new_name, CONNECT_ONE_SHOT)


func set_target(target_position: Vector3, yaw: float) -> void:
	global_position = target_position
	_target_yaw = yaw
	if not _has_position or _visual.global_position.distance_to(target_position) > SNAP_DISTANCE:
		_visual.global_position = target_position
		_visual.rotation.y = yaw
		_has_position = true
		visible = true


## Blickrichtung (für den Spielstand des Mitspielers).
func get_yaw() -> float:
	return _target_yaw


## Aussehen des Mitspielers (kommt geprüft vom Server, wird hier trotzdem nochmals geprüft).
func show_look(data: Dictionary) -> void:
	_visual.look = CharacterLook.from_dict(data)


## Tätigkeit oder Geste zeigen (Namen in FigureMoves).
func show_move(move: StringName, tool: ItemData = null, seconds: float = 0.0) -> void:
	_animator.perform(move, tool, seconds)


## Seine Lampe leuchtet (Gegenstand mit beam) oder ist aus (null).
func show_lamp(lamp: ItemData) -> void:
	_animator.lamp = lamp
	HandLamp.switch(_visual, lamp, false)


## Reitet der Mitspieler? entry aus Client.get_horse_world(), leer = zu Fuss.
func set_horse(entry: Dictionary) -> void:
	var rider: RiderFigure = RiderFigure.of(_visual)
	if rider != null and rider.horse_id == entry.get("id", ""):
		rider.refresh(entry)
		return
	if rider != null:
		rider.leave()
	if not entry.is_empty():
		RiderFigure.mount(_visual, entry)
	_name_label.position.y = _name_height + (HorseVisual.SEAT.y - RiderFigure.HIP_HEIGHT if not entry.is_empty() else 0.0)


func has_position() -> bool:
	return _has_position


func _process(delta: float) -> void:
	if not _has_position:
		return
	var weight: float = 1.0 - exp(-_smoothing * delta)
	_visual.global_position = _visual.global_position.lerp(global_position, weight)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, _target_yaw, weight)
