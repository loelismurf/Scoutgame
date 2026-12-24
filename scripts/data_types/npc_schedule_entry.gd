# Ein Eintrag im Tagesplan einer Figur (Konzept 2 «NPC-Tagesabläufe»): ab dieser Uhrzeit ist die Figur
# an diesem Ort und tut das. Teil eines NpcSchedule (data/npc_schedules/).
class_name NpcScheduleEntry
extends Resource

## Ab dieser Spielstunde gilt der Eintrag (z. B. 12.5 = 12:30). Er gilt bis zum nächsten Eintrag.
@export_range(0.0, 24.0, 0.25, "suffix:Uhr") var from_hour: float = 0.0
## Treffpunkt (NpcSpot.spot_id in der Welt). Leer = der Platz, an dem die Figur in der Welt steht.
@export var spot_id: String = ""
## Zwischenpunkte auf dem Weg dorthin (NpcSpot.spot_id), damit die Figur um Häuser herum geht.
@export var via: Array[String] = []
## Was die Figur tut – steht klein unter ihrem Namen, z. B. «backt Brot». Leer = nichts anzeigen.
@export var activity: String = ""
## Was die Figur dabei sagt, wenn sie nichts Besonderes zu sagen hat. Leer = ihr normaler Gruss.
@export_multiline var say: String = ""
## Bewegung dazu, sobald die Figur dort ist (FigureMoves, z. B. «sit_ground», «knead»). Leer = einfach stehen.
@export var move: StringName = &""
## Nur an diesen Wochentagen (0 = Montag … 6 = Sonntag). Leer = jeden Tag.
@export var only_weekdays: Array[int] = []
## Nur bei diesem Wetter (WeatherData.id, z. B. «regen»). Leer = bei jedem Wetter.
@export var only_weathers: Array[String] = []


## Gilt der Eintrag an diesem Wochentag und bei diesem Wetter?
func applies(weekday: int, weather_id: String) -> bool:
	if not only_weekdays.is_empty() and weekday not in only_weekdays:
		return false
	return only_weathers.is_empty() or weather_id in only_weathers
