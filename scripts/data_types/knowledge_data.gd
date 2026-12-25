# Eine Wissensfrage für die Abzeichen (Pfadiwissen: Feuer, Karte, Erste Hilfe …). Dateien: data/knowledge/*.tres.
# Beantwortet wird sie im Pfadi-Pass; der Server prüft (Server.request_answer). Man darf beliebig oft raten.
class_name KnowledgeData
extends Resource

@export var id: String = ""
@export var question: String = ""
@export var answers: Array[String] = []
## Nummer der richtigen Antwort (0 = erste).
@export var correct: int = 0
## Erscheint nach der richtigen Antwort.
@export_multiline var explanation: String = ""
