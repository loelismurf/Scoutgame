# Lenkt das Pferd unter der eigenen Figur. Wird von player.gd in jedem Physik-Schritt aufgerufen, solange man reitet.
#
# Wie auf einem echten Pferd gibt man Hilfen, statt jede Richtung direkt zu laufen:
#   Vorwärts         gehen in der gewählten Gangart; loslassen = ausrollen
#   Links / rechts   wenden – je schneller, desto weiter der Bogen
#   Rückwärts        bremsen, im Stehen rückwärtsrichten
#   Rennen           eine Gangart schneller (Schritt → Trab → Galopp → Renngalopp)
#   Tauchen          eine Gangart langsamer
#   Springen         über Hindernisse, ab flottem Trab
# Galopp braucht Ausdauer; ist sie leer, fällt das Pferd in den Trab und erholt sich.
# Zahlen: data/balancing/riding.tres. Was Rasse, Pflege und Zubehör ausmachen, rechnet HorseRecord.
class_name RidingControl
extends RefCounted

## Erst mit so viel Ausdauer mag es wieder galoppieren.
const RESTED: float = 0.25
## So weit voraus prüft es, ob das Wasser zu tief wird (Meter).
const LOOK_AHEAD: float = 1.4

var record: HorseRecord
var figure: RiderFigure
## Gewünschte Gangart (0 Schritt … 3 Renngalopp) und die, in der es wirklich geht.
var wanted_gait: int = 0
var gait: int = 0
var speed: float = 0.0
## Ausdauer 0–1.
var stamina: float = 1.0
var is_exhausted: bool = false

var _player: Player
var _config: RidingConfig = GameData.riding
var _turn: float = 0.0
var _air_time: float = 0.0


func _init(player: Player, rider: RiderFigure, horse: HorseRecord) -> void:
	_player = player
	figure = rider
	record = horse


func ride(delta: float, can_steer: bool, wants_jump: bool, gravity: float) -> void:
	var stick: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back") if can_steer else Vector2.ZERO
	if can_steer:
		_change_gait()
	_tire(delta)
	_update_speed(-stick.y, delta)
	_steer(stick.x, delta)
	var forward: Vector3 = -_player.get_visual().global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	if _refuses_water(forward):
		speed = 0.0
	_player.velocity.x = forward.x * speed
	_player.velocity.z = forward.z * speed
	if _player.is_on_floor():
		if _air_time > 0.15:
			figure.horse.land()
		_air_time = 0.0
		if wants_jump and can_jump():
			_leap(gravity)
	else:
		_air_time += delta
		_player.velocity.y -= gravity * delta
	_player.move_and_slide()
	if _player.is_on_wall():  # vor einer Wand steht auch das Pferd still
		var real: Vector3 = _player.get_real_velocity()
		speed = signf(speed) * minf(absf(speed), Vector2(real.x, real.z).length() + 0.5)
	figure.gait = gait


func can_jump() -> bool:
	return speed >= _config.jump_min_speed and record.max_gait() >= HorseRecord.TRAB and stamina >= _config.jump_cost


## Schnellste Gangart, die gerade geht.
func allowed_gait() -> int:
	return mini(record.max_gait(), HorseRecord.TRAB if is_exhausted else HorseRecord.RENNGALOPP)


func _change_gait() -> void:
	if Input.is_action_just_pressed("sprint"):
		if wanted_gait >= allowed_gait():
			_explain_limit()
		wanted_gait = mini(wanted_gait + 1, allowed_gait())
	elif Input.is_action_just_pressed("dive"):
		wanted_gait = maxi(wanted_gait - 1, 0)


# Warum geht es nicht schneller? Nur sagen, wenn man etwas dagegen tun kann.
func _explain_limit() -> void:
	var text: String = ""
	if is_exhausted:
		text = _player.tr("Dein Pferd ist ausser Atem. Reite eine Weile Schritt oder Trab.")
	elif not record.has_reins():
		text = _player.tr("Nur mit Halfter geht es im Schritt. Für mehr brauchst du eine Trense.")
	elif not record.has_saddle():
		text = _player.tr("Ohne Sattel geht es höchstens im Trab.")
	elif record.max_gait() < HorseRecord.RENNGALOPP:
		text = _player.tr("Dein Pferd ist hungrig oder hat volle Hufe. Pflege es, dann galoppiert es wieder.")
	if not text.is_empty():
		Events.system_message.emit(text)


func _update_speed(push: float, delta: float) -> void:
	wanted_gait = mini(wanted_gait, allowed_gait())
	var own_tack: Array[String] = Client.get_state().tack
	var target: float = 0.0
	var change: float = _config.slowing
	if push > 0.1:
		target = record.gait_speed(wanted_gait, own_tack) * clampf(push, 0.4, 1.0)
		change = _config.acceleration if target > speed else _config.slowing
	elif push < -0.1:
		change = _config.braking
		if speed <= 0.05:
			target = -_config.back_speed
			change = _config.acceleration
	elif absf(speed) < 0.1:
		wanted_gait = 0
	speed = move_toward(speed, target, change * delta)
	# Die Bewegung folgt dem Tempo: Beim Anreiten geht es erst Schritt, dann Trab.
	gait = mini(HorseVisual.gait_for(absf(speed)), HorseRecord.RENNGALOPP)


func _steer(side: float, delta: float) -> void:
	var share: float = clampf(absf(speed) / _config.gait_speeds[3], 0.0, 1.0)
	var rate: float = deg_to_rad(lerpf(_config.turn_slow_deg, _config.turn_fast_deg, share)) * record.turn_factor(Client.get_state().tack)
	_turn = lerpf(_turn, -side * rate, 1.0 - exp(-_config.turn_smoothing * delta))
	_player.get_visual().rotation.y += _turn * delta * (-1.0 if speed < -0.1 else 1.0)


func _tire(delta: float) -> void:
	var own_tack: Array[String] = Client.get_state().tack
	if gait >= HorseRecord.GALOPP and speed > 1.0:
		var effort: float = 1.0 if gait == HorseRecord.RENNGALOPP else _config.canter_share
		stamina = maxf(stamina - effort * delta / record.stamina_seconds(own_tack), 0.0)
		is_exhausted = is_exhausted or stamina <= 0.0
	else:
		stamina = minf(stamina + delta * (1.0 if gait == 0 else 0.6) / record.recover_seconds(own_tack), 1.0)
		is_exhausted = is_exhausted and stamina < RESTED


func _leap(gravity: float) -> void:
	_player.velocity.y = record.jump_velocity(Client.get_state().tack)
	stamina = maxf(stamina - _config.jump_cost, 0.0)
	_air_time = 0.01
	figure.horse.leap(2.0 * _player.velocity.y / gravity)


# In tiefes Wasser geht kein Pferd; steht es schon darin, darf es in Richtung Ufer.
func _refuses_water(forward: Vector3) -> bool:
	var world: GameWorld = GameWorld.of(_player)
	if world == null or absf(speed) < 0.05:
		return false
	var here: Vector3 = _player.global_position
	var ahead: Vector3 = world.ground_position(here + forward * signf(speed) * LOOK_AHEAD)
	if here.y - world.ground_position(here).y > 0.6:
		return false  # auf einer Brücke
	return world.water_depth_at(ahead) > _config.wade_depth and world.water_depth_at(ahead) > world.water_depth_at(here)
