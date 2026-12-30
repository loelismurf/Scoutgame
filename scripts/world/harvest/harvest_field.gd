# Verwaltet alle abbaubaren Bäume und Steine der Landschaft (Knoten «World/Harvest», E-047).
#
# Gemerkt wird nur, was vom Normalzustand abweicht: Ein unberührter Baum hat keinen Eintrag. Nur der Server
# ändert Zustände (hit, Nachwachsen) und meldet sie mit state_changed; WorldSync schickt sie an die Clients.
# Diese zeigen sie bloss an (apply_state).
#
#   stehend ── letzter Schlag ──► liegt am Boden ── zerlegt ──► Strunk
#      ▲                                └──────── Zeit um ────────┤
#      └── 4 Wachstumsgrössen ◄── kleiner Baum ◄──── Zeit um ─────┘
class_name HarvestField
extends Node3D

## Der Zustand eines Baums oder Steins hat sich geändert.
signal state_changed(spot_id: String)
## Jemand hat zugeschlagen, das Objekt steht noch (progress 0–1).
signal was_hit(spot_id: String, progress: float)

const GROUP: StringName = &"harvest_field"
## STANDING: steht (evtl. noch klein) · FALLEN: liegt am Boden · GONE: Strunk oder weg · CLEARED: weg, ohne Strunk
enum Phase { STANDING, FALLEN, GONE, CLEARED }

## Rasterweite, in der Objekte zum schnellen Suchen abgelegt werden.
const CELL_SIZE: float = 8.0
## Wie weit neben dem Objekt die eigene Figur noch zuschlagen kann, und wie hoch/tief.
const REACH: float = 1.7
const REACH_HEIGHT: float = 3.0
## Die Figur muss ungefähr hinschauen (1 = genau darauf, 0 = quer daneben).
const MIN_FACING: float = 0.25
## Unter Gebäuden und Figuren wächst nichts; nach dieser Zeit wird es nochmals versucht.
const RETRY_SECONDS: float = 60.0
const BUILDING_MARGIN: float = 0.6
const PLAYER_MARGIN: float = 1.2
const FALL_SECONDS: float = 1.1
## Abbrechen von Hand (HarvestStep.snapped_stump): So viel vom Schwung bleibt nach einem Griff als Biegung zurück,
## so lange kippt das gebrochene Stück um, liegt da und wird weggeräumt.
const BEND_KEPT: float = 0.6
const SNAP_SECONDS: float = 0.42
const SNAP_LIES_SECONDS: float = 1.1
const SNAP_CLEAR_SECONDS: float = 0.35
const SNAP_SOUND: StringName = &"wood_snap"
const GAIN_TEXT_COLOR: Color = Color(1.0, 0.95, 0.6)

@export var streamer: WorldStreamer

# Kennung → {phase, stage, time_left, yaw, position}. time_left zählt nur auf dem Server.
var _states: Dictionary[String, Dictionary] = {}
# Kennung → angefangene Arbeit (0–1). Wird nicht gespeichert.
var _progress: Dictionary[String, float] = {}
var _spots: Dictionary[String, HarvestSpot] = {}
var _zone_spots: Dictionary[Vector2i, Array] = {}
var _cells: Dictionary[Vector2i, Array] = {}
var _data_by_seed: Dictionary[int, HarvestData] = {}
# Kennung → Knoten für liegenden Stamm und Strunk
var _visuals: Dictionary[String, Node3D] = {}
var _tweens: Dictionary[String, Tween] = {}
# Kennung → Biegung eines angebrochenen Bäumchens: Achse mal Winkel (Bogenmass)
var _bends: Dictionary[String, Vector3] = {}
# Unsichtbares «Benutzen»-Objekt, das zum nächsten Baum oder Stein vor der eigenen Figur springt.
var _cursor: Interactable
var _cursor_spot_id: String = ""
# Eigener Schlag, auf dessen Antwort gewartet wird (für den Text «+1 Holz»).
var _asked_spot_id: String = ""
var _asked_step: HarvestStep = null
var _asked_amount: int = 0


func _ready() -> void:
	add_to_group(GROUP)
	for layer: ScatterLayer in streamer.world_data.scatter_layers:
		if layer.harvest != null:
			_data_by_seed[layer.seed] = layer.harvest
	_create_cursor()
	streamer.zone_loaded.connect(_on_zone_loaded)
	streamer.zone_unloaded.connect(_on_zone_unloaded)
	Server.building_spawned.connect(_on_building_spawned)
	Client.request_finished.connect(_on_request_finished)


func _physics_process(delta: float) -> void:
	_move_cursor()
	if Network.is_server():
		advance(delta)


# --------------------------------------------------------------------------------------------
# Fragen
# --------------------------------------------------------------------------------------------

func get_spot(spot_id: String) -> HarvestSpot:
	return _spots.get(spot_id)


func phase_of(spot_id: String) -> Phase:
	return _states[spot_id].phase if _states.has(spot_id) else Phase.STANDING


## Wachstumsgrösse 0 … (Anzahl − 1); ausgewachsen = die letzte.
func stage_of(spot_id: String) -> int:
	if _states.has(spot_id):
		return _states[spot_id].stage
	return maxi(_data_of(spot_id).growth.size() - 1, 0)


## Was hier gerade zu tun ist (fällen, zerlegen, ausgraben) oder null.
func current_step(spot_id: String) -> HarvestStep:
	var spot: HarvestSpot = get_spot(spot_id)
	if spot == null:
		return null
	match phase_of(spot_id):
		Phase.STANDING:
			return _standing_step(spot_id)
		Phase.FALLEN:
			return spot.data.fallen_step
	return null


## Material, das der aktuelle Schritt mit diesem Werkzeug gibt: grosse Bäume mehr, junge weniger, ein gutes Werkzeug etwas mehr.
func current_amount(spot_id: String, tool: ItemData = null) -> int:
	var step: HarvestStep = current_step(spot_id)
	if step == null or _yield_factor(spot_id) <= 0.0:
		return 0
	return maxi(roundi(step.amount * _work_factor(spot_id) * (1.0 + (tool.bonus_yield if tool != null else 0.0))), 1)


func progress_of(spot_id: String) -> float:
	return _progress.get(spot_id, 0.0)


## Stelle, an der jemand bei «from» arbeiten würde: der Stamm bzw. der nächste Punkt am liegenden Stamm.
func work_position(spot_id: String, from: Vector3) -> Vector3:
	var spot: HarvestSpot = get_spot(spot_id)
	if phase_of(spot_id) != Phase.FALLEN:
		return spot.place()
	return Geometry3D.get_closest_point_to_segment(from, spot.place(),
		_trunk_end(spot, spot.data.trunk_share))


## Alle geladenen Bäume und Steine im Umkreis (waagrecht gemessen).
func spots_near(point: Vector3, radius: float) -> Array[HarvestSpot]:
	var result: Array[HarvestSpot] = []
	var from: Vector2i = _cell_of(point - Vector3(radius, 0, radius))
	var to: Vector2i = _cell_of(point + Vector3(radius, 0, radius))
	for x: int in range(from.x, to.x + 1):
		for z: int in range(from.y, to.y + 1):
			for spot: HarvestSpot in _cells.get(Vector2i(x, z), []):
				if _flat(spot.place() - point).length() <= radius:
					result.append(spot)
	return result


# --------------------------------------------------------------------------------------------
# Server: abbauen und nachwachsen
# --------------------------------------------------------------------------------------------

## Ein Schlag. «hits» = so viele gute Schläge braucht diese Person für einen ausgewachsenen Baum der Grösse 1; quality 0–1: wie gut
## er war. Gibt true zurück, wenn der Schritt damit fertig ist. Prüfungen macht vorher Server.request_harvest.
func hit(spot_id: String, hits: float, from: Vector3, quality: float = 1.0) -> bool:
	var needed: int = maxi(roundi(hits * _work_factor(spot_id)), 1)
	var progress: float = progress_of(spot_id) + quality / needed
	if progress < 0.999:
		_progress[spot_id] = progress
		show_hit(spot_id, progress)
		was_hit.emit(spot_id, progress)
		return false
	_progress.erase(spot_id)
	_finish_step(spot_id, from)
	return true


## Zeit vergehen lassen (jedes Bild; Tests rufen es mit vielen Sekunden auf).
func advance(seconds: float) -> void:
	var due: Array[String] = []
	for spot_id: String in _states:
		_states[spot_id].time_left -= seconds
		if _states[spot_id].time_left <= 0.0:
			due.append(spot_id)
	for spot_id: String in due:
		_grow(spot_id)


## Alles sofort wieder ausgewachsen (Spieltest-Werkzeug F9).
func regrow_all() -> void:
	for spot_id: String in _states.keys():
		_set_state(spot_id, {})


func _finish_step(spot_id: String, from: Vector3) -> void:
	var spot: HarvestSpot = get_spot(spot_id)
	if phase_of(spot_id) == Phase.FALLEN:
		var state: Dictionary = _states[spot_id].duplicate()  # die Zeit bis zum Nachwachsen läuft weiter
		state.phase = Phase.GONE
		_set_state(spot_id, state)
		return
	var stage: int = stage_of(spot_id)
	var leaves_trunk: bool = spot.data.fallen_step != null and current_step(spot_id) == spot.data.first_step \
		and roundi(spot.data.fallen_step.amount * _work_factor(spot_id)) > 0
	# Der Baum fällt von der Person weg.
	var away: Vector3 = _flat(spot.place() - from)
	_set_state(spot_id, {
		"phase": Phase.FALLEN if leaves_trunk else Phase.GONE,
		"stage": stage,
		"time_left": spot.data.regrow_seconds,
		"yaw": atan2(away.x, away.z),
		"position": WorldPosition.of(spot.place()),
	})


func _grow(spot_id: String) -> void:
	var data: HarvestData = _data_of(spot_id)
	var state: Dictionary = _states[spot_id].duplicate()
	if data == null:  # Schicht gibt es in dieser Version nicht mehr
		_set_state(spot_id, {})
		return
	var place: Vector3 = (state.position as WorldPosition).scene()
	if _is_built_over(place):
		state.phase = Phase.CLEARED
		state.time_left = RETRY_SECONDS
		_set_state(spot_id, state)
		return
	if _is_player_at(place):
		_states[spot_id].time_left = RETRY_SECONDS
		return
	var next_stage: int = state.stage + 1 if state.phase == Phase.STANDING else 0
	if next_stage >= data.growth.size() - 1:
		_set_state(spot_id, {})  # ausgewachsen: wie unberührt
		return
	state.phase = Phase.STANDING
	state.stage = next_stage
	state.time_left = data.growth_seconds
	_progress.erase(spot_id)
	_set_state(spot_id, state)


# Neues Gebäude: Steine, Strünke, Stämme und kleine Bäume darunter verschwinden (grosse blockieren den Bau).
func _on_building_spawned(instance: Node3D, building: BuildingData) -> void:
	if not Network.is_server() or building is HomeElementData:  # um Heime sorgt sich schon ihr Grundstück
		return
	var radius: float = Vector2(building.footprint.x, building.footprint.z).length() * 0.5 + BUILDING_MARGIN
	for spot: HarvestSpot in spots_near(instance.global_position, radius):
		if _covers(instance, building, spot.place()):
			_set_state(spot.id, {"phase": Phase.CLEARED, "stage": 0, "time_left": spot.data.regrow_seconds,
				"yaw": 0.0, "position": WorldPosition.of(spot.place())})


func _is_built_over(point: Vector3) -> bool:
	var container: Node = get_tree().get_first_node_in_group(BuildRules.CONTAINER_GROUP)
	if container == null:
		return false
	for child: Node in container.get_children():
		if child is HomePiece:
			continue
		var building: BuildingData = GameData.get_building(String(child.get_meta(&"building_id", "")))
		if building != null and _covers(child as Node3D, building, point):
			return true
	return false


func _covers(instance: Node3D, building: BuildingData, point: Vector3) -> bool:
	var flat: Vector3 = _flat(point - instance.global_position).rotated(Vector3.UP, -instance.global_rotation.y)
	return absf(flat.x) < building.footprint.x * 0.5 + BUILDING_MARGIN \
		and absf(flat.z) < building.footprint.z * 0.5 + BUILDING_MARGIN


func _is_player_at(point: Vector3) -> bool:
	for player_id: int in Server.get_player_ids():
		var node: Node3D = Server.get_player_node(player_id)
		if node != null and node.is_inside_tree() and node.global_position.distance_to(point) < PLAYER_MARGIN:
			return true
	return false


# --------------------------------------------------------------------------------------------
# Speichern und Netzwerk: ein Zustand als kurze Liste [phase, stage, time_left, yaw, x, y, z]
# --------------------------------------------------------------------------------------------

## Ein Zustand als Liste; leer = ausgewachsen.
func pack_state(spot_id: String) -> Array:
	if not _states.has(spot_id):
		return []
	var state: Dictionary = _states[spot_id]
	var point: WorldPosition = state.position
	return [state.phase, state.stage, snappedf(state.time_left, 0.1), snappedf(state.yaw, 0.01),
		snappedf(point.x, 0.01), snappedf(point.y, 0.01), snappedf(point.z, 0.01)]


## Alles, was vom Normalzustand abweicht: Kennung → Liste.
func pack_all() -> Dictionary:
	var result: Dictionary = {}
	for spot_id: String in _states:
		result[spot_id] = pack_state(spot_id)
	return result


## Gespeicherten Stand bzw. Stand des Servers übernehmen (ohne Animation).
func restore(saved: Dictionary) -> void:
	for spot_id: String in _states.keys():
		if not saved.has(spot_id):
			_set_state(spot_id, {}, false)
	for spot_id: Variant in saved:
		if spot_id is String and saved[spot_id] is Array:
			apply_state(spot_id, saved[spot_id], false)


## Einen Zustand aus einer Liste übernehmen. Ungültiges wird übergangen.
func apply_state(spot_id: String, packed: Array, animate: bool = true) -> void:
	var data: HarvestData = _data_of(spot_id)
	if data == null:
		return
	if packed.size() != 7:
		_set_state(spot_id, {}, animate)
		return
	_set_state(spot_id, {
		"phase": clampi(int(packed[0]), Phase.STANDING, Phase.CLEARED) as Phase,
		"stage": clampi(int(packed[1]), 0, maxi(data.growth.size() - 1, 0)),
		"time_left": float(packed[2]),
		"yaw": float(packed[3]),
		"position": WorldPosition.new(packed[4], packed[5], packed[6]),
	}, animate)


# Leerer Zustand = ausgewachsen.
func _set_state(spot_id: String, state: Dictionary, animate: bool = true) -> void:
	var before: Phase = phase_of(spot_id)
	if state.is_empty():
		_states.erase(spot_id)
	else:
		_states[spot_id] = state
	_progress.erase(spot_id)
	_show(spot_id, before if animate else phase_of(spot_id))
	state_changed.emit(spot_id)


# --------------------------------------------------------------------------------------------
# Anzeige
# --------------------------------------------------------------------------------------------

## Kurzes Wackeln nach einem Schlag (Server und Clients).
func show_hit(spot_id: String, progress: float) -> void:
	_progress[spot_id] = progress
	var spot: HarvestSpot = get_spot(spot_id)
	if spot == null or phase_of(spot_id) == Phase.FALLEN and not _visuals.has(spot_id):
		return
	_burst_hit(spot, phase_of(spot_id))
	var tween: Tween = _new_tween(spot_id)
	if phase_of(spot_id) == Phase.FALLEN:
		var trunk: Node3D = _visuals[spot_id].get_node("Trunk")
		var rest: Vector3 = spot.transform.origin
		tween.tween_method(func(t: float) -> void:
			trunk.position = rest + Vector3.UP * 0.06 * sin(t * PI), 0.0, 1.0, 0.16)
		return
	var scale: float = _scale_of(spot_id)
	var step: HarvestStep = current_step(spot_id)
	if step.snapped_stump != null:
		_bend(spot, scale, step, progress, tween)
		return
	var axis: Vector3 = _sway_axis(spot)
	var sway: float = deg_to_rad(step.sway)
	tween.tween_method(func(t: float) -> void:
		spot.draw(scale, Basis(axis, sway * sin(t * TAU) * (1.0 - t))), 0.0, 1.0, 0.3 + sway)


# Das Bäumchen wird umgebogen, federt nach und bleibt schief: mit jedem Griff etwas mehr, bis es bricht.
func _bend(spot: HarvestSpot, scale: float, step: HarvestStep, progress: float, tween: Tween) -> void:
	var before: Vector3 = _bends.get(spot.id, Vector3.ZERO)
	var axis: Vector3 = before.normalized() if before != Vector3.ZERO else _sway_axis(spot)
	var pushed: float = deg_to_rad(step.sway)
	var kept: float = pushed * BEND_KEPT * progress
	_bends[spot.id] = axis * kept
	tween.tween_method(func(angle: float) -> void: spot.draw(scale, Basis(axis, angle)), before.length(), pushed, 0.12) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(t: float) -> void:
		spot.draw(scale, Basis(axis, kept + (pushed - kept) * cos(t * TAU * 1.5) * pow(1.0 - t, 2.0))), 0.0, 1.0, 0.7)


# Das Bäumchen biegt sich von der eigenen Figur weg, wenn sie daran arbeitet, sonst irgendwohin.
func _sway_axis(spot: HarvestSpot) -> Vector3:
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	var away: Vector3 = _flat(spot.place() - player.global_position) if player != null else Vector3.ZERO
	if away.length() < 0.1 or away.length() > REACH * 1.5:
		return Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	return Vector3.UP.cross(away.normalized())


# Aussehen und Kollision an den Zustand anpassen. «before»: vorheriger Zustand (für die Animation).
func _show(spot_id: String, before: Phase) -> void:
	_clear_visual(spot_id)
	var bend: Vector3 = _bends.get(spot_id, Vector3.ZERO)
	_bends.erase(spot_id)
	var spot: HarvestSpot = get_spot(spot_id)
	if spot == null:
		return
	var phase: Phase = phase_of(spot_id)
	if phase == Phase.STANDING:
		spot.set_solid(spot.data.growth.is_empty() or spot.data.growth[stage_of(spot_id)].solid)
		var scale: float = _scale_of(spot_id)
		if before == Phase.STANDING:
			spot.draw(scale)
		else:  # neu gewachsen: poppt auf
			_new_tween(spot_id).tween_method(func(t: float) -> void: spot.draw(scale * t), 0.05, 1.0, 0.45) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	spot.set_solid(false)
	spot.draw(0.0)
	if before == Phase.STANDING and phase != Phase.CLEARED and not spot.data.finish_sound.is_empty():
		var sound: StringName = SNAP_SOUND if _standing_step(spot_id).snapped_stump != null else spot.data.finish_sound
		Sounds.play_at(sound, spot.place() + Vector3.UP, linear_to_db(maxf(_scale_of(spot_id), 0.1)))
	if phase == Phase.CLEARED or LaunchMode.is_pure_server:
		return
	var visual: Node3D = Node3D.new()
	visual.position = Vector3(spot.corner.x, 0.0, spot.corner.y)  # wie der Node der Zone
	add_child(visual)
	_visuals[spot_id] = visual
	var size: float = spot.transform.basis.get_scale().x * _scale_of(spot_id)
	var broken: HarvestStep = _standing_step(spot_id)
	if phase == Phase.GONE and broken.snapped_stump != null:
		_add_snapped(spot, visual, size, broken, bend, before == Phase.STANDING)
		return
	if spot.data.stump_scene != null:
		var stump: Node3D = spot.data.stump_scene.instantiate()
		stump.scale = Vector3.ONE * size
		visual.add_child(stump)
		stump.position = spot.transform.origin
	if phase == Phase.FALLEN:
		_add_trunk(spot, visual, size, before == Phase.STANDING)


# Von Hand abgebrochen: Der zersplitterte Stummel bleibt, das Stück darüber knickt in Biegerichtung um und liegt kurz da,
# dann wird das Holz aufgehoben.
func _add_snapped(spot: HarvestSpot, visual: Node3D, size: float, step: HarvestStep, bend: Vector3, falls: bool) -> void:
	var yaw: float = _states[spot.id].yaw
	var stub: Node3D = step.snapped_stump.instantiate()
	stub.name = "Stub"
	stub.scale = Vector3.ONE * size
	visual.add_child(stub)
	stub.position = spot.transform.origin
	stub.rotation.y = yaw  # die langen Splitter (+Z im Modell) stehen auf der Seite, auf die es kippt
	if not falls:
		return
	var top: Node3D = _loose_copy(spot, visual)
	var hinge: Vector3 = spot.transform.origin + Vector3.UP * step.snap_height * size
	top.position = hinge
	var fall_axis: Vector3 = Vector3.UP.cross(Vector3(sin(yaw), 0.0, cos(yaw)))
	var upright: Basis = spot.transform.basis.orthonormalized()
	var length: float = maxf(_real_height(spot), 1.0)
	var end: Vector3 = streamer.ground_position(visual.global_position + hinge + Vector3(sin(yaw), 0.0, cos(yaw)) * length, 0.1)
	var angle: float = Vector3.UP.angle_to(end - visual.global_position - hinge)
	var tilt_to := func(turned: float) -> void:
		top.global_basis = (Basis(fall_axis, turned) * upright).scaled(Vector3.ONE * size)
	tilt_to.call(bend.length())
	var foot: Vector3 = visual.global_position + hinge
	EffectLayer.burst_at(self, EffectLayer.SPLINTERS, foot, 1.0)
	EffectLayer.burst_at(self, spot.data.hit_effect, foot + Vector3.UP * length * 0.5, 1.2)
	var tween: Tween = _new_tween(spot.id)
	tween.tween_method(tilt_to, bend.length(), angle, SNAP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		EffectLayer.burst_at(self, EffectLayer.DUST, foot.lerp(end, 0.6), 0.7)
		EffectLayer.burst_at(self, spot.data.hit_effect, foot.lerp(end, 0.8), 1.0))
	tween.tween_method(tilt_to, angle, angle * 0.95, 0.09)
	tween.tween_method(tilt_to, angle * 0.95, angle, 0.09)
	tween.tween_interval(SNAP_LIES_SECONDS)
	tween.tween_property(top, "scale", Vector3.ONE * 0.01, SNAP_CLEAR_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(top.queue_free)


# Der Baum als eigenes Objekt, zum Umfallen. Manche Baumszenen haben eine Kollision; sie soll niemanden einsperren.
func _loose_copy(spot: HarvestSpot, visual: Node3D) -> Node3D:
	var trunk: Node3D = spot.scene.instantiate()
	trunk.name = "Trunk"
	for shape: Node in trunk.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).disabled = true
	visual.add_child(trunk)
	return trunk


func _add_trunk(spot: HarvestSpot, visual: Node3D, size: float, falls: bool) -> void:
	var trunk: Node3D = _loose_copy(spot, visual)
	trunk.position = spot.transform.origin
	var upright: Basis = spot.transform.basis.orthonormalized()
	var direction: Vector3 = (_trunk_end(spot, 1.0) - spot.place()).normalized()
	var axis: Vector3 = Vector3.UP.cross(direction).normalized()
	var angle: float = Vector3.UP.angle_to(direction)
	var tilt_to := func(t: float) -> void:
		trunk.global_basis = (Basis(axis, angle * t) * upright).scaled(Vector3.ONE * size)
	if not falls:
		tilt_to.call(1.0)
		return
	tilt_to.call(0.0)
	var tween: Tween = _new_tween(spot.id)
	tween.tween_method(tilt_to, 0.0, 1.0, FALL_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(_burst_fall.bind(spot))
	tween.tween_method(tilt_to, 1.0, 0.97, 0.12)
	tween.tween_method(tilt_to, 0.97, 1.0, 0.12)


# Staub und Blätter, wo der Stamm aufschlägt.
func _burst_fall(spot: HarvestSpot) -> void:
	for share: float in [0.35, 0.7, 1.0]:
		var place: Vector3 = _trunk_end(spot, share)
		EffectLayer.burst_at(self, EffectLayer.DUST, place, 1.8)
		EffectLayer.burst_at(self, spot.data.hit_effect, place + Vector3.UP * 0.6, 1.4)


# Aus der Krone lösen sich Blätter, am Fuss oder am liegenden Stamm staubt es; Steine sprühen Funken.
func _burst_hit(spot: HarvestSpot, phase: Phase) -> void:
	if spot.data.hit_effect.is_empty():
		return
	var foot: Vector3 = spot.place()
	if phase == Phase.STANDING and spot.data.height > 0.0:
		# Splitter fliegen dort, wo die Klinge trifft, Blätter lösen sich in der Krone.
		var high: float = 0.9 if spot.data.hit_effect == EffectLayer.SPLINTERS else minf(_real_height(spot) * 0.4, 4.0)
		EffectLayer.burst_at(self, spot.data.hit_effect, foot + Vector3.UP * high, 1.5)
		EffectLayer.burst_at(self, EffectLayer.DUST, foot + Vector3.UP * 0.8, 0.35)
	elif phase == Phase.FALLEN:
		EffectLayer.burst_at(self, EffectLayer.DUST, _trunk_end(spot, 0.3), 0.5)
	else:
		EffectLayer.burst_at(self, spot.data.hit_effect, foot + Vector3.UP * 0.4)
		EffectLayer.burst_at(self, EffectLayer.DUST, foot + Vector3.UP * 0.3, 0.4)


func _clear_visual(spot_id: String) -> void:
	if _tweens.has(spot_id):
		_tweens[spot_id].kill()
		_tweens.erase(spot_id)
	if _visuals.has(spot_id):
		_visuals[spot_id].queue_free()
		_visuals.erase(spot_id)


func _new_tween(spot_id: String) -> Tween:
	if _tweens.has(spot_id):
		_tweens[spot_id].kill()
	var tween: Tween = create_tween()
	_tweens[spot_id] = tween
	tween.finished.connect(func() -> void:
		if _tweens.get(spot_id) == tween:
			_tweens.erase(spot_id))
	return tween


# --------------------------------------------------------------------------------------------
# Die eigene Figur: nächster Baum oder Stein in Blickrichtung
# --------------------------------------------------------------------------------------------

func _create_cursor() -> void:
	_cursor = Interactable.new()
	_cursor.name = "Cursor"
	_cursor.enabled = false
	_cursor.top_level = true  # nah an der Figur, darum in der Szene statt in der Welt gerechnet
	_cursor.repeat_seconds = GameData.rules.hit_interval_seconds
	_cursor.user_move = &""  # siehe Player.work_on
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	shape.shape = sphere
	_cursor.add_child(shape)
	add_child(_cursor)
	_cursor.interacted.connect(_on_cursor_used)


func _move_cursor() -> void:
	var player := get_tree().get_first_node_in_group(Player.LOCAL_GROUP) as Player
	_cursor_spot_id = _best_spot_for(player) if player != null and player.is_visible_in_tree() else ""
	_cursor.enabled = not _cursor_spot_id.is_empty()
	if not _cursor.enabled:
		return
	_cursor.global_position = work_position(_cursor_spot_id, player.global_position) + Vector3.UP * 0.8
	var step: HarvestStep = current_step(_cursor_spot_id)
	var prompt: String = tr(step.prompt_text)
	if not Client.get_state().progression.has_skill(step.required_skill, step.required_level):
		prompt = tr("%s – braucht %s") % [prompt, GameData.skill_text(step.required_skill, step.required_level)]
	elif step.needs_tool and step.pick_tool(Client.get_state().inventory) == null:
		prompt = tr("%s – braucht %s") % [prompt, step.tool_names()]
	var progress: float = progress_of(_cursor_spot_id)
	_cursor.prompt_text = prompt if progress <= 0.0 else tr("%s  (%d %%)") % [prompt, roundi(progress * 100.0)]


func _best_spot_for(player: Player) -> String:
	var best: String = ""
	var best_distance: float = REACH
	var facing: Vector3 = _flat(player.get_facing_direction()).normalized()
	# Liegende Stämme reichen weit vom Strunk weg, deshalb der grosse Suchkreis.
	for spot: HarvestSpot in spots_near(player.global_position, 12.0):
		if current_step(spot.id) == null:
			continue
		var offset: Vector3 = work_position(spot.id, player.global_position) - player.global_position
		var flat: Vector3 = _flat(offset)
		if flat.length() < best_distance and absf(offset.y) < REACH_HEIGHT \
				and (flat.length() < 0.5 or facing.dot(flat.normalized()) > MIN_FACING):
			best = spot.id
			best_distance = flat.length()
	return best


func _on_cursor_used(user: Node3D) -> void:
	var step: HarvestStep = current_step(_cursor_spot_id)
	if user is Player and step != null:
		var spot_id: String = _cursor_spot_id
		(user as Player).work_on(step, _cursor.global_position, _strike.bind(spot_id),
			func() -> bool: return current_step(spot_id) == step)


# Der eigene Schlag sitzt: beim Server melden.
func _strike(quality: float, tool_id: String, spot_id: String) -> void:
	_asked_spot_id = spot_id
	_asked_step = current_step(spot_id)
	_asked_amount = current_amount(spot_id, GameData.get_item(tool_id) if not tool_id.is_empty() else null)
	Client.harvest(spot_id, quality, tool_id)


# Antwort des Servers auf den eigenen Schlag: War es der letzte, schwebt «+1 Holz» über der Stelle.
func _on_request_finished(action: StringName, ok: bool, _target: Variant) -> void:
	if action != &"harvest" or not ok or _asked_step == null or get_spot(_asked_spot_id) == null:
		return
	if current_step(_asked_spot_id) != _asked_step and _asked_amount > 0:
		Sounds.play(&"pick_up")
		FloatingText.spawn(self, _cursor.global_position + Vector3.UP * 0.6,
			tr("+%d %s") % [_asked_amount, _asked_step.item.display_name], GAIN_TEXT_COLOR)
		if not _asked_step.safety_hint_id.is_empty():
			SafetyHints.show_once(_asked_step.safety_hint_id)
	_asked_step = null


# --------------------------------------------------------------------------------------------
# Zonen und kleine Helfer
# --------------------------------------------------------------------------------------------

func _on_zone_loaded(zone: Vector2i) -> void:
	_zone_spots[zone] = streamer.harvest_spots_of(zone)
	for spot: HarvestSpot in _zone_spots[zone]:
		_spots[spot.id] = spot
		var cell: Vector2i = spot.cell(CELL_SIZE)
		if not _cells.has(cell):
			_cells[cell] = []
		_cells[cell].append(spot)
		if _states.has(spot.id):
			_show(spot.id, phase_of(spot.id))


func _on_zone_unloaded(zone: Vector2i) -> void:
	for spot: HarvestSpot in _zone_spots.get(zone, []):
		_clear_visual(spot.id)
		_spots.erase(spot.id)
		var cell: Vector2i = spot.cell(CELL_SIZE)
		_cells[cell].erase(spot)
		if _cells[cell].is_empty():
			_cells.erase(cell)
	_zone_spots.erase(zone)


func _data_of(spot_id: String) -> HarvestData:
	return _data_by_seed.get(spot_id.get_slice(":", 0).to_int())


# Die Wachstumsgrösse, in der dieses Objekt gerade steht (null = es wächst nicht in Stufen).
func _growth_of(spot_id: String) -> GrowthStage:
	var data: HarvestData = _data_of(spot_id)
	return data.growth[stage_of(spot_id)] if not data.growth.is_empty() else null


# Was an diesem Objekt zu tun ist oder war, solange es steht: Bäumchen abbrechen, Baum fällen …
func _standing_step(spot_id: String) -> HarvestStep:
	var growth: GrowthStage = _growth_of(spot_id)
	return growth.own_step if growth != null and growth.own_step != null else _data_of(spot_id).first_step


func _yield_factor(spot_id: String) -> float:
	var growth: GrowthStage = _growth_of(spot_id)
	return growth.yield_factor if growth != null else 1.0


func _scale_of(spot_id: String) -> float:
	var growth: GrowthStage = _growth_of(spot_id)
	return growth.scale if growth != null else 1.0


# So viel Material und Arbeit steckt darin, verglichen mit einem ausgewachsenen Objekt der Grösse 1.
func _work_factor(spot_id: String) -> float:
	var spot: HarvestSpot = get_spot(spot_id)
	var growth: GrowthStage = _growth_of(spot_id)
	if growth != null and growth.own_step != null:
		return 1.0
	return _yield_factor(spot_id) * pow(spot.transform.basis.get_scale().y, spot.data.size_power)


# So hoch ist dieser Baum gerade (Meter).
func _real_height(spot: HarvestSpot) -> float:
	return spot.data.height * spot.transform.basis.get_scale().y * _scale_of(spot.id)


# Punkt auf dem Boden unter dem liegenden Baum, «share» der Baumhöhe vom Strunk entfernt.
func _trunk_end(spot: HarvestSpot, share: float) -> Vector3:
	var end: Vector3 = spot.place() \
		+ Vector3(sin(_states[spot.id].yaw), 0.0, cos(_states[spot.id].yaw)) * _real_height(spot) * share
	return streamer.ground_position(end, 0.15)


# Felder sind ab der Mitte der Welt durchgezählt; sie bleiben gleich, wenn die Szene mit der Figur mitrückt.
func _cell_of(point: Vector3) -> Vector2i:
	return Vector2i(floori((point.x + WorldPosition.origin.x) / CELL_SIZE), floori((point.z + WorldPosition.origin.y) / CELL_SIZE))


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
