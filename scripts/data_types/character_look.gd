# Aussehen einer Spielfigur: Statur, Gesicht, Hautton, Haare und Kleider (nur Nummern und Schlüssel, keine Bilder).
#
# Gespeichert wird es beim Spielstand der Person (PlayerState.look): auf dem Server beim Konto, im Sologame auf diesem Gerät.
# from_dict prüft alles: Unbekannte Werte aus alten Ständen oder von fremden Programmen werden zum Standard.
# Standard-Aussehen: data/looks/default_look.tres. Auswahlmöglichkeiten: data/looks/options.tres, data/looks/garments/.
class_name CharacterLook
extends Resource

## Nummer in LookOptions.gender_names (Männlich, Weiblich, Divers).
@export var gender: int = 2
@export var body: int = 0
@export var face: int = 0
@export var skin: int = 0
@export var hair: String = ""
@export var hair_color: int = 0
@export var eyes: int = 0
## Uniform (UniformData.id). Sie gehört zur Stufe der Person, PlayerState.fit_look lässt keine andere zu. Man sieht sie, wenn die
## Figur ein Pfadihemd trägt. Aus der Stufe folgt auch, wie erwachsen die Figur gebaut ist (LookOptions.stage_growth).
@export var uniform: String = ""
## Abzeichen am linken Ärmel (BadgeData.id einer Etappe), leer = keines. Das wählt niemand: Es kommt von den erledigten
## Aufgaben (PlayerState.fit_look).
@export var step_badge: String = ""
## Platz → id des Kleidungsstücks. Fehlt ein Platz, ist er leer.
@export var garments: Dictionary[StringName, String] = {}
## Platz → gewählte Farbe des Stücks (Nummer in LookOptions.colors_for). Fehlt ein Platz, ist das Stück so, wie es gemalt ist.
@export var colors: Dictionary[StringName, int] = {}


func to_dict() -> Dictionary:
	var worn: Dictionary = {}
	for slot: StringName in garments:
		worn[String(slot)] = garments[slot]
	var dyed: Dictionary = {}
	for slot: StringName in colors:
		dyed[String(slot)] = colors[slot]
	return {"gender": gender, "body": body, "face": face, "skin": skin, "hair": hair, "hair_color": hair_color, "eyes": eyes,
		"uniform": uniform, "step_badge": step_badge, "garments": worn, "colors": dyed}


static func from_dict(data: Dictionary) -> CharacterLook:
	var options: LookOptions = GameData.look_options
	var look: CharacterLook = GameData.default_look.duplicate(true) as CharacterLook
	look.gender = _index(data.get("gender"), options.gender_names.size(), look.gender)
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
	var dyed: Variant = data.get("colors")
	for slot: StringName in look.garments:
		var count: int = options.colors_for(GameData.get_garment(look.garments[slot])).size()
		var color: int = _index((dyed as Dictionary).get(String(slot)), count, 0) if dyed is Dictionary else 0
		if color > 0:
			look.colors[slot] = color
	return look


## Zieht ein Stück an. Leere id = Platz frei machen (ausser bei Plätzen, die nie leer sind).
func wear(slot: StringName, garment_id: String) -> void:
	if not garment_id.is_empty():
		garments[slot] = garment_id
	elif not slot in GameData.look_options.required_slots:
		garments.erase(slot)


## Netz des Hosenbunds, wenn man ihn sieht. Leer, wenn etwas darüberfällt oder die Hose keine Ösen hat.
func visible_waistband() -> String:
	var waistband: String = ""
	for garment_id: String in garments.values():
		var garment: GarmentData = GameData.get_garment(garment_id)
		if garment != null and garment.covers_belt:
			return ""
		if garment != null and not garment.waistband.is_empty():
			waistband = garment.waistband
	return waistband


## Einen Gürtel sieht man nur, wenn er durch Ösen läuft und nichts darüberfällt.
func hides_belt() -> bool:
	return visible_waistband().is_empty()


## Gewählte Farbe des Stücks auf diesem Platz. Durchsichtig = keine gewählt oder nicht färbbar.
func color_of(slot: StringName) -> Color:
	var garment: GarmentData = GameData.get_garment(garments.get(slot, ""))
	var choices: Array[Color] = GameData.look_options.colors_for(garment) if garment != null else [] as Array[Color]
	var index: int = colors.get(slot, 0)
	return choices[index] if index > 0 and index < choices.size() else Color.TRANSPARENT


# Zahlen kommen aus JSON als Kommazahl.
static func _index(value: Variant, count: int, fallback: int) -> int:
	if not (value is int or value is float) or not is_finite(float(value)):
		return fallback
	return int(value) if int(value) >= 0 and int(value) < count else fallback
