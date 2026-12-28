# Zeichnet einen hellen Umriss um das Objekt, das man gerade benutzen kann (Interactor.current_target).
# Reine Darstellung. Farbe und Breite: assets/materials/interaction_outline.tres.
#
# Keinen Umriss bekommen Pflanzen und Flammen aus Bildkarten (der Rand würde die ganze Karte füllen), Bäume und Steine der
# Landschaft (sie stecken gemeinsam in einem MultiMesh) und alles, was grösser ist als PlayerConfig.outline_max_size.
class_name TargetHighlight
extends Node

const OUTLINE: Material = preload("res://assets/materials/interaction_outline.tres")
## Für Menschen und Tiere (Netze am Skelett): gleiche Farbe, aber nur aussen herum.
const FIGURE_OUTLINE: Material = preload("res://assets/materials/interaction_outline_figure.tres")
## Diese Shader zeichnen ein Bild auf eine flache Karte.
const CARD_SHADERS: Array[Shader] = [preload("res://assets/materials/foliage.gdshader"), preload("res://assets/materials/effects/flame.gdshader")]
## Mehr Netze als das: Das ist kein einzelner Gegenstand, sondern eine ganze Gruppe.
const MAX_MESHES: int = 40

@export var interactor: Interactor
@export var config: PlayerConfig

var _target: Interactable = null
var _meshes: Array[MeshInstance3D] = []


func _process(_delta: float) -> void:
	# Ein entferntes Objekt (abgebaut, eingesammelt) ist nicht mehr gültig, darum hier prüfen.
	var target: Interactable = interactor.current_target if is_instance_valid(interactor.current_target) else null
	var player := get_parent() as Player
	if player != null and player.is_sitting():
		target = null  # Die Bank, auf der man sitzt, braucht keinen Umriss.
	if target == _target:
		return
	_clear()
	_target = target
	if target != null:
		_meshes = find_meshes(target, config.outline_max_size)
		for mesh: MeshInstance3D in _meshes:
			mesh.material_overlay = OUTLINE if mesh.skin == null else FIGURE_OUTLINE


## Netze des Objekts, zu dem der Interactable gehört: seine eigenen Kinder oder die seines Eltern-Nodes.
static func find_meshes(target: Interactable, max_size: float) -> Array[MeshInstance3D]:
	var found: Array[Node] = target.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty() and target.get_parent() is Node3D:
		found = target.get_parent().find_children("*", "MeshInstance3D", true, false)
	var result: Array[MeshInstance3D] = []
	if found.size() > MAX_MESHES:
		return result
	var bounds := AABB()
	for node: Node in found:
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		bounds = box if result.is_empty() else bounds.merge(box)
		result.append(mesh)
	if bounds.get_longest_axis_size() > max_size:
		return []
	return result.filter(func(mesh: MeshInstance3D) -> bool: return not _is_card(mesh))


static func _is_card(mesh: MeshInstance3D) -> bool:
	for surface: int in mesh.mesh.get_surface_count():
		var material := mesh.get_active_material(surface) as ShaderMaterial
		if material != null and material.shader in CARD_SHADERS:
			return true
	return false


func _clear() -> void:
	for mesh: MeshInstance3D in _meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = null
	_meshes = []
