# Alle einzeln einstellbaren Grafik-Einstellungen, in der Reihenfolge des Fensters «Grafik».
# Datei: data/balancing/graphics_options.tres.
class_name GraphicsOptionList
extends Resource

const PATH: String = "res://data/balancing/graphics_options.tres"

@export var options: Array[GraphicsOption] = []


static var _main: GraphicsOptionList


static func main() -> GraphicsOptionList:
	if _main == null:
		_main = load(PATH) as GraphicsOptionList
	return _main


func find(property: StringName) -> GraphicsOption:
	for option: GraphicsOption in options:
		if option.property == property:
			return option
	return null
