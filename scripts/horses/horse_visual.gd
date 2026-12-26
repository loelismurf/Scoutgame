# Ein Pferd, wie man es sieht: Modell in der Farbe der Rasse mit allem Sattelzeug, das es trägt.
# Gilt für Pferde im Stall, wartende Pferde und Pferde unter einer Figur. Reine Darstellung, keine Kollision.
#
# Das Zubehör liegt als einzelne Netze in horse_tack.glb, am selben Skelett wie das Pferd (tools/blender/horse/).
# «wear» hängt die gebrauchten Netze an das Skelett des Pferdes, darum machen sie jede Bewegung mit.
class_name HorseVisual
extends Node3D

const MODEL: PackedScene = preload("res://assets/models/animals/animal_horse.glb")
const COAT: ShaderMaterial = preload("res://assets/materials/models/horse_coat.tres")
const HAIR: ShaderMaterial = preload("res://assets/materials/models/horse_hair.tres")
const TACK_MODEL_PATH: String = "res://assets/models/animals/horse_tack.glb"
## Bewegungen für Schritt, Trab, Galopp und Renngalopp.
const GAITS: Array[StringName] = [&"walk", &"trot", &"canter", &"run"]
const IDLE: StringName = &"idle"
const LEAP: StringName = &"leap"
const CALL: StringName = &"call"
const EAT: StringName = &"eat"
const BLEND_SECONDS: float = 0.25
## Decken fürs Stehen liegen über dem Sattel: Mit Decke ist abgesattelt, beim Reiten ist die Decke weg.
const REST_SLOT: StringName = &"blanket"
const HIDDEN_UNDER_BLANKET: Array[String] = ["saddle", "pad", "bags"]
const VIEW_DISTANCE: float = 110.0
## Punkt auf dem Rücken, auf dem die Figur sitzt (im Modell, Meter), und der Knochen, der ihn bewegt.
const SEAT: Vector3 = Vector3(0.0, 1.60, -0.13)
const SEAT_BONE: String = "Hips"
## Helligkeit von Leuchtstoff.
const GLOW_ENERGY: float = 1.6

# Netzname → [Mesh, Skin]
static var _tack_meshes: Dictionary[String, Array] = {}
static var _materials: Dictionary[String, StandardMaterial3D] = {}

var breed: HorseBreed
## Zubehör am Pferd: Platz → TackData.id.
var tack: Dictionary = {}
## Wird gerade geritten? (Dann ohne Stalldecke.)
var is_ridden: bool = false

var _model: Node3D
var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _coat: ShaderMaterial
var _hair: ShaderMaterial
var _worn: Array[MeshInstance3D] = []


## data: «breed» (ID), «tack» (Platz → ID), «clean» (0–1) – so wie es HorseRecord.look() liefert.
static func create(data: Dictionary) -> HorseVisual:
	var visual := HorseVisual.new()
	visual.name = "HorseVisual"
	visual.show_horse(data)
	return visual


func show_horse(data: Dictionary) -> void:
	var new_breed: HorseBreed = GameData.get_breed(String(data.get("breed", "")))
	if new_breed == null:
		new_breed = GameData.get_all_breeds()[0]
	if _model == null:
		_build()
	if new_breed != breed:
		breed = new_breed
		_model.scale = Vector3.ONE * breed.size
		_coat.set_shader_parameter(&"coat_color", breed.coat_color)
		_coat.set_shader_parameter(&"mane_color", breed.mane_color)
		_hair.set_shader_parameter(&"mane_color", breed.mane_color)
		_coat.set_shader_parameter(&"dapples", breed.dapples)
		_coat.set_shader_parameter(&"socks", breed.socks)
		_hair.set_shader_parameter(&"socks", breed.socks)
		_coat.set_shader_parameter(&"patches", breed.patches)
		_coat.set_shader_parameter(&"blaze", 1.0 if breed.has_blaze else 0.0)
	var dirt: float = 1.0 - smoothstep(0.0, 0.7, float(data.get("clean", 1.0)))
	_coat.set_shader_parameter(&"dirt", dirt)
	_hair.set_shader_parameter(&"dirt", dirt)
	wear(data.get("tack", {}))


func _build() -> void:
	_model = MODEL.instantiate() as Node3D
	add_child(_model)
	_skeleton = _model.find_child("Skeleton3D", true, false) as Skeleton3D
	_player = _model.get_node("AnimationPlayer") as AnimationPlayer
	_coat = COAT.duplicate() as ShaderMaterial
	_hair = HAIR.duplicate() as ShaderMaterial
	for node: Node in _skeleton.get_children():
		var mesh := node as MeshInstance3D
		if mesh != null:
			for surface: int in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(surface, _hair if mesh.mesh.surface_get_material(surface) == HAIR else _coat)
			mesh.visibility_range_end = VIEW_DISTANCE
	_player.play(IDLE)


## Legt dem Pferd genau dieses Zubehör an.
func wear(new_tack: Dictionary) -> void:
	tack = new_tack.duplicate()
	for mesh: MeshInstance3D in _worn:
		_skeleton.remove_child(mesh)
		mesh.queue_free()
	_worn.clear()
	var is_covered: bool = tack.has(String(REST_SLOT)) and not is_ridden
	var done: Dictionary[String, bool] = {}
	for slot: String in tack:
		var data: TackData = GameData.get_tack(String(tack[slot]))
		if data == null or done.has(data.id):
			continue
		done[data.id] = true
		if REST_SLOT in data.slots and is_ridden or is_covered and data.category in HIDDEN_UNDER_BLANKET or is_covered and &"back" in data.slots:
			continue
		for mesh_name: String in data.meshes:
			_add_mesh(mesh_name, data)


func _add_mesh(mesh_name: String, data: TackData) -> void:
	var mesh: MeshInstance3D = tack_mesh(mesh_name, data)
	if mesh == null:
		return
	_skeleton.add_child(mesh)
	mesh.skeleton = mesh.get_path_to(_skeleton)
	mesh.visibility_range_end = VIEW_DISTANCE * 0.6
	_worn.append(mesh)


## Ein gefärbtes Netz aus horse_tack.glb (auch für Bilder und den Reithelm). null = gibt es nicht.
static func tack_mesh(mesh_name: String, data: TackData) -> MeshInstance3D:
	if _tack_meshes.is_empty():
		var scene: Node = (load(TACK_MODEL_PATH) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_tack_meshes[String(node.name)] = [(node as MeshInstance3D).mesh, (node as MeshInstance3D).skin]
		scene.free()
	if not _tack_meshes.has(mesh_name):
		push_warning("HorseVisual: Netz «%s» fehlt in %s." % [mesh_name, TACK_MODEL_PATH])
		return null
	var result := MeshInstance3D.new()
	result.name = mesh_name
	result.mesh = _tack_meshes[mesh_name][0]
	result.skin = _tack_meshes[mesh_name][1]
	for surface: int in result.mesh.get_surface_count():
		result.set_surface_override_material(surface, _material_for(result.mesh.surface_get_material(surface), data))
	return result


# Gleiche Farbe = gleiches Material, egal an wie vielen Pferden.
static func _material_for(base: Material, data: TackData) -> StandardMaterial3D:
	var part: String = base.resource_name
	var color: Color = data.color if part == "tack_main" else data.trim_color if part == "tack_trim" else data.metal_color
	var glows: bool = data.effect(&"glow") > 0.0 and part != "tack_metal"
	var key: String = "%s_%s_%s" % [part, color.to_html(), glows]
	if not _materials.has(key):
		var material := base.duplicate() as StandardMaterial3D
		material.albedo_color = color
		if glows:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = GLOW_ENERGY * 0.25
		_materials[key] = material
	return _materials[key]


## Bewegung, die zu diesem Tempo passt. speed < 0 = rückwärts. gait: 0 = Schritt … 3 = Renngalopp.
func move(speed: float, gait: int) -> void:
	if get_current() == LEAP and _player.is_playing():
		return
	if absf(speed) < 0.15:
		play(IDLE)
		return
	var animation: StringName = GAITS[clampi(gait, 0, GAITS.size() - 1)]
	var stride: float = GameData.riding.gait_strides[GAITS.find(animation)] * breed.size
	play(animation, speed * _player.get_animation(animation).length / stride)


## Welche Gangart ein Pferd bei diesem Tempo geht (für Mitspieler: nur das Tempo ist bekannt).
static func gait_for(speed: float) -> int:
	var speeds: PackedFloat32Array = GameData.riding.gait_speeds
	for gait: int in speeds.size() - 1:
		if speed < lerpf(speeds[gait], speeds[gait + 1], 0.45):
			return gait
	return speeds.size() - 1


## Sprung: Die Bewegung dauert so lange wie der Flug.
func leap(seconds: float) -> void:
	_player.play(LEAP, 0.08)
	_player.speed_scale = _player.get_animation(LEAP).length / maxf(seconds, 0.2)


func land() -> void:
	if get_current() == LEAP:
		play(GAITS[2])


func play(animation: StringName, speed_scale: float = 1.0) -> void:
	_player.speed_scale = speed_scale
	if get_current() != animation or not _player.is_playing():
		_player.play(animation, BLEND_SECONDS)


## Kurz wiehern oder den Kopf heben, danach wieder stehen.
func call_out() -> void:
	_player.speed_scale = 1.0
	_player.play(CALL, BLEND_SECONDS)
	_player.queue(IDLE)


func get_current() -> StringName:
	return StringName(_player.assigned_animation)


## Stelle in der laufenden Bewegung (0–1), damit die Figur im Takt mitgeht.
func phase() -> float:
	return _player.current_animation_position / _player.current_animation_length if _player.is_playing() else 0.0


func animation_player() -> AnimationPlayer:
	return _player


func skeleton() -> Skeleton3D:
	return _skeleton


## Eine Stelle am stehenden Pferd (Meter im Modell), so wie der Knochen sie gerade bewegt – relativ zu diesem Knoten.
func moved_point(bone_name: String, place: Vector3) -> Vector3:
	var bone: int = _skeleton.find_bone(bone_name)
	return _skeleton.get_bone_global_pose(bone) * _skeleton.get_bone_global_rest(bone).affine_inverse() * place * breed.size


## Wo die Figur sitzt, mit der Bewegung des Rückens (relativ zu diesem Knoten).
func seat() -> Transform3D:
	var bone: int = _skeleton.find_bone(SEAT_BONE)
	var moved: Transform3D = _skeleton.get_bone_global_pose(bone) * _skeleton.get_bone_global_rest(bone).affine_inverse()
	return Transform3D(moved.basis.orthonormalized(), moved * SEAT * breed.size)
