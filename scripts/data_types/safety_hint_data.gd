# Ein Sicherheitshinweis (Konzept 6, «Sicherheitshinweis-Regel»): Wo eine Tätigkeit im echten Leben
# gefährlich sein kann (Feuer, Messer, Klettern, Gewässer), erscheint beim ersten Mal ein kurzer,
# freundlicher Hinweis. Das Spiel fordert nie zum Nachmachen auf. Dateien in data/safety_hints/.
class_name SafetyHintData
extends Resource

## Eindeutiger Schlüssel, z. B. «feuer». Nie ändern.
@export var id: String = ""
## Überschrift der Meldung.
@export var title: String = ""
## Der Hinweis selbst – kurz und freundlich.
@export_multiline var text: String = ""
