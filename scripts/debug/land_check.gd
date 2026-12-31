# Prüfbefehl: Rechnet dieses System dieselbe Landschaft wie ein anderes? Server und Spiel berechnen Bäume, Steine und Höhen jeder für sich.
# Käme auf einem System etwas anderes heraus, stünde ein Baum beim Server woanders als auf dem Bildschirm.
#
#   1. auf dem Server (Docker):   docker compose run --rm spiel --land-check          schreibt spielstand/landschaft.bin
#   2. am PC, mit dieser Datei:   ScoutgameServer.console.exe --headless -- --land-check=landschaft.bin
#
# Die letzte Stelle einer Kommazahl darf verschieden sein: Linux und Windows runden cos() und Ähnliches nicht genau gleich. Anzahl und
# Reihenfolge der Bäume und Steine müssen stimmen, und nichts darf mehr als TOLERANCE verschoben sein.
class_name LandCheck
extends RefCounted

const FLAG: String = "--land-check"
const FILE_NAME: String = "landschaft.bin"
const NOTHING: int = -1
## Grösster erlaubter Unterschied (Meter).
const TOLERANCE: float = 0.001
## Dorf, Wald, Schlucht, See, offenes Land mit und ohne Dorf, sehr weit draussen.
const ZONES: Array[Vector2i] = [Vector2i(2, 2), Vector2i(1, 2), Vector2i(2, 1), Vector2i(3, 0), Vector2i(-2, 5), Vector2i(4, 1),
	Vector2i(59, -55), Vector2i(26, 3), Vector2i(-390, 120)]


## Gibt den Rückgabewert des Programms zurück (0 = gut, 1 = Unterschiede oder Fehler) oder NOTHING.
static func run(arguments: PackedStringArray) -> int:
	for argument: String in arguments:
		if argument == FLAG:
			return _write(SaveSession.choose_root().path_join(FILE_NAME))
		if argument.begins_with(FLAG + "="):
			return _compare_with(argument.trim_prefix(FLAG + "="))
	return NOTHING


static func _write(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		print("%s lässt sich nicht schreiben." % path)
		return 1
	file.store_var(_land())
	print("Landschaft von %s steht in %s." % [OS.get_name(), path])
	return 0


static func _compare_with(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		print("%s fehlt." % path)
		return 1
	var other: Dictionary = file.get_var()
	var here: Dictionary = _land()
	var result: int = 0
	for zone: Vector2i in ZONES:
		var problems: Array[String] = []
		var widest: float = _difference(here[zone], other.get(zone), str(zone), problems)
		var good: bool = problems.is_empty() and widest <= TOLERANCE
		if not good:
			result = 1
		print("  Zone %s: %s, grösster Unterschied %.6f m %s" % [zone, "gleich" if good else "VERSCHIEDEN", widest,
			", ".join(problems.slice(0, 5))])
	print("Server und Spiel rechnen dieselbe Landschaft." if result == 0 else "Die Landschaften passen nicht zusammen.")
	return result


# Alles, was der reine Server von einer Zone weiss: Höhen, Kollision, Bäume und Steine.
static func _land() -> Dictionary:
	var sampler := TerrainSampler.new(load("res://data/world/tannental.tres") as WorldData)
	var land: Dictionary = {}
	for zone: Vector2i in ZONES:
		land[zone] = ZoneBuilder.build(sampler, zone, true, 1.0, ZoneBuilder.CHUNK_SIZE, [] as Array[ScatterLayer], false)
	return land


# Grösster Abstand zweier Zahlen an derselben Stelle. Fehlt etwas oder ist es etwas anderes, steht es in «problems».
static func _difference(a: Variant, b: Variant, place: String, problems: Array[String]) -> float:
	if typeof(a) != typeof(b):
		problems.append("%s: andere Art" % place)
		return 0.0
	match typeof(a):
		TYPE_FLOAT:
			return absf(a - b)
		TYPE_VECTOR2, TYPE_VECTOR3:
			return a.distance_to(b)
		TYPE_TRANSFORM3D:
			return maxf(a.origin.distance_to(b.origin), maxf(a.basis.x.distance_to(b.basis.x), a.basis.z.distance_to(b.basis.z)))
		TYPE_DICTIONARY:
			if a.keys() != b.keys():
				problems.append("%s: andere Einträge" % place)
				return 0.0
			var widest: float = 0.0
			for key: Variant in a:
				widest = maxf(widest, _difference(a[key], b[key], "%s/%s" % [place, key], problems))
			return widest
		TYPE_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY:
			if a.size() != b.size():
				problems.append("%s: %d statt %d" % [place, b.size(), a.size()])
				return 0.0
			var widest: float = 0.0
			for i: int in a.size():
				widest = maxf(widest, _difference(a[i], b[i], "%s/%d" % [place, i], problems))
			return widest
	if a != b:
		problems.append("%s: anderer Wert" % place)
	return 0.0
