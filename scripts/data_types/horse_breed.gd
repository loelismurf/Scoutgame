# Eine Pferderasse: Preis, Farbe und wie sich das Pferd reitet. Dateien: data/horses/*.tres.
# Die Tempi der Gangarten stehen in RidingConfig (data/balancing/riding.tres); hier steht nur, was die Rasse davon abhebt.
class_name HorseBreed
extends Resource

## Eindeutiger Schlüssel, z. B. «freiberger». Nie ändern (steht in Spielständen).
@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Bild für das Fenster des Stalls (tools/icons/render_horse_icons.gd).
@export var icon: Texture2D
## Reihenfolge im Fenster des Stalls.
@export var order: int = 0
## Kaufpreis in Batzen. Miete und Beteiligung hängen nicht davon ab.
@export_range(10, 5000, 10) var price: int = 400

@export_group("Reiten")
## Tempo im Galopp und in den anderen Gangarten (1 = normal).
@export_range(0.7, 1.4, 0.01) var speed: float = 1.0
## Ausdauer: Wie lange es galoppieren mag (1 = normal).
@export_range(0.5, 2.0, 0.05) var stamina: float = 1.0
## Wie eng es wendet (1 = normal).
@export_range(0.6, 1.6, 0.05) var agility: float = 1.0
## Wie hoch es springt (1 = normal).
@export_range(0.7, 1.4, 0.05) var jump: float = 1.0

@export_group("Aussehen")
## Grösse des Modells (1 = Stockmass rund 1,55 m).
@export_range(0.8, 1.15, 0.01) var size: float = 1.0
@export var coat_color: Color = Color(0.5, 0.28, 0.16)
@export var mane_color: Color = Color(0.09, 0.07, 0.06)
## Weisse Flecken (0 = einfarbig, 1 = Schecke).
@export_range(0.0, 1.0, 0.05) var patches: float = 0.0
## Weisses Abzeichen auf der Nase zeigen.
@export var has_blaze: bool = true
## Apfelung im Fell, wie bei jungen Schimmeln (0 = keine).
@export_range(0.0, 1.0, 0.05) var dapples: float = 0.0
## Weisse Beine bis zu dieser Höhe in Metern (0 = keine; 0,2 = Fessel, 0,45 = bis zum Knie).
@export_range(0.0, 0.7, 0.05) var socks: float = 0.0
