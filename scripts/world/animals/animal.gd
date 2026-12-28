# Ein Tier in der Welt. Es wechselt zwischen «etwas tun» (fressen, schauen, ruhen) und «ein Stück gehen», bleibt im
# Umkreis seines Orts und weicht Menschen aus, wenn es scheu ist. Alle Werte stehen in AnimalData.
# Erzeugt und wieder entfernt wird es von AnimalHerd.
class_name Animal
extends Node3D

enum State { PAUSE, WALK, FLEE, FLY, CIRCLE }

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const RUN: StringName = &"run"
const REST: StringName = &"rest"
const CALL: StringName = &"call"
const SWIM: StringName = &"swim"
const FLY: StringName = &"fly"
const GLIDE: StringName = &"glide"

const BLEND_SECONDS: float = 0.35
const TURN_SPEED: float = 4.0
const CLIMB_SPEED: float = 0.5
const ARRIVED: float = 0.15
## So oft sucht das Tier nach einem freien Weg, bevor es stehen bleibt.
const WAY_TRIES: int = 8
## Höhe des Suchstrahls über dem Boden.
const LOOK_HEIGHT: float = 0.35
const WORLD_LAYER: int = 1
## So viel Abstand hält ein kreisender Vogel mindestens zum Boden (über den Baumspitzen).
const TREE_TOPS: float = 26.0
## Unter diesem Tempo gilt ein Mensch als «steht still».
const STILL_SPEED: float = 0.6
const MIN_WATER_DEPTH: float = 0.35
const MODEL_VIEW_DISTANCE: float = 110.0
## Anteil der Kreise, in denen ein Vogel mit den Flügeln schlägt statt zu gleiten.
const FLAP_SHARE: float = 0.25
const PET_REACH: float = 0.7
## Reicht dieser Raum um das Tier ins Bild (Meter), läuft seine Animation. Sonst hält sie an, solange es an Ort bleibt (E-123).
const WATCHED_SPACE: AABB = AABB(Vector3(-5.0, -1.0, -5.0), Vector3(10.0, 6.0, 10.0))
const PET_TEXT_COLOR: Color = Color(1.0, 0.95, 0.8)

var data: AnimalData
var home: Vector3
var home_radius: float = 8.0
## Grösse gegenüber dem ausgewachsenen Tier (Kalb, Ferkel, Fohlen).
var size: float = 1.0
var state: State = State.PAUSE

var _rng: RandomNumberGenerator
var _world: GameWorld
var _player: AnimationPlayer
var _model: Node3D
var _body: AnimatableBody3D
var _target: Vector3
var _time_left: float = 0.0
var _angle: float = 0.0
var _fly_from: Vector3
var _fly_share: float = 0.0
var _human_at: Vector3 = Vector3.INF
var _frightened: bool = false
var _walked: float = 0.0
var _is_left_step: bool = false
var _fur_reach: float = 0.0
var _fur_layers: int = 0
var _is_watched: bool = true
var _blend_left: float = 0.0


## Vor dem Einfügen in den Baum aufrufen.
func setup(animal_data: AnimalData, world: GameWorld, center: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	data = animal_data
	_world = world
	home = center
	home_radius = radius
	_rng = rng


func _ready() -> void:
	add_to_group(PhotoSubjects.GROUP)
	WorldPosition.follow(self)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # bewegt sich in _process
	_model = data.model.instantiate() as Node3D
	_model.scale = Vector3.ONE * size
	add_child(_model)
	_player = _model.get_node("AnimationPlayer") as AnimationPlayer
	for mesh: Node in _model.find_children("*", "GeometryInstance3D", true, false):
		if data.home != AnimalData.Home.SKY:
			(mesh as GeometryInstance3D).visibility_range_end = MODEL_VIEW_DISTANCE
	_fur_reach = AnimalFur.reach_of(_model) * size
	if data.body_radius > 0.0:
		_body = make_body(data, size)
		add_child(_body)
	if not data.pet_text.is_empty():
		add_child(_make_petting())
	if DisplayServer.get_name() != "headless":
		var notifier := VisibleOnScreenNotifier3D.new()
		notifier.aabb = WATCHED_SPACE
		notifier.screen_entered.connect(set_watched.bind(true))
		notifier.screen_exited.connect(set_watched.bind(false))
		_is_watched = false  # bis sich der Wächter meldet
		add_child(notifier)
	rotation.y = _rng.randf() * TAU
	if data.home == AnimalData.Home.SKY:
		state = State.CIRCLE
		_angle = _rng.randf() * TAU
		_circle(0.0)
	else:
		global_position = _random_place()
		_start_pause()
	_player.advance(_rng.randf() * 3.0)  # nicht alle im Gleichtakt


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	home = WorldPosition.shifted(home, by)
	_target = WorldPosition.shifted(_target, by)
	_fly_from = WorldPosition.shifted(_fly_from, by)
	_human_at = WorldPosition.shifted(_human_at, by)


## Ist das Tier im Bild?
func set_watched(is_watched: bool) -> void:
	_is_watched = is_watched


func _process(delta: float) -> void:
	_blend_left -= delta
	_player.active = _is_watched or state != State.PAUSE or _blend_left > 0.0
	match state:
		State.PAUSE:
			_pause(delta)
		State.WALK:
			_walk(delta, data.walk_speed)
		State.FLEE:
			_walk(delta, data.run_speed)
		State.FLY:
			_fly(delta)
		State.CIRCLE:
			_circle(delta)


## Der nächste Mensch (vom AnimalHerd mehrmals pro Sekunde). speed: wie schnell er sich bewegt.
func notice_human(human: Vector3, speed: float) -> void:
	_human_at = human
	_update_fur(global_position.distance_to(human))
	if data.home == AnimalData.Home.SKY:
		return
	var distance: float = global_position.distance_to(human)
	var limit: float = data.shy_distance * (0.5 if speed < STILL_SPEED else 1.0)
	if data.shy_distance > 0.0 and distance < limit:
		_take_fright()
	elif _frightened and data.fright == AnimalData.Fright.FREEZE and distance > data.shy_distance:
		_frightened = false
		_start_pause()
	elif _is_greeting_near(distance) and state == State.PAUSE and _player.assigned_animation != data.greet_move:
		_time_left = _rng.randf_range(data.pause_seconds.x, data.pause_seconds.y)
		_play(data.greet_move)


# Einzelne Haare nur bei Tieren in der Nähe. Der Rand ist breiter als eine Prüfung weit, damit das Fell nicht flackert.
func _update_fur(distance: float) -> void:
	var limit: float = _fur_reach * (1.15 if _fur_layers > 0 else 1.0)
	var layers: int = Graphics.current_profile().fur_layers if distance < limit else 0
	if layers != _fur_layers:
		_fur_layers = layers
		AnimalFur.put_on(_model, layers)


## Welche Bewegung läuft gerade?
func current_move() -> StringName:
	return StringName(_player.assigned_animation)


# ---------------------------------------------------------------------------------------------- Alltag

func _pause(delta: float) -> void:
	if _is_greeting_near(global_position.distance_to(_human_at)):
		_turn_to(_human_at - global_position, delta)
	_time_left -= delta
	if _time_left > 0.0 or _frightened:
		return
	if _rng.randf() < 0.55 and _find_way():
		state = State.WALK
	else:
		_start_pause()


func _is_greeting_near(distance: float) -> bool:
	return not data.greet_move.is_empty() and distance < data.greet_distance


func _start_pause() -> void:
	state = State.PAUSE
	_time_left = _rng.randf_range(data.pause_seconds.x, data.pause_seconds.y)
	if _rng.randf() < data.call_chance and _player.has_animation(CALL):
		_play(CALL)
		_player.queue(IDLE)
		_time_left = _player.get_animation(CALL).length + 1.0
		return
	_play(pick_pastime(data.pastimes, _rng.randf()))


## Wählt nach Gewicht eine Beschäftigung. share: Zufallszahl von 0 bis 1.
static func pick_pastime(pastimes: Dictionary[StringName, float], share: float) -> StringName:
	var total: float = 0.0
	for weight: float in pastimes.values():
		total += weight
	var rest: float = share * total
	for move: StringName in pastimes:
		rest -= pastimes[move]
		if rest <= 0.0:
			return move
	return IDLE


func _walk(delta: float, speed: float) -> void:
	var way: Vector3 = _target - global_position
	way.y = 0.0
	if way.length() < maxf(ARRIVED, speed * delta):
		_frightened = false
		_start_pause()
		return
	_turn_to(way, delta * (2.0 if state == State.FLEE else 1.0))
	var next: Vector3 = global_position + way.normalized() * speed * delta
	next.y = _surface_at(next)
	_leave_marks(next, way.normalized(), speed * delta)
	global_position = next
	if data.home == AnimalData.Home.WATER:
		_play(SWIM)
		return
	var is_running: bool = state == State.FLEE
	var move: StringName = RUN if is_running else WALK
	_play(move, speed * _player.get_animation(move).length / ((data.run_stride if is_running else data.walk_stride) * size))


# Abdrücke im weichen Boden, bei schwimmenden Vögeln Ringe auf dem Wasser.
func _leave_marks(place: Vector3, forward: Vector3, distance: float) -> void:
	_walked += distance
	if _walked < data.track_step or (data.track < 0 and data.home != AnimalData.Home.WATER):
		return
	_walked = 0.0
	var effects: EffectLayer = EffectLayer.of(self)
	if effects == null or not effects.is_near(place):
		return
	if data.home == AnimalData.Home.WATER:
		effects.add_ring(place - forward * 0.1, data.track_size, 2.2, 0.35)
		return
	if not _world.streamer.sampler.is_soft_ground(place.x, place.z, place.y):
		return
	_is_left_step = not _is_left_step
	var side: Vector3 = forward.cross(Vector3.UP) * data.track_size * (0.7 if _is_left_step else -0.7)
	effects.add_track(place + side, forward, data.track_size, data.track as EffectLayer.Track)


# ---------------------------------------------------------------------------------------------- Flucht

func _take_fright() -> void:
	if state == State.FLEE or state == State.FLY:
		return
	if data.fright == AnimalData.Fright.FREEZE:
		if not _frightened:
			state = State.PAUSE
			_play(REST)
		_frightened = true
		return
	var away: Vector3 = global_position - _human_at
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU)
	for attempt: int in WAY_TRIES:
		var side: float = _rng.randf_range(-0.25, 0.25) * float(attempt)
		var place: Vector3 = global_position + away.rotated(Vector3.UP, side) * data.flight_distance * _rng.randf_range(0.7, 1.0)
		place.y = _surface_at(place)
		if not _is_good_place(place):
			continue
		if data.fright == AnimalData.Fright.FLY:
			_target = place
			_fly_from = global_position
			_fly_share = 0.0
			state = State.FLY
			return
		if _is_way_free(place):
			_target = place
			_frightened = true
			state = State.FLEE
			return


## Bogen durch die Luft an den neuen Ort.
func _fly(delta: float) -> void:
	var length: float = maxf(_fly_from.distance_to(_target), 1.0)
	_fly_share = minf(_fly_share + data.run_speed * delta / length, 1.0)
	var next: Vector3 = _fly_from.lerp(_target, _fly_share)
	next.y = maxf(next.y, _surface_at(next)) + sin(PI * _fly_share) * data.fly_height
	_turn_to(_target - _fly_from, delta * 2.0)
	global_position = next
	_play(FLY)
	if _fly_share >= 1.0:
		_start_pause()


## Kreist über dem Ort, meist gleitend.
func _circle(delta: float) -> void:
	_angle += data.run_speed * delta / maxf(home_radius, 1.0)
	var place: Vector3 = home + Vector3(cos(_angle), 0.0, sin(_angle)) * home_radius
	var height: float = maxf(home.y + data.fly_height, _surface_at(place) + TREE_TOPS) + 2.0 * sin(_angle * 2.0)
	place.y = height if delta == 0.0 else lerpf(global_position.y, height, 1.0 - exp(-CLIMB_SPEED * delta))
	global_position = place
	rotation = Vector3(0.0, -_angle + PI, deg_to_rad(16.0))  # Blick in Flugrichtung, zur Kreismitte geneigt
	_play(FLY if fposmod(_angle, TAU) < TAU * FLAP_SHARE else GLIDE)


# ---------------------------------------------------------------------------------------------- Wege

func _random_place() -> Vector3:
	for attempt: int in WAY_TRIES * 3:
		var place: Vector3 = home + Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU) * home_radius * sqrt(_rng.randf())
		place.y = _surface_at(place)
		if _is_good_place(place):
			return place
	return Vector3(home.x, _surface_at(home), home.z)


func _find_way() -> bool:
	for attempt: int in WAY_TRIES:
		var place: Vector3 = _random_place()
		if _is_way_free(place):
			_target = place
			return true
	return false


func _surface_at(place: Vector3) -> float:
	if data.home == AnimalData.Home.WATER:
		return _world.streamer.sampler.lake_level_at(place.x, place.z)
	var ground: float = _world.streamer.height_at(place.x, place.z)
	if data.home == AnimalData.Home.SKY:
		return ground
	return ground + _world.streamer.path_lift_at(place.x, place.z)


## Wasservögel brauchen genug Tiefe, alle anderen festen, nicht zu steilen Boden.
func _is_good_place(place: Vector3) -> bool:
	var sampler: TerrainSampler = _world.streamer.sampler
	var ground: float = _world.streamer.height_at(place.x, place.z)
	if data.home == AnimalData.Home.WATER:
		return sampler.is_under_lake(place.x, place.z, ground, -MIN_WATER_DEPTH)
	return not sampler.is_under_lake(place.x, place.z, ground, 0.1) and sampler.slope_degrees_at(place.x, place.z) <= data.max_slope


## Steht nichts im Weg (Haus, Baum, Zaun)?
func _is_way_free(place: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * LOOK_HEIGHT, place + Vector3.UP * LOOK_HEIGHT, WORLD_LAYER)
	if _body != null:
		query.exclude = [_body.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	return (hit["normal"] as Vector3).y > 0.7  # nur der Boden selbst, z. B. eine Kuppe


func _turn_to(direction: Vector3, delta: float) -> void:
	if Vector2(direction.x, direction.z).length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-TURN_SPEED * delta))


func _play(move: StringName, speed_scale: float = 1.0) -> void:
	_player.speed_scale = speed_scale
	if _player.assigned_animation != move:
		_player.play(move, BLEND_SECONDS)
		_blend_left = BLEND_SECONDS * 2.0
		if not data.sound.is_empty() and _rng.randf() < data.sound_chance:
			Sounds.play_at(data.sound, global_position + Vector3.UP)


## Streicheln: Das Tier bleibt stehen, dreht sich zur Person und ruft. Das ist nur Stimmung (kein Spielstand),
## darum läuft es ohne Server und nur bei der Person, die streichelt.
func pet(user: Node3D) -> void:
	if data.needs_permission and not HorseManners.check(self):
		return
	_human_at = user.global_position
	state = State.PAUSE
	_play(CALL)
	_player.queue(IDLE)
	_time_left = _player.get_animation(CALL).length + 2.0
	var way: Vector3 = user.global_position - global_position
	if Vector2(way.x, way.z).length() > 0.05:
		var turn: Tween = create_tween()
		turn.tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, atan2(-way.x, -way.z)), 0.6)
	FloatingText.spawn(self, global_position + Vector3.UP * (data.body_height * size + 0.7), tr(data.pet_text), PET_TEXT_COLOR)


func _make_petting() -> Interactable:
	var petting := Interactable.new()
	petting.name = "Streicheln"
	petting.prompt_text = tr("%s streicheln") % tr(data.display_name)
	var ball := SphereShape3D.new()
	ball.radius = maxf(data.body_radius * size, 0.2) + PET_REACH
	var shape := CollisionShape3D.new()
	shape.shape = ball
	shape.position.y = 0.5
	petting.add_child(shape)
	petting.interacted.connect(pet)
	return petting


## Grosse Tiere sind ein Hindernis. Auch für Tiere, die an ihrem Platz stehen (AnimalStand).
static func make_body(animal_data: AnimalData, animal_size: float) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	var capsule := CapsuleShape3D.new()
	capsule.radius = animal_data.body_radius * animal_size
	capsule.height = maxf(animal_data.body_height * 1.5, animal_data.body_radius * 2.0) * animal_size
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.rotation.x = PI * 0.5  # liegend, in Blickrichtung
	shape.position.y = (animal_data.body_height - animal_data.body_radius) * animal_size
	body.add_child(shape)
	return body
