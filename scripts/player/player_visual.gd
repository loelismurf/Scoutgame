# Sichtbare Spielfigur (eigene und Mitspieler): zeigt aus dem Baukasten-Modell player.glb die Teile, die zum
# gewählten Aussehen gehören, und färbt Haut und Haare.
#
# Im Modell liegen alle Kleider und Frisuren als eigene Netze am selben Skelett. Blend Shapes darin:
# sturdy (Statur), under_hat (Haare unter dem Hut), in_boots (Hosenbeine im Stiefel). Siehe tools/blender/lib/player_kit.py.
class_name PlayerVisual
extends Node3D

const SKELETON_PATH: NodePath = ^"Model/Rig/Skeleton3D"
const BODY_PREFIX: String = "Body_"
const HAIR_PREFIX: String = "Hair_"
const FACE_COLUMNS: int = 3
const SKIN_MATERIAL: ShaderMaterial = preload("res://assets/materials/models/player_skin.tres")
const HAIR_MATERIAL: StandardMaterial3D = preload("res://assets/materials/models/player_hair.tres")

## Aussehen dieser Figur. Neu setzen, um es zu ändern.
var look: CharacterLook:
	set(value):
		look = value
		if is_node_ready():
			_dress()

var _skin: ShaderMaterial = SKIN_MATERIAL.duplicate() as ShaderMaterial
var _hair: StandardMaterial3D = HAIR_MATERIAL.duplicate() as StandardMaterial3D


func _ready() -> void:
	for mesh: MeshInstance3D in _get_meshes():
		if mesh.name.begins_with(BODY_PREFIX):
			mesh.material_override = _skin
		elif mesh.name.begins_with(HAIR_PREFIX):
			mesh.material_override = _hair
	if look == null:
		look = GameData.default_look
	else:
		_dress()


func _dress() -> void:
	var options: LookOptions = GameData.look_options
	var worn: Array[String] = [HAIR_PREFIX + look.hair]
	var hidden: Array[String] = []
	var flat_hair: float = 0.0
	var tucked: bool = false
	for garment_id: String in look.garments.values():
		var garment: GarmentData = GameData.get_garment(garment_id)
		if garment == null:
			continue
		worn.append_array(garment.get_mesh_names())
		hidden.append_array(garment.hides)
		flat_hair = maxf(flat_hair, garment.flattens_hair)
		tucked = tucked or garment.tucks_trousers
	for mesh: MeshInstance3D in _get_meshes():
		var mesh_name: String = mesh.name
		mesh.visible = not mesh_name in hidden if mesh_name.begins_with(BODY_PREFIX) else mesh_name in worn
		_set_shape(mesh, &"sturdy", options.body_shapes[look.body])
		_set_shape(mesh, &"under_hat", flat_hair)
		_set_shape(mesh, &"in_boots", 1.0 if tucked else 0.0)
	var hair_color: Color = options.hair_colors[look.hair_color]
	_hair.albedo_color = hair_color
	_skin.set_shader_parameter(&"hair_color", hair_color)
	_skin.set_shader_parameter(&"skin_color", options.skin_colors[look.skin])
	@warning_ignore("integer_division")
	_skin.set_shader_parameter(&"face", Vector2(look.face % FACE_COLUMNS, look.face / FACE_COLUMNS))


# Alle Netze am Skelett. Gegenstände in der Hand hängen eine Stufe tiefer und zählen nicht dazu.
func _get_meshes() -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for child: Node in get_node(SKELETON_PATH).get_children():
		if child is MeshInstance3D:
			result.append(child as MeshInstance3D)
	return result


static func _set_shape(mesh: MeshInstance3D, shape: StringName, amount: float) -> void:
	var index: int = mesh.find_blend_shape_by_name(shape)
	if index >= 0:
		mesh.set_blend_shape_value(index, amount)
