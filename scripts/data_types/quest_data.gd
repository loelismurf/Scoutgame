# Eine Quest (Aufgabe). Dateien in data/quests/<kategorie>/. Siehe Konzept Kapitel 6.
#
# Die Ziele werden der Reihe nach erledigt: erst Ziel 1, dann Ziel 2 usw.
# Neue Quests brauchen keinen Code, solange sie vorhandene Zieltypen benutzen
# (scripts/quests/objectives/). Regeln (geprüft durch tests/unit/test_game_data.gd):
# mindestens zwei verschiedene Zieltypen, höchstens ein Sammelziel.
class_name QuestData
extends Resource

## Eindeutiger Schlüssel, z. B. «side_feuerholz». Nie ändern.
@export var id: String = ""
@export var title: String = ""
## Kurzbeschreibung im Tagebuch.
@export_multiline var description: String = ""
## Was zu tun ist, in einem Satz. Steht im Tagebuch in der Liste der Start-Quests, schon bevor die Quest beginnt.
@export var summary: String = ""
## main, side, scout, daily, community, job, leader
@export_enum("main", "side", "scout", "daily", "community", "job", "leader") var category: String = "side"
## ID der Figur, die die Quest vergibt (NpcData.id).
@export var giver_npc_id: String = ""
## Was die Figur beim Anbieten sagt.
@export_multiline var offer_text: String = ""
## Was beim Abschluss angezeigt wird.
@export_multiline var completion_text: String = ""
## Diese Quests müssen vorher abgeschlossen sein (IDs).
@export var required_quests: Array[String] = []
## Erst, wenn man ein eigenes Grundstück (Eigenheim) abgesteckt hat, z. B. für Aufgaben, bei denen man etwas baut.
@export var needs_own_plot: bool = false
## Erst, wenn dieser Gegenstand zu haben ist (ItemData.needs_stat), z. B. das Rondo.
@export var needs_item: ItemData
## Gehört zu dieser Etappe (BadgeData.id, z. B. «wolf_etappe_2»): erst anzunehmen, wenn die Etappe davor verdient ist (E-167).
@export var step_badge: String = ""
## Fähigkeit und Stufe, die es zum Annehmen braucht (Konzept 8.2, SkillData.id). Leer = keine; Hauptaufgaben nie.
@export var required_skill: String = ""
@export_range(1, 10) var required_level: int = 1
## Die Ziele, der Reihe nach.
@export var objectives: Array[QuestObjective] = []
## Belohnung beim Abschluss.
@export var reward_items: Array[ItemAmount] = []
## Kleidungsstücke als Belohnung (nur, wenn man sie noch nicht hat).
@export var reward_garments: Array[GarmentData] = []
## Hauptgeschichte: beginnt von selbst, sobald die Vorbedingungen erfüllt sind (keine Figur nötig).
@export var auto_start: bool = false
## Wiederholbar (Jobs, gute Taten): taucht nach dem Abschluss wieder auf. Erfahrung nimmt bei häufiger
## Wiederholung in derselben Woche ab (Konzept 7.2, data/balancing/progression.tres).
@export var repeatable: bool = false
## Wiederholbar, aber erst wieder nach so vielen Minuten (echte Zeit), z. B. bis neue Äste auf dem Weg liegen. 0 = sofort.
@export_range(0, 1440, 1, "suffix:min") var cooldown_minutes: int = 0
## Erfahrung beim Abschluss (zählt zum Pfadi-Rang und zu reward_skills, Konzept 8.2).
@export var reward_xp: int = 0
## 1–3 Fähigkeiten (SkillData.id), auf die sich die XP verteilen.
@export var reward_skills: Array[String] = []
## Batzen beim Abschluss (Konzept 8.6: Nebenquest kurz/mittel/gross = 10/20/35).
@export var reward_batzen: int = 0
## Gruppe (Konzept 6.2, Feld «group»): «solo» · «group_optional» (Gruppe möglich) · «group_needed»
## (zwei Personen nötig – solo mit NPC-Begleiter). Gruppenquests: Einzelaktionen zählen für alle in der
## Nähe, Teamwork-Bonus auf die XP (data/balancing/groups.tres).
@export_enum("solo", "group_optional", "group_needed") var group_mode: String = "solo"

## Vom Geschichtenweber erfunden (endlose Geschichte, Entdeckungsorte – scripts/story/endless/).
## Solche Quests stehen in keiner Datei; sie entstehen aus ihrer ID immer gleich neu.
var generated: bool = false

@export_group("Unterwegs")
## Das trägt die Figur, solange die Aufgabe läuft (z. B. die Sternenlaterne); es kommt nicht in den Rucksack.
@export var carried_item: ItemData
## Erst ab diesem Ziel (0 = von Anfang an).
@export var carried_from_step: int = 0
@export_group("Nur zu bestimmten Zeiten")
## Nur an diesen Wochentagen anzunehmen (0 = Montag … 6 = Sonntag), z. B. [2] = Mittwoch (Markttag).
## Leer = an jedem Tag.
@export var only_weekdays: Array[int] = []
## Nur von … bis (Spielstunde 0–24) anzunehmen, z. B. 22 bis 6 = nachts. Gleiche Werte = ganzer Tag.
@export_range(0, 24, 1, "suffix:Uhr") var only_from_hour: int = 0
@export_range(0, 24, 1, "suffix:Uhr") var only_to_hour: int = 0
## Nur bei diesem Wetter anzunehmen (WeatherData.id aus data/weather/, z. B. «regen», «nebel»).
## Leer = bei jedem Wetter.
@export var only_weathers: Array[String] = []
@export_group("")

const GROUP_SOLO: String = "solo"


## Hat die Figur mit dieser Quest zu tun? (Sie vergibt sie, oder ein Ziel führt zu ihr.)
func involves(npc_id: String) -> bool:
	return giver_npc_id == npc_id or objectives.any(func(objective: QuestObjective) -> bool: return objective.involves(npc_id))


## Hat die Quest Bedingungen für Wochentag, Tageszeit oder Wetter?
func has_time_conditions() -> bool:
	return not only_weekdays.is_empty() or only_from_hour != only_to_hour or not only_weathers.is_empty()


## Kann man die Quest jetzt annehmen? weekday 0 = Montag, hour = Spielstunde, weather_id = WeatherData.id.
## Gilt nur fürs Annehmen: Eine angenommene Quest läuft weiter, auch wenn der Markttag vorbei ist.
func is_available(weekday: int, hour: float, weather_id: String) -> bool:
	if not only_weekdays.is_empty() and weekday not in only_weekdays:
		return false
	if not HourRange.contains(only_from_hour, only_to_hour, hour):
		return false
	return only_weathers.is_empty() or weather_id in only_weathers


## Beschreibt die Bedingungen für die Figur, z. B. «am Mittwoch» oder «von 22 bis 6 Uhr, bei Nebel».
func conditions_text() -> String:
	var parts: Array[String] = []
	if not only_weekdays.is_empty():
		var names: Array[String] = (load(WorldClock.CONFIG_PATH) as TimeConfig).weekday_names
		var days: Array[String] = []
		for weekday: int in only_weekdays:
			days.append(tr(names[weekday]) if weekday >= 0 and weekday < names.size() else str(weekday))
		parts.append(tr("am %s") % (" " + tr("oder") + " ").join(days))
	if only_from_hour != only_to_hour:
		parts.append(tr("von %d bis %d Uhr") % [only_from_hour, only_to_hour])
	if not only_weathers.is_empty():
		var weathers: Array[String] = []
		for weather: WeatherData in WeatherTable.all():
			if weather.id in only_weathers:
				weathers.append(tr(weather.display_name))
		parts.append(tr("bei %s") % (" " + tr("oder") + " ").join(weathers))
	return ", ".join(parts)
