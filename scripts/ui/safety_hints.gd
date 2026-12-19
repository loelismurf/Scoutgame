# Zeigt Sicherheitshinweise (data/safety_hints/) – jeden nur beim ersten Mal pro Spielsitzung.
# Reine Anzeige auf diesem Rechner, kein Spielstand. Später wird «schon gesehen» mit den
# Einstellungen gespeichert, damit der Hinweis auch nach einem Neustart nicht wieder kommt.
class_name SafetyHints
extends RefCounted

static var _shown: Dictionary = {}


## Zeigt den Hinweis, falls er noch nicht gezeigt wurde. Gibt true zurück, wenn er jetzt erschien.
static func show_once(hint_id: String) -> bool:
	if hint_id.is_empty() or _shown.has(hint_id):
		return false
	var hint: SafetyHintData = GameData.get_safety_hint(hint_id)
	if hint == null:
		push_error("SafetyHints: Unbekannter Hinweis «%s»." % hint_id)
		return false
	_shown[hint_id] = true
	Events.message_requested.emit(hint.title, hint.text)
	return true


static func was_shown(hint_id: String) -> bool:
	return _shown.has(hint_id)


## Alles zurücksetzen (für Tests).
static func reset() -> void:
	_shown.clear()
