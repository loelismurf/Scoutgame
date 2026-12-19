# Schaukasten für den Stil-Test (Meilenstein M4): alle Bausatz-Teile in Reihen, dazu die Beispielhütte.
# Neue Teile in scenes/buildings/kits/<bausatz>/ erscheinen automatisch.
#
# Bilder erzeugen (braucht Grafikkarte, nicht --headless):
#   godot --path . --resolution 1280x720 --write-movie <ordner>/kits.png --fixed-fps 10 --quit-after 30 res://tests/art/kit_showcase.tscn
# Bild 9 = Übersicht, Bild 19 = Hütte von vorne, Bild 29 = Hütte von hinten.
# Mit «--rendering-method gl_compatibility» für den Vergleich mit schwachen PCs.
extends Node3D

const KITS_DIR: String = "res://scenes/buildings/kits/"
const ROW_SPACING: float = 6.0
const PART_GAP: float = 1.2
const HUT_SCENE: String = "res://scenes/buildings/kit_demo_hut.tscn"
const HUT_POSITION: Vector3 = Vector3(-9.0, 0.0, -6.0)

## Kamerapositionen [Standort, Blickziel], je 10 Bilder lang.
const VIEWS: Array = [
	[Vector3(8.0, 15.0, -32.0), Vector3(8.0, 0.0, -9.0)],
	[Vector3(-12.5, 2.4, -15.0), Vector3(-9.0, 2.2, -6.0)],
	[Vector3(-3.0, 5.0, 2.5), Vector3(-9.0, 2.0, -6.0)],
]

@onready var _camera: Camera3D = $Camera3D
var _frame: int = 0


func _ready() -> void:
	var kits: PackedStringArray = DirAccess.get_directories_at(KITS_DIR)
	for row: int in kits.size():
		_place_row(kits[row], -ROW_SPACING * row)
	var hut: Node3D = (load(HUT_SCENE) as PackedScene).instantiate()
	hut.position = HUT_POSITION
	add_child(hut)
	_add_label("kit_demo_hut", HUT_POSITION + Vector3(0, 5.5, 0))
	_show_view(0)


func _process(_delta: float) -> void:
	_frame += 1
	_show_view(mini(_frame / 10, VIEWS.size() - 1))


func _show_view(index: int) -> void:
	_camera.position = VIEWS[index][0]
	_camera.look_at(VIEWS[index][1])


func _place_row(kit: String, z: float) -> void:
	var x: float = 0.0
	_add_label(kit, Vector3(-1.5, 0.3, z))
	for file: String in DirAccess.get_files_at(KITS_DIR + kit):
		if not file.ends_with(".tscn"):
			continue
		var part: Node3D = (load(KITS_DIR + kit + "/" + file) as PackedScene).instantiate()
		var bounds: AABB = ArtStandards.mesh_bounds(part)
		part.position = Vector3(x - bounds.position.x, 0.0, z)
		add_child(part)
		_add_label(file.get_basename().trim_prefix(kit + "_"), Vector3(x + bounds.size.x / 2.0, bounds.end.y + 0.4, z - 1.2))
		x += bounds.size.x + PART_GAP


func _add_label(text: String, where: Vector3) -> void:
	var label: Label3D = Label3D.new()
	label.text = text
	label.position = where
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 12
	add_child(label)
