# Feuer-Minispiel (Fenster): zuerst die Feuerstelle vorbereiten (Handgriffe anklicken, die Reihenfolge muss Sinn ergeben),
# dann die Glut anblasen. Inhalte und Werte: data/minigames/feuer.tres. Der Server prüft am Schluss die Reihenfolge.
class_name FirePanel
extends MenuPanel

var _fire: Campfire
var _done: PackedInt32Array = PackedInt32Array()
var _embers: FireEmbers
var _board: FireBoard
var _status: Label
var _choices: GridContainer
var _blow: Button


func _ready() -> void:
	panel_width = 680.0
	super()
	set_title("Feuer machen")
	_status = make_label("", 18)
	_status.custom_minimum_size = Vector2(0, 54)
	add_content(_status)
	_board = FireBoard.new()
	add_content(_board)
	_choices = GridContainer.new()
	_choices.columns = 2
	add_content(_choices)
	_blow = Button.new()
	_blow.text = "Pusten (gedrückt halten)"
	_blow.custom_minimum_size = Vector2(0, 48)
	add_content(_blow)


func open_fire(fire: Campfire) -> void:
	_fire = fire
	_done.clear()
	_embers = null
	_board.embers = null
	_board.good_glow = Accessibility.fire_game().good_glow
	_blow.toggle_mode = Accessibility.toggle_holds
	_blow.text = tr("Pusten (ein und aus)") if Accessibility.toggle_holds else tr("Pusten (gedrückt halten)")
	_blow.button_pressed = false
	_board.done_ids.clear()
	_blow.hide()
	_choices.show()
	_status.text = "Bereite die Feuerstelle vor. Womit fängst du an?"
	for child: Node in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for index: int in GameData.fire_game.steps.size():
		var button := Button.new()
		button.text = GameData.fire_game.steps[index].display_name
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(choose.bind(index))
		_choices.add_child(button)


## Einen Handgriff versuchen (auch für Tests). Gibt zurück, ob er gepasst hat.
func choose(index: int) -> bool:
	var data: FireGameData = GameData.fire_game
	var step: FireStep = data.steps[index]
	if not data.is_allowed(_done, index):
		_status.text = step.explanation
		Sounds.play(&"ui_refused")
		return false
	_done.append(index)
	_board.done_ids.append(step.id)
	_status.text = step.description
	(_choices.get_child(index) as Button).disabled = true
	Sounds.play(&"rustle")
	if data.is_complete(_done):
		_embers = FireEmbers.new(Accessibility.fire_game())
		_board.embers = _embers
		_choices.hide()
		_blow.show()
		_blow.grab_focus()
	return true


## Lässt die Glut eine Zeitlang glimmen oder pustet hinein (jeder Frame; auch für Tests).
func tend(delta: float, is_blowing: bool) -> void:
	if _embers == null or _embers.is_burning():
		return
	_embers.update(delta, is_blowing)
	if _embers.is_burning():
		_status.text = "Das Feuer brennt! Lass es nie allein, und lösch es am Schluss ganz."
		_blow.hide()
		Client.light_fire(_fire, _done)
		SafetyHints.show_once(_fire.safety_hint_id)


func get_embers() -> FireEmbers:
	return _embers


func _process(delta: float) -> void:
	if is_visible_in_tree():
		tend(delta, _blow.button_pressed)
