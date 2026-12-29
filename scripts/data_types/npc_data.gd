# Beschreibt eine Figur, mit der man sprechen kann. Dateien in data/npcs/.
# Die Figur in der Welt (scenes/npc/npc.tscn) verweist auf eine dieser Dateien.
class_name NpcData
extends Resource

## Eindeutiger Schlüssel, z. B. «npc_rueegg». Quests verweisen darauf.
@export var id: String = ""
@export var display_name: String = ""
## Was die Figur sagt, wenn sie nichts Besonderes zu sagen hat.
@export_multiline var greeting: String = ""
## Wo man die Figur findet, z. B. «beim Falkennest» (Pfadi-Pass: «Zu wem?»). Leer = wird nicht genannt.
@export var place_text: String = ""
## Aussehen: Modell aus assets/models/characters/ (tools/blender/characters/make_npcs.py).
@export var model: PackedScene
## Oder ein Aussehen aus dem Baukasten der Spielfigur (Player-NPC, z. B. Zimt). Gilt vor model.
@export var look: CharacterLook
## Was die Figur ständig in der rechten Hand hält, z. B. einen Wanderstock.
@export var held_item: ItemData
## Kann als Begleiter mitkommen (Koop-Missionen solo, Konzept Balancing 6) – z. B. Luca und Ayla.
@export var can_accompany: bool = false
## Was die Figur sagt, wenn sie mitkommt bzw. zurückgeht.
@export var accompany_text: String = "Klar, ich komme mit!"
@export var dismiss_text: String = "Gern geschehen – bis bald!"
## Tagesplan (data/npc_schedules/): wo die Figur wann ist. Leer = sie bleibt an ihrem Platz.
@export var schedule: NpcSchedule
