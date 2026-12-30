# Der Pferdestall eines Dorfes (scenes/horses/horse_stable.tscn): hier kauft, mietet und pflegt man Pferde.
#
# Auf der Weide grasen Pferde aus dem Angebot dieses Stalls (HorseStock). In den Boxen stehen die eigenen Pferde, die gerade
# zu Hause sind – in jedem Stall, denn man kann sie überall abholen; freie Boxen füllen Mietpferde. Reine Darstellung:
# Was erlaubt ist, entscheidet der Server (HorseService). Der Stallmeister öffnet die Stall-Oberfläche.
class_name HorseStable
extends Node3D

const GROUP: StringName = &"horse_stables"
## Stehplätze auf der Weide (x, z) und Drehung in Grad.
const PASTURE: Array[Vector3] = [Vector3(-5.2, 3.8, 160.0), Vector3(-2.7, 4.6, 20.0), Vector3(-0.6, 2.9, -75.0)]
## Mitte der vier Boxen (x) und wie weit das Pferd hinter der halben Tür steht (z).
const BOXES: Array[float] = [3.6, 1.2, -1.2, -3.6]
const BOX_DEPTH: float = -3.45
const EAT_CHANCE: float = 0.65
const SNORT_CHANCE: float = 0.12

## Eindeutig pro Dorf, z. B. «lindwil» oder «dorf_3_-2». Bestimmt das Angebot.
@export var stable_id: String = ""
## Name des Dorfes für die Tafel.
@export var village: String = ""

var _pasture: Array[HorseVisual] = []
var _boxes: Array[HorseVisual] = []
var _shown: Array[Dictionary] = []
var _time_left: float = 2.0


func _ready() -> void:
	add_to_group(GROUP)
	_add_sign()
	_open_talk()
	if LaunchMode.is_pure_server:
		set_process(false)
		return
	var horses: Array[Dictionary] = HorseStock.visible_horses(stable_id)
	for index: int in mini(horses.size(), PASTURE.size()):
		var spot: Vector3 = PASTURE[index]
		var horse: HorseVisual = HorseVisual.create({"breed": horses[index]["breed"], "tack": {}})
		horse.position = Vector3(spot.x, 0.0, spot.y)
		horse.rotation.y = deg_to_rad(spot.z)
		horse.add_child(WaitingHorse.make_body(horse.breed.size))
		add_child(horse)
		_pasture.append(horse)
	Client.horses_changed.connect(_fill_boxes)
	_fill_boxes()


func _add_sign() -> void:
	var board := PlaceNameSign.new()
	board.text = tr("Reitstall %s") % village
	board.position = Vector3(5.2, 0.0, 5.2)
	add_child(board)


# Ansprechen öffnet gleich die Stall-Oberfläche statt eines Gesprächs.
func _open_talk() -> void:
	var keeper: Npc = $Stallmeister
	var talk: Interactable = keeper.get_node(^"Interactable")
	for connection: Dictionary in talk.interacted.get_connections():
		talk.interacted.disconnect(connection["callable"])
	talk.interacted.connect(func(_user: Node3D) -> void: Events.stable_requested.emit(self))


# Eigene Pferde zuerst, dann Mietpferde. Neu gebaut wird nur, wenn sich wirklich etwas verändert hat.
func _fill_boxes() -> void:
	var looks: Array[Dictionary] = []
	for horse: Dictionary in Client.get_horses()["mine"]:
		if not horse["out"]:
			looks.append(HorseRecord.from_dict(horse).look())
	for offer: Dictionary in HorseStock.offers(stable_id, HorseStock.RENT):
		looks.append({"breed": offer["breed"], "tack": {}, "clean": 1.0})
	looks.resize(mini(looks.size(), BOXES.size()))
	if looks == _shown:
		return
	_shown = looks
	for index: int in BOXES.size():
		if index >= looks.size():
			if index < _boxes.size():
				_boxes[index].hide()
			continue
		if index >= _boxes.size():
			_boxes.append(HorseVisual.create(looks[index]))
			_boxes[index].position = Vector3(BOXES[index], 0.05, BOX_DEPTH)
			_boxes[index].rotation.y = PI  # das Modell schaut nach −Z, die Tür liegt bei +Z
			add_child(_boxes[index])
		_boxes[index].show_horse(looks[index])
		_boxes[index].show()


# Ab und zu senkt ein Pferd den Kopf zum Grasen oder schnaubt.
func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left > 0.0 or _pasture.is_empty():
		return
	_time_left = randf_range(1.5, 4.0)
	var horse: HorseVisual = _pasture.pick_random()
	horse.play(HorseVisual.EAT if randf() < EAT_CHANCE else HorseVisual.IDLE)
	if randf() < SNORT_CHANCE:
		Sounds.play_at(&"horse_snort", horse.global_position + Vector3.UP * 1.5)
