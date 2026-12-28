# Angeln der eigenen Figur (Kind von Player). Steht sie mit einer Angelrute am tiefen Wasser, erscheint der Hinweis «Angeln».
#   Benutzen → auswerfen → warten → Biss → Benutzen → Taste halten und loslassen, bis der Fisch da ist.
# Weggehen hört auf. Welcher Fisch wann beisst, bestimmt der Server (LeisureService); hier laufen Schnur, Schwimmer und
# die Spannung (FishFight). Die Anzeige dazu ist FishingDisplay.
class_name Fishing
extends Node3D

enum Phase { OFF, CASTING, WAITING, BITE, FIGHT, SHOW }

signal phase_changed(phase: Phase)

const CHECK_SECONDS: float = 0.25
## Der Hinweis hängt so weit vor der Figur.
const PROMPT_DISTANCE: float = 1.1
const CAST_SECONDS: float = 0.55
const SHOW_SECONDS: float = 3.0
const MOVE_LIMIT: float = 1.2
const HOLD_SECONDS: float = 1.0
## Spitze der Rute im Modell (Meter über dem Griff).
const ROD_TIP: Vector3 = Vector3(0.0, 1.54, 0.0)
const LINE_POINTS: int = 14
const LINE_COLOR: Color = Color(0.92, 0.94, 0.96, 0.85)
const FLOAT_SCENE: PackedScene = preload("res://scenes/effects/fishing_float.tscn")

var phase: Phase = Phase.OFF
var fight: FishFight = null
## Letzter Fang fürs Fischbuch und die Anzeige: {id, length, kept, is_new, is_record}.
var last_catch: Dictionary = {}

var _player: Player
var _cursor: Interactable
var _spot: Vector3 = Vector3.INF
var _float: Node3D
var _line: MeshInstance3D
var _line_mesh: ImmediateMesh = ImmediateMesh.new()
var _started_at: Vector3
var _strength: float = 0.3
var _time: float = 0.0
var _check_timer: float = 0.0
var _reel_timer: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	top_level = true
	WorldPosition.follow(self)
	_create_cursor()
	_float = FLOAT_SCENE.instantiate() as Node3D
	_float.visible = false
	add_child(_float)
	_line = MeshInstance3D.new()
	_line.mesh = _line_mesh
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = LINE_COLOR
	_line.material_override = material
	add_child(_line)
	Client.fishing_event.connect(_on_fishing_event)
	Client.request_finished.connect(_on_request_finished)
	Events.menu_toggled.connect(func(is_open: bool) -> void:
		if is_open:
			stop())


func is_active() -> bool:
	return phase != Phase.OFF


## Die Taste «Benutzen», während geangelt wird.
func press() -> void:
	match phase:
		Phase.BITE:
			Client.fish("hook")
		Phase.WAITING, Phase.CASTING, Phase.SHOW:
			stop()


func start() -> void:
	if is_active() or not _spot.is_finite():
		return
	_started_at = _player.global_position
	last_catch = {}
	_set_phase(Phase.CASTING)
	_player.perform(FigureMoves.FISH_CAST, GameData.leisure.rod)
	_player.face(_spot)
	Sounds.play_at(&"line_cast", _player.global_position + Vector3.UP * 1.5)


func stop() -> void:
	if not is_active():
		return
	if phase in [Phase.WAITING, Phase.BITE, Phase.FIGHT]:
		Client.fish("stop")
	_set_phase(Phase.OFF)
	_player.stop_performing()


# ---------------------------------------------------------------------------------------------- Ablauf

func _physics_process(delta: float) -> void:
	if not is_active():
		_check_timer -= delta
		if _check_timer <= 0.0:
			_check_timer = CHECK_SECONDS
			_look_for_water()
		return
	_time += delta
	if _player.global_position.distance_to(_started_at) > MOVE_LIMIT or _player.is_swimming() or _player.wants_to_walk():
		stop()
		return
	match phase:
		Phase.CASTING:
			if _time >= CAST_SECONDS:
				_float.visible = true
				_set_phase(Phase.WAITING)
				Client.fish("cast_relaxed" if Accessibility.relaxed else "cast", _spot)
				Sounds.play_at(&"float_plop", _spot)
				_ring()
		Phase.WAITING, Phase.BITE:
			_player.keep_performing(FigureMoves.FISH_WAIT, GameData.leisure.rod)
		Phase.FIGHT:
			_fight(delta)
		Phase.SHOW:
			if _time >= SHOW_SECONDS:
				stop()


func _process(_delta: float) -> void:
	_line.visible = phase in [Phase.WAITING, Phase.BITE, Phase.FIGHT]
	if not _line.visible:
		_float.visible = false
		return
	var place: Vector3 = _spot
	if phase == Phase.BITE:
		place.y -= 0.09 + 0.05 * sin(_time * 17.0)
	elif phase == Phase.FIGHT:  # der Fisch schwimmt hin und her und kommt näher
		var home: Vector3 = _player.global_position
		var share: float = fight.progress * 0.7
		place = Vector3(lerpf(_spot.x, home.x, share), _spot.y, lerpf(_spot.z, home.z, share))
		var aside: Vector3 = (_spot - home).cross(Vector3.UP).normalized()
		place += aside * sin(_time * 1.9) * 1.2 * (1.0 - fight.progress) + Vector3.DOWN * 0.08
	else:
		place.y += 0.015 * sin(_time * 2.2)
	_float.global_position = place
	_draw_line(_rod_tip(), place)


func _fight(delta: float) -> void:
	var is_reeling: bool = Accessibility.is_held(&"interact")
	_player.keep_performing(FigureMoves.FISH_REEL if is_reeling else FigureMoves.FISH_WAIT, GameData.leisure.rod)
	_reel_timer -= delta
	if _reel_timer <= 0.0:
		_reel_timer = 0.5
		if is_reeling:
			Sounds.play_at(&"reel", _player.global_position + Vector3.UP)
		_ring()
	match fight.advance(delta, is_reeling):
		FishFight.Result.LANDED:
			Client.fish("land")
			_set_phase(Phase.SHOW)
		FishFight.Result.SNAPPED:
			_lose(tr("Zu viel Zug – der Fisch ist weg."))
		FishFight.Result.ESCAPED:
			_lose(tr("Die Schnur war zu locker – der Fisch ist weg."))


func _lose(text: String) -> void:
	Sounds.play_at(&"splash", _float.global_position)
	Client.notified.emit(text)
	stop()


func _on_request_finished(action: StringName, ok: bool, _target: Variant) -> void:
	if action != &"fish":
		return
	if phase == Phase.BITE and ok:
		fight = FishFight.new(Accessibility.leisure(), _strength)
		_set_phase(Phase.FIGHT)
	elif phase == Phase.WAITING and not ok:
		stop()


func _on_fishing_event(event: StringName, data: Dictionary) -> void:
	match event:
		LeisureService.BITE:
			if phase == Phase.WAITING:
				_strength = float(data.get("strength", 0.3))
				_set_phase(Phase.BITE)
				Sounds.play_at(&"fish_bite", _spot)
				_ring()
		LeisureService.ESCAPED:
			if phase == Phase.BITE:
				_lose(tr("Zu langsam – der Köder ist weg."))
		LeisureService.CAUGHT:
			last_catch = data
			var fish: FishData = GameData.get_fish(String(data.id))
			Sounds.play_at(&"splash", _float.global_position)
			_player.perform(FigureMoves.FISH_SHOW, GameData.leisure.rod)
			_player.show_catch(fish.item)
			phase_changed.emit(phase)


func _set_phase(value: Phase) -> void:
	phase = value
	_time = 0.0
	Accessibility.release(&"interact")
	_cursor.enabled = false
	_player.look_past_figure(is_active())
	phase_changed.emit(value)


# ---------------------------------------------------------------------------------------------- Wasser suchen

func _create_cursor() -> void:
	_cursor = Interactable.new()
	_cursor.name = "Cursor"
	_cursor.prompt_text = "Angeln"
	_cursor.user_move = &""
	_cursor.enabled = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.5
	shape.shape = sphere
	_cursor.add_child(shape)
	add_child(_cursor)
	_cursor.interacted.connect(func(_user: Node3D) -> void: start())


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_spot = WorldPosition.shifted(_spot, by)
	_started_at = WorldPosition.shifted(_started_at, by)


func _look_for_water() -> void:
	var state: PlayerState = Client.get_state()
	_spot = Vector3.INF
	if state != null and state.inventory.count(GameData.leisure.rod.id) > 0 and not _player.is_swimming() and not _player.is_sitting():
		_spot = find_spot(GameWorld.of(self), _player.global_position, _player.get_facing_direction())
	_cursor.enabled = _spot.is_finite()
	if _cursor.enabled:
		_cursor.global_position = _player.global_position + _player.get_facing_direction() * PROMPT_DISTANCE + Vector3.UP * 0.8


## Die weiteste Stelle in Blickrichtung mit genug Tiefe, die nicht zu tief unter der Figur liegt; INF = keine.
static func find_spot(world: GameWorld, from: Vector3, facing: Vector3) -> Vector3:
	if world == null:
		return Vector3.INF
	var config: LeisureConfig = GameData.leisure
	for share: float in [1.0, 0.8, 0.6, 0.45]:
		var spot: Vector3 = from + facing * config.cast_distance * share
		if LeisureService.depth_at(world, spot) < config.min_water_depth:
			continue
		spot.y = world.streamer.sampler.lake_level_at(spot.x, spot.z)
		if from.y - spot.y <= config.max_bank_height and from.y - spot.y > -0.5:
			return spot
	return Vector3.INF


# ---------------------------------------------------------------------------------------------- Schnur

func _rod_tip() -> Vector3:
	var held := _player.held_item(HandItem.RIGHT)
	return held.thing.global_transform * ROD_TIP if held != null else _player.global_position + Vector3.UP * 2.0


# Die Schnur hängt durch; im Kampf ist sie gespannt.
func _draw_line(from: Vector3, to: Vector3) -> void:
	var sag: float = 0.04 if phase == Phase.FIGHT else 0.35
	_line_mesh.clear_surfaces()
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for index: int in LINE_POINTS:
		var share: float = float(index) / (LINE_POINTS - 1)
		_line_mesh.surface_add_vertex(from.lerp(to, share) + Vector3.DOWN * sag * sin(share * PI))
	_line_mesh.surface_end()
	_line.global_transform = Transform3D.IDENTITY


func _ring() -> void:
	var effects: EffectLayer = EffectLayer.of(self)
	if effects != null:
		effects.add_ring(_float.global_position if _float.visible else _spot, 0.7, 1.4)
