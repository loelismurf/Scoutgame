# Grundform aller Quest-Ziele. Jeder Zieltyp ist eine eigene Datei in scripts/quests/objectives/
# und überschreibt nur, was er braucht.
#
# Wichtig: Ein Ziel ist reine DATEN (es steckt in der Quest-Datei, die alle Spieler teilen).
# Der Fortschritt eines Spielers steht deshalb NICHT hier, sondern im QuestLog des Spielers und wird
# als Zahl («progress») hineingereicht.
class_name QuestObjective
extends Resource

## Text im Quest-Tracker, z. B. «Sammle Totholz im Wäldchen».
@export var description: String = ""
## Rätsel: Die Zielmarkierung («▼» in der Welt, Kreis auf der Karte) erscheint erst nach so vielen Sekunden.
## 0 = sofort. Beispiel Kompass-Rätsel: Der Spieler soll mit dem Kompass selbst suchen; wer nicht weiterkommt,
## bekommt nach dieser Zeit doch die Markierung (Konzept: niemand bleibt lange ratlos).
@export_range(0.0, 1800.0, 1.0, "suffix:s") var marker_delay_seconds: float = 0.0
## Was eine beteiligte Figur sagt, solange dieses Ziel offen ist («Bring das Holz zur Feuerschale …»).
## Leer = ein Satz mit dem Titel der Aufgabe und der Beschreibung oben (Server.request_talk).
@export_multiline var reminder: String = ""


## Was man liest, sobald dieses Ziel erfüllt ist: ein Hinweis mit Titel und Text (z. B. an den Fackeln der Taufe).
## Bei «talk» sagt es die Figur selbst, und der Titel bleibt leer. Leer = nichts.
@export var done_title: String = ""
@export_multiline var done_text: String = ""


## Wie viel Fortschritt nötig ist (meist 1, bei «Sammle 5 Holz» 5).
func get_required_amount() -> int:
	return 1


## Berechnet den neuen Fortschritt nach einem Ereignis. Standard: nichts ändert sich.
func update_progress(progress: int, _event: QuestEvent, _inventory: Inventory) -> int:
	return progress


## Wird einmal aufgerufen, wenn das Ziel erfüllt ist (z. B. Gegenstände abgeben).
func on_completed(_inventory: Inventory) -> void:
	pass


## Meldung an den Spieler, wenn das Ziel erfüllt ist (z. B. «+1 × Lagerbuch»). Leer = keine Meldung.
func get_completion_notice() -> String:
	return ""


## Meldung, wenn sich der Fortschritt ändert, das Ziel aber noch nicht erfüllt ist (z. B. beim Rätsel). Leer = keine.
func get_progress_notice(_before: int, _after: int) -> String:
	return ""


## Zusatz im Quest-Tracker, der vom Zustand des Spielers abhängt (z. B. «noch 3»). Leer = keiner.
func get_status(_state: PlayerState) -> String:
	return ""


## Hat dieses Ziel mit der Figur zu tun (NpcData.id)? Dann spricht sie einen auf die laufende Aufgabe an.
func involves(_npc_id: String) -> bool:
	return false


## Kurzname des Zieltyps (für die Datenprüfung «mindestens zwei verschiedene Zieltypen»).
func get_type_name() -> String:
	return "base"


func is_complete(progress: int) -> bool:
	return progress >= get_required_amount()
