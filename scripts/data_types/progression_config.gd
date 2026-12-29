# Werte für Pfadi-Rang, Fähigkeiten und Batzen (Konzept 8.2, 8.6). Datei: data/balancing/progression.tres.
# Standardwerte bewusst 0 (E-014) – die echten Werte stehen in der Datei.
class_name ProgressionConfig
extends Resource

@export_group("Pfadi-Rang")
## XP bis zum nächsten Rang = rank_xp_base + rank_xp_step × (Rang − 1), höchstens rank_xp_max.
@export var rank_xp_base: int = 0
@export var rank_xp_step: int = 0
@export var rank_xp_max: int = 0
## Alle so viele Ränge gibt es einen Titel (Liste rank_titles: erster Titel ab diesem Rang).
@export var rank_title_every: int = 0
@export var rank_titles: Array[String] = []

@export_group("Fähigkeiten")
## XP bis zur nächsten Stufe = skill_xp_base + skill_xp_step × Stufe.
@export var skill_xp_base: int = 0
@export var skill_xp_step: int = 0
@export var skill_max_level: int = 0

@export_group("Stufen (Wolf, Pfadi, Pio, Rover)")
## So viele Abzeichen der eigenen Stufe braucht es für den Aufstieg (1.0 = alle, 0.5 = die Hälfte).
@export_range(0.0, 1.0, 0.05) var stage_up_share: float = 1.0

@export_group("Wiederholung (Konzept 7.2)")
## XP-Faktor für den 1., 2., 3. … Abschluss derselben wiederholbaren Aufgabe in einer Woche (der letzte gilt danach).
@export var repeat_xp_factors: Array[float] = []
## Entdeckerbonus beim allerersten Abschluss (0.5 = +50 % XP).
@export var discovery_bonus: float = 0.0

@export_group("Batzen")
## Batzen eines neuen Spielers.
@export var start_batzen: int = 0
