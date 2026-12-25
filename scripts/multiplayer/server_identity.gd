# Der «Ausweis» eines Servers: ein Schlüsselpaar, das im Speicherordner liegt (server.json) und mit ihm umzieht.
#
# Wozu: Mitspieler merken sich ihren Zugangsschlüssel pro Server. Eine IP-Adresse taugt dafür nicht, sie ändert
# sich. Die Kennung (id, aus dem öffentlichen Schlüssel berechnet) bleibt gleich, egal wo der Server läuft.
#
# Warum ein Schlüsselpaar und nicht nur eine Nummer: Eine Nummer könnte jeder nachmachen und sich so fremde
# Zugangsschlüssel schicken lassen. Hier muss der Server eine zufällige Frage des Clients unterschreiben – das kann
# nur, wer den privaten Schlüssel hat.
class_name ServerIdentity
extends RefCounted

const FILE: String = "server.json"
const KEY_BITS: int = 2048
const QUESTION_BYTES: int = 32
# Steht vor jeder Frage, damit eine Unterschrift nie für etwas anderes gebraucht werden kann.
const PURPOSE: String = "scoutgame-server:"

var _key: CryptoKey


## Neuer Ausweis (beim ersten Start eines Servers).
static func create() -> ServerIdentity:
	var identity := ServerIdentity.new()
	identity._key = Crypto.new().generate_rsa(KEY_BITS)
	return identity


## Gespeicherter Ausweis oder null, wenn die Daten nicht passen.
static func from_dict(data: Dictionary) -> ServerIdentity:
	var pem: String = String(data.get("private_key", ""))
	var identity := ServerIdentity.new()
	identity._key = CryptoKey.new()
	if pem.is_empty() or identity._key.load_from_string(pem) != OK:
		return null
	return identity


func to_dict() -> Dictionary:
	return {"save_version": SaveStore.SAVE_VERSION, "private_key": _key.save_to_string()}


func public_key() -> String:
	return _key.save_to_string(true)


## Unterschrift unter die Frage eines Clients. Leer, wenn die Frage nicht die richtige Länge hat.
func sign_question(question: PackedByteArray) -> PackedByteArray:
	if question.size() != QUESTION_BYTES:
		return PackedByteArray()
	return Crypto.new().sign(HashingContext.HASH_SHA256, _digest(question), _key)


# --- Client -----------------------------------------------------------------------------------

## Zufällige Frage, bei jedem Beitreten eine neue (eine alte Antwort nützt also niemandem).
static func new_question() -> PackedByteArray:
	return Crypto.new().generate_random_bytes(QUESTION_BYTES)


## Kennung des Servers, wenn er die Frage richtig unterschrieben hat, sonst "".
static func verified_id(public_key_text: String, question: PackedByteArray, signature: PackedByteArray) -> String:
	var key := CryptoKey.new()
	if question.size() != QUESTION_BYTES or signature.is_empty() or not public_key_text.begins_with("-----BEGIN PUBLIC KEY-----") \
			or key.load_from_string(public_key_text, true) != OK:
		return ""
	if not Crypto.new().verify(HashingContext.HASH_SHA256, _digest(question), signature, key):
		return ""
	return public_key_text.sha256_text()


static func _digest(question: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(PURPOSE.to_utf8_buffer())
	context.update(question)
	return context.finish()
