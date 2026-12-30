# Antwort des Servers, wenn ein Spieler eine Figur anspricht: Was sagt sie, welche Quests bietet sie an?
# Wird vom Dialogfenster (scripts/ui/dialog_panel.gd) angezeigt.
class_name TalkResult
extends RefCounted

var npc_id: String = ""
var npc_name: String = ""
## Was die Figur sagt.
var text: String = ""
## Quests, die man jetzt annehmen kann.
var offers: Array[QuestData] = []
## Betreut die Figur einen Laden? Dann dessen ID (das Dialogfenster zeigt «Laden ansehen»).
var shop_id: String = ""
## Steht die Taufe an? Dann zeigt das Dialogfenster die Pfadinamen zur Auswahl.
var choose_pfadiname: bool = false
## Diesen Knoten soll man der Figur zeigen (KnotData.id, siehe KnotExamObjective). Leer = keinen.
var knot_exam: String = ""
## Unterschreibt die Figur jetzt im Pfadi-Pass? Welche Fragen offen sind, rechnet das Dialogfenster selbst aus (PassExam).
var signs_pass: bool = false
## NPC-Begleiter: «come» = Knopf «Komm mit!», «dismiss» = Knopf «Danke, du kannst zurück», sonst leer.
var companion: String = ""
## Leitet die Figur offene Lager? Dann der Gastgeber (das Dialogfenster zeigt «Offene Lager ansehen»).
var host_id: String = ""
