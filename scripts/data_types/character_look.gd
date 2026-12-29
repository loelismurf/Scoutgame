# Aussehen einer Spielfigur: Statur, Gesicht, Hautton, Haare und Kleider (nur Nummern und Schlüssel, keine Bilder).
#
# Gespeichert wird es im Profil dieses Rechners (ClientProfile) und beim Beitreten an den Server geschickt.
# from_dict prüft alles: Unbekannte Werte aus alten Ständen oder von fremden Programmen werden zum Standard.
# Standard-Aussehen: data/looks/default_look.tres. Auswahlmöglichkeiten: data/looks/options.tres, data/looks/garments/.
class_name CharacterLook
extends Resource

@export var body: int = 0
@export var face: int = 0
@export var skin: int = 0
@export var hair: String = ""
@export var hair_color: int = 0
@export var eyes: int = 0
## Uniform der Stufe (UniformData.id). Man sieht sie, wenn die Figur ein Pfadihemd trägt.
@export var uniform: String = ""
## Abzeichen am linken Ärmel (BadgeData.id einer Etappe), leer = keines. Das wählt niemand: Es kommt von den erledigten
## Aufgaben (PlayerState.fit_look) und steht nicht im Profil.
@export var step_badge: String = ""
## Platz → id des Kleidungsstücks. Fehlt ein Platz, ist er leer.
@export var garments: Dictionary[StringName, String] = {}


func to_dict() -> Dictionary:
	var worn: Dictionary = {}
	for slot: StringName in garments:
		worn[String(slot)] = garments[slot]
	return {"body": body, "face": face, "skin": skin, "hair": hair, "hair_color": hair_color, "eyes": eyes,
		"uniform": uniform, "step_badge": step_badge, "garments": worn}


static func from_dict(data: Dictionary) -> CharacterLook:
	var options: LookOptions = GameData.look_options
	var look: CharacterLook = GameData.default_look.duplicate(true) as CharacterLook
	look.body = _index(data.get("body"), options.body_shapes.size(), look.body)
	look.face = _index(data.get("face"), options.face_icons.size(), look.face)
	look.skin = _index(data.get("skin"), options.skin_colors.size(), look.skin)
	look.hair_color = _index(data.get("hair_color"), options.hair_colors.size(), look.hair_color)
	if data.get("hair") is String and data["hair"] in options.hair_ids:
		look.hair = data["hair"]
	look.eyes = _index(data.get("eyes"), options.eye_colors.size(), look.eyes)
	if data.get("uniform") is String and GameData.get_uniform(data["uniform"]) != null:
		look.uniform = data["uniform"]
	var badge: BadgeData = GameData.get_badge(data["step_badge"]) if data.get("step_badge") is String else null
	if badge != null and badge.is_step():
		look.step_badge = badge.id
	if not data.get("garments") is Dictionary:
		return look
	var worn: Dictionary = data["garments"]
	for slot: StringName in options.slots:
		var wanted: Variant = worn.get(String(slot), "")
		var garment: GarmentData = GameData.get_garment(wanted) if wanted is String else null
		if garment != null and garment.slot == slot:
			look.garments[slot] = garment.id
		elif not slot in options.required_slots:
			look.garments.erase(slot)
	return look


## Zieht ein Stück an. Leere id = Platz frei machen (ausser bei Plätzen, die nie leer sind).
func wear(slot: StringName, garment_id: String) -> void:
	if not garment_id.is_empty():
		garments[slot] = garment_id
	elif not slot in GameData.look_options.required_slots:
		garments.erase(slot)


# Zahlen kommen aus JSON als Kommazahl.
static func _index(value: Variant, count: int, fallback: int) -> int:
	if not (value is int or value is float) or not is_finite(float(value)):
		return fallback
	return int(value) if int(value) >= 0 and int(value) < count else fallback
