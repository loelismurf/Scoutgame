# Touch-Steuerung: Stick links, Knöpfe rechts, dahinter die Wischfläche für die Kamera. Hängt in scenes/main/main.tscn.
#
# Sichtbar nur, wenn mit den Fingern gespielt wird (InputMode) und kein Fenster und keine Einleitung läuft. Die Ebene liegt
# unter dem HUD, damit Fenster und Minikarte zuerst reagieren. Der Stick und die Knöpfe drücken gewöhnliche Aktionen der
# Eingabebelegung – kein Spielsystem muss etwas von Touch wissen.
#
# Es sind nur Knöpfe da, die gerade etwas bewirken: _wanted_buttons() sagt je Situation (zu Fuss, im Wasser, auf dem Pferd …),
# welche Aktion einen Knopf bekommt und was darauf steht.
#
# Grössen und Tempo: data/balancing/touch.tres. Plan und nächste Schritte: documentation/gameplay/touch-steuerung.md
class_name TouchControls
extends CanvasLayer

const CONFIG: TouchConfig = preload("res://data/balancing/touch.tres")
const THEME: Theme = preload("res://assets/ui/game_theme.tres")
## Unter dem HUD (Ebene 1).
const LAYER: int = 0
## Das aufgeklappte Menü liegt darüber.
const POPUP_LAYER: int = 2
## So oft wird geprüft, ob es Lampe, Pferd und Gebäude zum Abbauen gibt. Das muss nicht bei jedem Bild sein.
const CHECK_SECONDS: float = 0.2
## Die Zusatzknöpfe und ihre Plätze um «Springen» herum: 0 = darüber, 1 = links daneben, 2 = schräg links darüber.
## Zwei Knöpfe dürfen denselben Platz haben, wenn sie nie gleichzeitig vorkommen.
const EXTRA_PLACES: Dictionary[StringName, int] = {
	&"call_horse": 0, &"sprint": 0, &"switch_tool": 0, &"dismantle": 1, &"dive": 1, &"toggle_flashlight": 2,
}

@export var player: Player
## Sagt, ob es gerade etwas zu benutzen gibt.
@export var interactor: Interactor

var _root: Control
var _stick: TouchStick
var _interact: TouchButton
var _jump: TouchButton
var _menu: TouchButton
var _extras: Dictionary[StringName, TouchButton] = {}
var _popup: TouchMenu
var _is_menu_open: bool = false
var _is_cutscene: bool = false
var _is_map_open: bool = false
var _has_lamp: bool = false
var _has_horse: bool = false
var _can_dismantle: bool = false
var _check_timer: float = 0.0


func _ready() -> void:
	layer = LAYER
	_root = Control.new()
	_root.name = "Root"
	_root.theme = THEME
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var look := LookArea.new()
	look.name = "LookArea"
	look.config = CONFIG
	look.camera_rig = player.get_camera_rig()
	_root.add_child(look)
	_stick = TouchStick.new()
	_stick.name = "Stick"
	_stick.config = CONFIG
	_root.add_child(_stick)
	_interact = _add_button(&"interact", tr("Benutzen"), CONFIG.interact_size)
	_jump = _add_button(&"jump", tr("Springen"), CONFIG.jump_size)
	for action: StringName in EXTRA_PLACES:
		_extras[action] = _add_button(action, "", CONFIG.extra_size)
	_menu = _add_button(&"", tr("Menü"), CONFIG.menu_size)
	_menu.name = "Menu"
	_menu.pressed.connect(_open_menu)
	_popup = TouchMenu.new()
	_popup.name = "Popup"
	_popup.config = CONFIG
	_popup.theme = THEME
	var above := CanvasLayer.new()
	above.name = "Above"
	above.layer = POPUP_LAYER
	add_child(above)
	above.add_child(_popup)
	_root.resized.connect(_arrange)
	InputMode.changed.connect(_update_visibility)
	Events.menu_toggled.connect(func(is_open: bool) -> void:
		_is_menu_open = is_open
		_update_visibility())
	Events.cutscene_toggled.connect(func(is_running: bool) -> void:
		_is_cutscene = is_running
		_update_visibility())
	# Die Karte liegt über den rechten Knöpfen; gehen und umsehen kann man weiterhin.
	Events.map_toggled.connect(func(is_open: bool) -> void:
		_is_map_open = is_open
		_update_buttons())
	_arrange()
	_update_visibility()


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = CHECK_SECONDS
		_look_around()
	_stick.can_run = not player.is_riding() and not player.is_boating()
	var is_useful: bool = interactor.current_target != null or player.is_riding() or player.is_boating() \
		or player.fishing.is_active() or player.work_game.is_active()
	_interact.modulate.a = 1.0 if is_useful else CONFIG.idle_alpha
	_update_buttons()


func _look_around() -> void:
	var state: PlayerState = Client.get_state()
	_has_lamp = player.has_light() or state != null and state.inventory.get_slots().any(func(slot: Dictionary) -> bool:
		var item: ItemData = GameData.get_item(slot.get("id", ""))
		return item != null and item.beam != null)
	_has_horse = not (Client.get_horses().get("mine", []) as Array).is_empty()
	_can_dismantle = player.get_dismantle_target() != null


## Welche Aktion braucht jetzt einen Knopf, und was steht darauf?
func _wanted_buttons() -> Dictionary[StringName, String]:
	var wanted: Dictionary[StringName, String] = {}
	if _is_map_open:
		return wanted
	if player.fishing.is_active():
		wanted[&"interact"] = tr("Anhauen") if player.fishing.phase == Fishing.Phase.BITE else tr("Einholen")
		return wanted
	if player.work_game.is_active():
		wanted[&"interact"] = tr("Drücken") if player.work_game.phase == WorkGame.Phase.SAW else tr("Schlagen")
		if player.work_game.phase != WorkGame.Phase.SAW and player.work_game.other_tool() != null:
			wanted[&"switch_tool"] = tr("Werkzeug wechseln")
		return wanted
	if player.is_boating():
		wanted[&"interact"] = tr("Aussteigen")
	elif player.is_riding():
		wanted[&"interact"] = tr("Absteigen")
		wanted[&"jump"] = tr("Springen")
		wanted[&"sprint"] = tr("Schneller")
		wanted[&"dive"] = tr("Langsamer")
	elif player.is_swimming():
		wanted[&"interact"] = tr("Benutzen")
		wanted[&"jump"] = tr("Auftauchen") if player.is_diving() else tr("Springen")
		wanted[&"dive"] = tr("Abtauchen")
	else:
		wanted[&"interact"] = tr("Benutzen")
		wanted[&"jump"] = tr("Springen")
		if _has_horse:
			wanted[&"call_horse"] = tr("Pferd rufen")
		if _can_dismantle:
			wanted[&"dismantle"] = tr("Abbauen")
	if _has_lamp:
		wanted[&"toggle_flashlight"] = tr("Lampe")
	return wanted


func _update_buttons() -> void:
	var wanted: Dictionary[StringName, String] = _wanted_buttons()
	for button: TouchButton in [_interact, _jump] + _extras.values():
		button.visible = wanted.has(button.action)
		if button.visible:
			button.set_label(wanted[button.action])
	_menu.visible = not _is_map_open


# Verlässt man die App, kommt das Loslassen der Finger nicht mehr an: Kurz ausblenden lässt alles los.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _root != null:
		_root.hide()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and _root != null:
		_update_visibility()


# Beim Bauen bricht «Menü» wie Esc das Bauen ab.
func _open_menu() -> void:
	if player.is_building():
		TouchButton.tap(&"release_mouse")
	else:
		_popup.show()


func _add_button(action: StringName, label: String, diameter: float) -> TouchButton:
	var button: TouchButton = TouchButton.create(action, label, diameter, CONFIG)
	_root.add_child(button)
	return button


# Die ganze Ebene auszublenden genügt nicht: Erst am unsichtbaren Wurzelknoten lassen Stick und Knöpfe alles los.
func _update_visibility() -> void:
	_root.visible = InputMode.is_touch and not _is_menu_open and not _is_cutscene
	if not _root.visible:
		_popup.hide()


func _arrange() -> void:
	var area: Rect2 = safe_area(_root)
	_stick.size = _root.size * CONFIG.stick_area
	_stick.position = Vector2(area.position.x, _root.size.y - _stick.size.y)
	_interact.position = area.end - Vector2.ONE * (CONFIG.margin + CONFIG.interact_size)
	_jump.position = Vector2(_interact.position.x - CONFIG.gap - CONFIG.jump_size, area.end.y - CONFIG.margin - CONFIG.jump_size)
	var over_jump: Vector2 = _jump.position + Vector2((CONFIG.jump_size - CONFIG.extra_size) / 2.0, -CONFIG.gap - CONFIG.extra_size)
	var beside_jump := Vector2(_jump.position.x - CONFIG.gap - CONFIG.extra_size, area.end.y - CONFIG.margin - CONFIG.extra_size)
	var places: Array[Vector2] = [over_jump, beside_jump, Vector2(beside_jump.x, beside_jump.y - CONFIG.gap - CONFIG.extra_size)]
	for action: StringName in _extras:
		_extras[action].position = places[EXTRA_PLACES[action]]
	# Oben rechts liegt die Minikarte (Hud), der Menü-Knopf links daneben.
	_menu.position = Vector2(area.end.x - CONFIG.corner_margin - Minimap.CONFIG.size * CONFIG.minimap_scale - CONFIG.gap - CONFIG.menu_size,
		area.position.y + CONFIG.corner_margin)


## Der Teil des Bildschirms ohne Kamera-Loch und runde Ecken, in Bildpunkten der Oberfläche. Am PC der ganze Bildschirm.
static func safe_area(control: Control) -> Rect2:
	var whole := Rect2(Vector2.ZERO, control.size)
	if not OS.has_feature("mobile"):
		return whole
	var to_ui: Transform2D = control.get_viewport().get_screen_transform().affine_inverse()
	return (to_ui * Rect2(DisplayServer.get_display_safe_area())).intersection(whole)
