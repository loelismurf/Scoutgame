# Eine Arbeitsstelle für Quest-Ziele «interact»: Teigtisch, Ofen, Ast auf dem Weg, Abfall am Ufer …
# Benutzen meldet interaction_id an den Server; passt sie zum aktuellen Ziel einer Aufgabe (Job, gute Tat),
# geht die Aufgabe weiter. Aussehen: Kind-Nodes in der Szene (scenes/interactables/task_*.tscn).
#
# Den Hinweis «[E] …» gibt es nur, wenn hier gerade etwas zu tun ist. Was weggeräumt wird (clears_away), verschwindet
# danach und liegt erst wieder da, wenn es die Aufgabe wieder gibt (QuestData.cooldown_minutes).
# Reine Anzeige: Jedes Programm entscheidet nach dem Tagebuch der eigenen Figur, der Server prüft beim Benutzen selbst.
class_name TaskSpot
extends StaticBody3D

const CLEAR_SECONDS: float = 0.45

## Kennung für Quest-Ziele «interact» (muss zur Quest-Datei passen).
@export var interaction_id: String = ""
## Text im Hinweis, z. B. «Teig kneten».
@export var prompt_text: String = "Anpacken"
## Optional: Beschriftung über dem Objekt (leer = keine).
@export var label_text: String = ""
## true = nur zu sehen, solange eine eigene Aufgabe genau darauf wartet (z. B. das ausgerissene Ferkel, das immer
## an einem anderen Ort auftaucht).
@export var only_when_needed: bool = false
## true = nach dem Benutzen ist es weg, bis es die Aufgabe wieder gibt (Äste, Abfall, Laub).
@export var clears_away: bool = false

# Kennung → Ziele, die darauf warten: Array aus [Quest-ID, Nummer des Ziels]. Gilt für alle Arbeitsstellen gemeinsam.
static var _steps_by_id: Dictionary[String, Array] = {}

# Ist die Arbeit hier getan? (für den Vergleich: Hat sich gerade etwas geändert?)
var _is_done: bool = false
var _tween: Tween = null
var _wait_timer: SceneTreeTimer = null

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interaction_id = interaction_id
	_interactable.prompt_text = prompt_text
	_interactable.quest_only = true  # Passiert nichts, sagt der Server warum.
	var label := get_node_or_null("Label") as Label3D
	if label != null:
		label.text = label_text
		label.visible = not label_text.is_empty()
	Client.quests_changed.connect(_update.bind(true))
	Client.group_changed.connect(_update.bind(true))
	_update(false)


## Wartet eine eigene Aufgabe genau auf diese Arbeitsstelle?
func is_needed() -> bool:
	var state: PlayerState = Client.get_state()
	if state == null:
		return false
	for quest_id: String in state.quest_log.get_active_ids():
		var objective := state.quest_log.get_current_objective(quest_id) as InteractObjective
		if objective != null and objective.interaction_id == interaction_id:
			return true
	return false


## Nochmals prüfen, ob es hier etwas zu tun gibt (z. B. wenn das Lager rundherum jemand anderem gehört).
func refresh() -> void:
	_update(true)


## Hat man die Arbeit hier schon gemacht (und es gibt sie noch nicht wieder)?
func is_done() -> bool:
	return _is_done


# Überschreibbar: Aussehen nach einer Änderung. animate = gerade eben passiert (sonst beim Laden).
func _show_done(done: bool, animate: bool) -> void:
	if not clears_away:
		return
	if _tween != null:
		_tween.kill()
	if animate:
		visible = true
		_tween = create_tween()
		_tween.tween_property(self, "scale", Vector3.ONE * (0.01 if done else 1.0), CLEAR_SECONDS) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if done else Tween.EASE_OUT)
		_tween.tween_callback(func() -> void: visible = not done)
	else:
		visible = not done
		scale = Vector3.ONE * (0.01 if done else 1.0)
	($CollisionShape3D as CollisionShape3D).set_deferred("disabled", done)


func _update(animate: bool) -> void:
	var needed: bool = is_needed()
	# In einer Spielgruppe hilft das Anpacken auch anderen (Gruppenquests) – ob, weiss nur der Server.
	var in_group: bool = (Client.get_group().get("members", []) as Array).size() > 1
	if only_when_needed:
		visible = needed
		_interactable.enabled = needed
		process_mode = Node.PROCESS_MODE_INHERIT if needed else Node.PROCESS_MODE_DISABLED
		return
	var done: bool = _compute_done()
	if done != _is_done or not animate:
		_is_done = done
		_show_done(done, animate)
	# In einem fremden Lager gibt es für einen selbst nichts zu tun.
	_interactable.enabled = not CampSite.is_foreign(self) and (needed or (in_group and not (done and clears_away)))


func _compute_done() -> bool:
	var state: PlayerState = Client.get_state()
	if state == null:
		return false
	var wait: int = 0
	var done: bool = false
	for entry: Array in _steps_of(interaction_id):
		var quest_id: String = entry[0]
		if state.quest_log.is_active(quest_id):
			if state.quest_log.get_step(quest_id) <= int(entry[1]):
				return false  # hier gibt es (bald) etwas zu tun, auch wenn eine andere Aufgabe schon einmal herführte
			done = true
		elif state.quest_log.is_completed(quest_id):
			done = true
		else:
			wait = maxi(wait, state.quest_log.seconds_until_ready(quest_id))
	if wait > 0 and _wait_timer == null:
		_wait_timer = get_tree().create_timer(wait + 1.0)  # dann nochmals schauen: Es liegt wieder etwas da.
		_wait_timer.timeout.connect(func() -> void:
			_wait_timer = null
			_update(true))
	return done or wait > 0


static func _steps_of(id: String) -> Array:
	if _steps_by_id.is_empty():
		for quest: QuestData in GameData.get_all_quests():
			for index: int in quest.objectives.size():
				var objective := quest.objectives[index] as InteractObjective
				if objective != null:
					_steps_by_id.get_or_add(objective.interaction_id, []).append([quest.id, index])
	return _steps_by_id.get(id, [])
