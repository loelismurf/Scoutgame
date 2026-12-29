# Eine Wissensfrage für die Abzeichen (Pfadiwissen: Feuer, Karte, Erste Hilfe …). Dateien: data/knowledge/*.tres.
# Beantwortet wird sie bei der Figur, die etwas davon versteht (examiner). Sie unterschreibt dann im Pfadi-Pass (E-157).
# Der Server prüft Antwort, Ort und Stufe (Server.request_answer). Man darf beliebig oft raten.
class_name KnowledgeData
extends Resource

@export var id: String = ""
@export var question: String = ""
@export var answers: Array[String] = []
## Nummer der richtigen Antwort (0 = erste).
@export var correct: int = 0
## Erscheint nach der richtigen Antwort.
@export_multiline var explanation: String = ""
## Wer die Frage abnimmt und unterschreibt (NpcData.id, z. B. «npc_eule»). Muss jemand sein, der immer im Tal ist.
@export var examiner: String = ""
