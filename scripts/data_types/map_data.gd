# Einstellungen der Karte (Taste M) – Ausschnitt, Raster, Höhenlinien und Ortsnamen.
# Dateien: data/map/tannental_map.tres (Tannental) und data/map/world_map.tres (das ganze Land). Die Karte selbst wird aus dem Gelände (data/world/) gezeichnet.
class_name MapData
extends Resource

## Ausschnitt der Welt (x, z in Metern): linke obere Ecke (Nordwesten) …
@export var area_min: Vector2 = Vector2(-400, -400)
## … und rechte untere Ecke (Südosten).
@export var area_max: Vector2 = Vector2(400, 400)
## Bildpunkte der Karte pro Seite (mehr = schärfer, braucht beim ersten Öffnen länger).
@export_range(64, 1024, 16) var resolution: int = 320
## Rasterabstand in Metern (Planquadrate A1, B2 …).
@export var grid_spacing: float = 100.0
## Höhenlinien alle … Meter; jede fünfte ist dicker (Zählkurve).
@export var contour_interval: float = 10.0
## Ortsnamen auf der Karte: Name → Position (x, z).
@export var labels: Dictionary[String, Vector2] = {}
## Ortsname → Markierung über dem Namen (assets/icons/map/). Ohne Eintrag steht nur der Name da.
@export var label_icons: Dictionary[String, Texture2D] = {}
## Ziele laufender Aufgaben («Gehe zu …») auf der Karte markieren.
@export var show_quest_targets: bool = true
## Figuren (NPCs) als Punkte mit Namen zeigen – sie gehen nach ihrem Tagesplan umher.
@export var show_npcs: bool = true
## Orte der endlosen Geschichte (Wimpel) auf der Karte zeigen: unentdeckte mit «?», angefangene mit Namen.
@export var show_story_sites: bool = true
## Dörfer im offenen Land zeigen: besuchte mit Namen, die anderen als kleiner Punkt.
@export var show_villages: bool = false
## Länge des Massstabs in Metern.
@export var scale_bar: float = 100.0


## Der Ausschnitt als Fläche in der Welt.
func area() -> Rect2:
	return Rect2(area_min, area_max - area_min)


## Wo dieser Ort in der Szene liegt (labels sind Stellen der Welt).
func label_place(place_name: String) -> Vector2:
	return WorldPosition.flat_scene_of(labels[place_name])
