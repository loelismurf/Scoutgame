# Ein Zeichenstein in der Ruine Hohenfels: Stimmt die Reihenfolge, sinkt er etwas ein und sein Zeichen leuchtet.
# Was richtig ist, weiss nur der Server (SequenceObjective); der Stein zeigt den gemeldeten Stand.
class_name RiddleStone
extends TaskSpot

const SINK_DEPTH: float = 0.12
const DARK: Color = Color(0.16, 0.13, 0.1, 0.9)
const LIT: Color = Color(1.0, 0.82, 0.35, 1.0)

## Zeichen auf dem Stein (assets/icons/signs/).
@export var sign_picture: Texture2D

@onready var _model: Node3D = $Model
@onready var _sign: Sprite3D = $Model/Sign


func _ready() -> void:
	super()
	_sign.texture = sign_picture
	Client.quests_changed.connect(_show_progress)
	_show_progress()


func _show_progress() -> void:
	var is_set: bool = _is_set()
	_model.position.y = -SINK_DEPTH if is_set else 0.0
	_sign.modulate = LIT if is_set else DARK
	_sign.shaded = not is_set


func _is_set() -> bool:
	var state: PlayerState = Client.get_state()
	if state == null:
		return false
	for quest: QuestData in GameData.get_all_quests():
		for index: int in quest.objectives.size():
			var riddle := quest.objectives[index] as SequenceObjective
			if riddle == null or interaction_id not in riddle.interaction_ids:
				continue
			if StoryPresence.is_reached(state.quest_log, quest.id, index + 1):
				return true
			return state.quest_log.is_active(quest.id) and state.quest_log.get_step(quest.id) == index \
				and riddle.interaction_ids.find(interaction_id) < state.quest_log.get_progress(quest.id)
	return false
