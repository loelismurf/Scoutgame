# Farben und Helligkeit von Himmel und Sonne über den Tag (scripts/world/sky_controller.gd).
# Datei: data/balancing/sky.tres. Zum Ausprobieren: Spiel starten, Werte im Inspector ändern.
class_name SkyConfig
extends Resource

@export_group("Sonne")
## Höchster Sonnenstand am Mittag (Grad über dem Horizont).
@export_range(10.0, 90.0) var max_sun_elevation: float = 0.0
## Himmelsrichtung der Sonne (Grad, 0 = Norden): Aufgang und Untergang.
@export var sunrise_azimuth: float = 0.0
@export var sunset_azimuth: float = 0.0
@export var sun_color_noon: Color = Color.WHITE
@export var sun_color_low: Color = Color.WHITE
## Helligkeit der Sonne am Mittag (wird vom Renderer-Ausgleich noch angepasst).
@export var sun_energy_noon: float = 0.0

@export_group("Nacht")
## Der Mond ersetzt nachts die Sonne: Farbe, Helligkeit, höchster Stand.
@export var moon_color: Color = Color.WHITE
@export var moon_energy: float = 0.0
@export_range(5.0, 80.0) var max_moon_elevation: float = 0.0
## Umgebungslicht nachts relativ zum Tag (damit man den Weg noch sieht).
@export_range(0.0, 1.0, 0.05) var night_ambient_factor: float = 0.0

@export_group("Himmel")
@export var sky_top_day: Color = Color.WHITE
@export var sky_horizon_day: Color = Color.WHITE
@export var sky_top_dusk: Color = Color.WHITE
@export var sky_horizon_dusk: Color = Color.WHITE
@export var sky_top_night: Color = Color.WHITE
@export var sky_horizon_night: Color = Color.WHITE
## Graue Himmelsfarbe bei Wolken (Mischung je nach WeatherData.cloudiness).
@export var sky_cloud_grey: Color = Color.WHITE
## So lange (Spielstunden) dauern Morgen- und Abendrot rund um Auf- und Untergang.
@export var twilight_hours: float = 0.0

@export_group("Farbstimmung")
## Sättigung und Kontrast des ganzen Bildes (1 = unverändert) am Tag, bei Morgen- und Abendrot und in der Nacht.
@export_range(0.0, 2.0, 0.01) var day_saturation: float = 1.0
@export_range(0.5, 1.5, 0.01) var day_contrast: float = 1.0
@export_range(0.0, 2.0, 0.01) var dusk_saturation: float = 1.0
@export_range(0.5, 1.5, 0.01) var dusk_contrast: float = 1.0
@export_range(0.0, 2.0, 0.01) var night_saturation: float = 1.0
@export_range(0.5, 1.5, 0.01) var night_contrast: float = 1.0
## So viel Sättigung nimmt ein ganz bedeckter Himmel weg.
@export_range(0.0, 1.0, 0.01) var overcast_fade: float = 0.0

@export_group("Regen")
## So lange dauert es, bis der Boden bei starkem Regen nass und danach wieder trocken ist.
@export_range(1.0, 600.0, 1.0, "suffix:s") var soak_seconds: float = 60.0
@export_range(1.0, 1200.0, 1.0, "suffix:s") var dry_seconds: float = 180.0
## Anzahl Regentropfen bei WeatherData.rain = 1.
@export var rain_drops: int = 0
