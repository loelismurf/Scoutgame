# Touch-Steuerung: Stick links, Knöpfe rechts, dahinter die Wischfläche für die Kamera. Hängt in scenes/main/main.tscn.
#
# Sichtbar nur, wenn mit den Fingern gespielt wird (InputMode) und kein Fenster und keine Einleitung läuft. Die Ebene liegt
# unter dem HUD, damit Fenster und Minikarte zuerst reagieren. Der Stick und die Knöpfe drücken gewöhnliche Aktionen der
# Eingabebelegung – kein Spielsystem muss etwas von Touch wissen.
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

@export var player: Player
## Sagt, ob es gerade etwas zu benutzen gibt.
@export var interactor: Interactor

var _root: Control
var _stick: TouchStick
var _interact: TouchButton
var _jump: TouchButton
var _menu: TouchButton
var _popup: TouchMenu
var _is_menu_open: bool = false
var _is_cutscene: bool = false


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
		for button: TouchButton in [_interact, _jump, _menu]:
			button.visible = not is_open)
	_arrange()
	_update_visibility()


func _process(_delta: float) -> void:
	if not _root.visible:
		return
	_stick.can_run = not player.is_riding() and not player.is_boating()
	var is_useful: bool = interactor.current_target != null or player.is_riding() or player.is_boating() \
		or player.fishing.is_active() or player.work_game.is_active()
	_interact.modulate.a = 1.0 if is_useful else CONFIG.idle_alpha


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
