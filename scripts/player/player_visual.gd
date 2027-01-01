# Sichtbare Spielfigur (eigene und Mitspieler): zeigt aus dem Baukasten-Modell player.glb die Teile, die zum
# gewählten Aussehen gehören, und färbt Haut, Augen, Haare und Uniform.
#
# Im Modell liegen alle Kleider und Frisuren als eigene Netze am selben Skelett. Blend Shapes darin:
# sturdy (Statur), broad und curvy (Umriss nach der Geschlechtswahl, erst ab der Pfadistufe), face_1 … (Gesicht), under_hat (Haare unter
# dem Hut), in_boots (Hosenbeine im Stiefel), tucked (Hemd in der Hose, wenn man den Bund mit den Ösen sieht), lap_… und knee_… (Rock und Schürze auf gebeugten Beinen, ClothDrape).
# Siehe tools/blender/characters/make_player.py.
class_name PlayerVisual
extends Node3D

const SKELETON_PATH: NodePath = ^"Model/Rig/Skeleton3D"
const BODY_PREFIX: String = "Body_"
const HAIR_PREFIX: String = "Hair_"
## Teile am Pfadihemd: Den Besatz hat jedes, das Abzeichen am Ärmel nur, wer eine Etappe geschafft hat.
const UNIFORM_PREFIX: String = "Uniform_"
const TRIM_MESH: String = "Uniform_Trim"
const EMBLEM_MESH: String = "Uniform_Emblem"
const HEAD_SLOT: StringName = &"kopf"
const EYES_MESH: String = "Body_Eyes"
const BROWS_MESH: String = "Body_Brows"
const FACE_SHAPE: String = "face_%d"
## Felder pro Zeile in human_brows.png.
const BROW_COLUMNS: int = 4
const SKIN_MATERIAL: ShaderMaterial = preload("res://assets/materials/models/human_skin.tres")
const EYES_MATERIAL: ShaderMaterial = preload("res://assets/materials/models/human_eyes.tres")
const BROWS_MATERIAL: ShaderMaterial = preload("res://assets/materials/models/human_brows.tres")
const SHIRT_MATERIAL: ShaderMaterial = preload("res://assets/materials/models/player_uniform.tres")
const TRIM_MATERIAL: StandardMaterial3D = preload("res://assets/materials/models/player_uniform_trim.tres")
const CLOTHES_MATERIAL: ShaderMaterial = preload("res://assets/materials/models/player_clothes.tres")
const LENS_MATERIAL: ShaderMaterial = preload("res://assets/materials/models/player_lens.tres")
const TIE_MATERIAL: ShaderMaterial = preload("res://assets/materials/models/player_scarf.tres")
## Kurze Hose, die jeder Rock mitbringt.
const SKIRT_SHORTS: String = "Skirt_Shorts"
const TIE_MESH: String = "Neckerchief"
const BELT_SLOT: StringName = &"guertel"
## Farbfeld der Krawatte, solange die Person in keiner Abteilung ist.
const PLAIN_TIE_SWATCH: StringName = &"halstuch"
const EMBLEM_MATERIAL: StandardMaterial3D = preload("res://assets/materials/models/player_uniform_emblem.tres")

## Aussehen dieser Figur. Neu setzen, um es zu ändern.
var look: CharacterLook:
	set(value):
		look = value
		if is_node_ready():
			_dress()

## Mit Reithelm: Hüte sind weg, das Haar liegt flach.
var wears_helmet: bool = false:
	set(value):
		wears_helmet = value
		if is_node_ready() and look != null:
			_dress()

## Muster der Krawatte (TiePattern). Leer = einfarbig, wie ohne Abteilung. Setzt NeckerchiefPainter.
var tie_pattern: Dictionary = {}:
	set(value):
		tie_pattern = value
		_tie.set_shader_parameter(&"tie_texture", TiePattern.texture_of(value if not value.is_empty() else get_plain_tie()))

# Alle Teile des Modells. Was die Figur nicht trägt, hat kein Netz (mesh = null): Sonst hielte die Grafikkarte für jede Person
# alle Kleider und Frisuren bereit, rund 18 MB statt 1 MB.
var _models: Dictionary[MeshInstance3D, Mesh] = {}
var _tie: ShaderMaterial = TIE_MATERIAL.duplicate() as ShaderMaterial
## Färbbare Kleider und Röcke → eigenes Material dieser Figur. Es entsteht erst beim Tragen.
var _cloths: Dictionary[MeshInstance3D, ShaderMaterial] = {}
var _sway: ClothSway = null  # erst da, wenn die Figur einen Rock trägt
var _skin: ShaderMaterial = SKIN_MATERIAL.duplicate() as ShaderMaterial
var _eyes: ShaderMaterial = EYES_MATERIAL.duplicate() as ShaderMaterial
var _brows: ShaderMaterial = BROWS_MATERIAL.duplicate() as ShaderMaterial
## Haarnetz → eigene Materialien dieser Figur (Frisur, Strähnen darüber). Sie entstehen erst beim Tragen.
var _hair: Dictionary[MeshInstance3D, Array] = {}
var _shirt: ShaderMaterial = SHIRT_MATERIAL.duplicate() as ShaderMaterial
var _trim: StandardMaterial3D = TRIM_MATERIAL.duplicate() as StandardMaterial3D
var _emblem: StandardMaterial3D = EMBLEM_MATERIAL.duplicate() as StandardMaterial3D
var _drape: ClothDrape = null  # erst da, wenn die Figur Rock oder Schürze trägt


func _ready() -> void:
	for mesh: MeshInstance3D in _get_meshes():
		_models[mesh] = mesh.mesh
		if mesh.name == EYES_MESH:
			mesh.material_override = _eyes
		elif mesh.name == BROWS_MESH:
			mesh.material_override = _brows
		elif mesh.name.begins_with(BODY_PREFIX):
			mesh.material_override = _skin
		elif mesh.name.begins_with(UNIFORM_PREFIX):
			mesh.material_override = _emblem if mesh.name == EMBLEM_MESH else _trim
		elif _is_uniform_shirt(mesh.name):
			mesh.material_override = _shirt
		elif mesh.name == TIE_MESH:
			mesh.material_override = _tie
	tie_pattern = tie_pattern
	if look == null:
		look = GameData.default_look
	else:
		_dress()


func _dress() -> void:
	var options: LookOptions = GameData.look_options
	var worn: Array[String] = [HAIR_PREFIX + look.hair]
	var hidden: Array[String] = []
	var flat_hair: float = 0.0
	var in_boots: bool = false
	var waistband: String = look.visible_waistband()
	if not waistband.is_empty():
		worn.append(waistband)
	var uniform: UniformData = GameData.get_uniform(look.uniform)
	var growth: float = options.stage_growth.get(uniform.stage, 0.0) if uniform != null else 0.0
	for garment_id: String in look.garments.values():
		var garment: GarmentData = GameData.get_garment(garment_id)
		if garment == null or (wears_helmet and garment.slot == HEAD_SLOT) or (garment.slot == BELT_SLOT and waistband.is_empty()):
			continue
		worn.append_array(garment.get_mesh_names())
		hidden.append_array(garment.hides)
		if garment.is_uniform:
			worn.append(TRIM_MESH)
			worn.append_array(_paint_uniform().extra_meshes)
			if _sew_on_badge():
				worn.append(EMBLEM_MESH)
		flat_hair = maxf(flat_hair, garment.flattens_hair)
		in_boots = in_boots or garment.tucks_trousers
	if wears_helmet:
		flat_hair = 1.0
	for mesh: MeshInstance3D in _get_meshes():
		var mesh_name: String = mesh.name
		mesh.visible = not mesh_name in hidden if mesh_name.begins_with(BODY_PREFIX) else mesh_name in worn
		var model: Mesh = _models[mesh] if mesh.visible else null
		if mesh.mesh != model:
			mesh.mesh = model
		if model == null:
			continue
		_set_shape(mesh, &"sturdy", options.body_shapes[look.body])
		_set_shape(mesh, &"broad", options.gender_builds[look.gender] * growth)
		_set_shape(mesh, &"curvy", options.gender_curves[look.gender] * growth)
		_set_shape(mesh, &"under_hat", flat_hair)
		_set_shape(mesh, &"in_boots", 1.0 if in_boots else 0.0)
		_set_shape(mesh, &"tucked", 0.0 if waistband.is_empty() else 1.0)
		if mesh_name.begins_with(BODY_PREFIX):
			for face: int in options.face_skins.size():
				_set_shape(mesh, FACE_SHAPE % (face + 1), 1.0 if face == look.face else 0.0)
	_drape_cloths()
	_dye_garments()
	_sway_skirts()
	var hair_color: Color = options.hair_colors[look.hair_color]
	_dye_hair(hair_color)
	_brows.set_shader_parameter(&"hair_color", hair_color)
	_skin.set_shader_parameter(&"skin_color", options.skin_colors[look.skin])
	_eyes.set_shader_parameter(&"eye_color", options.eye_colors[look.eyes])
	_paint_face(options)


# Rock und Schürze legen sich auf die Beine, sobald sich diese beugen.
func _drape_cloths() -> void:
	var cloths: Array[MeshInstance3D] = _get_meshes().filter(func(mesh: MeshInstance3D) -> bool:
		return mesh.visible and ClothDrape.is_needed_for(mesh))
	if _drape == null and not cloths.is_empty():
		_drape = ClothDrape.new(get_node(SKELETON_PATH) as Skeleton3D)
		_drape.name = "ClothDrape"
		add_child(_drape)
	if _drape != null:
		_drape.set_cloths(cloths)


# Gewählte Farben auf Hosen, Röcken und Brillengläsern.
func _dye_garments() -> void:
	for slot: StringName in look.garments:
		var garment: GarmentData = GameData.get_garment(look.garments[slot])
		if garment == null or garment.dye.is_empty():
			continue
		var chosen: Color = look.color_of(slot)
		var parts: Array[String] = []
		parts.assign(garment.get_mesh_names())
		if not garment.waistband.is_empty() and garment.waistband == look.visible_waistband():
			parts.append(garment.waistband)
		for mesh_name: String in parts:
			if mesh_name == SKIRT_SHORTS:
				continue  # die Radlerhose unter dem Rock bleibt dunkel
			var mesh := get_node(SKELETON_PATH).get_node(mesh_name) as MeshInstance3D
			if garment.dye == "cloth":
				var cloth: ShaderMaterial = _own_material(mesh, CLOTHES_MATERIAL)
				cloth.set_shader_parameter(&"dye_color", chosen)
				cloth.set_shader_parameter(&"dye_tone", garment.dye_tone)
			elif mesh.mesh.surface_get_material(0) == LENS_MATERIAL:  # der Rahmen der Brille behält seine Farbe
				_own_material(mesh, LENS_MATERIAL).set_shader_parameter(&"lens_color", chosen if chosen.a > 0.0 else garment.lens_color)


# Röcke schwingen im Wind und beim Gehen.
func _sway_skirts() -> void:
	var skirts: Array[ShaderMaterial] = []
	for mesh: MeshInstance3D in _get_meshes():
		if mesh.visible and ClothSway.is_needed_for(mesh):
			skirts.append(_own_material(mesh, CLOTHES_MATERIAL))
			var shorts := get_node(SKELETON_PATH).get_node(SKIRT_SHORTS) as MeshInstance3D
			_own_material(shorts, CLOTHES_MATERIAL).set_shader_parameter(&"drawn_behind", ClothSway.CONFIG.shorts_behind)
			mesh.extra_cull_margin = 0.6  # der Stoff reicht im Schritt weiter, als sein Netz an der Hüfte vermuten lässt
	if _sway == null and not skirts.is_empty():
		_sway = ClothSway.new(self)
		_sway.name = "ClothSway"
		add_child(_sway)
	if _sway != null:
		_sway.set_materials(skirts)
	if _drape != null:
		_drape.set_skirts(skirts)


func _own_material(mesh: MeshInstance3D, source: ShaderMaterial) -> ShaderMaterial:
	if not _cloths.has(mesh):
		_cloths[mesh] = source.duplicate() as ShaderMaterial
		mesh.material_override = _cloths[mesh]
	return _cloths[mesh]


## Netz eines Teils, auch wenn die Figur es gerade nicht trägt (null = gibt es nicht).
func get_model(part: String) -> Mesh:
	return _models.get(get_node(SKELETON_PATH).get_node_or_null(part))


## Krawatte ohne Abteilung.
static func get_plain_tie() -> Dictionary:
	return TiePattern.plain(ArtPalette.main().color_of(PLAIN_TIE_SWATCH))


func _dye_hair(color: Color) -> void:
	for mesh: MeshInstance3D in _get_meshes():
		if not mesh.visible or not mesh.name.begins_with(HAIR_PREFIX):
			continue
		if not _hair.has(mesh):
			_hair[mesh] = []
			for surface: int in mesh.mesh.get_surface_count():
				_hair[mesh].append(mesh.mesh.surface_get_material(surface).duplicate())
		for surface: int in mesh.mesh.get_surface_count():
			var own: ShaderMaterial = _hair[mesh][surface]
			mesh.set_surface_override_material(surface, own)
			own.set_shader_parameter(&"hair_color", color)


# Hautbild und Brauen des gewählten Gesichts. Die Form setzt _dress über die Blend Shapes.
func _paint_face(options: LookOptions) -> void:
	var source: ShaderMaterial = options.face_skins[look.face]
	for texture: StringName in [&"skin_texture", &"skin_normal"]:
		_skin.set_shader_parameter(texture, source.get_shader_parameter(texture))
	var field: int = options.face_brows[look.face] - 1
	@warning_ignore("integer_division")
	_brows.set_shader_parameter(&"brow_field", Vector2(field % BROW_COLUMNS, field / BROW_COLUMNS))


# Färbt Hemd und Besatz in den Farben der gewählten Stufe.
func _paint_uniform() -> UniformData:
	var data: UniformData = GameData.get_uniform(look.uniform)
	if data == null:
		data = GameData.get_uniform(GameData.default_look.uniform)
	_shirt.set_shader_parameter(&"shirt_color", data.shirt_color)
	_shirt.set_shader_parameter(&"trim_color", data.trim_color)
	_shirt.set_shader_parameter(&"pattern_color", data.pattern_color)
	_shirt.set_shader_parameter(&"pattern_strength", 1.0 if data.has_pattern else 0.0)
	_trim.albedo_color = data.trim_color
	return data


# Setzt das verdiente Abzeichen auf den Ärmel. Gibt false zurück, wenn es keines gibt.
func _sew_on_badge() -> bool:
	var badge: BadgeData = GameData.get_badge(look.step_badge)
	if badge == null:
		return false
	_emblem.albedo_texture = badge.icon
	return true


static func _is_uniform_shirt(mesh_name: String) -> bool:
	var garment: GarmentData = GameData.get_garment(mesh_name)
	return garment != null and garment.is_uniform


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
