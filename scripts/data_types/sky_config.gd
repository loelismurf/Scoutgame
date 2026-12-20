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

@export_group("Regen")
## Anzahl Regentropfen bei WeatherData.rain = 1.
@export var rain_drops: int = 0
