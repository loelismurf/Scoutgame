# Ein einzelnes Pferd: wem es gehört, wie es ihm geht, was es trägt und wer daran beteiligt ist.
# Auf dem Server das Original (HorseService), beim Client eine Kopie zum Anzeigen (Client.get_horses).
#
# Wie gut es läuft (Tempo, Ausdauer, Wendigkeit) rechnen Server und Client mit denselben Funktionen unten aus:
# Rasse × Pflege × Zubehör × Vertrauen.
class_name HorseRecord
extends RefCounted

## Eigenes Pferd, Mietpferd oder Beteiligung an einem Pferd des Stalls.
const OWNED: String = "owned"
const RENTAL: String = "rental"
const SHARED: String = "share"
const SCHRITT: int = 0
const TRAB: int = 1
const GALOPP: int = 2
const RENNGALOPP: int = 3
const CARE_KEYS: Array[String] = ["food", "clean", "hooves"]
## Mit einem Halfter kann man führen, aber nicht traben. Wirklich zum Reiten sind die Zäume mit Zügeln.
const HALTER_MESH: String = "halter"

var id: String = ""
var breed: String = ""
var horse_name: String = ""
var kind: String = OWNED
## Konto der Person, die es hat: Eigentümerin, Mieter oder Reitbeteiligung (bei kind = share).
var holder: String = ""
## Aus welchem Angebot eines Stalls es stammt (nur Miete und Beteiligung am Stallpferd).
var stock_key: String = ""
## Pflege (0–1).
var food: float = 1.0
var clean: float = 1.0
var hooves: float = 1.0
var bond: float = 0.0
## Platz am Pferd → TackData.id.
var tack: Dictionary = {}
## Inserat für eine Reitbeteiligung: {days: [Wochentage 0–6], fee, since}. Leer = kein Inserat.
var offer: Dictionary = {}
## Laufende Reitbeteiligung: {account, name, days, fee, paid_day, cared_day}. account leer = jemand aus dem Dorf.
var share: Dictionary = {}
## Ende der Miete (Spielminuten seit Beginn der Welt).
var until: float = 0.0
## Beiträge, die noch nicht ausbezahlt sind, weil die Eigentümerin nicht da war (Batzen).
var earnings: int = 0


func to_dict() -> Dictionary:
	return {"id": id, "breed": breed, "name": horse_name, "kind": kind, "holder": holder, "stock_key": stock_key,
		"food": snappedf(food, 0.001), "clean": snappedf(clean, 0.001), "hooves": snappedf(hooves, 0.001), "bond": snappedf(bond, 0.0001),
		"tack": tack.duplicate(), "offer": offer.duplicate(true), "share": share.duplicate(true), "until": until, "earnings": earnings}


## null, wenn die Daten kein brauchbares Pferd ergeben (z. B. Rasse gibt es nicht mehr).
static func from_dict(data: Dictionary) -> HorseRecord:
	if GameData.get_breed(String(data.get("breed", ""))) == null or String(data.get("id", "")).is_empty():
		return null
	var record := HorseRecord.new()
	record.id = String(data["id"])
	record.breed = String(data["breed"])
	record.horse_name = String(data.get("name", ""))
	record.kind = String(data.get("kind", OWNED))
	record.holder = String(data.get("holder", ""))
	record.stock_key = String(data.get("stock_key", ""))
	for key: String in CARE_KEYS:
		record.set(key, clampf(float(data.get(key, 1.0)), 0.0, 1.0))
	record.bond = clampf(float(data.get("bond", 0.0)), 0.0, 1.0)
	for slot: Variant in data.get("tack", {}):
		var piece: TackData = GameData.get_tack(String(data["tack"][slot]))
		if piece != null and StringName(String(slot)) in piece.slots:
			record.tack[String(slot)] = piece.id
	record.offer = _with_days(data.get("offer", {}))
	record.share = _with_days(data.get("share", {}))
	record.until = float(data.get("until", 0.0))
	record.earnings = int(data.get("earnings", 0))
	return record


# JSON kennt nur Kommazahlen: Wochentage und Beträge wieder ganz machen.
static func _with_days(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	if result.has("days"):
		result["days"] = (result["days"] as Array).map(func(day: Variant) -> int: return int(day))
	for key: String in ["fee", "paid_day", "cared_day"]:
		if result.has(key):
			result[key] = int(result[key])
	return result


func get_breed() -> HorseBreed:
	return GameData.get_breed(breed)


## Was HorseVisual zum Zeigen braucht.
func look() -> Dictionary:
	return {"breed": breed, "tack": tack.duplicate(), "clean": snappedf(clean, 0.05)}


# --------------------------------------------------------------------------------------------
# Wie gut es läuft
# --------------------------------------------------------------------------------------------

## Angelegtes Zubehör, jedes Stück einmal.
func worn() -> Array[TackData]:
	var result: Array[TackData] = []
	for slot: String in tack:
		var piece: TackData = GameData.get_tack(tack[slot])
		if piece != null and not piece in result:
			result.append(piece)
	return result


## Summe einer Wirkung (TackData.EFFECTS) von allem, was es trägt, und der Reitkleidung der Person (own_tack).
func effect(key: StringName, own_tack: Array[String] = []) -> float:
	var total: float = 0.0
	for piece: TackData in worn():
		total += piece.effect(key)
	return total + personal_effect(key, own_tack)


## Wirkung von Putzzeug und Reitkleidung, die jemand besitzt. Von jeder Wirkung zählt nur das beste Stück.
static func personal_effect(key: StringName, own_tack: Array[String]) -> float:
	var best: float = 0.0
	for tack_id: String in own_tack:
		var piece: TackData = GameData.get_tack(tack_id)
		if piece != null and not piece.is_worn():
			best = maxf(best, piece.effect(key))
	return best


func has_saddle() -> bool:
	return tack.has("saddle")


func has_reins() -> bool:
	var piece: TackData = GameData.get_tack(String(tack.get("bridle", "")))
	return piece != null and not HALTER_MESH in piece.meshes


## Schnellste Gangart: ohne Zügel Schritt, ohne Sattel Trab; müde, hungrige Pferde mögen nicht galoppieren.
func max_gait() -> int:
	if not has_reins():
		return SCHRITT
	if not has_saddle() or minf(food, hooves) < GameData.riding.tired_below:
		return TRAB
	return RENNGALOPP


## Tempo einer Gangart (m/s). Rasse und Zubehör wirken im Galopp ganz, im Trab halb.
func gait_speed(gait: int, own_tack: Array[String] = []) -> float:
	var factor: float = get_breed().speed * (1.0 + effect(&"speed", own_tack))
	var share_of_gait: float = [0.0, 0.5, 1.0, 1.0][gait]
	return GameData.riding.gait_speeds[gait] * lerpf(1.0, factor, share_of_gait)


## Sekunden Renngalopp mit voller Ausdauer. Gute Pflege und Vertrauen helfen.
func stamina_seconds(own_tack: Array[String] = []) -> float:
	var care: float = lerpf(0.6, 1.0, (food + hooves) * 0.5)
	return GameData.riding.stamina_seconds * get_breed().stamina * care \
		* (1.0 + effect(&"stamina", own_tack)) * (1.0 + bond * GameData.riding.bond_stamina)


func recover_seconds(own_tack: Array[String] = []) -> float:
	return GameData.riding.recover_seconds / (1.0 + effect(&"recover", own_tack))


func turn_factor(own_tack: Array[String] = []) -> float:
	return get_breed().agility * (1.0 + effect(&"turn", own_tack))


func jump_velocity(own_tack: Array[String] = []) -> float:
	return GameData.riding.jump_velocity * sqrt(get_breed().jump * (1.0 + effect(&"jump", own_tack)))


func is_well_kept() -> bool:
	return minf(food, minf(clean, hooves)) >= GameData.riding.well_kept_from


## Nächster Reittag ab heute (Wochentag 0–6) – oder -1, wenn es keine Reittage gibt.
static func next_day(days: Array, today: int) -> int:
	for ahead: int in 7:
		if (today + ahead) % 7 in days:
			return (today + ahead) % 7
	return -1
