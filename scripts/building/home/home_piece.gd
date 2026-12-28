# Ein aufgestelltes Bauteil eines Heims (Wand, Tisch, Lampe …). Entsteht aus HomeElementData; gespeichert und verteilt
# wird es wie jedes Gebäude. Es weiss, zu welchem Grundstück es gehört, und meldet sich dort an und ab.
#
# Was man damit tun kann, steht in HomeElementData.use; die Aktionen öffnen vorhandene Fenster oder fragen den Server.
class_name HomePiece
extends StaticBody3D

## Physik-Ebene zum Anpeilen beim Abbauen (auch Teppiche und Bilder, durch die man sonst hindurchgeht).
const PICK_LAYER: int = 1 << 6
const WORLD_LAYER: int = 1
const META: StringName = &"project"
## Türen gehen auf, wenn jemand so nah ist, und so weit.
const DOOR_DISTANCE: float = 1.9
const DOOR_ANGLE: float = 1.75
const DOOR_CHECK_SECONDS: float = 0.15
## Sichtweite von Kleinkram, Möbeln und Rohbau.
const SEEN_SMALL: float = 45.0
const SEEN_FURNITURE: float = 110.0

var element: HomeElementData
var plot: HomePlot = null
## false = nur zum Anschauen (Räume der Geschichte, StoryRoom).
var is_usable: bool = true

var _leaves: Array[MeshInstance3D] = []
var _is_door_open: bool = false
var _door_timer: float = 0.0
var _lamp: OmniLight3D = null
var _interactable: Interactable = null


static func create(data: HomeElementData) -> HomePiece:
	var piece := HomePiece.new()
	piece.element = data
	var model: HomeCatalog.Model = GameData.homes.model_of(data)
	piece.collision_layer = PICK_LAYER | (WORLD_LAYER if not model.shapes.is_empty() else 0)
	piece.collision_mask = 0
	add_meshes(piece, data)
	for index: int in model.shapes.size():
		piece._add_shape(model.shapes[index], model.shape_places[index])
	if model.shapes.is_empty() and model.mesh != null:
		var bounds: AABB = model.mesh.get_aabb()
		var box := BoxShape3D.new()
		box.size = bounds.size.max(Vector3.ONE * 0.04)
		piece._add_shape(box, Transform3D(Basis(), bounds.get_center()))
	return piece


## Hängt die sichtbaren Teile an «parent» (auch für die Vorschau). Gibt die Türblätter zurück.
static func add_meshes(parent: Node3D, data: HomeElementData) -> Array[MeshInstance3D]:
	var model: HomeCatalog.Model = GameData.homes.model_of(data)
	var leaves: Array[MeshInstance3D] = []
	var visual := MeshInstance3D.new()
	visual.name = "Mesh"
	visual.mesh = model.mesh
	parent.add_child(visual)
	for index: int in model.leaves.size():
		var leaf := MeshInstance3D.new()
		leaf.name = "Leaf%d" % (index + 1)
		leaf.mesh = model.leaves[index]
		leaf.position = model.hinges[index]
		parent.add_child(leaf)
		leaves.append(leaf)
	if data.is_structure():
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED  # kein Licht durch die Fugen
		if data.snap == HomeElementData.Snap.EDGE and not data.is_fence():
			visual.scale.y = 0.998  # endet knapp unter dem Boden darüber, sonst flimmern die beiden Flächen
	else:
		visual.visibility_range_end = SEEN_SMALL if maxf(data.footprint.x, data.footprint.y) < 0.6 else SEEN_FURNITURE
		visual.visibility_range_end_margin = 5.0
	return leaves


func _ready() -> void:
	for child: Node in get_children():
		if String(child.name).begins_with("Leaf"):
			_leaves.append(child as MeshInstance3D)
	_add_light()
	if is_usable:
		_add_use()
	set_process(not _leaves.is_empty())
	refresh()
	plot = HomePlot.at(get_tree(), global_position)
	if plot != null:
		plot.add_piece(self)


func _exit_tree() -> void:
	if plot != null and is_instance_valid(plot):
		plot.remove_piece(self)


## Kennung dieses Bauteils in der Welt.
func object_id() -> String:
	return String(get_meta(&"object_id", ""))


## Zustand vom Server (Lampe aus: {"off": true}).
func refresh() -> void:
	var state: Dictionary = get_meta(META, {})
	if _lamp != null:
		_lamp.visible = not bool(state.get("off", false))


func _process(delta: float) -> void:
	_door_timer -= delta
	if _door_timer > 0.0:
		return
	_door_timer = DOOR_CHECK_SECONDS
	var wanted: bool = false
	for figure: Node in get_tree().get_nodes_in_group(Player.LOCAL_GROUP) + get_tree().get_nodes_in_group(HomePlot.VISITOR_GROUP):
		if (figure as Node3D).global_position.distance_to(global_position) < DOOR_DISTANCE:
			wanted = true
	if wanted == _is_door_open:
		return
	_is_door_open = wanted
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for index: int in _leaves.size():
		tween.tween_property(_leaves[index], ^"rotation:y", (DOOR_ANGLE if index == 0 else -DOOR_ANGLE) if wanted else 0.0, 0.45)


func _add_shape(shape: Shape3D, place: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = place
	add_child(node)


func _add_light() -> void:
	if element.light.size() < 5:
		return
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(element.light[0], element.light[1], element.light[2])
	_lamp.omni_range = element.light[3]
	_lamp.light_energy = element.light[4]
	_lamp.position = element.light_at * Vector3(1, 1, -1)
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 35.0
	add_child(_lamp)


# --------------------------------------------------------------------------------------------
# Benutzen
# --------------------------------------------------------------------------------------------

func _add_use() -> void:
	var kind: String = element.use.get_slice(":", 0)
	var detail: String = element.use.get_slice(":", 1) if ":" in element.use else ""
	var prompt: String = _prompt_for(kind)
	if prompt.is_empty():
		return
	match kind:
		"sit", "sleep":
			var seat := RestSpot.new()
			seat.name = "Seat"
			seat.rotation.y = PI  # RestSpot schaut nach +Z, unsere Möbel nach −Z
			seat.half_width = maxf(element.footprint.x * 0.5 - 0.35, 0.0)
			seat.title = tr(element.display_name)
			seat.message = tr("Du ruhst dich aus und schaust dich um.") if kind == "sit" else tr("Du legst dich kurz hin. Das tut gut!")
			add_child(seat)
		"craft":
			var station := CraftingStation.new()
			station.name = "Station"
			station.station_id = detail
			station.display_name = element.display_name
			add_child(station)
		"camp":
			add_to_group(CampBoard.GROUP)
		"knots":
			add_to_group(KnotTable.GROUP)
		"storage":
			add_to_group(DepartmentRegistry.STORAGE_GROUP)
		"chest":
			add_to_group(ChestService.GROUP)
	_interactable = Interactable.new()
	_interactable.name = "Interactable"
	_interactable.prompt_text = prompt
	_interactable.interacted.connect(_on_used)
	var bounds: AABB = GameData.homes.model_of(element).mesh.get_aabb()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = bounds.size + Vector3.ONE * 0.25
	shape.shape = box
	shape.position = bounds.get_center()
	_interactable.add_child(shape)
	add_child(_interactable)


func _prompt_for(kind: String) -> String:
	match kind:
		"sit": return tr("Hinsetzen")
		"sleep": return tr("Ausruhen")
		"lamp": return tr("Licht an / aus")
		"look": return tr("Verkleiden")
		"camp": return tr("Lager planen")
		"knots": return tr("Knoten üben")
		"storage": return tr("Materiallager öffnen")
		"chest": return tr("Truhe öffnen")
		"read", "book": return tr("Lesen")
		"climb": return tr("Klettern")
		"craft": return tr("%s benutzen") % tr(element.display_name)
		"info", "guild": return tr("%s ansehen") % tr(element.display_name)
	return ""


func _on_used(user: Node3D) -> void:
	var player := user as Player
	if player == null:
		return
	var detail: String = element.use.get_slice(":", 1) if ":" in element.use else ""
	match element.use.get_slice(":", 0):
		"sit", "sleep": (get_node(^"Seat") as RestSpot)._on_interactable_interacted(user)
		"craft": Events.crafting_requested.emit(detail, element.display_name, null)
		"lamp": Client.home("lamp", self)
		"look": Events.look_requested.emit()
		"camp": Events.camp_requested.emit()
		"knots": Events.knots_requested.emit()
		"storage": Events.guild_requested.emit("storage")
		"chest": Events.chest_requested.emit()
		"guild": Events.guild_requested.emit(GuildPanel.PAGE_MEMBERS if detail == "mitglieder" else GuildPanel.PAGE_OVERVIEW)
		"read": Events.book_requested.emit("")
		"book": Events.book_requested.emit(detail)
		"info": Events.message_requested.emit(tr(element.display_name), tr(element.info))
		"climb": player.climb_along(ladder_points(player.global_position.y))


## Kletterweg der Leiter: von der eigenen Höhe aus hinauf oder hinunter. Die Leiter lehnt hinten (+Z) im Feld.
func ladder_points(from_y: float) -> Array[Vector3]:
	var points: Array[Vector3] = [Vector3(0, 0.05, 0.25), Vector3(0, 1.5, 0.4), Vector3(0, HomeGrid.STOREY + 0.1, 0.55), Vector3(0, HomeGrid.STOREY + 0.1, 1.5)]
	var result: Array[Vector3] = []
	for point: Vector3 in points:
		result.append(to_global(point))
	if from_y > global_position.y + HomeGrid.STOREY * 0.6:
		result.reverse()
	return result
