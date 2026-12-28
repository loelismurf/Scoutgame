# Setzt eine Figur aufs Pferd: das Pferd darunter, die Figur im Sattel, beide im gleichen Takt. Hängt unter «Visual» der Figur.
#
# Für die eigene Figur und für Mitspieler gleich. Die eigene Figur sagt die Gangart (RidingControl), bei Mitspielern folgt sie
# aus dem Tempo. Sitz je Gangart: Schritt ruhig, Trab leichttraben (jeden zweiten Takt aufstehen), Galopp mitschwingen,
# Renngalopp und Sprung im leichten Sitz nach vorn.
class_name RiderFigure
extends Node3D

## Steigbügel und Zügelhand im Modell des Pferdes (rechte Seite, Meter).
const STIRRUP: Vector3 = Vector3(0.345, 1.09, -0.17)
const REIN_HAND: Vector3 = Vector3(0.075, 1.77, -0.42)
const HAND_BONE: String = "Chest"
## Hüfte der Figur über dem Sitzpunkt.
const HIP_BONE: String = "Hips"
## Höhe der Hüfte einer stehenden Figur.
const HIP_HEIGHT: float = 0.78
const SEAT_LIFT: float = -0.065
## Neigung nach vorn und Höhe über dem Sattel je Gangart.
const LEANS: Array[float] = [0.05, 0.14, 0.12, 0.55]
const LIFTS: Array[float] = [0.0, 0.0, 0.01, 0.11]
const LEAP_LEAN: float = 0.62
const LEAP_LIFT: float = 0.13
## So hoch steht man beim Leichttraben auf.
const RISE: float = 0.085
const SMOOTHING: float = 8.0
## Legt sich in die Kurve: Bogenmass pro (Bogenmass/s · m/s).
const CURVE_LEAN: float = 0.018
const MAX_CURVE_LEAN: float = 0.2
## Neigt sich mit dem Gelände: so weit vor und hinter der Mitte wird der Boden gemessen.
const SLOPE_REACH: float = 0.75
const MAX_SLOPE: float = 0.5
const TELEPORT_DISTANCE: float = 3.0
## Schneller nach oben als so viel (m/s): Es springt.
const LEAP_FROM: float = 2.8

var horse: HorseVisual
var horse_id: String = ""
## Gangart der eigenen Figur; -1 = aus dem Tempo schliessen.
var gait: int = -1

var _visual: PlayerVisual
var _model: Node3D
var _animator: FigureAnimator
var _pose: RiderPose
var _helmet: BoneAttachment3D
var _hoofs: HoofEffects
var _last_position: Vector3
var _last_yaw: float = 0.0
var _velocity: Vector3 = Vector3.ZERO
var _lean: float = 0.0
var _lift: float = 0.0
var _curve: float = 0.0
var _slope: float = 0.0
var _path_lift: float = 0.0


## entry: Eintrag aus Client.get_horse_world().
static func mount(visual: PlayerVisual, entry: Dictionary) -> RiderFigure:
	var rider := RiderFigure.new()
	rider.name = "RiderFigure"
	rider.horse_id = entry["id"]
	rider._visual = visual
	visual.add_child(rider)
	rider._sit_down(entry)
	return rider


static func of(visual: PlayerVisual) -> RiderFigure:
	return visual.get_node_or_null(^"RiderFigure") as RiderFigure


func _sit_down(entry: Dictionary) -> void:
	_model = _visual.get_node(^"Model") as Node3D
	_animator = _visual.get_node(^"Animator") as FigureAnimator
	_animator.is_riding = true
	horse = HorseVisual.new()
	horse.is_ridden = true
	add_child(horse)
	horse.show_horse(entry["look"])
	_pose = RiderPose.new()
	_pose.name = "RiderPose"
	_skeleton().add_child(_pose)
	_put_on_helmet(GameData.get_tack(String(entry.get("helmet", GameData.riding.loan_helmet))))
	_hoofs = HoofEffects.new()
	_hoofs.horse = horse
	add_child(_hoofs)
	_last_position = _visual.global_position
	WorldPosition.follow(self)
	_last_yaw = _visual.global_rotation.y
	_follow(0.0)


## Neues Zubehör oder schmutziger geworden.
func refresh(entry: Dictionary) -> void:
	horse.show_horse(entry["look"])


## Wieder zu Fuss.
func leave() -> void:
	_animator.is_riding = false
	_model.transform = Transform3D.IDENTITY
	_visual.wears_helmet = false
	_pose.queue_free()
	if _helmet != null:
		_helmet.queue_free()
	_visual.remove_child(self)
	queue_free()


func _put_on_helmet(piece: TackData) -> void:
	if piece == null:
		return
	_visual.wears_helmet = true
	_helmet = BoneAttachment3D.new()
	_helmet.name = "Helmet"
	_helmet.bone_name = "Head"
	_skeleton().add_child(_helmet)
	for mesh_name: String in piece.meshes:
		var mesh: MeshInstance3D = HorseVisual.tack_mesh(mesh_name, piece)
		if mesh != null:
			# Das Netz ist aufrecht gebaut, der Kopfknochen hat seine eigene Drehung.
			mesh.basis = _skeleton().get_bone_global_rest(_skeleton().find_bone("Head")).basis.inverse()
			_helmet.add_child(mesh)


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_last_position = WorldPosition.shifted(_last_position, by)


func _physics_process(delta: float) -> void:
	var here: Vector3 = _visual.global_position
	var moved: Vector3 = here - _last_position
	_last_position = here
	var turned: float = angle_difference(_last_yaw, _visual.global_rotation.y) / delta
	_last_yaw = _visual.global_rotation.y
	if moved.length() > TELEPORT_DISTANCE:
		_velocity = Vector3.ZERO
		return
	_velocity = _velocity.lerp(moved / delta, _weight(12.0, delta))
	var speed: float = -_velocity.dot(_visual.global_basis.z)
	var shown_gait: int = gait if gait >= 0 else HorseVisual.gait_for(absf(speed))
	if _velocity.y > LEAP_FROM and gait < 0 and horse.get_current() != HorseVisual.LEAP:
		horse.leap(0.9)
	horse.move(speed, shown_gait)
	_curve = lerpf(_curve, clampf(turned * speed * CURVE_LEAN, -MAX_CURVE_LEAN, MAX_CURVE_LEAN), _weight(5.0, delta))
	_stand_on_ground(here, delta)
	horse.transform = Transform3D(Basis.from_euler(Vector3(_slope, 0.0, _curve)), Vector3(0.0, _path_lift, 0.0))
	_hoofs.observe(here, absf(speed))
	_follow(delta)


# Neigt das Pferd bergauf und bergab. Auf Brücken und in der Luft bleibt es gerade.
func _stand_on_ground(here: Vector3, delta: float) -> void:
	var world: GameWorld = GameWorld.of(self)
	var slope: float = 0.0
	var lift: float = 0.0
	if world != null:
		lift = world.path_lift_at(here)
		if absf(world.ground_position(here).y - here.y) < 0.6:
			var ahead: Vector3 = -_visual.global_basis.z * SLOPE_REACH
			var rise: float = world.ground_position(here + ahead).y - world.ground_position(here - ahead).y
			slope = clampf(atan2(rise, SLOPE_REACH * 2.0), -MAX_SLOPE, MAX_SLOPE)
	_slope = lerpf(_slope, slope, _weight(SMOOTHING, delta))
	_path_lift = lerpf(_path_lift, lift, _weight(SMOOTHING, delta))


# Figur in den Sattel, Füsse in die Bügel, Hände an die Zügel.
func _follow(delta: float) -> void:
	var current: StringName = horse.get_current()
	var index: int = HorseVisual.GAITS.find(current)
	var leaps: bool = current == HorseVisual.LEAP
	_lean = lerpf(_lean, LEAP_LEAN if leaps else LEANS[maxi(index, 0)], _weight(SMOOTHING, delta))
	_lift = lerpf(_lift, LEAP_LIFT if leaps else LIFTS[maxi(index, 0)], _weight(SMOOTHING, delta))
	var rise: float = 0.0
	var swing: float = 0.0
	if current == &"trot":
		rise = RISE * (0.5 - 0.5 * cos(TAU * horse.phase()))
	elif current == &"canter":
		swing = 0.07 * sin(TAU * horse.phase())
	var seat: Transform3D = horse.transform * horse.seat()
	var hips: Vector3 = _skeleton().get_bone_global_rest(_skeleton().find_bone(HIP_BONE)).origin
	var place := Transform3D(seat.basis, seat.origin + seat.basis.y * (SEAT_LIFT + _lift + rise))
	place.origin -= place.basis * hips
	_model.transform = place
	_pose.lean = _lean + swing + rise * 1.2
	var to_model: Transform3D = place.affine_inverse() * horse.transform
	for side: int in 2:
		var mirror := Vector3(-1.0 if side == 0 else 1.0, 1.0, 1.0)
		_pose.feet[side] = to_model * horse.moved_point(HorseVisual.SEAT_BONE, STIRRUP * mirror)
		_pose.hands[side] = to_model * horse.moved_point(HAND_BONE, REIN_HAND * mirror)


func _skeleton() -> Skeleton3D:
	return _visual.get_node(PlayerVisual.SKELETON_PATH) as Skeleton3D


func _weight(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta) if delta > 0.0 else 1.0
