# Wählt die passende Bewegung einer Figur: stehen, gehen, traben, rennen, springen, schwimmen, tauchen – oder eine Tätigkeit (perform).
#
# Das Skript schaut nur, wie schnell sich die Figur durch die Welt bewegt. Darum funktioniert es für die eigene
# Figur und für Mitspieler gleich, und der Server muss keine Animationen übertragen.
# Beim Wechsel zwischen Gehen, Traben und Rennen läuft der Schritt weiter (gleicher Fuss vorn), und die Figur legt sich
# beim Anlaufen, Bremsen und in Kurven etwas hinein.
# Steht die Figur tiefer im See, als sie gross ist, schwimmt sie – auch das sieht das Skript an ihrem Ort.
# Auf Wegen hebt es das Modell auf die gezeichnete Wegfläche, die etwas über dem begehbaren Boden liegt.
# Wer still steht, kostet fast nichts: Dann rechnet das Skript nicht weiter, bis sich etwas ändert, und ausserhalb des Bildes
# hält auch die Animation an (E-123).
# Die Animationen kommen aus dem Blender-Modell (tools/blender/characters/, Bewegungen: tools/blender/lib/figure_moves.py).
class_name FigureAnimator
extends Node

## Der Schlag oder Griff einer Tätigkeit sitzt (FigureMoves.IMPACTS).
signal struck(move: StringName)

## Alle Figuren in der Welt; Graphics ruft hier set_detail auf.
const MODELS_GROUP: StringName = &"figures"
const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const JOG: StringName = &"jog"
const RUN: StringName = &"run"
## Sprung aus dem Stand, Sprung im Laufen und die Landung im Stand (Haltungen: tools/blender/lib/figure_jumps.py).
const JUMP: StringName = &"jump"
const LEAP: StringName = &"leap"
const LAND: StringName = &"land"
const IN_FLIGHT: Array[StringName] = [JUMP, LEAP, LAND]
## Wer ohne Absprung fällt, beginnt an dieser Stelle der Sprungbewegung (0–1): Die Beine suchen schon den Boden.
const FALLS_FROM: float = 0.55
## Schneller als bei diesem Verhältnis von Fallen zu Laufen geht es keinen Hang hinunter: Dann fällt die Figur.
const FALL_STEEPNESS: float = 0.8
## Mitspieler haben keine Physik: Höchstens so viele Meter über dem Boden stehen sie noch darauf (Hang, Treppe).
const GROUND_REACH: float = 0.35
## Ist die Figur in der Luft um so viel (m/s) langsamer gefallen als im freien Fall, steht sie wieder auf etwas.
const LANDING_JOLT: float = 2.0
## Überblendung beim Abspringen und Landen in Sekunden.
const JUMP_BLEND: float = 0.08
## Bewegungen mit Schritten: Alle beginnen damit, dass der rechte Fuss aufsetzt.
const GAITS: Array[StringName] = [WALK, JOG, RUN]
## Meter pro Schrittpaar, falls das Modell keine Angabe mitbringt (Eigenschaft «<bewegung>_stride» aus figure_moves.py).
const USUAL_STRIDES: Dictionary[StringName, float] = {WALK: 1.15, JOG: 2.65, RUN: 4.0}
## So weit legt sich die Figur bei 1 m/s² Beschleunigung hinein (Bogenmass), höchstens MAX_LEAN.
const LEAN_PER_ACCELERATION: float = 0.011
const MAX_LEAN: float = 0.13
## So schnell folgt die Neigung.
const LEAN_SPEED: float = 7.0
const CONFIG: PlayerConfig = preload("res://data/balancing/player.tres")
## Etwas früher als die Schwimmtiefe: Mitspieler kommen gerundet und mit Verzögerung an.
const SWIM_MARGIN: float = 0.12
## So viel tiefer als beim Schwimmen beginnt das Tauchen.
const DIVE_MARGIN: float = 0.3
## Beim Tauchen liegt der Körper so viel tiefer als beim Schwimmen (sonst schwebte er weit über dem Seegrund).
const DIVE_DROP: float = 0.65
## Beim Ab- und Auftauchen neigt sich der Körper um seine Mitte (Höhe über dem Ursprung).
const DIVE_PIVOT: float = 1.05
const MAX_DIVE_PITCH: float = 0.75
const DIVE_PITCH_SPEED: float = 4.0
## Züge pro Sekunde ergeben sich aus dem Tempo: So weit kommt die Figur mit einem Zug.
const STROKE: Dictionary[StringName, float] = {FigureMoves.SWIM: 3.4, FigureMoves.DIVE: 4.6}
## Bricht nicht ab, wenn sich die Figur dabei bewegt: beim Klettern, und wenn sie an den Melkschemel oder zum Schaf rückt.
const KEEPS_MOVING: Array[StringName] = [FigureMoves.CLIMB, FigureMoves.MILK, FigureMoves.SHEAR]
## Weiter als so viele Meter pro Schritt: Die Figur wurde versetzt (Laden, Zurücksetzen), nicht bewegt.
const TELEPORT_DISTANCE: float = 2.0
## So schnell folgt das gemessene Tempo dem echten (gleicht ruckelnde Netzwerk-Positionen aus).
const SMOOTHING: float = 12.0
## Erst nach so vielen Metern wird neu geschaut, ob die Figur auf einem Weg steht.
const PATH_CHECK_DISTANCE: float = 0.1
## Hat sich die Figur weniger bewegt (Meter), steht sie still.
const STILL_DISTANCE: float = 0.001
## So lange muss alles ruhig sein (Sekunden), bis das Rechnen aufhört. Bis dahin ist auch das Überblenden der Bewegung fertig.
const SETTLE_SECONDS: float = 1.0
## Reicht dieser Raum um die Figur ins Bild, läuft ihre Animation. Er ist grösser als sie, damit auch ihr Schatten stimmt.
const WATCHED_SPACE: AABB = AABB(Vector3(-5.0, -1.0, -5.0), Vector3(10.0, 6.0, 10.0))

## Modell mit dem AnimationPlayer.
@export var model: Node3D
## Ab diesem Tempo (m/s) geht die Figur.
@export var walk_from: float = 0.3
## Ab diesem Tempo (m/s) trabt die Figur.
@export var jog_from: float = 2.2
## Ab diesem Tempo (m/s) rennt die Figur.
@export var run_from: float = 5.2
## Ab diesem senkrechten Tempo (m/s) springt oder fällt sie, wenn sie keinen Boden unter den Füssen hat; das gilt dann bis zur Landung.
@export var jump_from: float = 3.0
## Erst wenn sie so viel langsamer ist, wechselt sie zurück (sonst zappelt sie an der Grenze hin und her).
@export var gait_margin: float = 0.3
## Überblendung zwischen zwei Bewegungen in Sekunden.
@export var blend_time: float = 0.2

## Was die Figur tut, wenn sie steht (z. B. sitzen, kneten). Laut Tagesplan; sonst einfach stehen.
var rest_move: StringName = IDLE:
	set(value):
		rest_move = value
		_wake_up()
		if is_node_ready() and _tool == null:
			HandItem.give(model, _usual_item())
## Was sie immer in der Hand hat, wenn sie gerade kein Werkzeug braucht (null = nichts). Im Sitzen legt sie es weg.
var carried: ItemData = null:
	set(value):
		carried = value
		if is_node_ready() and _tool == null:
			HandItem.give(model, _usual_item())

## Die eingeschaltete Lampe (null = aus). Sie kommt vor carried in die Hand.
var lamp: ItemData = null:
	set(value):
		lamp = value
		if is_node_ready() and _tool == null:
			HandItem.give(model, _usual_item())

## Auf einem Pferd: Die Figur geht nicht selbst. Haltung und Ort bestimmt RiderFigure.
var is_riding: bool = false:
	set(value):
		is_riding = value
		_wake_up()
		_steps.set_physics_process(not value)
		stop_action()
		_velocity = Vector3.ZERO
		_play(IDLE, 1.0)

## Tempo der laufenden Tätigkeit (1 = wie im Modell).
var action_speed: float = 1.0
var _action: StringName = &""
var _action_left: float = 0.0
var _tool: ItemData = null
var _player: AnimationPlayer
var _last_position: Vector3
var _velocity: Vector3 = Vector3.ZERO
var _path_checked_at: Vector3 = Vector3.INF
var _path_lift: float = 0.0
var _shown_lift: float = 0.0
var _strides: Dictionary[StringName, float] = USUAL_STRIDES.duplicate()
var _steps: StepEffects
var _lean: Vector2 = Vector2.ZERO  # x = vor/zurück, y = seitlich (Bogenmass)
var _water_depth: float = -INF
var _dive_pitch: float = 0.0  # Neigung beim Tauchen (Bogenmass, positiv = Kopf hoch)
var _dive_drop: float = 0.0
# Steht still, und alles ist ausgeschwungen: Bis zur nächsten Änderung gibt es nichts zu rechnen.
var _is_at_rest: bool = false
var _calm_seconds: float = 0.0
var _is_watched: bool = true
var _last_phase: float = 0.0  # Stelle in der laufenden Tätigkeit beim letzten Bild (0–1)
var _is_airborne: bool = false
var _vertical: float = 0.0  # senkrechtes Tempo in diesem Schritt, nicht geglättet
var _free_fall: float = 0.0  # so schnell wäre sie im freien Fall seit dem Absprung
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _figure: Node3D = get_parent() as Node3D


func _ready() -> void:
	_player = model.get_node("AnimationPlayer") as AnimationPlayer
	_read_strides()
	_player.play(IDLE)
	HandItem.give(model, _usual_item())
	_last_position = _figure.global_position
	WorldPosition.follow(self)
	_steps = StepEffects.new()
	_steps.name = "StepEffects"
	_steps.figure = _figure
	_steps.step_length = stride_of(WALK) * 0.5
	add_child(_steps)
	if DisplayServer.get_name() != "headless":
		var notifier := VisibleOnScreenNotifier3D.new()
		notifier.aabb = WATCHED_SPACE
		notifier.screen_entered.connect(set_watched.bind(true))
		notifier.screen_exited.connect(set_watched.bind(false))
		_is_watched = false  # bis sich der Wächter meldet
		_figure.add_child.call_deferred(notifier)
	add_to_group(MODELS_GROUP)
	set_detail(Graphics.current_profile().figure_detail)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_last_position = WorldPosition.shifted(_last_position, by)
	_path_checked_at = WorldPosition.shifted(_path_checked_at, by)


## Genauigkeit der Figur (GraphicsProfile.figure_detail): Kleiner = Godot nimmt früher eine einfachere Stufe des Modells.
func set_detail(detail: float) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.lod_bias = detail


## Ist die Figur im Bild? Sonst hält ihre Animation an, solange sie still steht.
func set_watched(is_watched: bool) -> void:
	_is_watched = is_watched
	_wake_up()


# Wieder jeden Schritt rechnen, bis sie das nächste Mal zur Ruhe kommt.
func _wake_up() -> void:
	_is_at_rest = false
	_calm_seconds = 0.0
	if _steps != null:
		_player.active = true
		_steps.set_physics_process(not is_riding)


func _rest_if_settled(delta: float) -> void:
	var is_calm: bool = not is_performing() and not is_swimming() and _velocity.length_squared() < 0.0001 and _lean.length_squared() < 0.000001 \
		and absf(_shown_lift - _path_lift) < 0.0005 and absf(_dive_pitch) < 0.001 and absf(_dive_drop) < 0.001
	_calm_seconds = _calm_seconds + delta if is_calm else 0.0
	_is_at_rest = _calm_seconds > SETTLE_SECONDS
	if _is_at_rest:
		_player.active = _is_watched
		_steps.set_physics_process(false)


func _physics_process(delta: float) -> void:
	if _is_at_rest and not is_performing() and _figure.global_position.distance_squared_to(_last_position) < STILL_DISTANCE * STILL_DISTANCE:
		return
	if _is_at_rest:
		_wake_up()
	var moved: Vector3 = _figure.global_position - _last_position
	_last_position = _figure.global_position
	if is_riding:
		return
	var world: GameWorld = GameWorld.of(self)
	_water_depth = world.water_depth_at(_figure.global_position) if world != null else -INF
	_stand_on_path(delta)
	if is_performing():
		_action_left -= delta
		if _action_left <= 0.0:
			stop_action()
	if moved.length() > TELEPORT_DISTANCE:
		_velocity = Vector3.ZERO
		_is_airborne = false
		return
	var before: Vector3 = _velocity
	_velocity = _velocity.lerp(moved / delta, 1.0 - exp(-SMOOTHING * delta))
	_vertical = moved.y / delta
	_watch_landing(delta)
	_lean_into((_velocity - before) / delta, delta)
	update_animation(_velocity)
	_watch_impact()
	_rest_if_settled(delta)


# In der Luft wird die Figur jeden Schritt schneller nach unten. Tut sie das nicht mehr, trägt sie etwas: Sie ist gelandet.
# So stimmt es auch auf einer Kante, am Hang und für Mitspieler, von denen nur der Ort bekannt ist.
func _watch_landing(delta: float) -> void:
	if not _is_airborne:
		return
	_free_fall = minf(_free_fall - _gravity * delta, _vertical)
	if _vertical > _free_fall + LANDING_JOLT:
		_is_airborne = false
		_velocity.y = _vertical
		if not is_moving():
			_play(LAND, 1.0, JUMP_BLEND)


func _take_off(velocity: Vector3) -> void:
	_is_airborne = true
	_free_fall = _vertical
	_steps.step_length = INF  # keine Schritte in der Luft
	var move: StringName = LEAP if Vector2(velocity.x, velocity.z).length() >= jog_from else JUMP
	_play(move, 1.0, JUMP_BLEND if velocity.y > 0.0 else blend_time)
	if velocity.y < 0.0:
		_player.seek(FALLS_FROM * _player.current_animation_length)


# Meldet den Moment, in dem Axt, Hammer oder Hand trifft, und lässt ihn klingen.
func _watch_impact() -> void:
	if not is_performing() or get_current() != _action or not FigureMoves.IMPACTS.has(_action) or not _player.is_playing():
		_last_phase = 0.0
		return
	var phase: float = _player.current_animation_position / _player.current_animation_length
	var impact: float = FigureMoves.IMPACTS[_action]
	var has_struck: bool = _last_phase < impact and phase >= impact if phase >= _last_phase else _last_phase < impact or phase >= impact
	_last_phase = phase
	if not has_struck:
		return
	var sound: StringName = _tool.work_sound if _tool != null and not _tool.work_sound.is_empty() else FigureMoves.SOUNDS.get(_action, &"")
	if not sound.is_empty():
		Sounds.play_at(sound, _figure.global_position + Vector3.UP)
	struck.emit(_action)


## So viele Meter legt ein Schrittpaar dieser Bewegung zurück. Stimmt der Wert, rutschen die Füsse nicht.
func stride_of(gait: StringName) -> float:
	return _strides[gait]


# Das Modell bringt seine Schrittlängen mit (Zusatzangaben aus Blender am Skelett-Knoten).
func _read_strides() -> void:
	for node: Node in [model] + model.find_children("*", "", true, false):
		var extras: Variant = node.get_meta(&"extras", {})
		for gait: StringName in GAITS:
			if extras is Dictionary and (extras as Dictionary).has(gait + "_stride"):
				_strides[gait] = float(extras[gait + "_stride"])


# Beim Anlaufen nach vorn, beim Bremsen zurück, in Kurven nach innen. Das Modell schaut nach −Z.
func _lean_into(acceleration: Vector3, delta: float) -> void:
	var local: Vector3 = (model.get_parent() as Node3D).global_basis.inverse() * acceleration if model.is_inside_tree() else Vector3.ZERO
	var wanted: Vector2 = (Vector2(local.z, -local.x) * LEAN_PER_ACCELERATION).limit_length(MAX_LEAN)
	if get_current() not in GAITS:
		wanted = Vector2.ZERO
	_lean = _lean.lerp(wanted, 1.0 - exp(-LEAN_SPEED * delta))
	_dive(delta)
	model.rotation.x = _lean.x + _dive_pitch
	model.rotation.z = _lean.y


# Neigt den tauchenden Körper in die Richtung, in die er sich bewegt, und senkt ihn ab.
func _dive(delta: float) -> void:
	var pitch: float = 0.0
	if is_diving():
		pitch = clampf(atan2(_velocity.y, maxf(Vector2(_velocity.x, _velocity.z).length(), 0.8)), -MAX_DIVE_PITCH, MAX_DIVE_PITCH)
	var weight: float = 1.0 - exp(-DIVE_PITCH_SPEED * delta)
	_dive_pitch = lerpf(_dive_pitch, pitch, weight)
	_dive_drop = lerpf(_dive_drop, DIVE_DROP if is_diving() else 0.0, weight)


func is_diving() -> bool:
	return _water_depth > CONFIG.float_depth + DIVE_MARGIN


func is_swimming() -> bool:
	return _water_depth > CONFIG.float_depth - SWIM_MARGIN


func _stand_on_path(delta: float) -> void:
	if _path_checked_at.distance_squared_to(_figure.global_position) > PATH_CHECK_DISTANCE * PATH_CHECK_DISTANCE:
		_path_checked_at = _figure.global_position
		var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
		_path_lift = world.path_lift_at(_figure.global_position) if world != null else 0.0
	_shown_lift = lerpf(_shown_lift, _path_lift, 1.0 - exp(-SMOOTHING * delta))
	# Das Modell dreht sich um die Füsse; damit es sich um die Körpermitte neigt, rückt es entsprechend nach.
	model.position.y = _shown_lift - _dive_drop + DIVE_PIVOT * (1.0 - cos(_dive_pitch))
	model.position.z = -DIVE_PIVOT * sin(_dive_pitch)


## Name der Animation, die gerade läuft.
func get_current() -> StringName:
	return StringName(_player.assigned_animation)


## Tätigkeit oder Geste (FigureMoves). tool: Gegenstand in der Hand. seconds: Dauer, 0 = einmal durchspielen.
## Wer dieselbe Tätigkeit noch macht, macht sie einfach weiter. Weggehen bricht ab.
func perform(move: StringName, tool: ItemData = null, seconds: float = 0.0) -> void:
	if is_riding:
		return
	if not _player.has_animation(move):
		push_warning("FigureAnimator: Bewegung «%s» fehlt." % move)
		return
	var repeats: bool = _player.get_animation(move).loop_mode != Animation.LOOP_NONE
	if _action == move and not repeats and get_current() == move:
		_player.seek(0.0)
	_action = move
	_action_left = seconds if seconds > 0.0 else _player.get_animation(move).length
	if tool != _tool:
		_tool = tool
		HandItem.give(model, tool if tool != null else _usual_item())


func is_performing(move: StringName = &"") -> bool:
	return not _action.is_empty() and (move.is_empty() or _action == move)


## Geht oder rennt die Figur gerade?
func is_moving() -> bool:
	return Vector2(_velocity.x, _velocity.z).length() >= walk_from


## Stelle in der laufenden Tätigkeit (0–1).
func action_share() -> float:
	return _player.current_animation_position / _player.current_animation_length if get_current() == _action and _player.is_playing() else 0.0


## Restliche Sekunden der laufenden Tätigkeit.
func action_time_left() -> float:
	return _action_left if is_performing() else 0.0


func stop_action() -> void:
	_action = &""
	if _tool != null:
		_tool = null
		HandItem.give(model, _usual_item())


func _usual_item() -> ItemData:
	return null if rest_move in FigureMoves.SITTING else lamp if lamp != null else carried


## Spielt die Bewegung, die zu diesem Tempo passt. Schritte laufen so schnell wie die Figur.
func update_animation(velocity: Vector3) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if is_swimming() and _action != FigureMoves.CLIMB:
		_is_airborne = false
		stop_action()
		_swim(speed)
		return
	if is_performing():
		if speed < walk_from or _action in KEEPS_MOVING:
			_play(_action, action_speed)
			return
		stop_action()
	if not _is_airborne and (velocity.y > jump_from or velocity.y < -maxf(jump_from, speed * FALL_STEEPNESS)) and not _has_ground():
		_take_off(velocity)
	if _is_airborne:
		return
	if speed < walk_from:
		if get_current() != LAND or not _player.is_playing():  # zuerst fertig landen
			_play(rest_move, 1.0)
	else:
		var gait: StringName = gait_for(speed)
		_steps.step_length = stride_of(gait) * 0.5
		_play(gait, speed * _player.get_animation(gait).length / stride_of(gait))


# Trägt sie etwas? Wer einen steilen Hang hinaufrennt, steigt so schnell wie bei einem Sprung, bleibt aber am Boden.
# Die eigene Figur weiss es aus der Physik, bei Mitspielern zählt die Höhe über dem Gelände.
func _has_ground() -> bool:
	if _figure.get_parent() is Player:
		return (_figure.get_parent() as Player).is_on_floor()
	var world: GameWorld = GameWorld.of(self)
	return world != null and _figure.global_position.y - world.ground_position(_figure.global_position).y < GROUND_REACH


func _swim(speed: float) -> void:
	if is_diving():
		_steps.step_length = STROKE[FigureMoves.DIVE]
		var full_speed: float = maxf(speed, absf(_velocity.y))
		_play(FigureMoves.DIVE, clampf(full_speed * _player.get_animation(FigureMoves.DIVE).length / STROKE[FigureMoves.DIVE], 0.45, 2.0))
	elif speed < walk_from:
		_play(FigureMoves.TREAD, 1.0)
	else:
		_steps.step_length = STROKE[FigureMoves.SWIM] * 0.5
		_play(FigureMoves.SWIM, speed * _player.get_animation(FigureMoves.SWIM).length / STROKE[FigureMoves.SWIM])


## Gehen, traben oder rennen? Wer schon trabt oder rennt, bleibt dabei, bis er deutlich langsamer ist.
func gait_for(speed: float) -> StringName:
	var current: int = GAITS.find(get_current())
	if speed >= run_from - (gait_margin if current == 2 else 0.0):
		return RUN
	return JOG if speed >= jog_from - (gait_margin if current >= 1 else 0.0) else WALK


func _play(animation: StringName, speed_scale: float, blend: float = blend_time) -> void:
	var before: StringName = get_current()
	_player.speed_scale = speed_scale
	if before == animation:
		return
	var phase: float = -1.0  # Stelle im Schrittpaar (0–1)
	if before in GAITS and animation in GAITS and _player.is_playing():
		phase = _player.current_animation_position / _player.current_animation_length
	_player.play(animation, blend)
	if phase >= 0.0:
		_player.seek(phase * _player.current_animation_length)
