# Gescannte Natur im Profil Ultra (E-100): Jeder Ersatz ist da, passt in der Grösse und ändert nichts am Spiel.
extends GutTest

var _set: NatureSet


func before_all() -> void:
	_set = NatureSet.main()


func _box_of(scene: PackedScene) -> AABB:
	var box := AABB()
	for stage: MeshBaker.Stage in MeshBaker.bake(scene):
		box = box.merge(stage.mesh.get_aabb())
	return box


func test_every_replacement_exists_and_is_about_as_high() -> void:
	var painted_scenes: Dictionary[String, PackedScene] = {}
	for layer: ScatterLayer in (load("res://data/world/tannental.tres") as WorldData).scatter_layers:
		for scene: PackedScene in layer.scenes:
			painted_scenes[scene.resource_path.get_file().get_basename()] = scene
	for placed: String in ["tree_beech_old", "tree_treehouse", "bush_blackberry_cut", "neophyte_balsam"]:  # stehen einzeln in Zonen, nicht als Streu
		painted_scenes[placed] = load("res://scenes/world/nature/%s.tscn" % placed)
	for painted_name: String in _set.models:
		assert_true(painted_scenes.has(painted_name), "%s wächst in der Welt" % painted_name)
		var painted: PackedScene = painted_scenes.get(painted_name)
		if painted == null:
			continue
		var scan: PackedScene = _set.replacement(painted)
		assert_ne(scan, painted, painted_name)
		if painted_name.begins_with("tree_") and not painted_name.contains("stump"):
			# Fällen, Kollision und Pfade rechnen mit der Höhe des gemalten Baums.
			assert_almost_eq(_box_of(scan).end.y / _box_of(painted).end.y, 1.0, 0.2, painted_name)


func test_all_parts_have_a_material() -> void:
	for model: String in _set.models.values():
		for stage: MeshBaker.Stage in MeshBaker.bake(load(NatureSet.MODEL_FOLDER + model + ".glb")):
			for surface: int in stage.mesh.get_surface_count():
				assert_true(stage.mesh.surface_get_material(surface) is ShaderMaterial, "%s ab %d m" % [model, int(stage.begin)])


func test_extra_undergrowth_is_only_for_the_eye() -> void:
	var seeds: Array[int] = []
	for layer: ScatterLayer in (load("res://data/world/tannental.tres") as WorldData).scatter_layers:
		seeds.append(layer.seed)
	for layer: ScatterLayer in _set.extra_layers:
		assert_eq(layer.collision_radius, 0.0, "%s: keine Kollision, sonst wäre die Welt je nach Grafik anders" % layer.name)
		assert_null(layer.harvest, "%s: nicht abbaubar" % layer.name)
		assert_false(layer.seed in seeds, "%s: eigener «seed»" % layer.name)
		seeds.append(layer.seed)


func test_extra_undergrowth_keeps_trees_in_place() -> void:
	var sampler := TerrainSampler.new(load("res://data/world/tannental.tres"))
	var painted: Dictionary = ZoneBuilder.build(sampler, Vector2i(1, 1), true, 1.0)
	var scanned: Dictionary = ZoneBuilder.build(sampler, Vector2i(1, 1), true, 1.0, 16.0, _set.extra_layers)
	assert_eq(scanned.colliders, painted.colliders, "gleiche Stämme")
	assert_gt(scanned.scatter.size(), painted.scatter.size(), "mehr Unterholz")


func test_plant_blocks_know_all_small_plants() -> void:
	var data: WorldData = load("res://data/world/tannental.tres")
	for block: float in [16.0, 64.0]:
		var result: Dictionary = ZoneBuilder.build(TerrainSampler.new(data), Vector2i(1, 1), true, 1.0, block)
		var listed: int = 0
		for place: Vector2i in result.plants:
			for key: String in result.plants[place]:
				listed += 1
				for transform: Transform3D in result.scatter[key]:
					assert_eq(Vector2i((Vector2(transform.origin.x, transform.origin.z) / block).floor()), place, key)
					break  # eine Pflanze pro Block genügt
		var small: int = 0
		for key: String in result.scatter:
			small += int(data.scatter_layers[int(key.get_slice(":", 0))].is_small_plant())
		assert_eq(listed, small, "Blöcke von %d m" % int(block))


# Kleine Sammelstellen (keeps_free) bleiben auffindbar: Farn, Gras und Unterholz weichen aus, auch mit gescannter Natur.
func test_undergrowth_leaves_small_gather_spots_free() -> void:
	var data: WorldData = load("res://data/world/tannental.tres")
	var zone: Vector2i = data.zone_of(Vector3(-180, 0, -10))
	var layers: Array[ScatterLayer] = data.scatter_layers + _set.extra_layers
	var scatter: Dictionary = ZoneBuilder.build(TerrainSampler.new(data), zone, true, 1.0, 16.0, _set.extra_layers).scatter
	var spots: Array[Vector3] = []
	var decoration: Array[Vector3] = []
	var free: float = 0.0
	for key: String in scatter:
		var layer: ScatterLayer = layers[int(key.get_slice(":", 0))]
		for transform: Transform3D in scatter[key]:
			if layer.keeps_free > 0.0:
				free = layer.keeps_free
				spots.append(transform.origin)
			elif layer.is_decoration():
				decoration.append(transform.origin)
	assert_gt(spots.size(), 0, "Tannzapfen im Fuchsenwald")
	assert_gt(decoration.size(), 100, "Unterholz ist da")
	for spot: Vector3 in spots:
		assert_false(decoration.any(func(plant: Vector3) -> bool:
			return absf(plant.x - spot.x) < free and absf(plant.z - spot.z) < free), "frei um %s" % spot)
