# Beschreibt eine Spielwelt vollständig in Daten: Grösse, Zonen, Gelände, Wege, Pflanzen.
# Datei: data/world/tannental.tres. Aus diesen Werten berechnet das Spiel beim Laden einer Zone Boden,
# Wege, Bäche und Bewuchs (TerrainSampler, ZoneBuilder). Von Hand gesetzte Gebäude liegen in den
# Zonen-Szenen (zone_scene_pattern).
class_name WorldData
extends Resource

@export_group("Grösse und Zonen")
## Kantenlänge der spielbaren Welt (quadratisch, Mittelpunkt bei 0/0).
@export var size: float = 1024.0
## Kantenlänge einer Zone. Zonen werden einzeln geladen und entladen.
@export var zone_size: float = 256.0
## Abstand der Geländepunkte in einer geladenen Zone (kleiner = feiner, mehr Dreiecke).
@export var grid_step: float = 4.0
## Abstand der Geländepunkte in der Fernansicht (immer geladen).
@export var far_grid_step: float = 32.0
## So viele Zonen ragt die Fernlandschaft (Berge am Horizont) über die Welt hinaus.
@export var far_ring_zones: int = 3
## Pfad der Zonen-Szenen mit Gebäuden; {x} und {z} werden durch die Zonennummer ersetzt.
@export var zone_scene_pattern: String = "res://scenes/world/tannental/zone_{x}_{z}.tscn"

@export_group("Offenes Land")
## Land rund um das Tannental mit eigenen Hügeln, Wäldern, Seen und Dörfern (leer = die Welt endet am Rand).
@export var wildland: WildlandData

@export_group("Gelände")
@export var base_height: float = 0.0
@export var noise: FastNoiseLite
@export_range(0.0, 50.0, 0.1, "suffix:m") var noise_amplitude: float = 3.0
## Kleine Buckel und Mulden im Boden (neben Wegen und Plätzen; leer = keine).
@export var relief_noise: FastNoiseLite
@export_range(0.0, 3.0, 0.01, "suffix:m") var relief_amplitude: float = 0.25
@export var ramps: Array[TerrainRamp] = []
@export var hills: Array[TerrainHill] = []
@export var pads: Array[TerrainPad] = []
@export var paths: Array[TerrainPath] = []
@export var gorges: Array[TerrainGorge] = []
## Grundflächen der Häuser (x/z): Dort wächst kein Gras durch den Stubenboden.
@export var bare_areas: Array[Rect2] = []
## Lichtungen und Weiden im Wald.
@export var meadows: Array[TerrainMeadow] = []
## Material des Bodens (Shader, der die Bodenschichten mischt): assets/materials/terrain.tres.
## Ein eigenes Material bekommt die Anteile der Schichten 0–3 als Vertex-Farbe (COLOR) und 4–7 als CUSTOM0.
@export var terrain_material: Material
## Material für Bäche und Seen.
@export var water_material: Material

@export_group("Bodenschichten")
## Namen der Bodenschichten, höchstens 8. Die Reihenfolge entspricht den Texturen im Boden-Shader
## (assets/textures/terrain/, erzeugt mit tools/world/build_terrain_textures.gd). Wege, deren «swatch»
## hier steht, werden mit derselben Textur gezeichnet und gehen weich in den Boden über.
@export var ground_layers: Array[StringName] = [&"gras", &"gras_dunkel", &"gras_trocken", &"stein", &"sand",
	&"schnee", &"weg", &"kies"]
## So breit (in Metern Höhe) ist der Übergang bei «trockenes Gras» und «Schnee».
@export_range(0.0, 30.0, 0.5, "suffix:m") var ground_blend_height: float = 6.0
## So breit (in Grad) ist der Übergang von Gras zu Fels.
@export_range(0.0, 20.0, 0.5, "suffix:°") var ground_blend_angle: float = 5.0
## Breite des weichen Randes, mit dem ein Weg in den Boden übergeht.
@export_range(0.0, 3.0, 0.05, "suffix:m") var path_edge_width: float = 0.8
## Wege werden so viele Meter zur Kamera hin gezeichnet, damit kleine Bodenbuckel nicht durchschauen.
@export_range(0.0, 1.0, 0.01, "suffix:m") var path_view_offset: float = 0.3
## Welche Schicht wo liegt (Namen aus ground_layers):
@export var ground_swatch: StringName = &"gras"
@export var forest_floor_swatch: StringName = &"gras_dunkel"
@export var high_ground_swatch: StringName = &"gras_trocken"
@export var steep_swatch: StringName = &"stein"
@export var shore_swatch: StringName = &"sand"
@export var snow_swatch: StringName = &"schnee"
## Ab dieser Höhe beginnt trockenes Gras.
@export var high_ground_height: float = 35.0
## Ab dieser Höhe liegt Schnee (Berggipfel am Horizont).
@export var snow_height: float = 110.0
## Ab diesem Winkel zeigt sich Fels.
@export_range(0.0, 90.0, 1.0, "suffix:°") var steep_angle: float = 38.0
## Waldboden dort, wo diese Streu-Schicht wächst (Name der Streu-Schicht).
@export var forest_layer_name: String = ""

@export_group("Bewuchs")
@export var scatter_layers: Array[ScatterLayer] = []


## Anzahl Zonen des Tannentals pro Richtung (ohne offenes Land).
func zone_count() -> int:
	return int(round(size / zone_size))


## So viele Zonen kommen auf jeder Seite als offenes Land dazu. Sie haben Nummern unter 0 und ab zone_count().
func wild_zones() -> int:
	return wildland.zones if wildland != null else 0


## So weit reicht die ganze Welt vom Mittelpunkt nach allen Seiten (Meter).
func half_extent() -> float:
	return size * 0.5 + wild_zones() * zone_size


## Nummer einer Bodenschicht (−1, wenn es sie nicht gibt).
func ground_layer_index(layer_name: StringName) -> int:
	return ground_layers.find(layer_name)


## Zone (Spalte x, Zeile z) für einen Punkt; ausserhalb der Welt wird auf den Rand begrenzt.
func zone_of(position: Vector3) -> Vector2i:
	var first: int = -wild_zones()
	var last: int = zone_count() + wild_zones() - 1
	var half: float = size * 0.5
	return Vector2i(clampi(int(floor((position.x + half) / zone_size)), first, last),
		clampi(int(floor((position.z + half) / zone_size)), first, last))


## Fläche einer Zone (x, z, Breite, Tiefe) – auch für Zonen ausserhalb der Welt (Fernlandschaft).
func zone_rect(zone: Vector2i) -> Rect2:
	var half: float = size * 0.5
	return Rect2(zone.x * zone_size - half, zone.y * zone_size - half, zone_size, zone_size)
