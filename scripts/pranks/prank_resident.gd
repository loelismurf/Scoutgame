# Jemand, der nach einem Streich aus dem Haus kommt (E-174). Nur auf dem Server: ein Körper ohne Aussehen, den PrankWorld überall
# als Figur zeigt. Er sieht nur, was er von seinem Platz aus sehen könnte – wer hinter einer Ecke steht, ist sicher.
#
#   umschauen → gesehen: rufen → nachrennen → erwischt oder entwischt → heimgehen → aufwischen → im Haus
#            └→ niemanden gesehen ──────────────────────────────────────┘
# Werte: data/balancing/pranks.tres, Gruppe «Bewohner».
class_name PrankResident
extends ChaseFigure

enum Phase { LOOK, SHOUT, CHASE, HOME, CLEAN }

## Es ist entschieden, wie der Streich ausgeht (UNSEEN, MASTER, LOST oder CAUGHT).
signal decided(outcome: StringName)
## Er sagt oder tut etwas: COME_OUT, SPOTTED, CLEAN oder ein Ausgang. PrankWorld zeigt es allen.
signal showed(what: StringName)
## Wie ernst es für den Übeltäter ist, hat sich geändert (danger).
signal danger_changed
## Er ist wieder im Haus.
signal went_in

const COME_OUT: StringName = &"come_out"
const SPOTTED: StringName = &"spotted"
const CLEAN: StringName = &"clean"
## Niemanden gesehen; dasselbe, und der Übeltäter war die ganze Zeit ganz nahe; aus den Augen verloren; erwischt.
const UNSEEN: StringName = &"unseen"
const MASTER: StringName = &"master"
const LOST: StringName = &"lost"
const CAUGHT: StringName = &"caught"
## Am Rand der Sichtweite dauert es so viel länger, bis er sicher ist.
const SLOWER_FAR_AWAY: float = 3.0
## Verschwindet jemand um eine Ecke, weiss er noch so lange, wohin.
const GUESS_SECONDS: float = 0.5
## Nach dem Erwischen und vor dem Heimgehen bleibt er kurz stehen.
const PAUSE_SECONDS: float = 1.6

var rules: PrankConfig
## Wer den Streich gespielt hat. Kann jederzeit weg sein (Spiel verlassen).
var culprit: Node3D
## Liegt etwas vor der Tür, das er aufwischt?
var has_to_clean: bool = false
var phase: Phase = Phase.LOOK
## Wie ernst ist es für den Übeltäter? 0 vorbei, 1 jemand schaut, 2 jemand rennt ihm nach.
var danger: int = 0

var _door_place: Vector3
var _door_yaw: float = 0.0
var _seconds: float = 0.0  # in dieser Phase
var _suspicion: float = 0.0
var _unseen: float = 0.0
var _trail: Vector3
var _was_always_near: bool = true
var _pause: float = 0.0


## Tritt vor die Tür.
func come_out(place: Vector3, yaw: float) -> void:
	WorldPosition.follow(self)
	place_at(place, yaw)
	_door_place = global_position
	_door_yaw = yaw
	_begin(Phase.LOOK, 1)
	showed.emit(COME_OUT)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_door_place = WorldPosition.shifted(_door_place, by)
	_trail = WorldPosition.shifted(_trail, by)


func _physics_process(delta: float) -> void:
	_seconds += delta
	_pause -= delta
	match phase:
		Phase.LOOK: _look(delta)
		Phase.SHOUT: _shout()
		Phase.CHASE: _chase(delta)
		Phase.HOME: _go_home()
		Phase.CLEAN:
			if _seconds >= rules.clean_seconds:
				went_in.emit()
	super._physics_process(delta)


func _begin(next: Phase, new_danger: int) -> void:
	phase = next
	_seconds = 0.0
	if new_danger != danger:
		danger = new_danger
		danger_changed.emit()


func _is_culprit_here() -> bool:
	return is_instance_valid(culprit) and culprit.is_inside_tree()


func sees_culprit() -> bool:
	return _is_culprit_here() and can_see(culprit.global_position, rules.sight_distance, rules.sight_half_angle)


# Dreht sich einmal nach links und einmal nach rechts.
func _look(delta: float) -> void:
	_look_yaw = _door_yaw + sin(_seconds / rules.look_seconds * TAU) * deg_to_rad(rules.look_degrees)
	var distance: float = global_position.distance_to(culprit.global_position) if _is_culprit_here() else INF
	_was_always_near = _was_always_near and distance <= rules.brave_distance
	if sees_culprit():
		_suspicion += delta / (rules.notice_seconds * lerpf(1.0, SLOWER_FAR_AWAY, clampf(distance / rules.sight_distance, 0.0, 1.0)))
	if _suspicion >= 1.0:
		_trail = culprit.global_position
		_unseen = 0.0
		_begin(Phase.SHOUT, 2)
		look_to(_trail)
		showed.emit(SPOTTED)
	elif _seconds >= rules.look_seconds:
		_decide_outcome(MASTER if _was_always_near else UNSEEN)


func _shout() -> void:
	if _is_culprit_here():
		_trail = culprit.global_position
		look_to(_trail)
	if _seconds >= rules.shout_seconds:
		_begin(Phase.CHASE, 2)


func _chase(delta: float) -> void:
	var sees: bool = sees_culprit()
	_unseen = 0.0 if sees else _unseen + delta
	if _is_culprit_here() and _unseen <= GUESS_SECONDS:
		_trail = culprit.global_position
	if sees and global_position.distance_to(culprit.global_position) <= rules.catch_distance:
		look_to(culprit.global_position)
		_decide_outcome(CAUGHT)
	elif not _is_culprit_here() or _unseen >= rules.lose_seconds or _seconds >= rules.give_up_seconds \
			or global_position.distance_to(_door_place) > rules.leash:
		_decide_outcome(LOST)
	else:
		run_to(_trail, rules.run_speed if _seconds <= rules.fresh_seconds else rules.tired_speed)


func _decide_outcome(outcome: StringName) -> void:
	halt()
	_pause = PAUSE_SECONDS
	if outcome == CAUGHT:
		has_to_clean = false  # das macht jetzt jemand anders
	_begin(Phase.HOME, 0)
	showed.emit(outcome)
	decided.emit(outcome)


func _go_home() -> void:
	if _pause > 0.0:
		return
	if run_to(_door_place, rules.walk_speed) or _seconds >= rules.home_seconds:
		halt()
		if not has_to_clean:
			went_in.emit()
			return
		_look_yaw = _door_yaw + PI
		_begin(Phase.CLEAN, 0)
		showed.emit(CLEAN)
