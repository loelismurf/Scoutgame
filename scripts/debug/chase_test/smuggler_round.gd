# Fangtest, Runde 2: Ein Zöllner rennt dir nach (Vorlage für das Schmugglerspiel, Konzept 13.3).
#
# Man bringt ein Bündel ans Ziel. Ein Zöllner geht seine Runde. Zwei Laternen zeigen, wie ernst es ist:
#   0  Er weiss von nichts.
#   1  Er hat etwas gehört oder aus der Ferne gesehen und kommt nachschauen.
#   2  Er hat dich erkannt, pfeift und rennt los. Traben reicht nicht, Sprinten schon, aber nur solange die Puste hält.
# Sieht er einen eine Weile nicht, geht eine Laterne nach der anderen aus. Heuballen, Bäume und Hügel verdecken die Sicht,
# im Gebüsch ist man versteckt, solange man nicht rennt. Erwischt er einen, ist ein Bändeli weg, und das Bündel bleibt liegen: Man muss
# ihn weglocken und es holen. Sind alle Bändeli weg, ist die Runde vorbei.
# Werte: data/balancing/chase.tres, Gruppe «Zöllner». Noch nicht dabei: mehrere Zöllner, Hund, Jacke wenden.
class_name SmugglerRound
extends ChaseRound

const BUSH: PackedScene = preload("res://assets/models/vegetation/bush_hazel.glb")
const BALE: PackedScene = preload("res://assets/models/props/hay_bale.glb")
const BUSH_RADIUS: float = 1.5
const SACK: PackedScene = preload("res://assets/models/props/sack.glb")
## Ein Heuballen ist zu niedrig, um sich dahinter zu verstecken: So gross und so viele aufeinander (zusammen 1.9 m).
const BALE_SCALE: float = 1.5
const BALES_STACKED: int = 3
const BALE_HEIGHT: float = 0.42
const BALE_TURN: float = 0.2
const GOAL_RADIUS: float = 2.5
const EYES: float = 1.55
## Am Rand der Sichtweite dauert es so viel länger, bis er sicher ist.
const SLOWER_FAR_AWAY: float = 4.0
## Ab diesem Verdacht kommt er nachschauen.
const LOOKS_AFTER: float = 0.5
## So schnell vergeht der Verdacht (Anteil pro Sekunde).
const FORGETS: float = 0.4
## Verschwindet jemand, weiss er noch so lange, wohin.
const GUESS_SECONDS: float = 0.5
## So nahe merkt er einen auch hinter seinem Rücken.
const FEELS_BEHIND: float = 2.0

## Brennende Laternen (0 bis 2).
var lanterns: int = 0
## Wie sicher ist er, jemanden zu sehen? (0 bis 1)
var suspicion: float = 0.0
var bands: int = 0
var is_hidden: bool = false
## Trägt man das Bündel, oder liegt es irgendwo?
var has_bundle: bool = true

var _next_point: int = 0
var _unseen: float = 0.0
var _search_left: float = 0.0
var _pause_left: float = 0.0
var _whistle_left: float = 0.0
var _trail: Vector3
var _bush_places: Array[Vector3] = []
var _bundle: Node3D


func _build() -> void:
	for spot: Vector2 in data.bushes:
		var bush: Node3D = BUSH.instantiate()
		_put(bush, spot)
		_bush_places.append(bush.global_position)
	for spot: Vector2 in data.bales:
		_put(_make_bales(), spot)
	_put(_make_beacon(), data.goal)
	_bundle = SACK.instantiate()
	add_child(_bundle)


func _prepare() -> void:
	lanterns = 0
	suspicion = 0.0
	bands = config.bands
	is_hidden = false
	has_bundle = true
	_bundle.visible = false
	_pause_left = 0.0
	# Beim ersten Mal beginnt er vorne im Plan, danach irgendwo: So lernt man seine Runde nicht auswendig.
	var first: int = 0 if starts[data.id] == 1 else randi() % data.opponent_points.size()
	_next_point = (first + 1) % data.opponent_points.size()
	opponent.place_at(place_of(data.opponent_points[first]), 0.0)
	opponent.look_to(place_of(data.opponent_points[_next_point]))


func _first_look() -> Vector2:
	return data.goal


func _play(delta: float) -> void:
	is_hidden = _is_in_bush() and not is_player_running()
	_pick_up_bundle()
	if has_bundle and player.global_position.distance_to(place_of(data.goal)) < GOAL_RADIUS:
		opponent.say("Oh nein, durchgewischt!")
		finish(true)
		return
	tension = lanterns
	if _pause_left > 0.0:
		_pause_left -= delta
		if _pause_left <= 0.0:
			_search(opponent.global_position)
		return
	var sees: bool = sees_player()
	_think(sees, delta)
	match lanterns:
		0: _patrol()
		1: _look_around(delta)
		2: _chase(sees, delta)
	tension = lanterns


# Aus Sehen und Hören wird Verdacht, aus Verdacht eine Verfolgung.
func _think(sees: bool, delta: float) -> void:
	if lanterns == 2:
		return
	if sees:
		var share: float = clampf(distance_to_opponent() / config.sight_distance, 0.0, 1.0)
		suspicion += delta / (config.notice_seconds * lerpf(1.0, SLOWER_FAR_AWAY, share))
	else:
		suspicion = maxf(suspicion - FORGETS * delta, 0.0)
	if suspicion >= 1.0:
		suspicion = 1.0
		lanterns = 2
		_unseen = 0.0
		_whistle_left = config.whistle_seconds
		opponent.say("Halt! Zoll!")
		Sounds.play_at(&"whistle", opponent.global_position + Vector3.UP * EYES)
	elif suspicion >= LOOKS_AFTER or (is_player_running() and distance_to_opponent() < config.hears_running):
		if lanterns == 0:
			opponent.say("Ist da jemand?")
		_search(player.global_position)


func _patrol() -> void:
	if opponent.run_to(place_of(data.opponent_points[_next_point]), pace(config.officer_walk_speed)):
		_next_point = (_next_point + 1) % data.opponent_points.size()


func _search(place: Vector3) -> void:
	lanterns = 1
	_trail = place
	_search_left = config.search_seconds


func _look_around(delta: float) -> void:
	if not opponent.run_to(_trail, pace(config.officer_search_speed)):
		_search_left -= delta * 0.3  # kommt er nicht hin, gibt er irgendwann auf
	else:
		_search_left -= delta
		opponent.look_around(1.5 * delta)
	if _search_left <= 0.0:
		lanterns = 0
		opponent.say("War wohl nur ein Fuchs.")


func _chase(sees: bool, delta: float) -> void:
	_unseen = 0.0 if sees else _unseen + delta
	if _unseen <= GUESS_SECONDS:
		_trail = player.global_position
	if _whistle_left > 0.0:  # zuerst pfeift er: Zeit, um loszurennen
		_whistle_left -= delta
		opponent.halt()
		opponent.look_to(player.global_position)
		return
	if sees and distance_to_opponent() <= config.catch_distance:
		_snatch()
	elif _unseen >= config.lose_seconds:
		suspicion = 0.0
		opponent.say("Wo ist …?")
		_search(_trail)
	else:
		opponent.run_to(_trail, pace(config.officer_chase_speed))


func _snatch() -> void:
	bands -= 1
	suspicion = 0.0
	Sounds.play(&"band_rip")
	opponent.halt()
	opponent.look_to(player.global_position)
	opponent.say("Hab dich! Noch %d." % bands if bands > 0 else "Das war das letzte!")
	opponent.perform(FigureMoves.CHEER)
	if bands <= 0:
		finish(false)
		return
	call_out("Erwischt! Renn weg und hol das Bündel später.")
	_pause_left = config.officer_pause_seconds
	lanterns = 1
	player.stamina.refill()
	has_bundle = false
	_bundle.visible = true
	_bundle.global_position = world.ground_position(player.global_position)
	_bundle.reset_physics_interpolation()


# Das Bündel lässt sich nur holen, wenn der Zöllner nicht danebensteht.
func _pick_up_bundle() -> void:
	if has_bundle or player.global_position.distance_to(_bundle.global_position) > config.catch_distance \
			or opponent.global_position.distance_to(_bundle.global_position) < config.guards_bundle_distance:
		return
	has_bundle = true
	_bundle.visible = false
	Sounds.play(&"pick_up")


## Sieht er die eigene Figur? Abstand, Blickfeld, Versteck und was dazwischen steht.
func sees_player() -> bool:
	var distance: float = distance_to_opponent()
	if distance > config.sight_distance or (is_hidden and distance > config.finds_hidden_distance):
		return false
	var eyes: Vector3 = opponent.global_position + Vector3.UP * EYES
	var towards: Vector3 = (player.global_position - opponent.global_position).normalized()
	if distance > FEELS_BEHIND and rad_to_deg(opponent.facing().angle_to(towards)) > config.sight_half_angle:
		return false
	# Kopf oder Bauch genügt.
	for height: float in [EYES, 0.8]:
		var query := PhysicsRayQueryParameters3D.create(eyes, player.global_position + Vector3.UP * height, ChaseSteering.WORLD_LAYER)
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return true
	return false


func is_heart_heard() -> bool:
	return is_hidden and lanterns > 0 and distance_to_opponent() < config.heart_distance


func _is_in_bush() -> bool:
	for place: Vector3 in _bush_places:
		if Vector2(place.x - player.global_position.x, place.z - player.global_position.z).length() < BUSH_RADIUS:
			return true
	return false


# ---------------------------------------------------------------------------------------------- Dinge auf dem Feld

func _put(thing: Node3D, spot: Vector2) -> void:
	add_child(thing)
	thing.global_position = place_of(spot)
	thing.rotation.y = fposmod(spot.x * 1.7 + spot.y, TAU)
	thing.reset_physics_interpolation()


# Heuballen aufeinander: Dahinter sieht einen niemand. Die Kollision bringt das Modell mit.
func _make_bales() -> Node3D:
	var stack := Node3D.new()
	for index: int in BALES_STACKED:
		var bale: Node3D = BALE.instantiate()
		bale.scale = Vector3.ONE * BALE_SCALE
		bale.position.y = BALE_HEIGHT * BALE_SCALE * index
		bale.rotation.y = BALE_TURN * (index % 2)  # von Hand gestapelt, nicht ganz gerade
		stack.add_child(bale)
	return stack


# Lichtsäule über dem Ziel, von weitem zu sehen.
func _make_beacon() -> Node3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(1.0, 0.85, 0.35, 0.28)
	var column := CylinderMesh.new()
	column.top_radius = GOAL_RADIUS * 0.6
	column.bottom_radius = GOAL_RADIUS
	column.height = 24.0
	column.cap_top = false
	column.cap_bottom = false
	column.material = material
	var beacon := Node3D.new()
	var light := MeshInstance3D.new()
	light.mesh = column
	light.position.y = column.height * 0.5
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(light)
	return beacon


func status_text() -> String:
	if not has_bundle:
		return "Hol das Bündel zurück!"
	return "Ziel: %d m" % roundi(player.global_position.distance_to(place_of(data.goal)))


func result_text() -> String:
	if has_won:
		return "Das Bündel ist am Ziel, und du hast noch %d von %d Bändeli." % [bands, config.bands]
	if bands <= 0:
		return "Alle Bändeli weg. Das Bündel bleibt beim Zoll."
	return "Die Zeit ist um, das Bündel ist nicht angekommen."


func pointers() -> Array[Array]:
	var result: Array[Array] = [[(place_of(data.goal) if has_bundle else _bundle.global_position) + Vector3.UP, Color(1.0, 0.85, 0.35)]]
	if lanterns == 2:
		result.append([opponent.global_position + Vector3.UP, Color(1.0, 0.35, 0.25)])
	return result
