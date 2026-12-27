# Kollision einer Zone: der Boden in Stücken und die Baumstämme.
#
# Der WorldStreamer legt sie leer an und füllt sie erst, wenn ein Spieler in die Nähe kommt (WorldStreamer.COLLISION_DISTANCE):
# Weit weg stösst niemand an einen Baum, und die Physik muss nichts davon wissen. Pro Bild kommt ein Stück dazu.
class_name ZoneCollision
extends Node3D

## So viele Baumstämme kommen zusammen in die Welt. Viele auf einmal halten die Physik spürbar auf.
const TRUNKS_PER_PART: int = 60

static var _trunk_shapes: Dictionary[float, CylinderShape3D] = {}

var _ground: StaticBody3D = null
var _faces: Array = []  # fehlende Bodenstücke (PackedVector3Array)
var _trunks: Array = []  # alle Stämme: Vector4 (x, y, z, Radius)
var _ids: PackedStringArray = []
var _spots: Dictionary[String, HarvestSpot] = {}
var _next_trunk: int = 0


## result: Ergebnis von ZoneBuilder.build. spots: die abbaubaren Objekte; sie bekommen ihre Stamm-Form, sobald es sie gibt.
static func create(result: Dictionary, spots: Array[HarvestSpot]) -> ZoneCollision:
	var collision := ZoneCollision.new()
	collision.name = "Collision"
	collision.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision._faces = result.collision.duplicate()
	collision._trunks = result.colliders
	collision._ids = result.collider_ids
	for spot: HarvestSpot in spots:
		collision._spots[spot.id] = spot
	return collision


func is_complete() -> bool:
	return _faces.is_empty() and _next_trunk >= _trunks.size()


## Das nächste Stück: zuerst der Boden, dann die Stämme.
func add_next() -> void:
	if not _faces.is_empty():
		_add_ground(_faces.pop_back())
	elif _next_trunk < _trunks.size():
		_add_trunks()


## Alles, was noch fehlt, sofort (wer hier steht, braucht Boden unter den Füssen).
func complete() -> void:
	while not is_complete():
		add_next()


func _add_ground(faces: PackedVector3Array) -> void:
	if faces.is_empty():
		return
	if _ground == null:
		_ground = StaticBody3D.new()
		_ground.name = "Ground"
		_ground.add_to_group(WorldStreamer.GROUND_GROUP)
		add_child(_ground)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var node := CollisionShape3D.new()
	node.shape = shape
	_ground.add_child(node)


func _add_trunks() -> void:
	var body := StaticBody3D.new()
	body.name = "Trunks%d" % (_next_trunk / TRUNKS_PER_PART)
	body.add_to_group(WorldStreamer.GROUND_GROUP)
	var end: int = mini(_next_trunk + TRUNKS_PER_PART, _trunks.size())
	for index: int in range(_next_trunk, end):
		var trunk: Vector4 = _trunks[index]
		var node := CollisionShape3D.new()
		node.shape = _trunk_shape(trunk.w)
		node.position = Vector3(trunk.x, trunk.y + ZoneBuilder.TRUNK_HEIGHT * 0.5, trunk.z)
		if _spots.has(_ids[index]):
			_spots[_ids[index]].set_shape(node)
		body.add_child(node)
	_next_trunk = end
	add_child(body)


static func _trunk_shape(radius: float) -> CylinderShape3D:
	var key: float = snappedf(radius, 0.05)
	if not _trunk_shapes.has(key):
		var shape := CylinderShape3D.new()
		shape.radius = key
		shape.height = ZoneBuilder.TRUNK_HEIGHT
		_trunk_shapes[key] = shape
	return _trunk_shapes[key]
