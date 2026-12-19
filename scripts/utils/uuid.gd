# Erzeugt zufällige, weltweit eindeutige IDs (UUID Version 4), z. B. für gebaute Objekte.
# Siehe Persistenzmodell: Objekt-IDs erzeugt immer der Server, nie der Client.
class_name Uuid
extends RefCounted


static func v4() -> String:
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 0x0f) | 0x40  # Version 4
	bytes[8] = (bytes[8] & 0x3f) | 0x80  # Variante RFC 4122
	var hex: String = bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4),
		hex.substr(16, 4), hex.substr(20, 12)]
