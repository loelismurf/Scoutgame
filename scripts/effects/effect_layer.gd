# Effekte in der Welt: Staub, Spritzer, Blätter, Spuren im Boden, Regenringe und fallende Blätter im Wald.
# Reine Darstellung auf jedem Rechner für sich, der Server weiss nichts davon. Hängt als «Effects» in der Welt.
#
#   EffectLayer.burst_at(self, EffectLayer.DUST, position)
class_name EffectLayer
extends Node3D

const GROUP: StringName = &"effect_layer"
const DUST: StringName = &"dust"
const SPLASH: StringName = &"splash"
const LEAVES: StringName = &"leaves"
const SPARKS: StringName = &"sparks"
const BUBBLES: StringName = &"bubbles"
const SPLINTERS: StringName = &"splinters"
const BURSTS: Dictionary[StringName, PackedScene] = {
	DUST: preload("res://scenes/effects/dust_puff.tscn"),
	SPLASH: preload("res://scenes/effects/splash.tscn"),
	LEAVES: preload("res://scenes/effects/leaf_burst.tscn"),
	SPARKS: preload("res://scenes/effects/stone_sparks.tscn"),
	BUBBLES: preload("res://scenes/effects/bubbles.tscn"),
	SPLINTERS: preload("res://scenes/effects/splinters.tscn"),
}
const FALLING_LEAVES: PackedScene = preload("res://scenes/effects/falling_leaves.tscn")
const TRACK_MATERIAL: ShaderMaterial = preload("res://assets/materials/effects/tracks.tres")
const RING_MATERIAL: ShaderMaterial = preload("res://assets/materials/effects/ring.tres")

## Bilder in assets/textures/effects/tracks.png.
enum Track { BOOT_LEFT, BOOT_RIGHT, DOG, FOX, HOOF, BIRD }

const CHECK_SECONDS: float = 0.4
const NORMAL_REACH: float = 0.25
const LEAVES_HEIGHT: float = 5.0

@export var world: GameWorld
@export var clock: WorldClock
## So viele Spuren bleiben höchstens liegen, und so lange (Sekunden).
@export var track_count: int = 400
@export var track_seconds: float = 90.0
## Weiter weg gibt es keine Schritte, Spritzer und Spuren (Meter).
@export var near_distance: float = 45.0
## Regenringe pro Sekunde bei starkem Regen, und in welchem Umkreis (Meter).
@export var rain_rings_per_second: float = 140.0
@export var rain_ring_radius: float = 9.0

var tracks: GroundMarks
var rings: GroundMarks

var _leaves: GPUParticles3D
var _check_timer: float = 0.0
var _rings_due: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	WorldPosition.stay_at_zero(self)
	WorldPosition.follow(self)
	tracks = GroundMarks.new()
	tracks.name = "Tracks"
	add_child(tracks)
	tracks.setup(TRACK_MATERIAL, track_count)
	rings = GroundMarks.new()
	rings.name = "Rings"
	add_child(rings)
	rings.setup(RING_MATERIAL, 160)
	var underwater := UnderwaterView.new()
	underwater.name = "Underwater"
	underwater.world = world
	add_child(underwater)
	var lake_life := LakeLife.new()
	lake_life.name = "LakeLife"
	lake_life.world = world
	add_child(lake_life)
	var ambience := Ambience.new()
	ambience.name = "Ambience"
	ambience.world = world
	ambience.clock = clock
	add_child(ambience)
	_leaves = FALLING_LEAVES.instantiate() as GPUParticles3D
	add_child(_leaves)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(_by: Vector3) -> void:
	EffectParticles.refill(_leaves)


## Der Effekt-Knoten der Welt (null = es gibt keinen, z. B. im Schaukasten).
static func of(node: Node) -> EffectLayer:
	return node.get_tree().get_first_node_in_group(GROUP) as EffectLayer if node.is_inside_tree() else null


## Kurzer Effekt an einem Ort. size: 1 = normal.
static func burst_at(node: Node, effect: StringName, place: Vector3, size: float = 1.0) -> void:
	var effects: EffectLayer = of(node)
	if effects != null:
		effects.burst(effect, place, size)


func burst(effect: StringName, place: Vector3, size: float = 1.0) -> void:
	if not BURSTS.has(effect):
		push_warning("EffectLayer: Effekt «%s» fehlt." % effect)
		return
	if not is_near(place):
		return
	var particles := BURSTS[effect].instantiate() as GPUParticles3D
	add_child(particles)
	particles.global_position = place
	particles.scale = Vector3.ONE * size
	for part: Node in [particles] + particles.get_children():
		(part as GPUParticles3D).emitting = true
	get_tree().create_timer(particles.lifetime * 2.0 + 0.5).timeout.connect(particles.queue_free)


## Ist der Ort nah genug an der Kamera, dass man den Effekt sieht?
func is_near(place: Vector3) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_squared_to(place) < near_distance * near_distance


## Abdruck im Boden. seconds 0 = bleibt liegen.
func add_track(place: Vector3, forward: Vector3, size: float, track: Track, seconds: float = -1.0) -> void:
	var ground: Vector3 = _surface(place)
	tracks.add(ground, forward, _normal_at(ground), size, track, track_seconds if seconds < 0.0 else seconds, 0.75)


## Ring, der auf dem Wasser oder nassen Boden grösser wird.
func add_ring(place: Vector3, size: float, seconds: float, strength: float = 0.6) -> void:
	rings.add(place, Vector3.FORWARD, Vector3.UP, size, 0, seconds, strength)


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or world == null:
		return
	var here: Vector3 = camera.global_position
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = CHECK_SECONDS
		var in_forest: bool = world.streamer.sampler.is_forest(here.x, here.z) and not StoryInstances.is_instance_position(here)
		_leaves.emitting = in_forest and clock.is_shown_daytime()
		_leaves.amount_ratio = Graphics.current_profile().effects_amount
	_leaves.global_position = here + Vector3.UP * LEAVES_HEIGHT
	_rain_rings(here, delta)


func _rain_rings(here: Vector3, delta: float) -> void:
	var weather: WeatherData = clock.shown_weather()
	var rain: float = weather.rain if weather != null else 0.0
	if rain <= 0.0 or StoryInstances.is_instance_position(here):
		return
	_rings_due += delta * rain * rain_rings_per_second * Graphics.current_profile().effects_amount
	for i: int in mini(int(_rings_due), 4):
		var place: Vector3 = here + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * rain_ring_radius * sqrt(randf())
		var ground: Vector3 = _surface(place)
		rings.add(ground, Vector3.FORWARD, _normal_at(ground), randf_range(0.16, 0.32), 0, 0.45, 0.6)
	_rings_due = fposmod(_rings_due, 1.0)


## Boden, Weg oder Wasserspiegel unter diesem Punkt.
func _surface(place: Vector3) -> Vector3:
	var ground: float = world.streamer.height_at(place.x, place.z) + world.streamer.path_lift_at(place.x, place.z)
	return Vector3(place.x, maxf(ground, world.streamer.sampler.lake_level_at(place.x, place.z)), place.z)


func _normal_at(ground: Vector3) -> Vector3:
	var east: float = world.streamer.height_at(ground.x + NORMAL_REACH, ground.z) - world.streamer.height_at(ground.x - NORMAL_REACH, ground.z)
	var south: float = world.streamer.height_at(ground.x, ground.z + NORMAL_REACH) - world.streamer.height_at(ground.x, ground.z - NORMAL_REACH)
	return Vector3(-east, 2.0 * NORMAL_REACH, -south).normalized()
