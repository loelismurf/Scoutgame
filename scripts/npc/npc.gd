# Eine Figur, mit der man sprechen kann. Wer sie ist, steht in einer NpcData (data/npcs/).
#
# Ansprechen → Client.talk → Server.request_talk → das Dialogfenster zeigt die Antwort (über Events.dialog_requested).
#
# Tagesplan (NpcData.schedule, Konzept 2 «NPC-Tagesabläufe»): Die Figur geht zu den Treffpunkten (NpcSpot)
# ihres Plans. Wo sie gerade ist – am Ort oder unterwegs –, folgt allein aus Spieluhr und Wetter: Server und
# Mitspieler rechnen dasselbe aus, nichts wird übertragen. Unterwegs geht sie gerade Strecken von Punkt zu
# Punkt (Zwischenpunkte «via» führen um Häuser herum) und folgt dem Boden.
# Ausgerechnet wird der Plan einmal pro Spielminute; dazwischen geht die Figur nur auf ihrem Weg weiter (E-123).
# Spricht jemand mit ihr, bleibt sie stehen (TalkService); danach geht sie etwas schneller, bis sie wieder im Plan ist.
class_name Npc
extends StaticBody3D

## Gruppe, über die der Server alle Figuren findet.
const GROUP: StringName = &"npcs"
## Ab diesem Sprung (Meter in einem Schritt) wird nicht weich überblendet (z. B. Uhr verstellt).
const TELEPORT_DISTANCE: float = 2.0

## So hoch über dem Kopf beginnt die unterste Zeile (Meter).
const NAME_HEIGHT: float = 0.15
## So lange gestikuliert die Figur, wenn man sie anspricht, und so schnell dreht sie sich zu einem hin.
const TALK_SECONDS: float = 6.0
const TURN_SPEED: float = 6.0
## So lange braucht sie, um aus dem Gehen zum Stehen zu kommen.
const STOP_SECONDS: float = 0.35
## Nach einem Gespräch holt sie pro Minute so viele Minuten Rückstand auf (0.5 = sie geht anderthalbmal so schnell).
const CATCH_UP: float = 0.5
## Mehr Rückstand (Spielminuten) holt sie nicht zu Fuss auf, z. B. wenn die Uhr verstellt wurde.
const MAX_DELAY: float = 240.0
const PLAYER_VISUAL: String = "res://scenes/player/player_visual.tscn"
## Höhe der Schrift über Figuren aus dem Baukasten (alle sind gleich gross).
const PLAYER_NAME_HEIGHT: float = 1.95

@export var data: NpcData
## Folgt dem Tagesplan. Begleiter-Figuren (CompanionManager) schalten das aus.
@export var use_schedule: bool = true

## Haltung, wenn kein Tagesplan gilt (FigureMoves, z. B. «sit_ground»). Leer = stehen.
@export var pose: StringName = &""
## Was die Figur genau hier sagt, statt ihres üblichen Grusses (Szenen der Geschichte).
@export_multiline var says: String = ""
## Mitten in einer Szene (z. B. der Taufe): Hier gibt es keine Nebenaufgaben, keinen Laden und kein Mitkommen.
@export var is_in_scene: bool = false
## Freier Platz neben ihr (−Z = Blickrichtung): Wer sie anspricht, setzt sich dorthin. Leer = man bleibt stehen.
@export var guest_seat: Node3D

## Was die Figur laut Tagesplan gerade tut (null = kein Plan).
var current_entry: NpcScheduleEntry = null
## Ist die Figur gerade unterwegs zum nächsten Treffpunkt?
var is_walking: bool = false
## Spricht gerade jemand mit ihr? Dann geht sie nicht weiter (setzt der Server, siehe TalkService).
var is_held: bool = false:
	set(value):
		if value != is_held:
			_count_delay(value)
			is_held = value
			is_walking = false
			_planned_minute = -1
			_show_rest_move()

# Der Platz, an dem die Figur in der Welt steht (für Einträge ohne spot_id).
var _home: Transform3D
var _spots: Dictionary[String, NpcSpot] = {}
# Spielminute, für die der Plan zuletzt ausgerechnet wurde. −1 = im nächsten Schritt neu rechnen.
var _planned_minute: int = -1
var _planned_weather: WeatherData = null  # erzwungenes Wetter (Tests, Bildertour)
# Weg zum Treffpunkt, die Lage dort, und wann (Spielminuten der Uhr) die Figur losgegangen ist.
var _route: Array[Vector3] = []
var _goal: Transform3D
var _left_at: float = 0.0
# Strecken des Tagesplans, einmal ausgerechnet (daily_routes).
var _routes: Array[PackedVector2Array] = []
var _animator: FigureAnimator = null
# Mit wem die Figur gerade spricht (sie schaut ihn an).
var _talking_to: Node3D = null
# So viele Spielminuten hinkt sie wegen eines Gesprächs ihrem Plan nach, und wann das zuletzt nachgeführt wurde.
var _delay: float = 0.0
var _delay_counted_at: float = 0.0
# Warum die Figur gerade nicht hier ist (siehe set_away). Leer = sie ist da.
var _away_reasons: Array[StringName] = []

## Name, Tätigkeit und «!» über dem Kopf.
@onready var figure_text: FigureText = $FigureText
@onready var _visual: Node3D = $Visual
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	assert(data != null, "Npc %s: Keine NpcData zugewiesen." % name)
	add_to_group(GROUP)
	WorldPosition.follow(self)
	figure_text.title = data.display_name
	_interactable.prompt_text = tr("Mit %s sprechen") % data.display_name
	_interactable.interacted.connect(_on_interacted)
	_show_model()
	# Erst wenn die Welt die Figur auf den Boden gesetzt hat, ist ihr Platz bekannt.
	if use_schedule and data.schedule != null:
		_remember_home.call_deferred()


## Ist das die Figur, die jemanden begleitet (CompanionManager)? Dann geht sie nicht nach ihrem Tagesplan.
func is_companion() -> bool:
	return name.begins_with("Companion_")


## Die Figur ist gerade anderswo: als Begleiter unterwegs (&"companion") oder in einer Szene der Geschichte (&"story").
## Sie ist erst wieder da, wenn kein Grund mehr gilt. Ausgeblendet hat sie auch keine Kollision.
func set_away(reason: StringName, away: bool) -> void:
	if away == _away_reasons.has(reason):
		return
	if away:
		_away_reasons.append(reason)
	else:
		_away_reasons.erase(reason)
	visible = _away_reasons.is_empty()
	_planned_minute = -1
	process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED


# Das Modell schaut nach −Z, eine Figur geht nach +Z: Darum ist «Visual» in der Szene umgedreht.
func _show_model() -> void:
	if LaunchMode.is_pure_server:
		return  # dort zählt nur, wo sie steht
	if data.look != null:
		_show_player_model()
		return
	if data.model == null:
		push_warning("Npc %s: Kein Modell zugewiesen." % data.id)
		return
	var model: Node3D = data.model.instantiate() as Node3D
	model.name = "Model"
	_visual.add_child(model)
	_animator = FigureAnimator.new()
	_animator.name = "Animator"
	_animator.model = model
	_animator.carried = data.held_item
	if not pose.is_empty():
		_animator.rest_move = pose
	_visual.add_child(_animator)
	var body := model.find_child("Body", true, false) as MeshInstance3D
	if body != null:
		figure_text.position.y = body.get_aabb().end.y + NAME_HEIGHT


# Player-NPCs: dieselbe Figur wie bei Mitspielerinnen und Mitspielern, mit Kleidern aus dem Baukasten.
func _show_player_model() -> void:
	var figure := (load(PLAYER_VISUAL) as PackedScene).instantiate() as PlayerVisual
	figure.look = data.look
	_animator = figure.get_node(^"Animator") as FigureAnimator
	_animator.carried = data.held_item
	if not pose.is_empty():
		_animator.rest_move = pose
	_visual.add_child(figure)
	figure_text.position.y = PLAYER_NAME_HEIGHT
	add_to_group(HomePlot.VISITOR_GROUP)  # Haustüren gehen für sie auf


func _physics_process(delta: float) -> void:
	_face_listener(delta)
	if not use_schedule or data.schedule == null or _home == Transform3D():
		return
	var clock: WorldClock = _clock()
	if clock == null or is_held:
		return
	if floori(own_minutes(clock)) != _planned_minute or clock.forced_weather != _planned_weather:
		follow_schedule()
	elif is_walking:
		_go_on(clock)


## Die Zeit, nach der diese Figur lebt: die Spieluhr, nach einem Gespräch ein wenig dahinter.
func own_minutes(clock: WorldClock) -> float:
	if is_held:
		return _delay_counted_at - _delay
	if _delay > 0.0:
		_delay = maxf(_delay - absf(clock.total_minutes - _delay_counted_at) * CATCH_UP, 0.0)
		_delay_counted_at = clock.total_minutes
	return clock.total_minutes - _delay


# Beginn oder Ende eines Gesprächs: Was seit dem Anhalten vergangen ist, ist Rückstand.
func _count_delay(is_starting: bool) -> void:
	var clock: WorldClock = _clock()
	if clock == null:
		return
	if is_starting:
		own_minutes(clock)
	else:
		_delay += clock.total_minutes - _delay_counted_at
		if _delay < 0.0 or _delay > MAX_DELAY:
			_delay = 0.0
	_delay_counted_at = clock.total_minutes


func _clock() -> WorldClock:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock


# Beim Sprechen dreht sich nur das Aussehen; Ort und Richtung der Figur bestimmt weiterhin der Tagesplan.
func _face_listener(delta: float) -> void:
	var yaw: float = PI
	if _talking_to != null:
		if not is_instance_valid(_talking_to) or _animator == null or not (is_held or _animator.is_performing(FigureMoves.TALK)):
			_talking_to = null
		else:
			var offset: Vector3 = to_local(_talking_to.global_position)
			yaw = atan2(offset.x, offset.z) + PI
	if absf(angle_difference(_visual.rotation.y, yaw)) > 0.001:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, yaw, 1.0 - exp(-TURN_SPEED * delta))


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	if _home != Transform3D():
		_home.origin += by
	if _goal != Transform3D():
		_goal.origin += by
	for index: int in _route.size():
		_route[index] += by
	_routes.clear()


func _remember_home() -> void:
	if is_inside_tree():
		_home = global_transform


## Was die Figur sagt, wenn sie nichts Besonderes zu sagen hat (Tagesplan «say» oder ihr Gruss).
func current_greeting() -> String:
	if current_entry != null and not current_entry.say.is_empty():
		return current_entry.say
	return data.greeting if says.is_empty() else says


## Zeigt eine Geste (FigureMoves, z. B. Klatschen).
func perform(move: StringName) -> void:
	if _animator != null:
		_animator.perform(move)


## Sagt die Figur gerade etwas Eigenes (Tageszeit, Szene) statt ihres üblichen Grusses?
func has_special_greeting() -> bool:
	return current_greeting() != data.greeting


## Stellt die Figur dorthin, wo sie laut Tagesplan jetzt ist (am Ort oder unterwegs).
func follow_schedule() -> void:
	var clock: WorldClock = _clock()
	if clock == null:
		return
	var now: float = own_minutes(clock)
	_planned_minute = floori(now)
	_planned_weather = clock.forced_weather
	var today: WeatherData = clock.weather()
	var yesterday: WeatherData = clock.weather_of_day(clock.day() - 1)
	var hour: float = clock.hour() - (clock.total_minutes - now) / 60.0
	var state: Dictionary = data.schedule.state_at(clock.weekday() if hour >= 0.0 else posmod(clock.weekday() - 1, 7), fposmod(hour, 24.0),
		today.id if today != null else "", yesterday.id if yesterday != null else "")
	if state.is_empty():
		return
	var entry: NpcScheduleEntry = state["entry"]
	if entry != current_entry:
		current_entry = entry
		_show_rest_move()
		figure_text.activity = tr(entry.activity) if not entry.activity.is_empty() else ""
	_route = [_spot_transform((state["previous"] as NpcScheduleEntry).spot_id).origin]
	for via_id: String in entry.via:
		_route.append(_spot_transform(via_id).origin)
	_goal = _spot_transform(entry.spot_id)
	_route.append(_goal.origin)
	_left_at = now - float(state["minutes"])
	_go_on(clock)


# Was sie im Stehen tut: laut Plan. Hält man sie unterwegs an, steht sie einfach da.
func _show_rest_move() -> void:
	if _animator == null or current_entry == null:
		return
	var is_there: bool = _goal == Transform3D() or global_position.distance_to(_goal.origin) < 0.3
	_animator.rest_move = current_entry.move if not current_entry.move.is_empty() and (is_there or not is_held) else FigureAnimator.IDLE


# Stellt die Figur dorthin, wo sie auf ihrem Weg jetzt ist, oder ans Ziel.
func _go_on(clock: WorldClock) -> void:
	var walked: float = (own_minutes(clock) - _left_at) * clock.real_seconds_per_game_minute() * data.schedule.walk_speed
	var place: Transform3D = _goal
	is_walking = false
	for index: int in _route.size() - 1:
		var from: Vector3 = _route[index]
		var to: Vector3 = _route[index + 1]
		var length: float = Vector2(to.x - from.x, to.z - from.z).length()
		if walked < length:
			var direction := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
			place = Transform3D(Basis(Vector3.UP, atan2(direction.x, direction.z)), _ground(from.lerp(to, walked / length)))
			is_walking = true
			break
		walked -= length
	var jumped: bool = place.origin.distance_to(global_position) > TELEPORT_DISTANCE
	global_transform = place
	if jumped:
		reset_physics_interpolation()


## Alle Strecken (x, z), die diese Figur nach ihrem Tagesplan geht. Dort darf kein Heim stehen.
func daily_routes() -> Array[PackedVector2Array]:
	if not _routes.is_empty() or data == null or data.schedule == null or _home == Transform3D():
		return _routes
	var known: Dictionary = {}
	for weather: String in _schedule_weathers():
		for weekday: int in 7:
			for start: NpcScheduleEntry in data.schedule.entries:
				var state: Dictionary = data.schedule.state_at(weekday, start.from_hour, weather, weather)
				if state.is_empty():
					continue
				var entry: NpcScheduleEntry = state["entry"]
				var stops: Array[String] = [(state["previous"] as NpcScheduleEntry).spot_id]
				stops.append_array(entry.via)
				stops.append(entry.spot_id)
				if known.has(stops):
					continue
				known[stops] = true
				var line: PackedVector2Array = []
				for stop: String in stops:
					var place: Vector3 = _spot_transform(stop).origin
					line.append(Vector2(place.x, place.z))
				_routes.append(line)
	return _routes


# Jedes Wetter, das im Tagesplan vorkommt, und «irgendein anderes».
func _schedule_weathers() -> Array[String]:
	var result: Array[String] = [""]
	for entry: NpcScheduleEntry in data.schedule.entries:
		for weather: String in entry.only_weathers:
			if weather not in result:
				result.append(weather)
	return result


# Lage eines Treffpunkts (leer oder unbekannt = der eigene Platz in der Welt).
func _spot_transform(spot_id: String) -> Transform3D:
	if spot_id.is_empty():
		return _home
	if not _spots.has(spot_id) or not is_instance_valid(_spots[spot_id]):
		_spots.clear()
		for spot: Node in get_tree().get_nodes_in_group(NpcSpot.GROUP):
			_spots[(spot as NpcSpot).spot_id] = spot as NpcSpot
	if not _spots.has(spot_id):
		push_warning("Npc %s: Treffpunkt «%s» fehlt in der Welt." % [data.id, spot_id])
		return _home
	var spot: NpcSpot = _spots[spot_id]
	return Transform3D(Basis(Vector3.UP, spot.global_rotation.y), _ground(spot.global_position))


func _ground(position: Vector3) -> Vector3:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	return world.ground_position(position) if world != null else position


func _on_interacted(user: Node3D) -> void:
	if not user is Player:
		return
	if guest_seat != null:
		(user as Player).sit_on(guest_seat.global_transform)
	Client.talk(self)  # hält sie an (TalkService); als Mitspieler erst, wenn der Server antwortet
	if _animator != null and _animator.rest_move not in FigureMoves.SITTING:
		_talking_to = user
		if _animator.is_moving():
			await get_tree().create_timer(STOP_SECONDS).timeout
		if is_inside_tree():
			_animator.perform(FigureMoves.TALK, null, TALK_SECONDS)
