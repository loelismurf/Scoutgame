# Ein Ämtli im Lager (Konzept 5, Lagerplanung): Küche, Feuer, Material, Sanität …
# Dateien: data/camps/duties/*.tres. Wer ein Ämtli übernimmt, bekommt im Lager eine kleine Aufgabe (Quest).
# Übernimmt es ein NPC der Falkennest, erledigt er es selbst – man sieht es als Meldung.
class_name CampDutyData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## Kurz: was man in diesem Ämtli macht (im Lagerfenster).
@export_multiline var description: String = ""
## Quest, die man im Lager bekommt, wenn man das Ämtli selbst übernimmt (Kategorie «camp»).
@export var quest_id: String = ""
## Wer es beim Planen zuerst hat: ein NPC-Name aus camp_rules.npc_participants oder leer = man selbst.
@export var default_assignee: String = ""
## Meldung beim Lagerstart, wenn ein NPC das Ämtli macht (%s = Name).
@export var npc_message: String = ""
## Reihenfolge im Lagerfenster.
@export var order: int = 0
