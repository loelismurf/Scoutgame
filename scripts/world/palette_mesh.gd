# Ein Mesh im Palettenstil: Man wählt nur den Namen eines Farbfeldes, z. B. «holz_mittel».
# Alle PaletteMeshes teilen sich ein einziges Material (assets/materials/palette.tres); die Feldnummer
# geht als «instance uniform» an den Shader. Feldnamen: documentation/architecture/farbpalette.md.
#
# @tool: Die Farbe ist auch im Editor sofort sichtbar.
@tool
class_name PaletteMesh
extends MeshInstance3D

const PALETTE_MATERIAL: Material = preload("res://assets/materials/palette.tres")

## Name des Farbfeldes aus data/art/palette.tres.
@export var swatch: StringName = &"":
	set(value):
		swatch = value
		_apply_swatch()


func _ready() -> void:
	_apply_swatch()


## Feldnummer im Palettenbild, −1 wenn der Name fehlt.
func get_swatch_index() -> int:
	return ArtPalette.main().index_of(swatch)


func _apply_swatch() -> void:
	material_override = PALETTE_MATERIAL
	set_instance_shader_parameter(&"swatch", get_swatch_index())
