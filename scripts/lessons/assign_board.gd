# Aufgabe «Zuordnen»: Die Felder (z. B. die Ampel Rot, Gelb, Grün) stehen fest, die Karten zieht man auf ihr Feld.
# Ohne Maus: Karte anklicken, dann das Feld anklicken. Eine abgelegte Karte nimmt man mit einem Klick zurück.
class_name AssignBoard
extends VBoxContainer

## Alle Felder sind belegt. Die Karten in der Reihenfolge der Felder, mit «|» verbunden (LessonStep.is_right).
signal completed(answer: String)

const LAMP_SIZE: float = 46.0
const SLOT_HEIGHT: float = 54.0

var targets: Array[String] = []
var colors: PackedColorArray = []
## Die Karten, schon gemischt.
var cards: Array[String] = []

## Karte je Feld ("" = leer).
var _placed: PackedStringArray = []
var _picked: String = ""
var _slots: Array[Slot] = []
var _hand: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_placed.resize(targets.size())
	for index: int in targets.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		add_child(row)
		var lamp := Lamp.new()
		lamp.color = colors[index]
		lamp.number = index + 1
		row.add_child(lamp)
		var title := Label.new()
		title.text = targets[index]
		title.custom_minimum_size = Vector2(70, 0)
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(title)
		var slot := Slot.new()
		slot.board = self
		slot.index = index
		slot.custom_minimum_size = Vector2(0, SLOT_HEIGHT)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_on_slot_pressed.bind(index))
		row.add_child(slot)
		_slots.append(slot)
	_hand = VBoxContainer.new()
	add_child(_hand)
	_refresh()


## Eine Karte auf ein Feld legen (auch für Tests). Lag dort schon eine, kommt sie zurück zu den anderen.
func place(card: String, index: int) -> void:
	var old: int = _placed.find(card)
	if old >= 0:
		_placed[old] = _placed[index]  # von Feld zu Feld gezogen: Plätze tauschen
	_placed[index] = card
	_picked = ""
	_refresh()
	if "" not in _placed:
		completed.emit.call_deferred("|".join(_placed))


func _on_slot_pressed(index: int) -> void:
	if not _picked.is_empty():
		place(_picked, index)
	elif not _placed[index].is_empty():
		_placed[index] = ""
		_refresh()


func _refresh() -> void:
	for index: int in _slots.size():
		var is_empty: bool = _placed[index].is_empty()
		_slots[index].card = _placed[index]
		_slots[index].text = tr("Hierher ziehen") if is_empty else tr(_placed[index])
		_slots[index].modulate.a = 0.6 if is_empty else 1.0
	for child: Node in _hand.get_children():
		_hand.remove_child(child)
		child.queue_free()
	for text: String in cards:
		if text in _placed:
			continue
		var card := Card.new()
		card.card = text
		card.text = text
		card.toggle_mode = true
		card.button_pressed = text == _picked
		card.pressed.connect(func() -> void:
			_picked = "" if _picked == text else text
			_refresh())
		_hand.add_child(card)


## Eine Karte zum Ziehen.
class Card extends Button:
	var card: String = ""

	func _init() -> void:
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		mouse_default_cursor_shape = Control.CURSOR_DRAG

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if card.is_empty():
			return null
		var preview := Button.new()
		preview.text = card
		preview.size = size
		set_drag_preview(preview)
		return {"card": card}


## Ein Feld, auf das man eine Karte legt. Die abgelegte Karte lässt sich weiterziehen.
class Slot extends Card:
	var board: AssignBoard
	var index: int = 0

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and (data as Dictionary).get("card", "") in board.cards

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		board.place((data as Dictionary).card, index)


## Die farbige Lampe mit Nummer.
class Lamp extends Control:
	var color: Color = Color.WHITE
	var number: int = 1

	func _init() -> void:
		custom_minimum_size = Vector2(LAMP_SIZE, LAMP_SIZE)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var middle := Vector2.ONE * LAMP_SIZE * 0.5
		draw_circle(middle, LAMP_SIZE * 0.5, Color(0.16, 0.16, 0.16))
		draw_circle(middle, LAMP_SIZE * 0.5 - 4.0, color)
		draw_string(get_theme_default_font(), Vector2(0, middle.y + 8.0), str(number), HORIZONTAL_ALIGNMENT_CENTER, LAMP_SIZE, 22, Color(0.1, 0.1, 0.1))
