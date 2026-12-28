# Knoten-Anleitungen zum Ausdrucken: pro Knoten eine A4-Seite, auf der jeder Schritt ein Bild und einen Satz hat.
# Die Bilder zeichnet dasselbe Brett wie im Spiel (KnotBoard), aber ohne Punkte zum Anklicken und auf weissem Grund.
# Geöffnet wird die Seite im Browser (PrintSheet.open_page), dort kann man sie drucken oder als PDF speichern.
class_name KnotPrint
extends RefCounted

const FILE_NAME: String = "knoten_%s.html"
## Grösse eines Schrittbildes in Bildpunkten (Seitenverhältnis wie KnotData.BOARD_SIZE).
const PICTURE_SIZE: Vector2i = Vector2i(720, 480)
## So viele Schrittbilder liegen beim Zeichnen nebeneinander.
const COLUMNS: int = 3
const JPG_QUALITY: float = 0.85
const PAGE: String = """<!DOCTYPE html>
<html lang="{lang}">
<head>
<meta charset="utf-8">
<title>{title}</title>
<style>
@page { size: A4; margin: 12mm }
body { margin: 8mm auto; max-width: 186mm; font: 11pt/1.35 sans-serif; color: #222 }
section { break-after: page }
section:last-of-type { break-after: auto }
h1 { font-size: 20pt; margin: 0 }
h1 + p { margin: 1mm 0 4mm }
ol { display: grid; grid-template-columns: 1fr 1fr; gap: 4mm 6mm; margin: 0; padding: 0; list-style: none }
.many ol { grid-template-columns: 1fr 1fr 1fr; font-size: 9pt }
li { break-inside: avoid }
li img { display: block; width: 100%; border: 0.2mm solid #999 }
li b { display: inline-block; min-width: 6mm }
button { font-size: 18px; padding: 8px 16px }
@media print { body { margin: 0 } .screen { display: none } }
</style>
</head>
<body>
<p class="screen"><button onclick="window.print()">{button}</button></p>
{sections}
</body>
</html>
"""
## Ab so vielen Schritten stehen drei statt zwei Bilder nebeneinander, damit der Knoten auf eine Seite passt.
const MANY_STEPS: int = 7


## Zeichnet und öffnet die Anleitungen dieser Knoten. «host» ist ein Node im Baum (z. B. das Knotenfenster).
static func open(knots: Array[KnotData], host: Node) -> void:
	var sections: PackedStringArray = []
	for knot: KnotData in knots:
		sections.append(section_html(knot, await render_steps(knot, host)))
	PrintSheet.open_page(write_page(knots, sections))


## Ein Bild pro Schritt: so sieht der Knoten aus, wenn dieser Schritt gemacht ist.
static func render_steps(knot: KnotData, host: Node) -> Array[Image]:
	var count: int = knot.order.size()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(PICTURE_SIZE.x * COLUMNS, PICTURE_SIZE.y * ceili(float(count) / COLUMNS))
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(viewport)
	for step: int in count:
		var board := KnotBoard.new()
		board.for_print = true
		board.position = Vector2(PICTURE_SIZE * _cell(step))
		board.size = Vector2(PICTURE_SIZE)
		viewport.add_child(board)
		board.start(knot)
		for done: int in step + 1:
			board.choose_point(knot.order[done])
		board.skip_animation()
	for frame: int in 2:
		await RenderingServer.frame_post_draw
	var sheet: Image = viewport.get_texture().get_image()
	viewport.queue_free()
	var pictures: Array[Image] = []
	if sheet == null or sheet.is_empty():
		return pictures  # ohne Grafikkarte (Tests)
	for step: int in count:
		pictures.append(sheet.get_region(Rect2i(PICTURE_SIZE * _cell(step), PICTURE_SIZE)))
	return pictures


## Der Abschnitt eines Knotens. Fehlen Bilder, stehen nur die Sätze da.
static func section_html(knot: KnotData, pictures: Array[Image]) -> String:
	var steps: PackedStringArray = []
	for step: int in knot.order.size():
		var picture: String = ""
		if step < pictures.size():
			picture = '<img alt="" src="data:image/jpeg;base64,%s">' % Marshalls.raw_to_base64(pictures[step].save_jpg_to_buffer(JPG_QUALITY))
		steps.append("<li>%s<b>%d.</b> %s</li>" % [picture, step + 1, _text(knot.step_texts[step])])
	return '<section%s>\n<h1>%s</h1>\n<p>%s</p>\n<ol>\n%s\n</ol>\n</section>' % [
		' class="many"' if knot.order.size() >= MANY_STEPS else "", _text(knot.display_name), _text(knot.use_text), "\n".join(steps)]


## Schreibt die Seite und gibt ihren Pfad zurück (leer = ging nicht).
static func write_page(knots: Array[KnotData], sections: PackedStringArray, folder: String = PrintSheet.FOLDER) -> String:
	var title: String = _text(knots[0].display_name) if knots.size() == 1 else _text("Knotentafel")
	var page: String = PAGE.format({"lang": TranslationServer.get_locale().left(2), "title": title,
		"button": _text("Drucken"), "sections": "\n".join(sections)})
	return PrintSheet.write_file(folder + FILE_NAME % (knots[0].id if knots.size() == 1 else "alle"), page)


static func _cell(step: int) -> Vector2i:
	return Vector2i(step % COLUMNS, floori(float(step) / COLUMNS))


static func _text(text: String) -> String:
	return String(TranslationServer.translate(text)).xml_escape()
