# Einstellungen der grossen Karte (Taste M) und des Nebels über allem, was noch niemand gefunden hat.
# Datei: data/map/map_view.tres. Ortsnamen und Raster stehen in MapData (tannental_map.tres, world_map.tres).
class_name MapViewConfig
extends Resource

@export_group("Entdecken")
## So weit rund um die Figur wird die Karte frei.
@export_range(30.0, 500.0, 5.0, "suffix:m") var reveal_radius: float = 110.0
## So oft schaut der Server nach, wo alle sind.
@export_range(0.2, 10.0, 0.1, "suffix:s") var reveal_seconds: float = 1.0
@export var fog_color: Color = Color(0.83, 0.84, 0.82)

@export_group("Ausschnitt")
## So viele Meter sieht man bei «Umgebung» von Rand zu Rand, und so viele bei «Ganzes Land».
@export_range(200.0, 5000.0, 50.0, "suffix:m") var near_meters: float = 1000.0
@export_range(1000.0, 20000.0, 100.0, "suffix:m") var land_meters: float = 5120.0
## Näher und weiter geht es mit dem Mausrad nicht.
@export_range(50.0, 1000.0, 10.0, "suffix:m") var closest_meters: float = 250.0
@export_range(2000.0, 50000.0, 500.0, "suffix:m") var widest_meters: float = 12000.0
## Eine Raste am Mausrad.
@export_range(1.05, 2.0, 0.05) var zoom_step: float = 1.25
## Ab diesem Ausschnitt gilt die Übersicht: gröberes Bild, nur grosse Namen, dafür die Dörfer.
@export_range(500.0, 10000.0, 100.0, "suffix:m") var overview_from_meters: float = 2400.0

@export_group("Kartenbild")
## Das Bild entsteht in quadratischen Stücken im Hintergrund: Kantenlänge für die nahe Ansicht und für die Übersicht.
@export_range(64.0, 1024.0, 32.0, "suffix:m") var tile_meters: float = 256.0
@export_range(256.0, 8192.0, 256.0, "suffix:m") var overview_tile_meters: float = 1024.0
## Bildpunkte pro Stück. Mehr = schärfer, braucht länger.
@export_range(32, 512, 16) var tile_pixels: int = 128
## So viele Stücke entstehen gleichzeitig.
@export_range(1, 8) var parallel_tiles: int = 2
