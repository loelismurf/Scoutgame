# Eine Fischart (data/fish/*.tres): wo, wann und bei welchem Wetter sie beisst und wie stark sie zieht.
# Der Server wählt daraus, was anbeisst (LeisureService).
class_name FishData
extends Resource

@export var id: String = ""
## Was man in den Rucksack bekommt.
@export var item: ItemData
## Reihenfolge im Fischbuch.
@export var order: int = 0
## Eine Tatsache fürs Fischbuch, sichtbar nach dem ersten Fang.
@export_multiline var fact: String = ""

@export_group("Vorkommen")
## Wie oft diese Art im Vergleich zu den anderen beisst.
@export_range(0.0, 10.0, 0.1) var weight: float = 1.0
## Nur wo das Wasser mindestens so tief ist (Meter).
@export_range(0.0, 10.0, 0.1, "suffix:m") var min_depth: float = 0.6
## Beste Stunden, z. B. (5, 8). Dann beisst sie «good_factor» Mal so oft, sonst normal.
@export var good_hours: Array[Vector2] = []
## Wetter, bei dem sie öfter beisst (IDs aus data/weather/).
@export var good_weather: Array[String] = []
@export_range(1.0, 10.0, 0.5) var good_factor: float = 3.0

@export_group("Fang")
## Länge in cm: von – bis. Kleine sind viel häufiger als grosse.
@export var length: Vector2 = Vector2(12, 35)
## Kürzere Fische schwimmen wieder davon (Schonmass).
@export_range(0, 100, 1, "suffix:cm") var keep_from: int = 18
## Wie stark sie zieht (0 = kaum, 1 = sehr stark).
@export_range(0.0, 1.0, 0.05) var strength: float = 0.3
@export_range(0, 100) var reward_xp: int = 10


## Wie wahrscheinlich sie jetzt an diesem Ort beisst (0 = gar nicht).
func chance(depth: float, hour: float, weather_id: String) -> float:
	if depth < min_depth:
		return 0.0
	var result: float = weight
	if good_hours.any(func(span: Vector2) -> bool: return hour >= span.x and hour < span.y):
		result *= good_factor
	if weather_id in good_weather:
		result *= good_factor
	return result
