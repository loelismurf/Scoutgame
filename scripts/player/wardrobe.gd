# Kleiderschrank einer Person: welche Kleidungsstücke sie besitzt. Gehört zum Zustand auf dem Server (PlayerState).
# Stücke ohne Preis und ohne «unlock_hint» hat jede Person von Anfang an (GarmentData.is_starter).
class_name Wardrobe
extends RefCounted

## Gekaufte und geschenkte Stücke (GarmentData.id), ohne die vom Anfang.
var owned: Array[String] = []
## Spielstand von früher, als alle Kleider frei waren: Was die Figur beim nächsten Mal trägt, darf sie behalten.
var keeps_next_look: bool = false


func has(garment_id: String) -> bool:
	var garment: GarmentData = GameData.get_garment(garment_id)
	return garment != null and (garment.is_starter() or garment_id in owned)


## Gibt false zurück, wenn das Stück schon da ist oder es das nicht gibt.
func add(garment_id: String) -> bool:
	if has(garment_id) or GameData.get_garment(garment_id) == null:
		return false
	owned.append(garment_id)
	return true


## Dieses Aussehen, aber nur mit Stücken aus dem Schrank. Fehlt etwas, kommt das Standard-Stück oder nichts.
func fit(look: CharacterLook) -> CharacterLook:
	var result: CharacterLook = look.duplicate(true) as CharacterLook
	for slot: StringName in look.garments:
		if not has(look.garments[slot]):
			result.garments.erase(slot)
			if slot in GameData.look_options.required_slots:
				result.garments[slot] = GameData.default_look.garments[slot]
	return result


## Übernimmt bei alten Spielständen einmal, was die Figur trägt. Gibt true zurück, wenn etwas dazukam.
func adopt(look: CharacterLook) -> bool:
	if not keeps_next_look:
		return false
	keeps_next_look = false
	var before: int = owned.size()
	for garment_id: String in look.garments.values():
		add(garment_id)
	return owned.size() > before


func to_dict() -> Dictionary:
	return {"owned": owned.duplicate(), "keeps_next_look": keeps_next_look}


## data null = Spielstand ohne Kleiderschrank.
func load_from_dict(data: Variant) -> void:
	owned.clear()
	keeps_next_look = not data is Dictionary
	if data is Dictionary:
		keeps_next_look = bool((data as Dictionary).get("keeps_next_look", false))
		for garment_id: Variant in (data as Dictionary).get("owned", []):
			if garment_id is String:
				add(garment_id)
