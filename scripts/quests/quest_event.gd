# Ein Ereignis, auf das Quest-Ziele reagieren können, z. B. «Spieler hat mit Rüegg gesprochen».
# Erzeugt vom Server (scripts/multiplayer/server.gd), ausgewertet von QuestLog und den Zieltypen.
class_name QuestEvent
extends RefCounted

const INVENTORY_CHANGED: StringName = &"inventory_changed"
const NPC_TALKED: StringName = &"npc_talked"
const LOCATION_REACHED: StringName = &"location_reached"
const OBJECT_INTERACTED: StringName = &"object_interacted"
const ITEM_CRAFTED: StringName = &"item_crafted"
const BUILDING_BUILT: StringName = &"building_built"
const PFADINAME_CHOSEN: StringName = &"pfadiname_chosen"
## Ein Dorf im offenen Land betreten (auch, wenn man es schon kennt); target_id = Kennung des Dorfes.
const VILLAGE_VISITED: StringName = &"village_visited"
## Im eigenen Lager wurde abgebaut; amount = wie viele Lagerbauten noch stehen.
const CAMP_BUILDS_CHANGED: StringName = &"camp_builds_changed"
## Ein Lager abgeschlossen, eigenes oder offenes; target_id = Kennung der Lagervorlage.
const CAMP_FINISHED: StringName = &"camp_finished"
## Minispiel geschafft; target_id z. B. «knot:mastwurf».
const MINIGAME_DONE: StringName = &"minigame_done"
## Einer Figur einen Knoten gezeigt; target_id = KnotData.id, amount = 1 (hält) oder 0 (falscher Griff).
const KNOT_SHOWN: StringName = &"knot_shown"
## Die gesuchte Stelle auf der Karte angeklickt; target_id = MapObjective.mark_id.
const MAP_MARKED: StringName = &"map_marked"
## Ein Zähler im Pfadi-Pass ist gestiegen; target_id = Name des Zählers, amount = um wie viel (CountObjective).
const COUNTED: StringName = &"counted"

## Art des Ereignisses (eine der Konstanten oben).
var type: StringName
## Worum es geht: NPC-ID, Orts-ID, Gegenstands-ID …
var target_id: String
## Menge, z. B. Anzahl hergestellter Gegenstände.
var amount: int
## BUILDING_BUILT: im eigenen Lager gebaut?
var in_camp: bool = false
## Von einem Gruppenmitglied geteilt: zählt nur für Gruppenquests (QuestData.group_mode ≠ «solo»).
var group_only: bool = false
## Zähler des Spielers, für Ziele, die schon Erreichtes gelten lassen (SignatureObjective). Der Server setzt sie.
var progression: Progression = null


func _init(event_type: StringName, event_target_id: String = "", event_amount: int = 1) -> void:
	type = event_type
	target_id = event_target_id
	amount = event_amount
