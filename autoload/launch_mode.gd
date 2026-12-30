# Wie wurde dieses Programm gestartet? Das entscheidet, wie viel Grafik es überhaupt lädt.
# Muss das erste Autoload sein: GameData lädt gleich danach fast alle Modelle und ihre Bilder.
#
#   Reiner Server (is_pure_server): Er zeichnet nie etwas. Er lädt keine Bilder, und die Welt baut nur auf, was für die Regeln
#   zählt: Boden, Stämme und Wände zum Anstossen, Stellen, Figuren als Körper. Kein Gras, keine Kleider, keine Oberfläche.
#   Das gilt für die Server-exe und für «--headless -- --server».
#
#   Handy und schwache PCs (shrink): Von grossen Bildern fehlt die feinste Stufe, das ist ein Viertel des Speichers
#   (GraphicsProfile.texture_shrink, im Fenster «Grafik» einstellbar). Gilt erst nach einem Neustart.
#
# Bilder verkleinert SmallTextureLoader. Diese Datei darf nichts anderes aus dem Spiel benutzen, sonst lädt Godot es zu früh.
extends Node

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "graphics"
const KEY: String = "texture_shrink"
## Erster Start auf Handy und Tablet, wenn noch nichts gespeichert ist (wie im Profil «Handy»).
const FIRST_START_MOBILE: int = 1
const SERVER_ARGUMENT: String = "--server"
## Dieses Merkmal hat nur die Server-exe (Export-Vorlage «Server»).
const SERVER_FEATURE: String = "dedicated_server"
## Zum Messen und Vergleichen: «-- --bilder=1».
const TEST_ARGUMENT: String = "--bilder="

## So viele feine Stufen der Bilder fehlen in dieser Sitzung (0 = volle Bilder).
var shrink: int = 0
## Ist das ein Server ohne Fenster und ohne eigene Figur?
var is_pure_server: bool = false


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	is_pure_server = is_server_exe() or (DisplayServer.get_name() == "headless" and Array(arguments).any(func(argument: String) -> bool:
		return argument == SERVER_ARGUMENT or argument.begins_with(SERVER_ARGUMENT + "=")))
	shrink = _wanted_shrink(arguments)
	if is_pure_server or shrink > 0:
		ResourceLoader.add_resource_format_loader(SmallTextureLoader.new(shrink, is_pure_server), true)


## Die Server-exe ist immer ein Server, auch ohne «--server» dahinter.
func is_server_exe() -> bool:
	return OS.has_feature(SERVER_FEATURE)


func _wanted_shrink(arguments: PackedStringArray) -> int:
	for argument: String in arguments:
		if argument.begins_with(TEST_ARGUMENT):
			return int(argument.trim_prefix(TEST_ARGUMENT))
	var file := ConfigFile.new()
	file.load(SETTINGS_PATH)  # fehlt sie, gilt die Vorgabe
	return clampi(int(file.get_value(SECTION, KEY, FIRST_START_MOBILE if OS.has_feature("mobile") else 0)), 0, 2)
