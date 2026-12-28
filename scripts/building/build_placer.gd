# Bauvorschau: zeigt ein durchsichtiges Gebäude ein Stück vor der Figur, auf der Blicklinie der Kamera
# (die Kamera rückt dafür über die Schulter, siehe camera_rig.gd) – grün = hier darf gebaut werden,
# rot = nicht. Klick schickt die Bau-Anfrage über Client.build an den Server.
#
# Steuerung (Eingabebelegung): build_confirm (Linksklick) bauen · build_rotate (R) um 15° drehen ·
# build_cancel (Rechtsklick) oder Esc abbrechen.
#
# Gebäude mit festem Bauplatz (BuildingData.anchor, z. B. das Baumhaus) rasten am nächsten passenden
# Platz ein. Geht es an einer Stelle nicht, sagt problem() dem HUD, warum.
#
# Gestartet vom Baumenü (scripts/ui/build_menu_panel.gd) über start(). Hängt als Kind an der Spielerfigur.
class_name BuildPlacer
extends Node3D

## Drehschritt (Konzept: 15°-Schritte).
const ROTATION_STEP_DEG: float = 15.0
## Raster, auf das die Position einrastet.
const GRID_SIZE: float = 0.25
## Abstand zwischen Figur und Gebäuderand.
const GAP_TO_PLAYER: float = 1.5
## Die Prüfung des grossen Lagerplatzes ist teuer: nur in jedem sovielten Physik-Schritt.
const CAMP_CHECK_FRAMES: int = 6

var _building: BuildingData = null
var _ghost: Node3D = null
var _ghost_meshes: Array[MeshInstance3D] = []
var _rotation_deg: float = 0.0
var _placement := Transform3D()
var _valid: bool = false
var _problem: String = ""
var _for_department: bool = false
var _valid_material: StandardMaterial3D = _make_ghost_material(Color(0.3, 0.9, 0.4, 0.6))
var _invalid_material: StandardMaterial3D = _make_ghost_material(Color(0.95, 0.25, 0.2, 0.6))


func _ready() -> void:
	Client.request_finished.connect(_on_request_finished)
	WorldPosition.follow(self)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_placement.origin += by


func is_active() -> bool:
	return _building != null


func get_building() -> BuildingData:
	return _building


## Startet die Vorschau für ein Gebäude. for_department = true: Der Bau gehört der Abteilung.
func start(building: BuildingData, for_department: bool = false) -> void:
	cancel()
	_building = building
	_for_department = for_department
	_rotation_deg = 0.0
	_ghost = CampSite.make_preview(building.scene) if building.is_camp_site else building.scene.instantiate()
	_ghost.process_mode = Node.PROCESS_MODE_DISABLED  # Vorschau tut nichts, sie zeigt nur
	_ghost.top_level = true
	_ghost.visible = false  # bis die erste Stelle berechnet ist
	add_child(_ghost)
	_turn_into_ghost(_ghost)
	Events.build_mode_changed.emit(true)


## Warum hier nicht gebaut werden kann ("" = es geht).
func problem() -> String:
	return _problem if is_active() else ""


func cancel() -> void:
	if _ghost != null:
		_ghost.queue_free()
		Events.build_mode_changed.emit(false)
	_ghost = null
	_ghost_meshes.clear()
	_building = null
	_problem = ""


func _physics_process(_delta: float) -> void:
	if is_active():
		_update_placement()


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event.is_action_pressed("build_rotate"):
		_rotation_deg = fmod(_rotation_deg + ROTATION_STEP_DEG, 360.0)
	elif event.is_action_pressed("build_confirm"):
		_try_build()
	elif event.is_action_pressed("build_cancel") or event.is_action_pressed("release_mouse"):
		cancel()
	else:
		return
	get_viewport().set_input_as_handled()


func _try_build() -> void:
	if not _valid:
		return
	Client.build(_building.id, _placement, _for_department)


# Antwort des Servers: gebaut → Vorschau beenden. Abgelehnt → Vorschau bleibt (Meldung kommt vom Server).
func _on_request_finished(action: StringName, ok: bool, _target: Variant) -> void:
	if action == &"build" and ok and is_active():
		cancel()


func _update_placement() -> void:
	if not _building.anchor.is_empty():
		_snap_to_anchor()
		return
	var hit: Dictionary = _raycast_down_in_front()
	_ghost.visible = not hit.is_empty()
	if hit.is_empty():
		_judge("Hier kann man nicht bauen.")
		return
	var point: Vector3 = hit["position"]
	point.x = snappedf(point.x, GRID_SIZE)
	point.z = snappedf(point.z, GRID_SIZE)
	_placement = Transform3D(Basis(Vector3.UP, deg_to_rad(_rotation_deg)), point)
	_ghost.global_transform = _placement
	if _building.is_camp_site and Engine.get_physics_frames() % CAMP_CHECK_FRAMES != 0:
		return
	var camp: CampState = Client.get_state().camp
	var reach: float = GameData.camp_rules.stake_reach if _building.is_camp_site else GameData.rules.max_build_distance
	var is_on_plot: bool = BuildRules.plot_for(get_tree(), _building, _placement) != null
	var found: String = "" if is_on_plot else CampGround.build_problem(camp, _building, _placement)
	if found.is_empty() and global_position.distance_to(point) > reach:
		found = "Das ist zu weit weg."
	if found.is_empty():
		found = BuildRules.check_placement(self, _building, _placement, Client.get_state().account_id, _moving_site(camp))
	_judge(found)


# Der eigene Lagerplatz, wenn er gerade umzieht (oder null).
func _moving_site(camp: CampState) -> Node3D:
	return Server.find_building(String(camp.place["id"])) if _building.is_camp_site and camp.has_place() else null


# Gebäude mit festem Bauplatz: am nächsten passenden Platz in Reichweite einrasten.
func _snap_to_anchor() -> void:
	var anchor: BuildAnchor = BuildAnchor.nearest(
		get_tree(), _building.anchor, global_position, GameData.rules.max_build_distance)
	_ghost.visible = anchor != null
	if anchor == null:
		_judge(_building.anchor_hint)
		return
	_placement = anchor.placement()
	_ghost.global_transform = _placement
	_judge(BuildRules.check_placement(self, _building, _placement))


# Punkt vor der Figur suchen und von oben senkrecht auf den Boden «fallen lassen».
# Der Punkt liegt auf der Blicklinie der Kamera (von oben gesehen), damit die Vorschau in der
# Bildmitte erscheint und nicht hinter der Figur verschwindet. Trifft nur die Welt (Ebene 1).
func _raycast_down_in_front() -> Dictionary:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return {}
	var forward: Vector3 = -camera.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return {}
	forward = forward.normalized()
	# Punkt auf der Blicklinie, der auf Höhe der Figur liegt; von dort ein Stück weiter nach vorne.
	var to_player: Vector3 = global_position - camera.global_position
	var beside_player: Vector3 = camera.global_position + forward * forward.dot(to_player)
	beside_player.y = global_position.y
	var distance: float = GAP_TO_PLAYER + maxf(_building.footprint.x, _building.footprint.z) * 0.5
	var above: Vector3 = beside_player + forward * distance + Vector3.UP * (3.0 + distance * 0.3)
	var query := PhysicsRayQueryParameters3D.create(above, above + Vector3.DOWN * (8.0 + distance * 0.6), 1)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _judge(found: String) -> void:
	_problem = found
	_valid = found.is_empty()
	for mesh: MeshInstance3D in _ghost_meshes:
		mesh.material_override = _valid_material if _valid else _invalid_material


# Macht aus der Gebäude-Szene eine reine Vorschau: keine Kollision, durchsichtiges Material.
func _turn_into_ghost(node: Node) -> void:
	if node is CollisionObject3D:
		(node as CollisionObject3D).collision_layer = 0
		(node as CollisionObject3D).collision_mask = 0
	if node is Area3D:
		(node as Area3D).monitorable = false
	if node is MeshInstance3D:
		_ghost_meshes.append(node as MeshInstance3D)
	if node is Light3D:
		(node as Light3D).visible = false
	for child: Node in node.get_children():
		_turn_into_ghost(child)


static func _make_ghost_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
