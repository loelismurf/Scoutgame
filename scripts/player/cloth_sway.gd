# Lässt Röcke im Wind und beim Gehen schwingen. Der Saum hängt wie an einer Feder: Er bleibt beim Losgehen zurück, schwingt beim
# Anhalten nach und wird vom Wind bewegt. Wie weit eine Stelle mitgeht, steht im Modell (UV2, player_clothes.py).
#
# Gerechnet wird hier nur eine einzige Bewegung (sway), das Verformen macht player_clothes.gdshader. Nach innen gibt der Stoff
# kaum nach, sonst ginge er durch die Beine. Werte: data/balancing/cloth_sway.tres.
class_name ClothSway
extends Node

const CONFIG: ClothSwayConfig = preload("res://data/balancing/cloth_sway.tres")
## Schneller bewegt sich keine Figur; mehr ist ein Sprung an einen anderen Ort (Schnellreise, Zurücksetzen).
const FASTEST: float = 14.0

var _figure: Node3D
var _materials: Array[ShaderMaterial] = []
var _last_place: Vector3
var _last_turn: float = 0.0
var _has_place: bool = false
## Auslenkung des Saums und ihre Geschwindigkeit, in Metern im Raum.
var _sway: Vector3 = Vector3.ZERO
var _speed: Vector3 = Vector3.ZERO
var _time: float = 0.0


## Kann dieses Stück schwingen? Dann hat sein Netz ein zweites UV (add_sway in tools/blender/lib/human.py).
static func is_needed_for(mesh: MeshInstance3D) -> bool:
	return mesh.mesh is ArrayMesh and (mesh.mesh as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2 != 0


func _init(figure: Node3D) -> void:
	_figure = figure


## Materialien der Röcke, die die Figur gerade trägt (leer = nichts zu tun).
func set_materials(materials: Array[ShaderMaterial]) -> void:
	_materials = materials
	set_process(not materials.is_empty())
	_has_place = false


func _process(delta: float) -> void:
	step(minf(delta, 0.05))


## Ein Rechenschritt (für Tests auch einzeln).
func step(delta: float) -> void:
	if delta <= 0.0 or not _figure.is_inside_tree():
		return
	_time += delta
	var place: Vector3 = _figure.global_position
	var turn: float = _figure.global_rotation.y
	var walking: Vector3 = (place - _last_place) / delta if _has_place else Vector3.ZERO
	var spin: float = absf(angle_difference(_last_turn, turn)) / delta if _has_place else 0.0
	if walking.length() > FASTEST:
		walking = Vector3.ZERO
	_last_place = place
	_last_turn = turn
	_has_place = true
	var target: Vector3 = _wind() - Vector3(walking.x, 0.0, walking.z) * CONFIG.drag
	target = target.limit_length(CONFIG.most)
	_speed += ((target - _sway) * CONFIG.stiffness - _speed * CONFIG.damping) * delta
	_sway += _speed * delta
	var local: Vector3 = _figure.global_basis.orthonormalized().inverse() * _sway
	var flare: float = clampf(spin * CONFIG.spin_flare + maxf(-walking.y, 0.0) * CONFIG.fall_flare, 0.0, CONFIG.most)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"sway", local)
		material.set_shader_parameter(&"flutter", CONFIG.flutter + _sway.length() * CONFIG.flutter_from_sway)
		# weich nachführen, sonst springt der Stoff beim Drehen mit der Maus
		var now: float = material.get_shader_parameter(&"flare") if material.get_shader_parameter(&"flare") != null else 0.0
		material.set_shader_parameter(&"flare", lerpf(now, flare, 1.0 - exp(-6.0 * delta)))


## Auslenkung des Saums in Metern (für Tests).
func get_sway() -> Vector3:
	return _sway


# Dieselbe Richtung wie bei Gras und Bäumen (foliage.gdshader), mit Böen.
func _wind() -> Vector3:
	var gust: float = 0.55 + 0.30 * sin(_time * 0.9) + 0.15 * sin(_time * 2.3 + 1.0)
	return Vector3(1.0, 0.0, 0.6).normalized() * CONFIG.wind * gust
