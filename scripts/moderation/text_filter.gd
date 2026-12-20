# Text- und Datenfilter (Konzept: keine persönlichen oder realen Daten, kein Welt-Chat ohne Filter).
# Prüft Namen (Abteilungen, Kleingruppen) und freie Texte (Beschreibungen, Chat): gesperrte Wörter
# (data/moderation/blocked_words.tres) und persönliche Daten (E-Mail, Telefonnummern, Links, @Namen).
# Läuft nur auf dem Server – Clients können ihn nicht umgehen.
class_name TextFilter
extends RefCounted

const LEET: Dictionary = {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "@": "a", "$": "s"}


## Problem mit einem Namen (leer = in Ordnung).
static func name_problem(text: String, min_length: int, max_length: int) -> String:
	var name: String = text.strip_edges()
	if name.length() < min_length or name.length() > max_length:
		return TranslationServer.translate("Der Name braucht %d bis %d Zeichen.") % [min_length, max_length]
	if RegEx.create_from_string("[^\\p{L}0-9 '\\-]").search(name) != null:
		return TranslationServer.translate("Nur Buchstaben, Ziffern, Leerzeichen, - und ' sind erlaubt.")
	return text_problem(name)


## Problem mit einem freien Text (leer = in Ordnung).
static func text_problem(text: String) -> String:
	if contains_personal_data(text):
		return TranslationServer.translate("Keine persönlichen Daten (E-Mail, Telefonnummer, Links, Adressen).")
	if contains_blocked_word(text):
		return TranslationServer.translate("Bitte freundlich bleiben – dieses Wort ist nicht erlaubt.")
	return ""


static func contains_personal_data(text: String) -> bool:
	var lower: String = text.to_lower()
	var patterns: Array[String] = [
		"[\\w.+-]+@[\\w-]+\\.[\\w.]+",            # E-Mail
		"(\\d[ ./-]?){6,}",                       # Telefonnummern und lange Ziffernfolgen
		"(https?://|www\\.)",                     # Links
		"\\b[\\w-]+\\.(ch|com|de|net|org|io|gg|tv|li|at)\\b",  # Webadressen
		"(^|\\s)@\\w{2,}",                        # @Benutzername anderer Dienste
		"(insta|snap|discord|tiktok|whatsapp|telegram)",  # Verweise auf andere Dienste
	]
	for pattern: String in patterns:
		if RegEx.create_from_string(pattern).search(lower) != null:
			return true
	return false


static func contains_blocked_word(text: String) -> bool:
	for raw_chunk: String in chunks(text):
		var chunk: String = raw_chunk
		for harmless: String in GameData.blocked_words.allowed:
			chunk = chunk.replace(harmless, "|")
		for word: String in GameData.blocked_words.words:
			if not word.is_empty() and chunk.contains(word):
				return true
	return false


## Chat: gesperrte Wörter durch Sternchen ersetzen (der Rest bleibt stehen). Auch auseinandergezogene
## Wörter wie «I d i o t» werden ganz ersetzt.
static func censor(text: String) -> String:
	var words: PackedStringArray = text.split(" ", true)
	var run: Array[int] = []  # Folge einzelner Zeichen
	for index: int in words.size() + 1:
		var word: String = words[index] if index < words.size() else ""
		if index < words.size() and normalize(word).length() == 1:
			run.append(index)
			continue
		if run.size() >= 3:
			var joined: String = ""
			for part: int in run:
				joined += words[part]
			if contains_blocked_word(joined):
				for part: int in run:
					words[part] = "*".repeat(words[part].length())
		run.clear()
		if index < words.size() and contains_blocked_word(word):
			words[index] = "*".repeat(word.length())
	return " ".join(words)


## Teile, die geprüft werden: jedes Wort einzeln (normalisiert) und auseinandergezogene Wörter
## wie «I d i 0 t» oder «i.d.i.o.t» zusammengesetzt. Nicht der ganze Satz am Stück – sonst gäbe es
## Treffer über Wortgrenzen hinweg («Schuh redet»).
static func chunks(text: String) -> Array[String]:
	var result: Array[String] = []
	var spread: String = ""
	for raw: String in RegEx.create_from_string("[\\s]+").sub(text, " ", true).split(" ", false):
		var word: String = normalize(raw)
		if word.length() <= 1 or raw.length() >= 3 and word.length() * 2 <= raw.length():
			spread += word  # einzelne Zeichen oder mit Punkten getrennt
			continue
		if spread.length() >= 3:
			result.append(spread)
		spread = ""
		result.append(word)
	if spread.length() >= 3:
		result.append(spread)
	return result


## Kleinbuchstaben, Ersatzzeichen zurückübersetzt, nur Buchstaben.
static func normalize(text: String) -> String:
	var result: String = ""
	for character: String in text.to_lower():
		var mapped: String = LEET.get(character, character)
		if RegEx.create_from_string("\\p{L}").search(mapped) != null:
			result += mapped
	return result.replace("ä", "ae").replace("ö", "oe").replace("ü", "ue")
