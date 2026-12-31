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
## Nur Lampen: ihr Lichtkegel. Die Figur hält sie dann vor sich und schaltet sie mit einer Taste ein (Player.toggle_lamp).
@export var beam: LightBeamData
## Wo die Figur es trägt: rechte Hand, linke Hand (Bogen) oder vor dem Bauch (Gitarre).
@export_enum("RightHand", "LeftHand", "Hips") var hand: String = "RightHand"
## Nur Werkzeuge: So arbeitet die Figur damit (Name aus FigureMoves, z. B. «chop» oder «saw»).
@export var work_move: StringName = &""
## Nur Werkzeuge: So klingt der Schlag (ID aus data/sounds/). Leer = Geräusch der Bewegung.
@export var work_sound: StringName = &""
## Nur Werkzeuge: Bewegung an einem stehenden Baum, falls sie dort anders ist (Beil: «fell»). Leer = work_move.
@export var standing_move: StringName = &""
## Nur Werkzeuge: So arbeitet man damit (WorkGame). none = Taste halten, swing = im richtigen Moment zuschlagen,
## saw = beim Ziehen drücken, beim Stossen loslassen.
@export_enum("none", "swing", "saw") var work_game: String = "none"
## Nur Werkzeuge: die einfachere Ausführung davon (Gutes Beil → Beil). Leer = Grundausführung.
@export var upgrade_of: ItemData
## Nur Werkzeuge: So viel schafft ein Schlag (Grundausführung = 1).
@export_range(0.5, 5.0, 0.05) var work_power: float = 1.0
## Nur Werkzeuge: So viel mehr Material gibt es damit (0.2 = 20 % mehr).
@export_range(0.0, 1.0, 0.05) var bonus_yield: float = 0.0
## Platzhalterfarbe, solange es kein Bild gibt.
@export var color: Color = Color.WHITE
## Wie viele davon auf einen Rucksackplatz passen.
@export_range(1, 9999) var max_stack: int = 99
## Kaufpreis in Batzen. 0 = nicht käuflich.
@export_range(0, 100000) var buy_price: int = 0
## Erst zu haben (Laden, Aufgabe mit needs_item), wenn dieser Zähler (Progression.get_stat) so hoch ist. Leer = immer.
@export var needs_stat: String = ""
@export_range(0, 1000) var needs_stat_amount: int = 0
## Was der Laden sagt, solange es das noch nicht gibt.
@export var needs_text: String = ""
## Verkaufspreis in Batzen. 0 = nicht verkaufbar.
@export_range(0, 100000) var sell_price: int = 0
## Gehört nur dir (Dinge der Geschichte, Krawatte): Man kann es weder verschenken, tauschen noch in ein Lager legen (Server.refuse_personal).
@export var is_personal: bool = false
## material, food, tool, clothing, decoration
@export_enum("material", "food", "tool", "clothing", "decoration") var category: String = "material"
## Nur Essen: so viel Energie gibt es beim Essen (0 = nicht essbar).
@export_range(0, 100) var energy: int = 0


## Hält die Figur es mit angehobenem Unterarm statt mit hängendem Arm?
func is_held_up() -> bool:
	return held_upright or beam != null


## Ist das dieses Werkzeug oder eine bessere Ausführung davon?
func is_kind_of(tool: ItemData) -> bool:
	return self == tool or (upgrade_of != null and upgrade_of.is_kind_of(tool))


## Stufe des Werkzeugs: 1 = Grundausführung.
func level() -> int:
	return 1 if upgrade_of == null else upgrade_of.level() + 1
