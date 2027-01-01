# Wer darf neu auf diesen Server? Datei access.json im Speicherordner.
#
# Für ein neues Konto braucht es den Einladungscode, ausser der Server ist offen. Wer schon ein Konto hat, meldet sich einfach an –
# der Code darf also jederzeit erneuert werden, ohne jemanden auszusperren.
# Der Code steht lesbar in der Datei, weil der Host ihn im Pausenmenü nachschauen und weitergeben können muss.
#
# Kommandozeile (Host und reiner Server):
#   -- --open                 dieses Mal ohne Einladungscode
#   -- --new-invite           neuen Code erzeugen, der alte gilt nicht mehr
#   -- --invite-code=FUCHS234 diesen Code verwenden (z. B. für Tests)
class_name ServerAccess
extends RefCounted

const FILE: String = "access.json"
## Ohne Zeichen, die man beim Abschreiben verwechselt (0/O, 1/I/L).
const ALPHABET: String = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 8
const OPEN_FLAG: String = "--open"
const NEW_FLAG: String = "--new-invite"
const CODE_FLAG: String = "--invite-code="

## Brauchen neue Leute einen Code?
var invite_required: bool = true
var code: String = ""


func _init() -> void:
	renew()


static func from_dict(data: Dictionary) -> ServerAccess:
	var access := ServerAccess.new()
	access.invite_required = bool(data.get("invite_required", true))
	var saved: String = normalize(String(data.get("code", "")))
	if saved.length() == CODE_LENGTH:
		access.code = saved
	return access


func to_dict() -> Dictionary:
	return {"save_version": SaveStore.SAVE_VERSION, "invite_required": invite_required, "code": code}


func renew() -> void:
	code = ""
	while code.length() < CODE_LENGTH:
		var value: int = Crypto.new().generate_random_bytes(1)[0]
		if value < 256 - 256 % ALPHABET.length():  # sonst kämen die ersten Zeichen häufiger vor
			code += ALPHABET[value % ALPHABET.length()]


func apply_arguments(arguments: PackedStringArray) -> void:
	for argument: String in arguments:
		if argument == OPEN_FLAG:
			invite_required = false
		elif argument == NEW_FLAG:
			renew()
		elif argument.begins_with(CODE_FLAG):
			var wanted: String = normalize(argument.trim_prefix(CODE_FLAG))
			if wanted.length() == CODE_LENGTH:
				code = wanted
			else:
				push_error("ServerAccess: Ein Einladungscode hat %d Zeichen (Buchstaben und Ziffern)." % CODE_LENGTH)


## Darf jemand ohne Konto mit diesem Code herein?
func admits(entered: String) -> bool:
	return not invite_required or normalize(entered) == code


## Zum Weitergeben: «FUCH-S234».
func shown_code() -> String:
	return code.left(4) + "-" + code.substr(4)


## Gross-/Kleinschreibung, Leerzeichen und Striche sind beim Eintippen egal.
static func normalize(text: String) -> String:
	var result: String = ""
	for character: String in text.left(40).to_upper():
		if (character >= "A" and character <= "Z") or (character >= "0" and character <= "9"):
			result += character
	return result
