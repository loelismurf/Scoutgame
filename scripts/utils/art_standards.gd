# Messwerkzeuge für die Produktionsstandards (documentation/architecture/produktionsstandards.md).
# Werden vom Test test_art_standards.gd und vom Schaukasten tests/art/kit_showcase.gd verwendet.
# Alle Funktionen arbeiten auch mit Szenen, die (noch) nicht im Szenenbaum hängen.
class_name ArtStandards
extends RefCounted

## Gemeinsame Materialien des Spiels (Palette, Holz, Rinde, Stein, Laub …).
const SHARED_MATERIALS_DIR: String = "res://assets/materials/"
## Dateinamen: klein, englisch, mit Unterstrich (z. B. kit_holz_wall_2m.tscn).
const FILE_NAME_PATTERN: String = "^[a-z0-9]+(_[a-z0-9]+)*\\.(tscn|glb|blend)$"


## Umhüllender Quader aller Meshes, gemessen im Koordinatensystem von «root».
static func mesh_bounds(root: Node3D) -> AABB:
	var bounds: AABB = AABB()
	var first: bool = true
	for mesh_instance: MeshInstance3D in _mesh_instances(root):
		var box: AABB = _transform_to(root, mesh_instance) * mesh_instance.mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


## Anzahl Dreiecke aller Meshes (LOD 0).
static func triangle_count(root: Node3D) -> int:
	var total: int = 0
	for mesh_instance: MeshInstance3D in _mesh_instances(root):
		total += mesh_instance.mesh.get_faces().size() / 3
	return total


## Probleme mit Materialien: Jede Geometrie eines Bausatz-Teils ist entweder ein PaletteMesh mit gültigem Feldnamen
## oder ein Blender-Modell, das nur gemeinsame Materialien aus assets/materials/ benutzt.
static func material_problems(root: Node3D) -> PackedStringArray:
	var problems: PackedStringArray = []
	var geometry: Array[Node] = root.find_children("*", "GeometryInstance3D", true, false)
	if root is GeometryInstance3D:
		geometry.append(root)
	for node: Node in geometry:
		if node is EffectParticles:
			continue  # Effekte aus scenes/effects/ haben eigene Materialien
		if node is MeshInstance3D and not node is PaletteMesh:
			problems.append_array(_foreign_materials(node as MeshInstance3D))
		elif not node is PaletteMesh:
			problems.append("%s ist weder PaletteMesh noch Modell" % node.name)
		elif not ArtPalette.main().has_swatch((node as PaletteMesh).swatch):
			problems.append("%s: Farbfeld «%s» gibt es nicht" % [node.name, (node as PaletteMesh).swatch])
	return problems


static func _foreign_materials(instance: MeshInstance3D) -> PackedStringArray:
	var problems: PackedStringArray = []
	for surface: int in instance.mesh.get_surface_count():
		var material: Material = instance.get_active_material(surface)
		if material == null or not material.resource_path.begins_with(SHARED_MATERIALS_DIR):
			problems.append("%s: Fläche %d ohne gemeinsames Material" % [instance.name, surface])
	return problems


static func is_valid_file_name(file_name: String) -> bool:
	return RegEx.create_from_string(FILE_NAME_PATTERN).search(file_name) != null


## Alle Szenen unter einem Ordner (mit Unterordnern), als res://-Pfade.
static func scene_files(folder: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			result.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		result.append_array(scene_files(folder.path_join(sub)))
	return result


## Alle Blender-Modelle (.glb) unter einem Ordner (mit Unterordnern); leer, wenn der Ordner fehlt.
static func model_files(folder: String) -> PackedStringArray:
	var result: PackedStringArray = []
	if not DirAccess.dir_exists_absolute(folder):
		return result
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".glb"):
			result.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		result.append_array(model_files(folder.path_join(sub)))
	return result


static func _mesh_instances(root: Node3D) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	var nodes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		nodes.append(root)
	for node: Node in nodes:
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		if mesh_instance.mesh != null and mesh_instance.visible:
			result.append(mesh_instance)
	return result


## Lage von «node» relativ zu «root», ohne dass die Szene im Baum hängen muss.
static func _transform_to(root: Node3D, node: Node3D) -> Transform3D:
	var result: Transform3D = Transform3D.IDENTITY
	var current: Node = node
	while current != null and current != root:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result
