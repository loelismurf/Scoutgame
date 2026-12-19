# Macht aus einer Szene (z. B. einem Baum aus PaletteMesh-Formen) ein einziges Mesh für MultiMesh.
#
# - PaletteMesh-Teile: Alle Ecken bekommen die UV-Mitte ihres Farbfeldes; das Ergebnis nutzt das
#   Paletten-Material (Shader liest dann die UVs – genau wie bei einem Blender-Modell).
# - Andere Meshes (später echte, texturierte Modelle): werden mit ihren eigenen Materialien übernommen,
#   eine Fläche pro Material.
# Ergebnisse werden pro Szene zwischengespeichert.
class_name MeshBaker
extends RefCounted

static var _cache: Dictionary[String, Mesh] = {}


static func bake(scene: PackedScene) -> Mesh:
	if _cache.has(scene.resource_path):
		return _cache[scene.resource_path]
	var root: Node = scene.instantiate()
	var mesh: ArrayMesh = ArrayMesh.new()
	var palette_tool: SurfaceTool = null
	var other_tools: Dictionary[Material, SurfaceTool] = {}
	var palette: ArtPalette = ArtPalette.main()
	for node: Node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		if instance == null or instance.mesh == null or not instance.visible:
			continue
		var transform: Transform3D = _transform_to(root, instance)
		if instance is PaletteMesh:
			if palette_tool == null:
				palette_tool = SurfaceTool.new()
				palette_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			var uv: Vector2 = ArtPalette.field_uv(palette.index_of((instance as PaletteMesh).swatch))
			_append_with_uv(palette_tool, instance.mesh, transform, uv)
		else:
			for surface: int in instance.mesh.get_surface_count():
				var material: Material = instance.get_active_material(surface)
				if not other_tools.has(material):
					other_tools[material] = SurfaceTool.new()
					other_tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				other_tools[material].append_from(instance.mesh, surface, transform)
	if palette_tool != null:
		palette_tool.set_material(PaletteMesh.PALETTE_MATERIAL)
		palette_tool.commit(mesh)
	for material: Material in other_tools:
		other_tools[material].set_material(material)
		other_tools[material].commit(mesh)
	root.free()
	_cache[scene.resource_path] = mesh
	return mesh


static func _append_with_uv(tool: SurfaceTool, source: Mesh, transform: Transform3D, uv: Vector2) -> void:
	for surface: int in source.get_surface_count():
		var arrays: Array = source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var order: PackedInt32Array = indices
		if order.is_empty():
			order.resize(vertices.size())
			for i: int in vertices.size():
				order[i] = i
		var basis: Basis = transform.basis.inverse().transposed()
		for index: int in order:
			tool.set_uv(uv)
			if not normals.is_empty():
				tool.set_normal((basis * normals[index]).normalized())
			tool.add_vertex(transform * vertices[index])


static func _transform_to(root: Node, node: Node3D) -> Transform3D:
	var result: Transform3D = Transform3D.IDENTITY
	var current: Node = node
	while current != null and current != root:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	if root is Node3D and node == root:
		return Transform3D.IDENTITY
	return result
