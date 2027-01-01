# Spielerfigur: Gehen, Rennen, Springen, Schwimmen, Tauchen, Klettern und Sitzen relativ zur Kamera, plus Auslösen von Interaktionen.
#
# Zusammenspiel:
# - Alle Zahlenwerte kommen aus einer PlayerConfig-Ressource (data/balancing/player.tres).
# - Die Kamera (CameraRig, Kind-Node) bestimmt, wo «vorne» ist.
# - Der Swimmer (Hilfsobjekt) rechnet Auftrieb, Tempo im Wasser und den Atemvorrat.
# - Der Interactor (Kind-Node) findet Objekte in Reichweite; diese Datei drückt nur «den Knopf».
#
# Multiplayer: Die Bewegung bleibt Sache des eigenen Programms, der Server prüft nur Plausibilität
# (PlayerSync, MovementCheck). Inventar, Quests usw. laufen als Anfrage über den Client-Autoload.
class_name Player
extends CharacterBody3D

## Die Figur beginnt eine Tätigkeit. PlayerSync zeigt sie den Mitspielern.
signal performed(move: StringName, tool: ItemData, seconds: float)
## Die Lampe wurde ein- (Gegenstand) oder ausgeschaltet (null).
signal lamp_switched(lamp: ItemData)

## Werte für Bewegung, Sprung und Interaktion.
@export var config: PlayerConfig
## Gruppe der eigenen Figur (genau eine pro Programm).
const LOCAL_GROUP: StringName = &"local_player"
## So lange nach dem Absprung aus dem Wasser gilt die Luft (Sekunden), sonst zöge das Wasser die Figur gleich zurück.
const LEAP_SECONDS: float = 0.5
## Weiter als so viele Meter von der Leiter weg? Dann wurde die Figur versetzt – Klettern abbrechen.
const CLIMB_BREAK_DISTANCE: float = 1.0
## Klettern und Sitzen dauern beliebig lang: So viele Sekunden werden jeweils angesagt und rechtzeitig verlängert.
const HOLD_SECONDS: float = 1.0
const HOLD_RENEW_BEFORE: float = 0.3
## So nahe muss die Figur nach der Arbeit wieder an ihrem alten Platz sein, bis sie frei steht (Meter).
const WORK_PLACE_REACHED: float = 0.08

## Kennung beim Server. Solo und Host: immer 1 (Server.LOCAL_PLAYER_ID).
@export var player_id: int = 1

@onready var _visual: PlayerVisual = $Visual
@onready var _animator: FigureAnimator = $Visual/Animator
@onready var _camera_rig: CameraRig = $CameraRig
@onready var _interactor: Interactor = $Interactor
## Angeln (scripts/leisure/fishing.gd)
@onready var fishing: Fishing = $Fishing
## Arbeiten mit Beil und Säge
var work_game: WorkGame
## Nur in einer Runde (ChaseRound): Rennen braucht Puste. null = man kann ohne Pause rennen.
var stamina: Stamina = null
## Vor dem Start einer Runde bleibt die Figur stehen; umsehen kann man sich.
var waits_for_start: bool = false

# Schwerkraft aus den Projekteinstellungen (Physik → 3D), damit alle Körper gleich fallen.
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
# Hierhin wird die Figur nach einem Sturz über den Weltrand zurückgesetzt.
var _respawn_position: Vector3
# Restzeit, in der nach dem Verlassen einer Kante noch gesprungen werden darf.
var _coyote_timer: float = 0.0
# Restzeit, in der ein etwas zu früh gedrückter Sprung noch zählt.
var _jump_buffer_timer: float = 0.0
# Bei offenem Menü (Rucksack, Dialog …) reagiert die Figur nicht auf Bewegungstasten.
var _controls_enabled: bool = true
# Restliche Punkte beim Klettern (leer = die Figur klettert nicht) und wo sie zuletzt geklettert ist.
var _climb_points: Array[Vector3] = []
var _climb_position: Vector3
# Sitzt die Figur? Dann steht hier, wohin sie beim Aufstehen zurückgeht.
var _is_sitting: bool = false
var _stand_up_position: Vector3
var _seat: Transform3D
# Ein fester Arbeitsplatz (Melkschemel, neben dem Schaf): Die Figur rückt hin und geht nach der Arbeit von selbst zurück.
var _is_at_work: bool = false
# Zeit bis zum nächsten Schlag bei Arbeiten, die man mit gedrückter Taste wiederholt (Baum fällen …).
var _repeat_timer: float = 0.0
# Kleiderschrank, nach dem die Figur zuletzt angezogen wurde.
var _dressed_from: Array[String] = []
# Schwimmen und Tauchen; _leap_timer läuft, während die Figur aus dem Wasser springt.
var _swimmer: Swimmer
var _is_swimming: bool = false
var _leap_timer: float = 0.0
# «Benutzen» wurde im Spiel gedrückt und ist noch unten.
var _holding_interact: bool = false
# Lenkt das Pferd, solange die Figur reitet (null = zu Fuss).
var _riding: RidingControl = null
# Lenkt das Kanu, solange die Figur darin sitzt.
var _boating: BoatControl = null
@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _walking_shape: Shape3D = _collision.shape
@onready var _walking_shape_height: float = _collision.position.y
# Ausgeholter Schlag: was passiert, wenn er sitzt, und wohin die Figur dabei schaut. Weggehen bricht ihn ab.
var _strike: Callable = Callable()
var _work_place: Vector3


func _ready() -> void:
	assert(config != null, "Player: Im Inspektor ist keine PlayerConfig zugewiesen.")
	_respawn_position = global_position
	WorldPosition.follow(self)
	_swimmer = Swimmer.new(config)
	_swimmer.breath_ran_out.connect(func() -> void:
		Events.message_requested.emit(tr("Keine Luft mehr"), tr("Du steigst an die Oberfläche. Hol kurz Atem, dann kannst du weitertauchen.")))
	_interactor.set_radius(config.interaction_radius)
	add_to_group(LOCAL_GROUP)
	work_game = WorkGame.new()
	work_game.name = "WorkGame"
	add_child(work_game)
	_dress()
	Events.look_changed.connect(_dress)
	Client.progression_changed.connect(_dress_if_new)
	# Als Client entscheidet der entfernte Server – der lokale Server-Autoload bleibt leer.
	Network.ensure_started()
	if Network.is_server():
		Server.register_player(player_id, self)
	Client.request_finished.connect(_on_request_finished)
	Events.handwork_shown.connect(show_handwork)
	Client.quests_changed.connect(_carry_for_story)
	Client.inventory_changed.connect(_check_lamp)
	_carry_for_story()
	_animator.struck.connect(_on_struck)
	Events.menu_toggled.connect(func(is_open: bool) -> void: _controls_enabled = not is_open)
	Events.free_look_changed.connect(func(is_active: bool) -> void: _controls_enabled = not is_active)
	Events.cutscene_toggled.connect(func(is_running: bool) -> void: _controls_enabled = not is_running)


# Was eine laufende Aufgabe in die Hand gibt (QuestData.carried_item, z. B. die Sternenlaterne).
func _carry_for_story() -> void:
	var state: PlayerState = Client.get_state()
	var carried: ItemData = null
	for quest_id: String in state.quest_log.get_active_ids() if state != null else [] as Array[String]:
		var quest: QuestData = GameData.get_quest(quest_id)
		if quest.carried_item != null and state.quest_log.get_step(quest_id) >= quest.carried_from_step:
			carried = quest.carried_item
	_animator.carried = carried


## Taschenlampe ein- oder ausschalten. Leuchten kann nur, was im Rucksack ist.
func toggle_lamp() -> void:
	if _animator.lamp != null:
		_switch_lamp(null)
		return
	var state: PlayerState = Client.get_state()
	for slot: Dictionary in state.inventory.get_slots() if state != null else [] as Array[Dictionary]:
		var item: ItemData = GameData.get_item(slot.get("id", ""))
		if item != null and item.beam != null:
			_switch_lamp(item)
			return
	Events.system_message.emit(tr("Du hast keine Taschenlampe. Im Dorfladen kannst du eine kaufen."))


## Leuchtet die eigene Lampe?
func has_light() -> bool:
	return _animator.lamp != null


func _switch_lamp(lamp: ItemData) -> void:
	_animator.lamp = lamp
	HandLamp.switch(_visual, lamp, true)
	Sounds.play(&"ui_click")
	lamp_switched.emit(lamp)


# Verkauft oder in die Kiste gelegt: Dann leuchtet sie nicht mehr.
func _check_lamp() -> void:
	var state: PlayerState = Client.get_state()
	if _animator.lamp != null and (state == null or state.inventory.count(_animator.lamp.id) <= 0):
		_switch_lamp(null)


func _exit_tree() -> void:
	if Server.get_player_node(player_id) == self:
		Server.unregister_player(player_id)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and fishing.is_active():
		fishing.press()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and work_game.is_active():
		_holding_interact = work_game.phase == WorkGame.Phase.SAW  # weiter gedrückt: Nach dem Fällen geht es gleich am Stamm weiter
		work_game.press()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("switch_tool") and work_game.is_active():
		work_game.switch_tool()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and is_riding() and _controls_enabled and not is_building():
		Client.horse("dismount")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and is_boating() and _controls_enabled:
		Client.boat("leave")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("call_horse") and _controls_enabled and not is_building() and not is_riding() and not is_boating():
		_call_horse()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and _controls_enabled and not is_building():
		if Accessibility.toggle_holds and _holding_interact and _is_repeating_target():
			_holding_interact = false  # zweites Drücken hört auf
			Accessibility.release(&"interact")
		else:
			_holding_interact = true
			_use_target()
			if not _is_repeating_target():  # sprechen, öffnen: nichts, was weiterläuft
				_holding_interact = false
				Accessibility.release(&"interact")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_flashlight") and _controls_enabled:
		toggle_lamp()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dismantle") and _controls_enabled and not is_building():
		var building: Node3D = get_dismantle_target()
		if building != null:
			Client.dismantle(building)
			get_viewport().set_input_as_handled()


## Gebäude, das die Figur gerade anschaut und abbauen darf (oder null).
func get_dismantle_target() -> Node3D:
	if _interactor.current_target == null:
		return null
	var building: Node3D = BuildRules.find_building(_interactor.current_target)
	return building if not building is CampSite and Client.may_modify(building) else null


func _physics_process(delta: float) -> void:
	_repeat_interaction(delta)
	_update_jump_timers(delta)
	if is_riding():
		_camera_rig.is_low = false
		_riding.ride(delta, _controls_enabled, _jump_buffer_timer > 0.0, _gravity)
		_check_fall_reset()
		return
	if is_boating():
		_camera_rig.is_low = false
		_boating.paddle(delta, _controls_enabled)
		return
	if is_climbing():
		_climb(delta)
		return
	if _is_sitting:
		_sit(delta)
		return
	var depth: float = _water_depth()
	_swimmer.breathe(depth, delta)
	_leap_timer = maxf(_leap_timer - delta, 0.0)
	_is_swimming = _swimmer.can_float(depth) and _leap_timer <= 0.0
	_camera_rig.is_low = is_diving()
	if _is_swimming:
		_swim(depth, delta)
		return
	_swimmer.leave_water()
	_apply_gravity(delta)
	_try_jump()
	_move_horizontally(delta)
	_face_work(delta)
	move_and_slide()
	_check_fall_reset()


## Sitzt die Figur auf einem Pferd?
func is_riding() -> bool:
	return _riding != null


## Sitzt die Figur in einem Kanu?
func is_boating() -> bool:
	return _boating != null


## Benutzen aus- und wieder einschalten (Fotomodus: kein gelber Rand um das, was vor einem steht).
func set_interaction(is_on: bool) -> void:
	_interactor.set_active(is_on and not is_riding() and not is_boating())


## Die Kamera der Figur.
func get_camera_rig() -> CameraRig:
	return _camera_rig


## Lenkung des Kanus, z. B. für die Anzeige (null = an Land oder im Wasser).
func get_boat_control() -> BoatControl:
	return _boating


## Ein- oder aussteigen, so wie es der Server sagt (BoatWorld). entry leer = in keinem Kanu.
func set_boat(entry: Dictionary, canoe: Canoe) -> void:
	if is_boating() and (entry.is_empty() or _boating.canoe != canoe):
		_boating = null
		velocity = Vector3.ZERO
		_interactor.set_active(true)
		_camera_rig.follow_rider(null)
	if entry.is_empty() or canoe == null:
		return
	if not is_boating():
		stand_up()
		_climb_points.clear()
		stop_performing()
		_is_swimming = false
		_boating = BoatControl.new(self, canoe)
		_interactor.set_active(false)
		_camera_rig.follow_rider(_visual)
	_boating.show_entry(entry)


## Lenkung des Pferdes, z. B. für die Anzeige (null = zu Fuss).
func get_riding() -> RidingControl:
	return _riding


func get_visual() -> PlayerVisual:
	return _visual


## Auf- oder absteigen, so wie es der Server sagt (HorseWorld). entry aus Client.get_horse_world(), leer = zu Fuss.
func set_horse(entry: Dictionary) -> void:
	if is_riding() and _riding.record.id == entry.get("id", ""):
		_riding.figure.refresh(entry)
		return
	if is_riding():
		_get_off()
	var record: HorseRecord = Client.get_horse(entry["id"]) if not entry.is_empty() else null
	if record == null:
		return
	stand_up()
	_climb_points.clear()
	stop_performing()
	_riding = RidingControl.new(self, RiderFigure.mount(_visual, entry), record)
	var body := CapsuleShape3D.new()
	body.radius = GameData.riding.body_radius
	body.height = GameData.riding.body_height
	_collision.shape = body
	_collision.position.y = body.height * 0.5
	_interactor.set_active(false)
	_camera_rig.follow_rider(_visual)


## Pflege, Zubehör oder Vertrauen des Pferdes haben sich geändert.
func refresh_horse() -> void:
	if is_riding():
		var record: HorseRecord = Client.get_horse(_riding.record.id)
		if record != null:
			_riding.record = record


func _get_off() -> void:
	_riding.figure.leave()
	_riding = null
	_collision.shape = _walking_shape
	_collision.position.y = _walking_shape_height
	_interactor.set_active(true)
	_camera_rig.follow_rider(null)
	velocity = Vector3.ZERO
	# Abgestiegen wird links, wie auf dem Reitplatz; ist dort eine Wand, eben rechts.
	for side: float in [-1.0, 1.0]:
		var step: Vector3 = _visual.global_basis.x * side * GameData.riding.dismount_step
		if not test_move(global_transform, step):
			global_position += step
			return


# Steht das eigene Pferd schon da, öffnet sich seine Pflege. Sonst ein Pfiff: Es kommt an einen freien Platz neben der Figur.
func _call_horse() -> void:
	var horses := get_tree().get_first_node_in_group(HorseWorld.GROUP) as HorseWorld
	var near: String = horses.own_horse_near(global_position) if horses != null else ""
	if not near.is_empty():
		Events.horse_care_requested.emit(near)
		return
	var world: GameWorld = GameWorld.of(self)
	if world == null or Client.get_horses()["mine"].is_empty():
		Events.system_message.emit(tr("Du hast kein Pferd. Im Stall kannst du eines kaufen oder mieten."))
		return
	var place: Vector3 = global_position + _visual.global_basis.x * GameData.riding.call_distance
	Client.horse("call", [WorldPosition.of(world.ground_position(place)).pack()])


# Im Wasser gibt es keine Schwerkraft: Auftrieb und Tasten bestimmen, ob die Figur steigt oder sinkt.
func _swim(depth: float, delta: float) -> void:
	var wants_down: bool = _controls_enabled and Accessibility.is_held(&"dive")
	var wants_up: bool = _controls_enabled and Input.is_action_pressed("jump")
	var rise: float = _swimmer.vertical_speed(depth, wants_down, wants_up)
	velocity.y = move_toward(velocity.y, rise, config.water_acceleration * 2.0 * delta)
	_move_horizontally(delta)
	move_and_slide()
	if is_on_wall() and _jump_buffer_timer > 0.0 and not _swimmer.is_diving:
		velocity.y = config.water_jump_velocity  # auf den Steg oder ins Boot
		_leap_timer = LEAP_SECONDS
		_jump_buffer_timer = 0.0


func _water_depth() -> float:
	var world: GameWorld = GameWorld.of(self)
	return world.water_depth_at(global_position) if world != null else -INF


## Schwimmt oder taucht die Figur?
func is_swimming() -> bool:
	return _is_swimming


func is_diving() -> bool:
	return _is_swimming and _swimmer.is_diving


## Atemvorrat und Tauchzustand (für die Anzeige).
func get_swimmer() -> Swimmer:
	return _swimmer


## Klettert die Punkte der Reihe nach ab (Leiter, siehe scripts/building/ladder.gd). Springen = loslassen.
func climb_along(points: Array[Vector3]) -> void:
	if is_climbing() or points.is_empty():
		return
	_climb_points = points.duplicate()
	_climb_position = global_position
	velocity = Vector3.ZERO


func is_climbing() -> bool:
	return not _climb_points.is_empty()


## Setzt sich hin (Bank, Baumstamm). «seat»: Ort am Boden, −Z = Blickrichtung. Gehen oder Springen = aufstehen.
func sit_on(seat: Transform3D) -> void:
	if _is_sitting or is_climbing():
		return
	_is_sitting = true
	_is_at_work = false
	_stand_up_position = global_position
	_seat = seat
	velocity = Vector3.ZERO


# An einen Arbeitsplatz rücken; er gilt, bis die Bewegung vorbei ist. Wer schon dort ist, bleibt.
func _work_at(place: Transform3D) -> void:
	sit_on(place)
	_is_at_work = true
	_seat = place


func is_sitting() -> bool:
	return _is_sitting


# Im Sitzen gibt es keine Kollision, sonst würde die Bank die Figur wegschieben.
func _sit(delta: float) -> void:
	if wants_to_walk():
		stand_up()
		return
	var is_done: bool = _is_at_work and not _animator.is_performing()
	var target: Vector3 = _stand_up_position if is_done else _seat.origin
	global_position = global_position.lerp(target, 1.0 - exp(-config.turn_speed * delta))
	_turn_towards(-_seat.basis.z, delta)
	if is_done:
		_strike = Callable()
		if global_position.distance_to(target) < WORK_PLACE_REACHED:
			stand_up()
	elif not _is_at_work and not _animator.is_performing(FigureMoves.PLAY_GUITAR):
		keep_performing(FigureMoves.SIT_BENCH)


func stand_up() -> void:
	if not _is_sitting:
		return
	_is_sitting = false
	_is_at_work = false
	_strike = Callable()
	_jump_buffer_timer = 0.0
	global_position = _stand_up_position
	_animator.stop_action()


## Tätigkeit oder Geste zeigen, auch den Mitspielern (Namen in FigureMoves).
func perform(move: StringName, tool: ItemData = null, seconds: float = 0.0) -> void:
	show_move(move, tool, seconds)
	performed.emit(move, tool, seconds)


## Wie perform, aber nur hier (z. B. Emotes: Die Chat-Nachricht erreicht die anderen ohnehin).
func show_move(move: StringName, tool: ItemData = null, seconds: float = 0.0) -> void:
	if not is_riding() and not is_boating() and (not _is_sitting or _is_at_work or move in FigureMoves.SITTING):
		_animator.perform(move, tool, seconds)


## Ein Schlag oder Griff bei der Arbeit: mit dem passenden Werkzeug aus dem Rucksack, sonst mit dem, das bereitliegt
## (HarvestStep.hand_tool), sonst von Hand. Mit Beil und Säge beginnt das Treffspiel (WorkGame). place: Dorthin schaut die Figur.
## on_strike(quality, tool_id): Das passiert, wenn der Schlag sitzt. is_open(): Gibt es diese Arbeit noch?
## stand: fester Arbeitsplatz, an den die Figur dafür rückt (−Z = Blickrichtung, z. B. der Melkschemel); null = wo sie steht.
func work_on(step: HarvestStep, place: Vector3, on_strike: Callable, is_open: Callable, stand: Node3D = null) -> void:
	var state: PlayerState = Client.get_state()
	var tool: ItemData = step.pick_tool(state.inventory, work_game.favourite()) if state != null else null
	var tool_id: String = tool.id if tool != null else ""
	if step.needs_tool and tool == null:
		on_strike.call(0.0, "")  # der Server sagt, was fehlt
		return
	if tool != null and tool.work_game != "none":
		if not work_game.is_active():
			work_game.start(step, tool, place, on_strike, is_open)
		return
	var by_hand: bool = tool == null or tool.work_move.is_empty()
	# Etwas länger als bis zum nächsten Schlag: Mit gedrückter Taste geht die Bewegung ohne Pause weiter.
	var seconds: float = GameData.rules.hit_interval_seconds + HOLD_RENEW_BEFORE if step.is_hard_work() else 0.0
	var move: StringName = step.hand_move
	if not by_hand:
		move = tool.standing_move if step.is_standing and not tool.standing_move.is_empty() else tool.work_move
	if stand != null and not _animator.is_swimming():
		_work_at(stand.global_transform)
	perform(move, step.hand_tool if tool == null else tool, seconds)
	_work_place = place
	# Wer im Vorbeilaufen etwas pflückt, hat es sofort: Weitergehen bräche die Bewegung sonst vor dem Griff ab.
	var waits: bool = step.is_hard_work() or (step.hand_tool != null and not _animator.is_moving())
	if waits and _animator.is_performing(move) and FigureMoves.IMPACTS.has(move):
		_strike = func() -> void: on_strike.call(1.0, tool_id)
	else:
		on_strike.call(1.0, tool_id)


## Ein einzelner Schlag (WorkGame): on_hit passiert, wenn er sitzt.
func strike(move: StringName, tool: ItemData, place: Vector3, on_hit: Callable) -> void:
	perform(move, tool)
	_work_place = place
	_strike = on_hit


## Läuft ein Schlag noch? Beim Weggehen hört er auf.
func is_striking() -> bool:
	return _animator.is_performing() and _animator.action_time_left() > 0.0 and not _animator.is_performing(FigureMoves.AXE_READY)


## Tempo der laufenden Tätigkeit (1 = wie im Modell).
func set_work_speed(speed: float) -> void:
	_animator.action_speed = speed


## Stelle in der laufenden Tätigkeit (0–1), 0 solange sie noch nicht begonnen hat.
func work_share(move: StringName) -> float:
	return _animator.action_share() if _animator.is_performing(move) else 0.0


func _on_struck(_move: StringName) -> void:
	if _strike.is_valid():
		var strike: Callable = _strike
		_strike = Callable()
		strike.call()


# Während der Arbeit dreht sich die Figur zu dem, woran sie arbeitet.
func _face_work(delta: float) -> void:
	if not _animator.is_performing():
		_strike = Callable()
	elif _strike.is_valid():
		var towards: Vector3 = _work_place - global_position
		towards.y = 0.0
		if towards.length() > 0.2:
			_turn_towards(towards.normalized(), delta)


# Neues Kleidungsstück, neue Etappe oder Spielstand geladen? Der Fortschritt ändert sich oft, Kleiderschrank und Ärmelabzeichen
# fast nie, und _dress liest das Profil von der Festplatte.
func _dress_if_new() -> void:
	var state: PlayerState = Client.get_state()
	if state == null or state.wardrobe.keeps_next_look or state.wardrobe.owned != _dressed_from \
			or state.get_step_badge(_visual.look.uniform) != _visual.look.step_badge:
		_dress()


# Zieht der Figur an, was im Profil steht und ihr gehört.
func _dress() -> void:
	var look: CharacterLook = Client.wearable_look()
	if _visual.look == null or _visual.look.to_dict() != look.to_dict():
		_visual.look = look
	if Client.get_state() != null:
		_dressed_from = Client.get_state().wardrobe.owned.duplicate()
		if not TestWorld.is_active:  # das Profil gehört zum echten Spielstand
			ClientProfile.remember_garments(_dressed_from)


## Schulterblick beim Angeln ein- und ausschalten.
func look_past_figure(is_active: bool) -> void:
	_camera_rig.look_past_figure(is_active)


## Eine Tätigkeit ohne Ende: jedes Bild aufrufen, solange sie dauert.
func keep_performing(move: StringName, tool: ItemData = null) -> void:
	if not _animator.is_performing(move) or _animator.action_time_left() < HOLD_RENEW_BEFORE:
		perform(move, tool, HOLD_SECONDS)


func stop_performing() -> void:
	_animator.stop_action()


## Dreht die Figur sofort zu diesem Ort.
func face(place: Vector3) -> void:
	var towards: Vector3 = place - global_position
	_visual.rotation.y = atan2(-towards.x, -towards.z)


## Drückt die Person eine Laufrichtung oder Springen?
func wants_to_walk() -> bool:
	return _controls_enabled and (_jump_buffer_timer > 0.0 \
		or Input.get_vector("move_left", "move_right", "move_forward", "move_back") != Vector2.ZERO)


func held_item(hand: StringName) -> HandItem:
	return HandItem.held_in(_animator.model, hand)


## Den Fang auf die linke Hand legen, bis die Bewegung vorbei ist.
func show_catch(item: ItemData) -> void:
	HandItem.also_give(_animator.model, item, HandItem.LEFT)


## Zeigen, wie man hier arbeitet (data/handwork/), auch den Mitspielern. Gibt es dafür nichts Besonderes, passiert nichts.
func show_handwork(place: String) -> void:
	var work: Handwork = GameData.get_handwork(place)
	if work != null:
		perform(work.move, work.tool, work.seconds)


func _on_request_finished(action: StringName, ok: bool, target: Variant) -> void:
	if action == &"craft" and ok:
		var recipe: RecipeData = GameData.get_recipe(str(target))
		if recipe != null:
			show_handwork("craft:" + recipe.station_id)
	if action == &"build" and ok:
		var state: PlayerState = Client.get_state()
		var has_tool: bool = config.build_tool != null and state != null and state.inventory.count(config.build_tool.id) > 0
		perform(FigureMoves.HAMMER, config.build_tool if has_tool else null, config.build_seconds)


# Beim Klettern bewegt sich die Figur ohne Schwerkraft und ohne Kollision genau auf der Leiter.
func _climb(delta: float) -> void:
	var let_go: bool = _jump_buffer_timer > 0.0
	if let_go or global_position.distance_to(_climb_position) > CLIMB_BREAK_DISTANCE:
		_climb_points.clear()
		_jump_buffer_timer = 0.0
		_animator.stop_action()
		return
	keep_performing(FigureMoves.CLIMB)
	var target: Vector3 = _climb_points[0]
	var to_target: Vector3 = target - global_position
	to_target.y = 0.0
	if to_target.length_squared() > 0.0001:
		_turn_towards(to_target.normalized(), delta)
	global_position = global_position.move_toward(target, config.climb_speed * delta)
	_climb_position = global_position
	if global_position.is_equal_approx(target):
		_climb_points.remove_at(0)
		if _climb_points.is_empty():
			_animator.stop_action()


# Benutzt das aktuelle Ziel. Arbeiten mit Schlägen haben eine kurze Pause – schneller drücken hilft nicht.
func _use_target() -> void:
	var target: Interactable = _interactor.current_target
	if target == null:
		return
	if target.repeat_seconds > 0.0:
		if _repeat_timer > 0.0:
			return
		_repeat_timer = target.repeat_seconds
	var work: Handwork = GameData.get_handwork(target.interaction_id)
	if work == null:
		if not target.user_move.is_empty():
			perform(target.user_move)
	else:
		perform(work.move, work.tool, work.seconds)
		if work.tool != null and _animator.is_performing(work.move) and not _animator.is_moving():
			_work_place = target.global_position
			_strike = target.interact.bind(self)  # erst wenn das Werkzeug trifft
			return
	_interactor.try_interact()


# Ist das Ziel eine Arbeit, die man mit gehaltener Taste fortsetzt?
func _is_repeating_target() -> bool:
	return _interactor.current_target != null and _interactor.current_target.repeat_seconds > 0.0


func _repeat_interaction(delta: float) -> void:
	_repeat_timer = maxf(_repeat_timer - delta, 0.0)
	_holding_interact = _holding_interact and Accessibility.is_held(&"interact")
	if Accessibility.toggle_holds and _interactor.current_target == null and not fishing.is_active():
		Accessibility.release(&"interact")  # fertig oder weggegangen: Die nächste Arbeit beginnt neu
	if _holding_interact and _controls_enabled and not is_building() and not work_game.is_active() and _repeat_timer <= 0.0 \
			and _interactor.current_target != null and _interactor.current_target.repeat_seconds > 0.0:
		_use_target()


## Ist gerade die Bauvorschau aktiv? (Dann ist «Benutzen» gesperrt.)
func is_building() -> bool:
	var placer := get_node_or_null("BuildPlacer") as BuildPlacer
	var home_placer := get_node_or_null("HomePlacer") as HomePlacer
	return (placer != null and placer.is_active()) or (home_placer != null and home_placer.is_active())


## Drehung der Figur um die Hochachse (für den Spielstand).
func get_yaw() -> float:
	return _visual.rotation.y


# Die Szene rückt nach (WorldPosition.follow).
func shift_by(by: Vector3) -> void:
	_respawn_position += by
	_climb_position += by
	_stand_up_position += by
	_work_place += by
	_seat.origin += by
	for index: int in _climb_points.size():
		_climb_points[index] += by


## Figur an eine Stelle der Szene setzen. Die Kamera springt mit.
func restore_transform(position: Vector3, yaw: float) -> void:
	global_position = position
	velocity = Vector3.ZERO
	_climb_points.clear()
	_is_sitting = false
	_visual.rotation.y = yaw
	reset_physics_interpolation()
	_camera_rig.snap_to_target(yaw)


## Figur an eine Stelle der Welt setzen, auch ans andere Ende: Die Szene rückt zuerst dorthin.
func restore_at(place: WorldPosition, yaw: float) -> void:
	var world: GameWorld = GameWorld.of(self)
	if world != null:
		world.bring_near(place)
	restore_transform(place.scene(), yaw)


## Blickrichtung der Figur (waagrecht). Godot-Konvention: «vorne» ist -Z.
func get_facing_direction() -> Vector3:
	return -_visual.global_basis.z


func _update_jump_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = config.coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump") and _controls_enabled:
		_jump_buffer_timer = config.jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta


func _try_jump() -> void:
	# Gesprungen wird, wenn «Springen» kürzlich gedrückt wurde UND die Figur (fast) am Boden ist.
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = config.jump_velocity
		_report_rain_jump()
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0


func _move_horizontally(delta: float) -> void:
	# Eingabe als 2D-Vektor: x = links/rechts, y = vor/zurück. Gamepad-Sticks liefern Zwischenwerte.
	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if not _controls_enabled or waits_for_start:
		input_vector = Vector2.ZERO
	var direction: Vector3 = _camera_rig.get_move_direction(input_vector)

	var sprinting: bool = Accessibility.is_held(&"sprint") and _controls_enabled
	if stamina != null and not _is_swimming:
		sprinting = stamina.sprint(sprinting and input_vector != Vector2.ZERO, delta)
	if input_vector == Vector2.ZERO:
		Accessibility.release(&"sprint")
	if not _is_swimming:
		Accessibility.release(&"dive")
	var speed: float = config.sprint_speed if sprinting else config.walk_speed
	if _is_swimming:
		speed = _swimmer.horizontal_speed(sprinting)
	else:
		speed *= _swimmer.wading_factor(_water_depth())
		speed *= uphill_factor(direction)
	speed *= _energy_speed_factor()
	var target_velocity: Vector3 = direction * speed

	var acceleration: float = config.air_acceleration
	if _is_swimming:
		acceleration = config.water_acceleration
	elif is_on_floor():
		acceleration = config.ground_acceleration if direction != Vector3.ZERO else config.ground_deceleration

	# Nur die waagrechte Geschwindigkeit anpassen; die senkrechte gehört Schwerkraft und Sprung.
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(target_velocity, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if direction.length_squared() > 0.0001:
		_turn_towards(direction, delta)


## Bergauf geht es langsamer: 1 = flach oder bergab, am steilsten Hang PlayerConfig.uphill_speed_factor.
func uphill_factor(direction: Vector3) -> float:
	if not is_on_floor() or direction.length_squared() < 0.0001:
		return 1.0
	var normal: Vector3 = get_floor_normal()
	var rise: float = rad_to_deg(atan(-direction.normalized().dot(Vector3(normal.x, 0.0, normal.z)) / maxf(normal.y, 0.01)))
	return lerpf(1.0, config.uphill_speed_factor, smoothstep(config.uphill_from_degrees, config.uphill_full_degrees, rise))


func _turn_towards(direction: Vector3, delta: float) -> void:
	# Winkel, bei dem die -Z-Achse der Figur in Laufrichtung zeigt.
	var target_yaw: float = atan2(-direction.x, -direction.z)
	# 1 - exp(...) macht die Drehung unabhängig von der Bildrate gleich weich.
	var weight: float = 1.0 - exp(-config.turn_speed * delta)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, weight)


func _check_fall_reset() -> void:
	var world: GameWorld = get_tree().get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var ground: float = world.ground_position(global_position).y if world != null else 0.0  # Täler liegen auch unter 0 m
	if global_position.y < ground + config.fall_reset_height:
		global_position = _respawn_position
		velocity = Vector3.ZERO
		# Sonst würde die Physik-Interpolation die Figur sichtbar durch die Welt «fliegen» lassen.
		reset_physics_interpolation()


# Bei wenig Energie geht und rennt man etwas langsamer (data/needs/energy.tres, low_speed_factor).
func _energy_speed_factor() -> float:
	var state: PlayerState = Client.get_state()
	return state.needs.speed_factor() if state != null else 1.0


# Springen im Regen zählt für ein geheimes Abzeichen. Gemeldet wird nur bei Regen (spart Anfragen).
func _report_rain_jump() -> void:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP) as WorldClock
	if clock != null and clock.weather() != null and clock.weather().rain > 0.0:
		Client.rain_jump()
