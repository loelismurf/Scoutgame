# Bausteine für Abteilungslogos (Logo-Editor, Konzept 5.2): kein Bild-Upload, nur diese Teile.
# Datei: data/guilds/logo_parts.tres. Gezeichnet wird das Logo von LogoView (scripts/ui/logo_view.gd).
class_name LogoParts
extends Resource

## Schildformen
@export var shapes: Array[String] = ["Rund", "Wappen", "Wimpel", "Raute"]
## Hintergrundmuster
@export var patterns: Array[String] = ["Einfarbig", "Geteilt", "Gestreift", "Kreuz"]  # Formen dazu: LogoView.pattern_pieces
## Symbole (Zeichen, die jede Schrift hat)
@export var symbols: Array[String] = ["★", "▲", "◆", "●", "✚", "☼", "♣", "⚑"]
## Symbol → weisses Bild (assets/icons/logo/), wird in der Symbolfarbe gezeichnet. Ohne Bild erscheint das Zeichen.
@export var symbol_pictures: Dictionary[String, Texture2D] = {}
## Erlaubte Farben für Logo und Krawatte: Feldnamen der Farbpalette (data/art/palette.tres), damit
## Wimpel und Krawatten im Spiel dieselben Farben haben wie alles andere.
@export var colors: Array[StringName] = []


## Farbe zu einem Index (für Fenster und das Logo).
func color_at(index: Variant) -> Color:
	var position: int = int(index) if index is int or index is float else -1
	if position < 0 or position >= colors.size():
		return Color.WHITE
	return ArtPalette.main().color_of(colors[position])


## Feldname zu einem Index (für PaletteMesh).
func swatch_at(index: Variant) -> StringName:
	var position: int = int(index) if index is int or index is float else -1
	return colors[position] if position >= 0 and position < colors.size() else &"stoff_weiss"
## Textbausteine für die Beschreibung
@export var description_snippets: Array[String] = []
## Schwerpunkte für das Verzeichnis
@export var focuses: Array[String] = ["Bauen", "Abenteuer", "Lager"]
