# Die Szene für den Leistungstest: eine Wiese mit Bäumen, Schatten, Nebel und Himmel, wie im Spiel, aber immer genau gleich.
# Die Kamera dreht sich langsam, damit jedes Bild neu gerechnet wird. Was darin steht, sagt PerformanceConfig.
class_name PerformanceScene
extends SubViewport

const AREA: float = 90.0
const SEED: int = 7
const TURN_SPEED: float = 0.12

var _config: PerformanceConfig
var _pivot: Node3D


func _init(config: PerformanceConfig) -> void:
	_config = config
	size = config.picture_size
	own_world_3d = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # die Kamera bewegt sich mit jedem Bild
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	use_taa = RenderingServer.get_current_rendering_method() == GraphicsProfile.FORWARD_PLUS


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_add_light()
	_add_ground()
	for i: int in _config.tree_count:
		var tree := _config.tree_models[i % _config.tree_models.size()].instantiate() as Node3D
		tree.position = _spot(rng, 7.0)
		tree.rotation.y = rng.randf() * TAU
		tree.scale = Vector3.ONE * rng.randf_range(0.8, 1.2)
		add_child(tree)
	_add_grass(rng)
	_pivot = Node3D.new()
	add_child(_pivot)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.7, 0.0)
	camera.far = 400.0
	_pivot.add_child(camera)
	camera.make_current()


func _process(delta: float) -> void:
	_pivot.rotate_y(TURN_SPEED * delta)


# Zufälliger Platz im Kreis, nicht näher als closest Meter bei der Kamera.
func _spot(rng: RandomNumberGenerator, closest: float) -> Vector3:
	var angle: float = rng.randf() * TAU
	var distance: float = lerpf(closest, AREA, sqrt(rng.randf()))
	return Vector3(sin(angle) * distance, 0.0, cos(angle) * distance)


func _add_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 35.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 130.0
	add_child(sun)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.ssao_enabled = true
	environment.glow_enabled = true
	environment.fog_enabled = true
	environment.fog_density = 0.001
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.003
	var node := WorldEnvironment.new()
	node.environment = environment
	add_child(node)


func _add_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * AREA * 4.0
	ground.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.27, 0.36, 0.16)
	material.roughness = 1.0
	ground.material_override = material
	add_child(ground)


# Gras in Stücken rund um die Kamera, damit wie im Spiel nur gezeichnet wird, was man sieht.
func _add_grass(rng: RandomNumberGenerator) -> void:
	var example := _config.grass_model.instantiate()
	var meshes: Array[Node] = example.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (meshes[0] as MeshInstance3D).mesh if not meshes.is_empty() else null
	example.free()
	if mesh == null:
		return
	const PARTS: int = 12
	for part: int in PARTS:
		var tufts := MultiMesh.new()
		tufts.transform_format = MultiMesh.TRANSFORM_3D
		tufts.mesh = mesh
		tufts.instance_count = _config.grass_count / PARTS
		for i: int in tufts.instance_count:
			var angle: float = (part + rng.randf()) * TAU / PARTS
			var distance: float = lerpf(1.5, 35.0, sqrt(rng.randf()))
			var turned := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
			tufts.set_instance_transform(i, Transform3D(turned, Vector3(sin(angle) * distance, 0.0, cos(angle) * distance)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = tufts
		add_child(node)
