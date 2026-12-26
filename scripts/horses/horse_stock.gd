# Welche Pferde in einem Stall stehen: zum Kaufen, zum Mieten und für eine Reitbeteiligung.
# Aus der Kennung des Stalls ausgerechnet, darum überall und immer gleich – nichts davon muss gespeichert werden.
# Anzahl, Namen und Preise: data/balancing/riding.tres; Rassen: data/horses/.
class_name HorseStock
extends RefCounted

const SALE: String = "sale"
const RENT: String = "rent"
const SHARE: String = "share"


## Alle Angebote dieser Art. Jedes: {key, stable, kind, breed, name, price} – bei «share» dazu days und fee.
static func offers(stable_id: String, kind: String) -> Array[Dictionary]:
	var config: RidingConfig = GameData.riding
	var counts: Dictionary = {SALE: config.for_sale, RENT: config.for_rent, SHARE: config.for_share}
	var breeds: Array[HorseBreed] = GameData.get_all_breeds()
	var random := RandomNumberGenerator.new()
	random.seed = hash("stall:" + stable_id)
	var names: Array[String] = config.horse_names.duplicate()
	var result: Array[Dictionary] = []
	var first_breed: int = random.randi_range(0, breeds.size() - 1)
	var index: int = 0
	for of_kind: String in [SALE, RENT, SHARE]:
		for number: int in counts[of_kind]:
			# Reihum durch die Rassen: In einem Stall stehen möglichst verschiedene.
			var breed: HorseBreed = breeds[(first_breed + index * 3) % breeds.size()]
			var horse_name: String = names.pop_at(random.randi_range(0, names.size() - 1))
			var entry: Dictionary = {"key": "%s/%s/%d" % [stable_id, of_kind, number], "stable": stable_id, "kind": of_kind,
				"breed": breed.id, "name": horse_name, "price": breed.price if of_kind == SALE else config.rent_price}
			if of_kind == SHARE:
				var day_count: int = clampi(2 + number, config.share_days_range.x, config.share_days_range.y)
				var days: Array[int] = []
				var first_day: int = random.randi_range(0, 6)
				for day: int in day_count:
					days.append((first_day + floori(day * 7.0 / day_count)) % 7)
				days.sort()
				entry["days"] = days
				entry["fee"] = clampi(random.randi_range(3, 6), config.share_fee_range.x, config.share_fee_range.y)
				entry["price"] = entry["fee"]
			index += 1
			if of_kind == kind:
				result.append(entry)
	return result


## Das Angebot mit diesem Schlüssel, z. B. «lindwil/sale/0». Leer = gibt es nicht.
static func find(key: String) -> Dictionary:
	var parts: PackedStringArray = key.rsplit("/", true, 2)
	if parts.size() == 3:
		for entry: Dictionary in offers(parts[0], parts[1]):
			if entry["key"] == key:
				return entry
	return {}


## Pferde, die man vor dem Stall sieht (eine bunte Auswahl).
static func visible_horses(stable_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.append_array(offers(stable_id, SALE))
	result.append_array(offers(stable_id, SHARE))
	result.append_array(offers(stable_id, RENT))
	return result.slice(0, GameData.riding.visible_horses)
