# Antwort des Servers auf eine Anfrage: Hat es geklappt? Wenn nicht: warum?
class_name RequestResult
extends RefCounted

var ok: bool = false
## Erklärung für den Spieler (bei Erfolg optional).
var message: String = ""


static func success(text: String = "") -> RequestResult:
	var result := RequestResult.new()
	result.ok = true
	result.message = text
	return result


static func failure(text: String) -> RequestResult:
	var result := RequestResult.new()
	result.ok = false
	result.message = text
	return result
