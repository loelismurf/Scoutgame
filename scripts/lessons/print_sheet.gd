# Karten zu den Kursen, die man im Spiel ansehen und auf Papier drucken kann (z. B. der Morsebaum für die Pfadiuniform).
# Die SVG-Dateien liegen in assets/print/ und werden nicht von Godot umgewandelt (importer="keep" in der .import-Datei):
# So bleibt das Original auch im fertigen Spiel erhalten, und man kann es speichern und drucken.
class_name PrintSheet
extends RefCounted

const FOLDER: String = "user://druck/"
## Kennung → Titel und Datei. Die Grösse auf Papier steht in der SVG-Datei (width und height in mm).
const SHEETS: Dictionary[String, Dictionary] = {
	"morsebaum": {"display_name": "Morsekarte", "file": "res://assets/print/morsebaum_a6.svg"}}
## Breite des Bildes im Spiel in Pixeln: doppelt so gross wie im Fenster, damit es auch auf grossen Bildschirmen scharf ist.
const TEXTURE_WIDTH: float = 1480.0
## Druckseite: Karte oben links, ohne Rand der Seite. Auf A6 füllt sie das Blatt, auf A4 genügen zwei Schnitte.
const PAGE: String = """<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="utf-8">
<title>{title}</title>
<style>
@page { margin: 0 }
body { margin: 0; font: 16px sans-serif }
svg { display: block; outline: 0.2mm dashed #999 }
p { margin: 5mm }
button { font-size: 18px; padding: 8px 16px }
@media print { p { display: none } }
</style>
</head>
<body>
{svg}
<p><button onclick="window.print()">{button}</button></p>
<p>{hint}</p>
</body>
</html>
"""


static func title(id: String) -> String:
	return SHEETS[id]["display_name"]


static func texture(id: String) -> Texture2D:
	var svg: String = FileAccess.get_file_as_string(SHEETS[id]["file"])
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK:
		push_error("PrintSheet: %s ist nicht lesbar." % SHEETS[id]["file"])
		return null
	image.load_svg_from_string(svg, TEXTURE_WIDTH / image.get_width())
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Schreibt die Karte als SVG und als Druckseite. Gibt den Pfad der Druckseite zurück (leer = ging nicht).
static func write_files(id: String, folder: String = FOLDER) -> String:
	var source: String = SHEETS[id]["file"]
	var svg: String = FileAccess.get_file_as_string(source)
	var page: String = PAGE.format({"title": TranslationServer.translate(title(id)), "svg": svg,
		"button": TranslationServer.translate("Drucken"),
		"hint": TranslationServer.translate("Skalierung 100 % oder «Tatsächliche Grösse» wählen, dann der gestrichelten Linie nach ausschneiden.")})
	if write_file(folder + source.get_file(), svg).is_empty():
		return ""
	return write_file(folder + source.get_file().get_basename() + ".html", page)


## Schreibt eine Textdatei und gibt ihren Pfad zurück (leer = ging nicht).
static func write_file(path: String, text: String) -> String:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("PrintSheet: Kann %s nicht schreiben." % path)
		return ""
	file.store_string(text)
	file.close()
	return path


static func open_for_printing(id: String) -> void:
	open_page(write_files(id))


## Öffnet eine geschriebene Druckseite im Browser und sagt, was passiert ist.
## Der Pfad geht so an Windows, wie er ist: Als Adresse (file:///…) findet Windows den Ordner nicht, weil im Namen des
## Spiels ein Gedankenstrich steht.
static func open_page(page_path: String) -> void:
	if page_path.is_empty():
		Events.system_message.emit(TranslationServer.translate("Die Druckseite liess sich nicht schreiben."))
		return
	var real_path: String = ProjectSettings.globalize_path(page_path)
	if OS.shell_open(real_path) == OK:
		Events.system_message.emit(TranslationServer.translate("Die Druckseite öffnet sich in deinem Browser."))
	else:
		Events.system_message.emit(TranslationServer.translate("Öffne diese Datei zum Drucken: %s") % real_path)
