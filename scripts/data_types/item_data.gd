# Beschreibt EINE Gegenstandsart (z. B. Holz). Jede Datei in data/items/ ist eine Instanz davon.
#
# Neuer Gegenstand: Im Godot-Editor in data/items/ Rechtsklick → «Neu» → «Ressource…» → ItemData,
# Felder ausfüllen, speichern. Kein Code nötig. GameData findet die Datei beim Start automatisch.
class_name ItemData
extends Resource

## Eindeutiger Schlüssel in Kleinbuchstaben, z. B. «holz». NIE ändern – Spielstände verweisen darauf.
@export var id: String = ""
## Name, der im Spiel angezeigt wird.
@export var display_name: String = ""
## Kurze Beschreibung (Tooltip im Rucksack).
@export_multiline var description: String = ""
## Bild für den Rucksack. Leer = farbiges Kästchen (Platzhalter).
@export var icon: Texture2D
## Modell für die Hand der Figur und zum Hinlegen (assets/models/items/). Werkzeuge haben den Ursprung am Griff.
@export var model: PackedScene
## In der Hand aufrecht halten (Stock, Fackel, Laterne) statt nach vorn wie ein Werkzeug.
@export var held_upright: bool = false
## Wo die Figur es trägt: rechte Hand, linke Hand (Bogen) oder vor dem Bauch (Gitarre).
@export_enum("RightHand", "LeftHand", "Hips") var hand: String = "RightHand"
## Nur Werkzeuge: So arbeitet die Figur damit (Name aus FigureMoves, z. B. «chop» oder «saw»).
@export var work_move: StringName = &""
## Nur Werkzeuge: So klingt der Schlag (ID aus data/sounds/). Leer = Geräusch der Bewegung.
@export var work_sound: StringName = &""
## Platzhalterfarbe, solange es kein Bild gibt.
@export var color: Color = Color.WHITE
## Wie viele davon auf einen Rucksackplatz passen.
@export_range(1, 9999) var max_stack: int = 99
## Kaufpreis in Batzen. 0 = nicht käuflich.
@export_range(0, 100000) var buy_price: int = 0
## Verkaufspreis in Batzen. 0 = nicht verkaufbar.
@export_range(0, 100000) var sell_price: int = 0
## material, food, tool, clothing, decoration
@export_enum("material", "food", "tool", "clothing", "decoration") var category: String = "material"
## Nur Essen: so viel Energie gibt es beim Essen (0 = nicht essbar).
@export_range(0, 100) var energy: int = 0
