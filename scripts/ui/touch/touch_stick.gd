# Der Stick unter dem linken Daumen: Godots VirtualJoystick, dazu das Rennen. Zieht man den Daumen über den Ring hinaus,
# hält der Stick zusätzlich «sprint» gedrückt.
class_name TouchStick
extends VirtualJoystick

const WALK_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]
const NO_FINGER: int = -1

var config: TouchConfig
## Auf dem Pferd wechselt «sprint» die Gangart. Dort rennt der Stick darum nicht.
var can_run: bool = true

var _finger: int = NO_FINGER
var _start: Vector2 = Vector2.ZERO
var _is_running: bool = false


func _ready() -> void:
	joystick_mode = JOYSTICK_DYNAMIC
	deadzone_ratio = config.stick_deadzone
	action_left = &"move_left"
	action_right = &"move_right"
	action_up = &"move_forward"
	action_down = &"move_back"


## Grösse und Feld, in dem der Stick erscheint: unten links, mit vertauschten Seiten unten rechts.
func arrange(area: Rect2, screen: Vector2) -> void:
	var is_right: bool = InputMode.settings.is_swapped
	joystick_size = TouchControls.scaled(config.stick_size)
	tip_size = TouchControls.scaled(config.stick_tip_size)
	size = screen * config.stick_area
	position = Vector2(area.end.x - size.x if is_right else area.position.x, screen.y - size.y)
	# Ruheplatz in der Mitte des Felds, etwas näher am Rand und tiefer: dort liegt der Daumen.
	initial_offset_ratio = Vector2(0.55 if is_right else 0.45, 0.62)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _finger == NO_FINGER:
			_finger = touch.index
			_start = touch.position
		elif not touch.pressed and touch.index == _finger:
			_finger = NO_FINGER
			_set_running(false)
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _finger:
		var reach: float = (event as InputEventScreenDrag).position.distance_to(_start) / (joystick_size / 2.0)
		_set_running(can_run and reach > (config.run_until if _is_running else config.run_from))


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_let_go()


# Der Stick verschwindet, während der Daumen darauf liegt (ein Fenster geht auf): Die Figur darf nicht allein weitergehen.
func _let_go() -> void:
	if _finger == NO_FINGER:
		return
	_finger = NO_FINGER
	_set_running(false)
	for action: StringName in WALK_ACTIONS:
		Input.action_release(action)


func _set_running(is_running_now: bool) -> void:
	if _is_running == is_running_now:
		return
	_is_running = is_running_now
	TouchButton.send(&"sprint", is_running_now)
	if not is_running_now:
		Accessibility.release(&"sprint")  # mit «Haltetasten umschalten» bliebe das Rennen sonst an
