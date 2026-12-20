# Prüft Spielernamen auf dem Server (Konzept: keine echten oder persönlichen Daten).
# Erlaubt: Buchstaben (auch Umlaute), Ziffern, Leerzeichen, - und _; 3–16 Zeichen;
# keine langen Ziffernfolgen (Telefonnummern) und keine @ oder Links.
class_name NameFilter
extends RefCounted

const MIN_LENGTH: int = 3
const MAX_LENGTH: int = 16


## Gibt einen erlaubten Namen zurück – notfalls einen Ersatznamen («Pfadi 42»).
static func clean(raw_name: String, fallback_number: int) -> String:
	var allowed := RegEx.create_from_string("[^\\p{L}0-9 _\\-]")
	var cleaned: String = allowed.sub(raw_name.strip_edges(), "", true)
	cleaned = RegEx.create_from_string(" {2,}").sub(cleaned, " ", true).strip_edges()
	cleaned = cleaned.substr(0, MAX_LENGTH).strip_edges()
	var too_many_digits: bool = RegEx.create_from_string("[0-9]{4,}").search(cleaned) != null
	if cleaned.length() < MIN_LENGTH or too_many_digits:
		return TranslationServer.translate("Pfadi %d") % fallback_number
	return cleaned
