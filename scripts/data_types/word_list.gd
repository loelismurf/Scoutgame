# Liste gesperrter Wörter für Namen und Chat (Wortfilter). Datei: data/moderation/blocked_words.tres.
# Kleinbuchstaben; ein Treffer gilt auch innerhalb längerer Wörter und mit Ersatzzeichen (z. B. 3 für e).
class_name WordList
extends Resource

@export var words: Array[String] = []
## Harmlose Wörter, die ein gesperrtes Wort enthalten (z. B. «marsch» enthält «arsch»). Sie werden vor
## der Prüfung aus dem Text entfernt.
@export var allowed: Array[String] = []
