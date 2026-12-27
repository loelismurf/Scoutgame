# Legt einzelne Haare auf ein Tier: mehrere Schichten über der Haut (assets/materials/animal_fur.gdshader), nur in der Nähe.
# Wie viele Schichten es sind, steht im Grafikprofil (fur_layers, 0 = aus). Länge und Dichte stehen im Material des Tiers
# (assets/materials/models/animal_*.tres: fur_length, strands_per_uv).
class_name AnimalFur
extends RefCounted

const SKIN_SHADER: Shader = preload("res://assets/materials/animal.gdshader")
const FUR_SHADER: Shader = preload("res://assets/materials/animal_fur.gdshader")
## Ab dieser Entfernung sieht man einzelne Haare nicht mehr. Grosse Tiere mit langem Fell etwas weiter.
const REACH: float = 9.0
const REACH_PER_FUR: float = 350.0

## Fertige Materialien, je Haut und Anzahl Schichten nur einmal.
static var _made: Dictionary[String, Material] = {}


## Schaltet das Fell eines Modells ein oder aus. layers = 0: nur die Haut.
static func put_on(model: Node3D, layers: int) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh.mesh.get_surface_count():
			var skin := mesh.mesh.surface_get_material(surface) as ShaderMaterial
			if skin == null or skin.shader != SKIN_SHADER or not _length(skin) > 0.0:
				continue
			mesh.set_surface_override_material(surface, _with_fur(skin, layers) if layers > 0 else null)


## Bis zu dieser Entfernung lohnt sich das Fell (0 = das Tier hat keines).
static func reach_of(model: Node3D) -> float:
	var reach: float = 0.0
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var skin := mesh.mesh.surface_get_material(0) as ShaderMaterial
		if skin != null and skin.shader == SKIN_SHADER and _length(skin) > 0.0:
			reach = maxf(reach, REACH + _length(skin) * REACH_PER_FUR)
	return reach


static func _length(skin: ShaderMaterial) -> float:
	var length: Variant = skin.get_shader_parameter(&"fur_length")
	return float(length) if length != null else 0.0


static func _with_fur(skin: ShaderMaterial, layers: int) -> Material:
	var key: String = "%s/%d" % [skin.resource_path, layers]
	if not _made.has(key):
		var result := skin.duplicate() as ShaderMaterial
		var last: ShaderMaterial = result
		for index: int in layers:
			var hair := ShaderMaterial.new()
			hair.shader = FUR_SHADER
			for parameter: StringName in [&"albedo_texture", &"fur_length", &"strands_per_uv"]:
				hair.set_shader_parameter(parameter, skin.get_shader_parameter(parameter))
			hair.set_shader_parameter(&"layer", (index + 1.0) / layers)
			last.next_pass = hair
			last = hair
		_made[key] = result
	return _made[key]
