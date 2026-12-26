# Fotografiert Pferde: jede Rasse, jede Gangart und jedes Zubehör am Pferd. Zum Prüfen von Modell, Farben und Sitz.
#
#   godot --path . res://tests/art/horse_sheet.tscn -- --out=C:/Pfad/zum/Ordner [--nur=rassen|nah|gang|zubehoer|teile|reiter]
extends Node3D

const TILE: Vector2i = Vector2i(480, 400)
## Nahaufnahmen («nah») sind grösser.
const CLOSE_TILE: Vector2i = Vector2i(960, 800)

var _out: String = "user://pferde"
var _only: String = ""
var _viewport: SubViewport
var _camera: Camera3D


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--nur="):
			_only = arg.trim_prefix("--nur=")
	DirAccess.make_dir_recursive_absolute(_out)
	_make_studio()
	_run.call_deferred()


func _run() -> void:
	if _only in ["", "rassen"]:
		var shots: Array[Image] = []
		for breed: HorseBreed in GameData.get_all_breeds():
			shots.append(await _shoot({"breed": breed.id, "clean": 1.0 if breed.order != 8 else 0.1}, &"idle", 0.0))
		_save(shots, "rassen", 4)
	if _only in ["", "nah"]:
		var close: Array[Image] = []
		_viewport.size = CLOSE_TILE
		for breed: String in ["freiberger", "connemara"]:
			close.append(await _shoot({"breed": breed}, &"idle", 0.0, Vector3(4.2, 1.3, -0.4), Vector3(0, 1.05, -0.15), 2.5))
			close.append(await _shoot({"breed": breed}, &"idle", 0.0, Vector3(2.0, 1.9, -3.4), Vector3(0, 1.65, -1.05), 1.0))
			close.append(await _shoot({"breed": breed}, &"idle", 0.0, Vector3(-2.6, 1.6, 2.8), Vector3(0, 1.05, 0.0), 2.5))
			close.append(await _shoot({"breed": breed}, &"idle", 0.0, Vector3(1.4, 0.7, -3.4), Vector3(0, 1.0, -0.2), 2.3))
		_save(close, "nah", 2)
		_viewport.size = TILE
	if _only in ["", "gang"]:
		for gait: StringName in [&"walk", &"trot", &"canter", &"run", &"leap"]:
			var shots: Array[Image] = []
			for index: int in 8:
				shots.append(await _shoot({"breed": "freiberger", "tack": _basic()}, gait, index / 8.0, Vector3(4.2, 1.2, 0.0)))
			_save(shots, "gang_" + gait, 4)
	if _only in ["", "reiter"]:
		_viewport.size = CLOSE_TILE
		var riders: Array[Image] = []
		for gait: StringName in [&"idle", &"trot", &"canter", &"leap"]:
			riders.append(await _shoot_rider(gait, 0.3, Vector3(4.2, 1.6, -1.6)))
		riders.append(await _shoot_rider(&"walk", 0.0, Vector3(1.2, 2.2, -4.0)))
		riders.append(await _shoot_rider(&"run", 0.5, Vector3(-3.0, 2.0, 2.6)))
		_save(riders, "reiter", 2)
		_viewport.size = TILE
	if _only in ["", "zubehoer"]:
		var shots: Array[Image] = []
		for tack: TackData in GameData.get_all_tack():
			if tack.is_worn():
				var worn: Dictionary = {}
				for slot: StringName in tack.slots:
					worn[String(slot)] = tack.id
				shots.append(await _shoot({"breed": "haflinger", "tack": worn}, &"idle", 0.0))
		for page: int in ceili(shots.size() / 16.0):
			_save(shots.slice(page * 16, page * 16 + 16), "zubehoer_%d" % page, 4)
	if _only in ["", "teile"]:
		var shots: Array[Image] = []
		for tack: TackData in GameData.get_all_tack():
			if not tack.is_worn():
				shots.append(await _shoot_part(tack))
		_save(shots, "teile", 6)
	get_tree().quit()


static func _basic() -> Dictionary:
	return {"saddle": "sattel_schule", "pad": "schabracke_blau", "bridle": "trense_schule"}


func _shoot(data: Dictionary, animation: StringName, phase: float, from: Vector3 = Vector3(3.6, 1.7, -2.4),
		at: Vector3 = Vector3(0, 1.1, -0.2), size: float = 2.75) -> Image:
	var horse: HorseVisual = HorseVisual.create(data)
	_viewport.add_child(horse)
	horse.play(animation)
	horse.animation_player().advance(0.5)
	horse.animation_player().seek(phase * horse.animation_player().get_animation(animation).length, true)
	horse.animation_player().pause()
	_look(from, at, size)
	var image: Image = await _snap()
	horse.free()
	return image


# Figur im Sattel, mitten in einer Bewegung angehalten.
func _shoot_rider(animation: StringName, phase: float, from: Vector3) -> Image:
	var figure := (load("res://scenes/player/player_visual.tscn") as PackedScene).instantiate() as PlayerVisual
	_viewport.add_child(figure)
	var rider: RiderFigure = RiderFigure.mount(figure, {"id": "x", "look": {"breed": "freiberger", "tack": _basic()}})
	rider.set_physics_process(false)
	rider.horse.play(animation)
	rider.horse.animation_player().advance(0.5)
	rider.horse.animation_player().seek(phase * rider.horse.animation_player().get_animation(animation).length, true)
	rider.horse.animation_player().pause()
	rider._follow(0.0)
	_look(from, Vector3(0, 1.35, -0.2), 3.0)
	var image: Image = await _snap()
	figure.free()
	return image


func _shoot_part(tack: TackData) -> Image:
	var holder := Node3D.new()
	for mesh_name: String in tack.meshes:
		holder.add_child(HorseVisual.tack_mesh(mesh_name, tack))
	_viewport.add_child(holder)
	var box: AABB = ArtStandards.mesh_bounds(holder)
	_look(box.get_center() + Vector3(0.7, 0.6, -1.0).normalized() * 4.0, box.get_center(), box.size.length() * 0.95)
	var image: Image = await _snap()
	holder.free()
	return image


func _look(from: Vector3, at: Vector3, size: float) -> void:
	_camera.size = size
	_camera.look_at_from_position(from, at)


func _snap() -> Image:
	for frame: int in 3:
		await get_tree().process_frame
	return _viewport.get_texture().get_image()


func _save(shots: Array[Image], label: String, columns: int) -> void:
	var tile: Vector2i = shots[0].get_size()
	var sheet := Image.create_empty(tile.x * columns, tile.y * ceili(shots.size() / float(columns)), false, shots[0].get_format())
	for index: int in shots.size():
		sheet.blit_rect(shots[index], Rect2i(Vector2i.ZERO, tile), Vector2i(index % columns, index / columns) * tile)
	sheet.save_png(_out.path_join(label + ".png"))


func _make_studio() -> void:
	_viewport = SubViewport.new()
	_viewport.size = TILE
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.62, 0.70, 0.62)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.95, 0.95, 1.0)
	environment.environment.ambient_light_energy = 0.7
	_viewport.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 120, 0)
	sun.light_energy = 1.3
	_viewport.add_child(sun)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_viewport.add_child(_camera)
