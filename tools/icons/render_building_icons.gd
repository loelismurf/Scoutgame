# Fotografiert Bauten (data/buildings/) mit durchsichtigem Hintergrund – für die Bilder im Baumenü.
# Bauprojekte erscheinen fertig gebaut, Grundstücke (grundstueck_…) mit dem Haus aus dem gleichnamigen Bauplan.
#
#   godot --path . -s tools/icons/render_building_icons.gd -- [<id> …]
#
# Ohne Namen werden alle Bauten fotografiert.
extends SceneTree

const BUILDINGS: String = "res://data/buildings/"
const TARGET: String = "res://assets/icons/buildings/"
const SIZE: int = 512
## Bauten, deren Szene anders heisst als der Bauplan (unter scenes/buildings/).
const SCENES: Dictionary[String, String] = {"lagerzelt": "camp/tent_2p", "gruppenzelt": "camp/tent_group",
	"lagertor": "camp/camp_gate", "fahnenmast": "camp/flagpole", "wimpelkette": "camp/pennant_line",
	"lagertisch": "camp/picnic_table", "lagerplatz": "../camp/camp_site"}
## Was das Bild des Lagerplatzes zeigt.
const CAMP_PARTS: Array[String] = ["Tents", "Gate", "PennantsLeft", "PennantsRight", "FlagPole", "PicnicTable1", "PicnicTable2"]
## Die Hängebrücke setzt sich erst in der Welt zusammen: So viele Stücke dieser Länge zeigt ihr Bild.
const BRIDGE_PIECES: int = 7
const BRIDGE_PIECE_LENGTH: float = 0.42
## Blickrichtung: schräg von vorne oben.
const VIEW := Vector3(0.75, 0.5, -1.0)
const MARGIN: float = 0.03
const PLOT_PREFIX: String = "grundstueck_"


func _initialize() -> void:
	_run()


func _run() -> void:
	var ids: PackedStringArray = OS.get_cmdline_user_args()
	if ids.is_empty():
		for file: String in ResourceLoader.list_directory(BUILDINGS):
			ids.append(file.get_basename())
	var viewport := _make_studio()
	var camera: Camera3D = viewport.get_node("Camera")
	await process_frame
	for id: String in ids:
		if not id.begins_with(PLOT_PREFIX) and _scene_of(id) == null:
			push_error("Keine Szene für " + id)
			continue
		var model: Node3D = _home_of(id.trim_prefix(PLOT_PREFIX)) if id.begins_with(PLOT_PREFIX) else _model_of(id)
		viewport.add_child(model)
		var bounds: AABB = ArtStandards.mesh_bounds(model)
		camera.position = bounds.get_center() + VIEW.normalized() * 30.0
		camera.look_at(bounds.get_center())
		camera.size = _needed_size(bounds, camera) * 1.05
		for frame: int in 4:
			await process_frame
		var image: Image = _crop(viewport.get_texture().get_image())
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		if image.save_png(TARGET.path_join(id + ".png")) != OK:
			push_error("Speichern fehlgeschlagen: " + id)
		model.free()
	quit()


func _model_of(id: String) -> Node3D:
	if id == "haengebruecke":
		return _short_bridge()
	if id == "lagerplatz":
		return _camp()
	var building: Node3D = _scene_of(id).instantiate()
	var model: Node3D = building.get_node("Model")
	building.remove_child(model)
	building.free()
	return model


# Der Lagerplatz ohne Figuren und Posten. Die Klasse CampSite geht hier nicht: Dieses Skript läuft ohne Autoloads.
func _camp() -> Node3D:
	var camp: Node3D = _scene_of("lagerplatz").instantiate()
	camp.set_script(null)
	for child: Node in camp.get_children():
		if not String(child.name) in CAMP_PARTS:
			camp.remove_child(child)
			child.free()
	return camp


# Die echte Hängebrücke ist zwanzig Meter lang und gäbe nur einen Strich: ein kurzes Stück zwischen zwei Toren.
func _short_bridge() -> Node3D:
	var bridge := Node3D.new()
	var length: float = BRIDGE_PIECES * BRIDGE_PIECE_LENGTH
	for end: float in [-0.5, 0.5]:
		_add_part(bridge, "suspension_bridge_anchor", Vector3((length + 0.8) * end, 0.0, 0.0))
	for index: int in BRIDGE_PIECES:
		var share: float = (index + 0.5) / BRIDGE_PIECES
		_add_part(bridge, "suspension_bridge_section", Vector3((share - 0.5) * length, 0.35 - share * (1.0 - share), 0.0))
	return bridge


func _add_part(parent: Node3D, model: String, position: Vector3) -> void:
	var part: Node3D = (load("res://assets/models/buildings/%s.glb" % model) as PackedScene).instantiate()
	part.position = position
	parent.add_child(part)


# Haus aus einem Heim-Bauplan, ohne Keller, Zaun und Garten. Erst hier geladen: Beim Start dieses Skripts gibt es GameData noch nicht.
func _home_of(blueprint_id: String) -> Node3D:
	var catalog: RefCounted = root.get_node("GameData").homes
	var piece_script: GDScript = load("res://scripts/building/home/home_piece.gd")
	var home := Node3D.new()
	var pieces: Array = catalog.blueprints[blueprint_id].pieces
	var house := Rect2()  # Grundriss: alle Teile des Rohbaus
	for entry: Array in pieces:
		var element: Resource = catalog.get_element(entry[0])
		if element.is_structure() and not element.is_fence():
			house = house.expand(Vector2(entry[1], entry[3]))
	for entry: Array in pieces:
		if entry[2] < -0.5 or not house.grow(1.5).has_point(Vector2(entry[1], entry[3])):
			continue
		var piece := Node3D.new()
		piece.position = Vector3(entry[1], entry[2], entry[3])
		piece.rotation_degrees.y = entry[4]
		piece_script.add_meshes(piece, catalog.get_element(entry[0]))
		home.add_child(piece)
	return home


# Nur die Szene, nicht der ganze Bauplan: Dessen Bild gibt es vielleicht noch nicht.
func _scene_of(id: String) -> PackedScene:
	return load("res://scenes/buildings/%s.tscn" % SCENES.get(id, id)) as PackedScene


func _make_studio() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE) * 3
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.8, 0.8, 0.8, 0.0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.95, 0.95, 1.0)
	world.environment.ambient_light_energy = 0.75
	viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 195, 0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.96, 0.88)
	viewport.add_child(sun)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.05
	camera.far = 80.0
	viewport.add_child(camera)
	return viewport


# Schneidet auf den Gegenstand zu, mit gleichmässigem Rand.
func _crop(image: Image) -> Image:
	var used: Rect2i = image.get_used_rect()
	var side: int = roundi(maxi(used.size.x, used.size.y) / (1.0 - 2.0 * MARGIN))
	var square := Image.create_empty(side, side, false, image.get_format())
	square.blit_rect(image, used, (Vector2i(side, side) - used.size) / 2)
	return square


# Wie gross der Bildausschnitt sein muss, damit alle Ecken des Gegenstands hineinpassen.
func _needed_size(bounds: AABB, camera: Camera3D) -> float:
	var reach: float = 0.01
	for corner: int in 8:
		var point: Vector3 = camera.basis.inverse() * (bounds.get_endpoint(corner) - bounds.get_center())
		reach = maxf(reach, maxf(absf(point.x), absf(point.y)))
	return reach * 2.0
