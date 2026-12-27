# Bereitet Shader vor, solange das Ladebild steht, damit im Spiel nichts mehr ruckelt.
#
# Vieles übersetzt Godot schon beim Laden, manches aber erst beim ersten Zeichnen, also wenn man sich umdreht oder weiterläuft. Darum
# steht jedes Material, das es in der Welt gibt, kurz winzig klein vor der Kamera, hinter dem Ladebild. Dazu kommt, was erst später
# entsteht: Effekte (LoadingConfig.warm_folders), Fische und Wasserpflanzen. Bauten, Pferde und Zelte brauchen es nicht, sie benutzen
# dieselben Shader (gemessen mit tests/shader_probe.tscn).
# Danach wartet run(), bis die Grafikkarte auch die schnelleren Fassungen fertig hat, die Godot im Hintergrund übersetzt.
# Skripte der Szenen laufen dabei nicht: Es werden nur ihre Formen und Teilchen kopiert.
class_name ShaderWarmup
extends Node3D

## So klein sind die Stücke, und so weit stehen sie vor der Kamera.
const PIECE_SIZE: float = 0.01
const AWAY: float = 2.0
## Kommt so viele Bilder lang nichts Neues dazu, ist alles übersetzt.
const QUIET_FRAMES: int = 20
const STEP_MSEC: int = 30

var _seen: Dictionary[String, bool] = {}


## Alles vorbereiten, was es unter «world» gibt, und was später dazukommt. on_progress(0–1) wird zwischendurch gerufen.
func run(world: Node, config: LoadingConfig, on_progress: Callable) -> void:
	var latest: int = Time.get_ticks_msec() + int(config.max_warm_seconds * 1000.0)
	var paths: Array[String] = scene_paths(config.warm_folders)
	var last_frame: int = Time.get_ticks_msec()
	_show_pieces(world)
	var game_world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	for mesh: Mesh in game_world.streamer.drawn_meshes():
		_show_mesh(mesh, _materials_of(mesh), null, true)
		_show_mesh(mesh, _materials_of(mesh), null, true, null, true)
	for fish: PackedScene in LakeLife.FISH_MODELS:
		_show_scene(fish)
	_show_mesh(LakeLife.make_weed_mesh(), [LakeLife.WEED_MATERIAL], LakeLife.WEED_MATERIAL, true)
	for index: int in paths.size():
		_show_scene(load(paths[index]) as PackedScene)
		if Time.get_ticks_msec() - last_frame >= STEP_MSEC:
			on_progress.call(float(index + 1) / paths.size())
			await get_tree().process_frame
			last_frame = Time.get_ticks_msec()
	var quiet: int = 0
	var before: int = compiled()
	while quiet < QUIET_FRAMES and Time.get_ticks_msec() < latest:
		await get_tree().process_frame
		var now: int = compiled()
		quiet = quiet + 1 if now == before else 0
		before = now
	queue_free()


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.global_position - camera.global_basis.z * AWAY


## So viele Shader-Varianten hat Godot seit dem Start übersetzt.
static func compiled() -> int:
	var total: int = 0
	for source: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		total += RenderingServer.get_rendering_info(source as RenderingServer.RenderingInfo)
	return total


## Alle Szenen in diesen Ordnern (mit Unterordnern).
static func scene_paths(folders: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for folder: String in folders:
		for entry: String in ResourceLoader.list_directory(folder):
			if entry.ends_with("/"):
				result.append_array(scene_paths([folder.path_join(entry)]))
			elif entry.ends_with(".tscn"):
				result.append(folder.path_join(entry))
	return result


func _show_scene(scene: PackedScene) -> void:
	var root: Node = scene.instantiate()
	_show_pieces(root)
	root.free()


func _show_pieces(root: Node) -> void:
	for node: Node in [root] + root.find_children("*", "GeometryInstance3D", true, false):
		if node is GPUParticles3D:
			_show_particles(node as GPUParticles3D)
		elif node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			var source := node as MeshInstance3D
			var materials: Array[Material] = []
			for surface: int in source.mesh.get_surface_count():
				materials.append(source.get_active_material(surface))
			_show_mesh(source.mesh, materials, source.material_override, false, source)
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null and (node as MultiMeshInstance3D).multimesh.mesh != null:
			var many := node as MultiMeshInstance3D
			var materials: Array[Material] = []
			for surface: int in many.multimesh.mesh.get_surface_count():
				materials.append(many.material_override if many.material_override != null else many.multimesh.mesh.surface_get_material(surface))
			_show_mesh(many.multimesh.mesh, materials, many.material_override, true, null, many.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF)


func _materials_of(mesh: Mesh) -> Array[Material]:
	var result: Array[Material] = []
	for surface: int in mesh.get_surface_count():
		result.append(mesh.surface_get_material(surface))
	return result


# as_multi: über ein MultiMesh gezeichnet wie Bewuchs und Fische; dafür braucht es eigene Shader-Varianten.
# is_fading: wird am Rand der Sichtweite weich ausgeblendet, also halb durchsichtig gezeichnet; auch das ist eine eigene Variante.
func _show_mesh(mesh: Mesh, materials: Array[Material], override: Material, as_multi: bool, source: MeshInstance3D = null, is_fading: bool = false) -> void:
	var is_new: bool = false
	for surface: int in materials.size():
		var format: int = (mesh as ArrayMesh).surface_get_format(surface) if mesh is ArrayMesh else 0
		is_new = _note(materials[surface], "%d %s %s %s" % [format, as_multi, source != null and source.skin != null, is_fading]) or is_new
	if not is_new:
		return
	if as_multi:
		var piece := MultiMeshInstance3D.new()
		piece.multimesh = MultiMesh.new()
		piece.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		piece.multimesh.mesh = mesh
		piece.multimesh.instance_count = 1
		piece.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
		piece.material_override = override
		_place(piece)
		if is_fading:
			var fading: MultiMeshInstance3D = piece.duplicate()
			fading.visibility_range_end = AWAY  # genau hier ist das Stück halb ausgeblendet
			fading.visibility_range_end_margin = AWAY * 0.5
			fading.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			add_child(fading)
		return
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = override
	for surface: int in materials.size():
		piece.set_surface_override_material(surface, materials[surface])
	_place(piece)
	if source != null and source.is_inside_tree() and source.get_node_or_null(source.skeleton) is Skeleton3D:  # Figuren und Tiere mit Gelenken
		piece.skin = source.skin
		piece.skeleton = piece.get_path_to(source.get_node(source.skeleton))


func _place(piece: GeometryInstance3D) -> void:
	piece.scale = Vector3.ONE * PIECE_SIZE
	add_child(piece)


func _show_particles(source: GPUParticles3D) -> void:
	if not _note(source.process_material, "Teilchen %s" % source.draw_pass_1):
		return
	var piece := GPUParticles3D.new()
	piece.process_material = source.process_material
	piece.draw_pass_1 = source.draw_pass_1
	piece.material_override = source.material_override
	piece.amount = 1
	_place(piece)


# true = Dieses Material kam in dieser Form noch nicht vor.
func _note(material: Material, form: String) -> bool:
	var key: String = "%d %s" % [material.get_instance_id() if material != null else 0, form]
	if _seen.has(key):
		return false
	_seen[key] = true
	return true
