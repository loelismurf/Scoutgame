# Schrift an einem Ding in der Welt: Tafel, Schild, Kiste, Arbeitsstelle. Im Editor und im Code wie ein Label3D zu benutzen.
#
# Zwei Dinge macht sie selbst:
# - Sichtweite: Ist die Schrift zu weit weg zum Lesen, wird sie gar nicht gezeichnet. Wie weit, folgt aus ihrer Grösse
#   (sign_reach in data/balancing/world_text.tres).
# - Ruhe: Verkleinerte Fassungen der Buchstaben (Mipmaps). Ohne sie trifft die Grafikkarte in jedem Bild andere Punkte, die Schrift flimmert.
class_name WorldLabel
extends Label3D

const CONFIG: WorldTextConfig = preload("res://data/balancing/world_text.tres")
## Zwischen Verschwinden und Wiederkommen liegen so viele Meter, damit nichts blinkt, wenn man genau an der Grenze steht.
const EDGE_METERS: float = 0.5

static var _calm_font: Font = null


func _ready() -> void:
	if font == null:
		font = _get_calm_font()
	update_reach()


## Nach einer Änderung der Schriftgrösse aufrufen.
func update_reach() -> void:
	visibility_range_end = font_size * pixel_size * global_basis.get_scale().y * CONFIG.sign_reach
	visibility_range_end_margin = EDGE_METERS


# Die übliche Schrift, aber mit Mipmaps. Alle Schilder teilen sich eine.
static func _get_calm_font() -> Font:
	if _calm_font == null:
		_calm_font = ThemeDB.fallback_font.duplicate() as Font
		_calm_font.set(&"generate_mipmaps", true)
	return _calm_font
