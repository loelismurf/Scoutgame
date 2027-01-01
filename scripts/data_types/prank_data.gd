# Ein Streich (E-174). Dateien in data/pranks/. Neuer Streich: Datei kopieren, Felder anpassen, fertig.
# Regeln, die für alle gelten (Tempo der Bewohner, Ruhezeiten …), stehen in PrankConfig (data/balancing/pranks.tres).
class_name PrankData
extends Resource

enum Target { HOUSE, PLAYER }

@export var id: String = ""
@export var display_name: String = ""
## Was passiert, in einem Satz. Steht im Fenster unter dem Knopf.
@export_multiline var description: String = ""
@export var target: Target = Target.HOUSE
## Reihenfolge im Fenster.
@export var order: int = 0
## Was es dafür braucht (wird verbraucht). Leer = nichts.
@export var item: ItemData
@export_range(0, 50) var item_count: int = 0
## Was danach zu sehen ist. An der Haustür: Ursprung am Boden vor der Türmitte, −Z zeigt vom Haus weg.
## An der Figur: Ursprung zwischen den Füssen, −Z = Blickrichtung.
@export var prop: PackedScene
## An der Haustür: Geräusch im Moment des Streichs. An der Figur: klingt bei jedem Schritt (data/sounds/).
@export var sound: StringName = &""

@export_group("Haustür")
## So lange steht man dafür an der Tür. Wer vorher weggeht, hat nichts gemacht.
@export_range(0.0, 20.0, 0.5, "suffix:s") var work_seconds: float = 0.0
@export var work_move: StringName = &"use"
## So lange dauert es, bis jemand herauskommt (kürzeste und längste Zeit).
@export var answer_seconds: Vector2 = Vector2(2.0, 4.0)
## Wie man es wieder gutmacht, wenn man erwischt wurde, z. B. «Tannzapfen zusammenwischen».
@export var make_good_text: String = ""
@export var make_good_move: StringName = &"sweep"
@export_range(0.5, 20.0, 0.5, "suffix:s") var make_good_seconds: float = 4.0

@export_group("Mitspieler")
## An diesem Knochen hängt es (Chest, Head …).
@export var bone: StringName = &"Chest"
## Hängt am Rücken: rückt nach hinten, wenn jemand einen Rucksack trägt.
@export var is_on_back: bool = false
## Was auf einem Zettel steht. Der Zufall wählt; nur diese Texte gibt es.
@export var notes: Array[String] = []
## Das erfährt, wer es an sich findet, z. B. «An deinem Rücken hing ein Zettel.»
@export var found_text: String = ""
