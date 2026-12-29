# Das offene Land rund um das Tannental: Hügel, Wälder, Seen und Dörfer, die das Spiel selbst erfindet.
# Datei: data/world/wildland.tres (WorldData.wildland). Gerechnet wird in WildPlanner.
#
# Nichts davon ist zufällig im Sinn von «jedes Mal anders»: Der gleiche «seed» und dieselben Werte ergeben auf jedem Rechner dieselbe
# Landschaft. Darum muss sie weder gespeichert noch an die Mitspieler übertragen werden. Jedes Abenteuer hat seinen eigenen «seed»
# (LandKey); der hier gilt für Tests und als Ausgangswert.
#
# Wer hier etwas ändert, ändert nur neue Abenteuer: Bestehende behalten die Werte, mit denen sie begonnen haben (LandBook). Ausgenommen
# sind Leute, Tiere, Erfahrung und Preise (LandBook.NOT_LAND). Neue Gegenden kommen auch in bestehende, aber nur, wo noch niemand war.
class_name WildlandData
extends Resource

## Bis hierher ging die Welt vor E-133. In älteren Abenteuern beginnen die Gegenden erst dahinter, damit niemandem das Land unter
## seinem Haus verrutscht.
const OLD_WORLD_EDGE: float = 62_000.0

@export var seed: int = 4711

@export_group("Gegenden")
## Arten von Gegenden (data/world/regions/): Seenland, Hochalpen … Wie sie verteilt sind, steht in LandRegions.
@export var regions: Array[LandRegion] = []
## So gross ist eine Gegend etwa, von einer Seite zur anderen.
@export_range(2000.0, 50000.0, 500.0, "suffix:m") var region_size: float = 10_000.0
## Bis zu dieser Entfernung vom Tannental sieht alles aus wie zu Hause.
@export_range(1000.0, 100000.0, 500.0, "suffix:m") var regions_from: float = 6000.0
## Auf diesem Streifen gehen zwei Gegenden ineinander über.
@export_range(500.0, 5000.0, 100.0, "suffix:m") var region_blend: float = 2400.0
## Erfahrung, wenn man eine Gegend zum ersten Mal betritt.
@export_range(0, 200) var region_xp: int = 30

@export_group("Gelände")
## Grosse Hügel und Täler (langsames Rauschen) und ihre Höhe.
@export var hill_noise: FastNoiseLite
@export_range(0.0, 200.0, 1.0, "suffix:m") var hill_amplitude: float = 42.0
## Auf diesem Streifen hinter dem Rand des Tannentals gehen die Hügel weich los.
@export_range(10.0, 1000.0, 10.0, "suffix:m") var blend_width: float = 260.0
## Bahnlinie (z), sie führt von einem Ende der Welt zum anderen. Links und rechts davon bleibt das Land flach.
@export var rail_z: float = 212.0
@export_range(0.0, 200.0, 1.0, "suffix:m") var rail_flat_width: float = 25.0
@export_range(1.0, 500.0, 1.0, "suffix:m") var rail_blend_width: float = 170.0
## Hohe Gegenden (LandRegion.ground_height) steigen auf diesem Streifen neben der Bahn an.
@export_range(50.0, 2000.0, 10.0, "suffix:m") var rail_lift_width: float = 600.0

@export_group("Wald")
## Grosse Wälder und offene Flächen: Wald steht, wo das Rauschen über dem Schwellwert liegt.
@export var forest_noise: FastNoiseLite
@export_range(-1.0, 1.0, 0.01) var forest_threshold: float = 0.02

@export_group("Dörfer")
## Das Land ist in Felder dieser Grösse geteilt; in jedem hat höchstens ein Dorf Platz.
@export_range(200.0, 2000.0, 10.0, "suffix:m") var cell_size: float = 440.0
## Anteil der Felder mit Dorf (0–1) in einer dicht besiedelten Gegend …
@export_range(0.0, 1.0, 0.01) var village_chance: float = 0.95
## … und in einer einsamen. Welche Gegend wie ist, sagt das langsame Rauschen «region_noise».
@export_range(0.0, 1.0, 0.01) var lonely_chance: float = 0.35
@export var region_noise: FastNoiseLite
## So weit darf ein Dorf von der Mitte seines Feldes weg liegen (Anteil der Feldgrösse). Kleiner = regelmässiger.
@export_range(0.0, 0.5, 0.01) var village_jitter: float = 0.44
## Kommen sich zwei Dörfer näher als das, gibt es nur eines davon.
@export_range(100.0, 1000.0, 10.0, "suffix:m") var village_distance: float = 200.0
## So weit bleiben Dörfer vom Tannental weg.
@export_range(0.0, 500.0, 5.0, "suffix:m") var core_distance: float = 110.0
## Höher oben gibt es keine Dörfer; ab «alpine_height» sind es Alpdörfer mit Ställen.
@export var highest_village: float = 95.0
@export var alpine_height: float = 48.0
## Anteil der Dörfer mit Dorfplatz (die übrigen sind kleine Weiler).
@export_range(0.0, 1.0, 0.01) var plaza_share: float = 0.5
@export var village_houses: Vector2i = Vector2i(7, 11)
@export var hamlet_houses: Vector2i = Vector2i(4, 6)
@export var houses: Array[VillageHouse] = []
## Namen: Anfang × Ende, z. B. «Nuss» + «wil».
@export var name_starts: PackedStringArray = []
@export var name_ends: PackedStringArray = []
## Weiter draussen (ab «regions_from») kommen diese dazu. Mehr Wörter = Namen wiederholen sich seltener.
@export var far_name_starts: PackedStringArray = []
@export var far_name_ends: PackedStringArray = []

@export_group("Dörfer wachsen")
## Anteil der Dörfer, die es schon am ersten Spieltag gibt. Die anderen werden später gegründet.
@export_range(0.0, 1.0, 0.01) var founded_share: float = 0.6
## Spätestens an diesem Spieltag ist auch das letzte Dorf gegründet.
@export_range(1, 200) var last_founding_day: int = 14
## So viele Häuser stehen bei der Gründung; danach kommt alle paar Spieltage eines dazu.
@export_range(1, 20) var first_houses: int = 3
@export_range(1, 50) var days_per_house: int = 1

@export_group("Strassen")
## Anschluss an die Wege im Tannental: Punkte (x, z) am Rand, von denen eine Strasse zum nächsten Dorf führt.
@export var gates: PackedVector2Array = []
@export_range(1.0, 10.0, 0.1, "suffix:m") var road_width: float = 3.0
@export var road_swatch: StringName = &"kies"
## So weit darf eine Strasse seitlich ausweichen, um Steigungen zu umgehen.
@export_range(0.0, 200.0, 1.0, "suffix:m") var road_wander: float = 38.0
## Strassen im Raster (jedes Dorf nach Osten und Süden) statt nur zu den nächsten Nachbarn. Nur für alte Spielstände.
@export var grid_roads: bool = false

@export_group("Seen")
@export_range(0.0, 1.0, 0.01) var lake_chance: float = 0.6
@export var lake_radius: Vector2 = Vector2(32, 62)
## So viel tiefer als die flache Uferzone (rund 4 m) ist die Mitte eines Sees: kleinster und grösster Wert.
@export var lake_basin: Vector2 = Vector2(3, 9)

@export_group("Leben im Dorf")
## Erfahrung, wenn man ein Dorf zum ersten Mal betritt.
@export_range(0, 200) var discovery_xp: int = 15
## Leute, die in den Dörfern anzutreffen sind. In ihrem Gruss wird %s zum Namen des Dorfes.
@export var villagers: Array[NpcData] = []
@export var village_animals: Array[AnimalData] = []
## Wer am Stand verkauft, in der Reihenfolge von SettlementPlan.Kind: Weiler, Dorf, Alp. Der Laden dazu steht in
## data/shops/ (ShopData.npc_id), die Aufgaben in data/quests/side/dorf_*.tres.
@export var traders: Array[NpcData] = []
## Jedes Dorf sucht einen Gegenstand aus dieser Liste (immer denselben) und zahlt dafür mehr als andere.
@export var wanted_items: Array[ItemData] = []
@export_range(1.0, 5.0, 0.1) var wanted_price_factor: float = 1.5
@export var alpine_animals: Array[AnimalData] = []
## Haustiere, die mitten im Dorf herumstreifen (eines pro Dorf).
@export var village_pets: Array[AnimalData] = []
## So viele verschiedene Weiden hat ein Dorf (kleinste und grösste Anzahl) und so viele Tiere stehen auf jeder.
@export var herds_per_village: Vector2i = Vector2i(2, 3)
@export var herd_size: Vector2i = Vector2i(2, 4)


## Dieselben Einstellungen für ein bestimmtes Land: anderer «seed», andere Hügel und Wälder.
func for_land(key: LandKey) -> WildlandData:
	var result: WildlandData = duplicate()
	if key.book != null:
		key.book.apply_to(result)
	var shift: int = key.seed - result.seed
	result.seed = key.seed
	result.hill_noise = _shifted(result.hill_noise, shift)
	result.forest_noise = _shifted(result.forest_noise, shift)
	result.region_noise = _shifted(result.region_noise, shift)
	if key.layout != LandKey.LAYOUT_REGIONS:
		result.regions_from = OLD_WORLD_EDGE
	if key.layout == LandKey.LAYOUT_GRID:
		result.village_chance = 0.85
		result.lonely_chance = 0.85
		result.village_jitter = 0.27
		result.grid_roads = true
	return result


static func _shifted(noise: FastNoiseLite, by: int) -> FastNoiseLite:
	if noise == null or by == 0:
		return noise
	var result: FastNoiseLite = noise.duplicate()
	result.seed = noise.seed + by
	return result
