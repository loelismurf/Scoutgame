# Fangtest, Runde 1: Kiwi rennt weg (Vorlage für «Haltet den Hasen!» an Ostern, Konzept 13.7).
#
# Auf der Geraden ist Kiwi schneller, wird aber müde. Dann bleibt Kiwi stehen, lacht und holt Luft. So kommt man heran:
#   anschleichen (gehen statt rennen, am besten von hinten), die Kurve schneiden, die eigene Puste aufsparen.
# Jedes Einholen lässt ein Ei fallen, und Kiwi wird etwas schneller. Werte: data/balancing/chase.tres, Gruppe «Kiwi».
class_name HareRound
extends ChaseRound

const TAUNTS: Array[String] = ["Ätsch!", "Fang mich doch!", "Schon müde?", "Hier bin ich!", "War das alles?"]
const CAUGHT: Array[String] = ["He, mein Ei!", "Schon wieder!", "Du bist gut!"]
const EGG_COLORS: Array[Color] = [Color(0.85, 0.25, 0.2), Color(0.2, 0.45, 0.8), Color(0.95, 0.75, 0.15)]
## So oft dreht sich Kiwi beim Warten um, und so oft kommt ein Spruch.
const LOOK_SECONDS: float = 2.6
const TAUNT_SECONDS: float = 5.0
## So stark zieht es Kiwi zurück ins Spielfeld (Punkte pro Meter ausserhalb).
const HOME_PULL: float = 0.5
const EGG_RADIUS: float = 0.14

var eggs: int = 0
var is_resting: bool = true

var _fresh: float = 0.0
var _head_start: float = 0.0
var _hook_in: float = 0.0
var _hook_left: float = 0.0
var _hook: Vector3 = Vector3.ZERO
var _look_in: float = 0.0
var _taunt_in: float = 0.0
var _dropped: Array[Node3D] = []


func _prepare() -> void:
	eggs = 0
	is_resting = true
	_fresh = config.hare_fresh_seconds
	_head_start = 0.0
	_hook_in = config.hook_pause.y
	_hook_left = 0.0
	_look_in = LOOK_SECONDS
	_taunt_in = 0.5
	for egg: Node3D in _dropped:
		egg.queue_free()
	_dropped.clear()
	opponent.place_at(place_of(data.opponent_points[0]), 0.0)
	opponent.look_to(player.global_position)


func _play(delta: float) -> void:
	_head_start = maxf(_head_start - delta, 0.0)
	if _head_start <= 0.0 and distance_to_opponent() <= config.catch_distance:
		_lose_egg()
		return
	if is_resting:
		_rest(delta)
	else:
		_flee(delta)
	tension = 0 if is_resting else 2 if distance_to_opponent() < config.hook_distance * 1.6 else 1


# Steht und holt Luft, bis jemand zu nahe kommt.
func _rest(delta: float) -> void:
	_fresh = minf(_fresh + config.hare_fresh_seconds / config.hare_rest_seconds * delta, config.hare_fresh_seconds)
	if hears_player():
		is_resting = false
		_hook_in = randf_range(config.hook_pause.x, config.hook_pause.y)
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_SECONDS
		opponent.look_around(randf_range(0.6, 1.0) * PI * (1.0 if randf() < 0.5 else -1.0))
	_taunt_in -= delta
	if _taunt_in <= 0.0:
		_taunt_in = TAUNT_SECONDS
		opponent.say(TAUNTS.pick_random())
		opponent.perform([FigureMoves.DANCE, FigureMoves.WAVE, FigureMoves.CHEER].pick_random())


## Merkt Kiwi, dass jemand kommt? Rennen hört man weiter als Gehen, und von hinten merkt man weniger.
func hears_player() -> bool:
	var limit: float = config.hare_hears_running if is_player_running() else config.hare_hears_walking
	var towards: Vector3 = (player.global_position - opponent.global_position).normalized()
	if opponent.facing().dot(towards) < 0.0:
		limit *= config.hare_hears_behind
	return distance_to_opponent() < limit


func _flee(delta: float) -> void:
	_fresh = maxf(_fresh - delta, 0.0)
	var distance: float = distance_to_opponent()
	if distance > config.hare_safe_distance and _head_start <= 0.0:
		is_resting = true
		_look_in = LOOK_SECONDS
		_taunt_in = 0.4
		opponent.halt()
		opponent.look_to(player.global_position)
		return
	var away: Vector3 = opponent.global_position - player.global_position
	away.y = 0.0
	away = away.normalized()
	_update_hook(away, distance, delta)
	var wanted: Vector3 = _hook if _hook_left > 0.0 else away
	var speed: float = (config.hare_speed if _fresh > 0.0 else config.hare_tired_speed) + eggs * config.hare_faster_per_catch
	opponent.run(pace(speed), wanted, _wish_to_flee.bind(wanted))


# Haken: Ist jemand dicht dahinter, springt Kiwi plötzlich zur Seite weg.
func _update_hook(away: Vector3, distance: float, delta: float) -> void:
	_hook_left -= delta
	if distance > config.hook_distance:
		return
	_hook_in -= delta
	if _hook_in <= 0.0:
		_hook_in = randf_range(config.hook_pause.x, config.hook_pause.y)
		_hook_left = config.hook_seconds
		_hook = away.rotated(Vector3.UP, deg_to_rad(config.hook_degrees) * (1.0 if randf() < 0.5 else -1.0))


# Gut ist eine Richtung, die vom Verfolger wegführt und im Spielfeld bleibt.
func _wish_to_flee(direction: Vector3, wanted: Vector3) -> float:
	var ahead: Vector3 = opponent.global_position + direction * config.look_ahead
	var outside: float = Vector2(ahead.x, ahead.z).distance_to(WorldPosition.flat_scene_of(data.center)) - data.radius
	return wanted.dot(direction) - maxf(outside, 0.0) * HOME_PULL


func _lose_egg() -> void:
	opponent.say(CAUGHT[mini(eggs, CAUGHT.size() - 1)])
	_dropped.append(_drop_egg(EGG_COLORS[eggs % EGG_COLORS.size()]))
	eggs += 1
	Sounds.play(&"pick_up")
	player.stamina.refill()
	if eggs >= config.hare_catches:
		opponent.look_to(player.global_position)
		opponent.perform(FigureMoves.CLAP)
		finish(true)
		return
	call_out("Ein Ei!" if eggs == 1 else "Noch eines!")
	_head_start = config.hare_head_start
	_fresh = config.hare_fresh_seconds
	is_resting = false


# Ein einfaches Platzhalter-Ei, das aus dem Korb fällt.
func _drop_egg(color: Color) -> Node3D:
	var shape := SphereMesh.new()
	shape.radius = EGG_RADIUS
	shape.height = EGG_RADIUS * 2.7
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	shape.material = material
	var egg := MeshInstance3D.new()
	egg.mesh = shape
	add_child(egg)
	var ground: Vector3 = world.ground_position(opponent.global_position, EGG_RADIUS)
	egg.global_position = ground + Vector3.UP
	egg.reset_physics_interpolation()
	create_tween().tween_property(egg, "global_position", ground, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return egg


func status_text() -> String:
	return "Eier %d von %d" % [eggs, config.hare_catches]


func result_text() -> String:
	if has_won:
		return "Alle %d Eier! Kiwi klatscht und ist ausser Atem." % eggs
	return "Kiwi lacht: %d von %d Eiern." % [eggs, config.hare_catches]


func pointers() -> Array[Array]:
	return [[opponent.global_position + Vector3.UP, Color(1.0, 0.85, 0.3)]]
