# Absperrungen an den Strassen, die aus dem Tannental führen. Zu sehen nur, solange die eigene Ausbildung läuft
# (TutorialConfig). Aufhalten tut nicht die Absperrung, sondern GameWorld._keep_inside.
class_name TutorialBorder
extends Node3D

const CONFIG: TutorialConfig = preload("res://data/balancing/tutorial.tres")
const BARRIER: PackedScene = preload("res://assets/models/props/sawhorse.glb")

var _pause: float = 0.0


func setup(world: GameWorld) -> void:
	for gate: Vector2 in CONFIG.gates:
		var place := Node3D.new()
		add_child(place)
		place.global_position = world.ground_position(Vector3(gate.x, 0, gate.y))
		var inward := Vector2(-signf(gate.x), 0) if absf(gate.x) > absf(gate.y) else Vector2(0, -signf(gate.y))
		place.rotation.y = atan2(inward.x, inward.y)
		var board := PlaceNameSign.new()
		board.text = tr(CONFIG.sign_text)
		place.add_child(board)
		for side: float in [-2.6, 2.6]:
			var barrier: Node3D = BARRIER.instantiate()
			barrier.position = Vector3(side, 0, 0.3)
			place.add_child(barrier)
	Client.quests_changed.connect(refresh)
	refresh()


func refresh() -> void:
	var state: PlayerState = Client.get_state()
	visible = state != null and CONFIG.holds(state.quest_log)


## Die eigene Figur ist an der Grenze: freundlich sagen, warum es nicht weitergeht.
func remind() -> void:
	if _pause <= 0.0:
		_pause = CONFIG.message_pause
		Events.system_message.emit(InputNames.fill(tr(CONFIG.message)))


func _process(delta: float) -> void:
	_pause -= delta
