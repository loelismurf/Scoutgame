# Ortsschild am Dorfrand: zwei Pfosten und eine Tafel mit dem Namen auf beiden Seiten. Die Vorderseite zeigt nach +Z.
class_name PlaceNameSign
extends Node3D

const HEIGHT: float = 1.75
const PLATE_HEIGHT: float = 0.5
const LETTER_WIDTH: float = 0.125
const PIXEL_SIZE: float = 0.0032

var text: String = ""


func _ready() -> void:
	var width: float = maxf(1.2, text.length() * LETTER_WIDTH + 0.35)
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(0.07, HEIGHT + 0.3, 0.07), Vector3(side * (width * 0.5 - 0.12), HEIGHT * 0.5 - 0.1, 0.0), &"stahl")
	_add_box(Vector3(width, PLATE_HEIGHT, 0.04), Vector3(0, HEIGHT, 0.05), &"eisen")
	_add_box(Vector3(width - 0.07, PLATE_HEIGHT - 0.07, 0.05), Vector3(0, HEIGHT, 0.05), &"markierung_weiss")
	for side: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = text
		label.font_size = 80
		label.pixel_size = PIXEL_SIZE
		label.outline_size = 0
		label.modulate = Color(0.08, 0.08, 0.09)
		label.double_sided = false
		label.position = Vector3(0, HEIGHT, 0.05 + side * 0.03)
		label.rotation.y = 0.0 if side > 0.0 else PI
		label.visibility_range_end = 60.0
		add_child(label)


func _add_box(size: Vector3, at: Vector3, swatch: StringName) -> void:
	var box := BoxMesh.new()
	box.size = size
	var part := PaletteMesh.new()
	part.mesh = box
	part.swatch = swatch
	part.position = at
	add_child(part)
