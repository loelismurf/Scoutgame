# Einstellungen der Minikarte und der Anzeige «Nächstes Dorf». Datei: data/map/minimap.tres.
class_name MinimapConfig
extends Resource

@export_group("Minikarte")
## Durchmesser auf dem Bildschirm.
@export_range(100.0, 400.0, 5.0, "suffix:px") var size: float = 200.0
## Zoomstufen: So viele Meter sieht man von der Mitte bis zum Rand, von nah bis weit.
@export var radii: Array[float] = []
## Zoomstufe beim Start (0 = am nächsten).
@export_range(0, 9, 1) var start_zoom: int = 1
## Bildpunkte des Kartenbildes pro Seite. Mehr = schärfer, braucht im Hintergrund länger.
@export_range(64, 512, 16) var resolution: int = 256
## Das Bild reicht so viel weiter als der sichtbare Kreis; erst am Rand wird neu gezeichnet.
@export_range(1.1, 3.0, 0.1) var margin: float = 1.6
## Höhenlinien alle … Meter.
@export var contour_interval: float = 10.0

@export_group("Nächstes Dorf")
## In diesem Umkreis wird nach Dörfern gesucht.
@export_range(200.0, 5000.0, 50.0, "suffix:m") var search_distance: float = 2000.0
## So nahe an der Dorfmitte ist man angekommen; dann zeigt der Pfeil das übernächste Dorf.
@export_range(10.0, 200.0, 5.0, "suffix:m") var arrival_distance: float = 60.0
## Ein anderes Dorf muss so viel näher sein, bevor der Pfeil umspringt.
@export_range(0.0, 500.0, 10.0, "suffix:m") var switch_margin: float = 60.0
## Dörfer von Hand (nicht aus dem offenen Land): Name → Mitte.
@export var fixed_villages: Dictionary[String, Vector2] = {}
