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

@export_group("Wegzeiger")
## So viele Aufgaben haben gleichzeitig einen Zeiger «▼»: zuerst die Hauptgeschichte, dann in der Reihenfolge des Tagebuchs.
@export_range(1, 20) var pointer_limit: int = 3
## So oft werden das nächste Ziel und die Entfernung neu bestimmt. Seltener = ruhigere Zahl.
@export_range(0.1, 5.0, 0.1, "suffix:s") var pointer_seconds: float = 0.4
## Näher als das steht keine Entfernung mehr da, nur noch der Pfeil.
@export_range(0.0, 50.0, 1.0, "suffix:m") var pointer_hide_distance: float = 8.0
## Das «!» über Leuten mit einer neuen Aufgabe sieht man nur so weit, auf der Minikarte bis zu «offer_map_distance».
@export_range(5.0, 200.0, 1.0, "suffix:m") var offer_distance: float = 32.0
@export_range(5.0, 500.0, 5.0, "suffix:m") var offer_map_distance: float = 60.0

@export_group("Nächstes Dorf")
## In diesem Umkreis wird nach Dörfern gesucht.
@export_range(200.0, 5000.0, 50.0, "suffix:m") var search_distance: float = 2000.0
## So nahe an der Dorfmitte ist man angekommen; dann zeigt der Pfeil das übernächste Dorf.
@export_range(10.0, 200.0, 5.0, "suffix:m") var arrival_distance: float = 60.0
## Ein anderes Dorf muss so viel näher sein, bevor der Pfeil umspringt.
@export_range(0.0, 500.0, 10.0, "suffix:m") var switch_margin: float = 60.0
## Dörfer von Hand (nicht aus dem offenen Land): Name → Mitte.
@export var fixed_villages: Dictionary[String, Vector2] = {}
