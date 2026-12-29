# Das Landbuch eines Abenteuers: Was vom Land schon jemand gesehen hat, bleibt für immer so – auch wenn das Spiel später neue Gegenden
# bekommt oder jemand an den Werten dreht (E-135).
#
# Darin steht:
# - rules:   die allgemeinen Werte aus wildland.tres (Dorfabstand, Strassen, Namen …), so wie sie beim Start des Abenteuers waren.
# - kinds:   jede Gegend (LandRegion), die in diesem Abenteuer vorkommt, mit allen Werten. Ändert jemand die Datei einer Gegend, kommt
#            die neue Fassung dazu, die alte bleibt.
# - today:   welche davon das Spiel heute kennt. Nur diese kommen in Quadrate, in denen noch niemand war.
# - squares: welche Gegend in welchem Quadrat liegt. Eingetragen wird, sobald jemand in die Nähe kommt (remember).
#
# Der Server führt das Buch, speichert es (world.json, «land») und gibt es allen, die beitreten. Während des Spiels muss er nichts
# nachliefern: Was noch nicht im Buch steht, losen alle aus denselben Angaben gleich aus (LandRegions.draw).
class_name LandBook
extends RefCounted

## Diese Werte aus WildlandData gehören nicht zum Land: Leute, Tiere, Erfahrung, Preise. Sie gelten immer so, wie sie in data/ stehen.
const NOT_LAND: Array[StringName] = [&"regions", &"region_xp", &"discovery_xp", &"villagers", &"village_animals", &"traders", &"wanted_items",
	&"wanted_price_factor", &"alpine_animals", &"village_pets", &"herds_per_village", &"herd_size"]
## Nachgeschaut wird einmal pro Block dieser Grösse. Es sind dieselben Blöcke wie auf der Karte.
const BLOCK: float = ExploredMap.CHUNK_METERS

var rules: Dictionary = {}
var kinds: Array[Dictionary] = []
var today: Array[int] = []
var squares: Dictionary[Vector2i, int] = {}

var _looked_at: Dictionary[Vector2i, bool] = {}


## Bringt das Buch auf den Stand des Spiels: Neue und geänderte Gegenden kommen dazu, Eingetragenes bleibt. Nur auf dem Server und
## bevor die Welt entsteht.
func renew(wildland: WildlandData) -> void:
	rules.merge(LandValues.read(wildland, NOT_LAND))  # nur, was noch fehlt
	if wildland.regions.is_empty():
		return
	today.clear()
	for region: LandRegion in wildland.regions:
		today.append(_number_of(LandValues.read(region)))
	_drop_unused_kinds()


# Nummer dieser Gegend im Buch. Steht sie noch nicht darin, kommt sie dazu.
func _number_of(kind: Dictionary) -> int:
	var number: int = kinds.find(kind)
	if number < 0:
		number = kinds.size()
		kinds.append(kind)
	return number


# Alte Fassungen, die in keinem Quadrat vorkommen, fallen weg. Die übrigen rücken auf.
func _drop_unused_kinds() -> void:
	var used: Array[int] = squares.values()
	var kept: Array[Dictionary] = []
	var new_numbers: Dictionary[int, int] = {}
	for number: int in kinds.size():
		if today.has(number) or used.has(number):
			new_numbers[number] = kept.size()
			kept.append(kinds[number])
	kinds = kept
	today.assign(today.map(func(number: int) -> int: return new_numbers[number]))
	for square: Vector2i in squares:
		squares[square] = new_numbers[squares[square]]


## Setzt die Werte aus dem Buch in eine Kopie der Einstellungen ein.
func apply_to(config: WildlandData) -> void:
	LandValues.write(rules, config)
	var regions: Array[LandRegion] = []
	for kind: Dictionary in kinds:
		var region := LandRegion.new()
		LandValues.write(kind, region)
		regions.append(region)
	config.regions = regions


## Hier ist gerade jemand: Alles, wovon das Land ringsum abhängt, steht ab jetzt fest. planner: der Planer, der mit diesem Buch rechnet.
func remember(place: WorldPosition, planner: WildPlanner) -> void:
	remember_block(Vector2i(floori(place.x / BLOCK), floori(place.z / BLOCK)), planner)


## Dasselbe für einen ganzen Block (gezählt wie in ExploredMap).
func remember_block(block: Vector2i, planner: WildPlanner) -> void:
	if _looked_at.has(block) or today.is_empty():
		return
	_looked_at[block] = true
	for square: Vector2i in planner.regions.new_cells_around((block.x + 0.5) * BLOCK, (block.y + 0.5) * BLOCK, planner.influence_reach() + BLOCK, squares):
		squares[square] = planner.regions.kind_in(square)


## Was im offenen Land nicht im Buch steht (NOT_LAND). Damit rechnet jeder Rechner nach seinen eigenen Dateien.
static func values_outside(wildland: WildlandData) -> Dictionary:
	var values: Dictionary = LandValues.read(wildland, [&"regions"])
	for name: String in values.keys():
		if not NOT_LAND.has(StringName(name)):
			values.erase(name)
	return values


## Modelle, die es in diesem Spiel nicht gibt (leer = alle da). Dann hat der Server einen anderen Stand.
func missing_models() -> PackedStringArray:
	var result: PackedStringArray = []
	for path: String in LandValues.models_in([rules, kinds]):
		if not ResourceLoader.exists(path):
			result.append(path)
	return result


## Kurze Prüfsumme über alles, was das Land ausmacht. Quadrate zählen nur, wenn heute etwas anderes ausgelost würde: Wer weiterläuft
## und dabei Quadrate einträgt, hat immer noch dasselbe Land.
func fingerprint(land_seed: int) -> String:
	var special: Array[Array] = []
	for square: Vector2i in squares:
		if squares[square] != today[LandRegions.draw(land_seed, square, today.size())]:
			special.append([square.x, square.y, squares[square]])
	special.sort()
	return JSON.stringify([rules, kinds, today, special]).sha256_text().left(12)


func to_dict() -> Dictionary:
	var written: Dictionary = {}
	for square: Vector2i in squares:
		written["%d,%d" % [square.x, square.y]] = squares[square]
	return {"rules": rules, "kinds": kinds, "today": today, "squares": written}


## null = kein brauchbares Buch.
static func from_dict(data: Variant) -> LandBook:
	if not data is Dictionary or not data.get("rules") is Dictionary or not data.get("kinds") is Array or not data.get("today") is Array:
		return null
	var book := LandBook.new()
	book.rules = data.rules
	for kind: Variant in data.kinds:
		if not kind is Dictionary:
			return null
		book.kinds.append(kind)
	for number: Variant in data.today:
		if not book._has_kind(number):
			return null
		book.today.append(int(number))
	if book.today.is_empty() != book.kinds.is_empty():
		return null
	var written: Dictionary = data.squares if data.get("squares") is Dictionary else {}
	for key: Variant in written:
		var parts: PackedStringArray = String(key).split(",")
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int() and book._has_kind(written[key]):
			book.squares[Vector2i(int(parts[0]), int(parts[1]))] = int(written[key])
	return book


func _has_kind(number: Variant) -> bool:
	return (number is int or number is float) and number >= 0 and number < kinds.size()
