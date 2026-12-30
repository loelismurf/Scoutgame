# Fortschritt eines Spielers: Erfahrung (XP), Pfadi-Rang, Fähigkeiten, Batzen, Zähler und Abzeichen.
# Teil von PlayerState; geändert wird er nur vom Server. Reine Rechnung – gut testbar.
#
# Dieselbe XP zählt zum Rang UND zu den Fähigkeiten der Quest (Konzept 8.2: keine zweite Erfahrungsart).
class_name Progression
extends RefCounted

signal changed

var config: ProgressionConfig
var xp_total: int = 0
var batzen: int = 0
## Fähigkeit-ID → XP in dieser Fähigkeit.
var skill_xp: Dictionary[String, int] = {}
## Zähler (siehe BadgeData), z. B. «good_deeds» → 3.
var stats: Dictionary[String, int] = {}
## Stufe, in der man gerade ist (BadgeData.STAGES). Alle beginnen in der Wolfstufe; Abzeichen höherer Stufen gibt es noch nicht.
var stage: String = BadgeData.STAGES[0]
## IDs der verdienten Abzeichen, in der Reihenfolge des Verdienens.
var badges: Array[String] = []
## Wiederholungen in der laufenden Woche: Aufgabe → Anzahl (Konzept 7.2). Neue Woche = neu zählen.
var week_counts: Dictionary[String, int] = {}
var week_index: int = -1


func _init(progression_config: ProgressionConfig) -> void:
	config = progression_config
	batzen = config.start_batzen


# --------------------------------------------------------------------------------------------
# Rang
# --------------------------------------------------------------------------------------------

## XP, die man in diesem Rang braucht, um aufzusteigen.
func xp_for_rank(rank_number: int) -> int:
	return mini(config.rank_xp_base + config.rank_xp_step * (rank_number - 1), config.rank_xp_max)


func rank() -> int:
	return _rank_and_rest().x


## (XP im aktuellen Rang, XP bis zum nächsten Rang)
func rank_progress() -> Vector2i:
	var result: Vector2i = _rank_and_rest()
	return Vector2i(result.y, xp_for_rank(result.x))


## Titel zum aktuellen Rang (leer unter dem ersten Titel-Rang).
func title() -> String:
	if config.rank_title_every <= 0:
		return ""
	var index: int = rank() / config.rank_title_every - 1
	if index < 0 or config.rank_titles.is_empty():
		return ""
	return config.rank_titles[mini(index, config.rank_titles.size() - 1)]


# --------------------------------------------------------------------------------------------
# Fähigkeiten
# --------------------------------------------------------------------------------------------

func xp_for_skill_level(level: int) -> int:
	return config.skill_xp_base + config.skill_xp_step * level


func skill_level(skill_id: String) -> int:
	return _skill_level_and_rest(skill_xp.get(skill_id, 0)).x


## Ist die Stufe hoch genug? Ohne Fähigkeit ("") gibt es keine Bedingung.
func has_skill(skill_id: String, level: int) -> bool:
	return skill_id.is_empty() or skill_level(skill_id) >= level


## (XP in der aktuellen Stufe, XP bis zur nächsten; auf der Höchststufe (0, 0))
func skill_progress(skill_id: String) -> Vector2i:
	var result: Vector2i = _skill_level_and_rest(skill_xp.get(skill_id, 0))
	if result.x >= config.skill_max_level:
		return Vector2i.ZERO
	return Vector2i(result.y, xp_for_skill_level(result.x))


# --------------------------------------------------------------------------------------------
# Ändern (nur der Server)
# --------------------------------------------------------------------------------------------

## XP gutschreiben, gleichmässig verteilt auf die Fähigkeiten (Rest geht an die erste).
## Gibt zurück: {"ranks": [neue Ränge], "skills": [[Fähigkeit-ID, neue Stufe], …]}
func add_xp(amount: int, skill_ids: Array[String]) -> Dictionary:
	var result: Dictionary = {"ranks": [], "skills": []}
	if amount <= 0:
		return result
	var old_rank: int = rank()
	xp_total += amount
	for new_rank: int in range(old_rank + 1, rank() + 1):
		(result.ranks as Array).append(new_rank)
	stats["rank"] = rank()
	if not skill_ids.is_empty():
		var share: int = amount / skill_ids.size()
		for index: int in skill_ids.size():
			var skill_id: String = skill_ids[index]
			var gained: int = share + (amount - share * skill_ids.size() if index == 0 else 0)
			var old_level: int = skill_level(skill_id)
			skill_xp[skill_id] = skill_xp.get(skill_id, 0) + gained
			var new_level: int = skill_level(skill_id)
			stats["skill:" + skill_id] = new_level
			for level: int in range(old_level + 1, new_level + 1):
				(result.skills as Array).append([skill_id, level])
	changed.emit()
	return result


## XP für eine wiederholbare Aufgabe: Entdeckerbonus beim ersten Mal, weniger bei häufiger Wiederholung
## in derselben Woche. Zählt die Wiederholung gleich mit. first_time: noch nie abgeschlossen.
func repeat_xp(activity_id: String, base_xp: int, week: int, first_time: bool) -> int:
	if week != week_index:
		week_index = week
		week_counts.clear()
	var count: int = week_counts.get(activity_id, 0) + 1
	week_counts[activity_id] = count
	var factors: Array[float] = config.repeat_xp_factors
	var factor: float = factors[mini(count, factors.size()) - 1] if not factors.is_empty() else 1.0
	if first_time:
		factor += config.discovery_bonus
	return roundi(base_xp * factor)


func add_batzen(amount: int) -> void:
	if amount <= 0:
		return
	batzen += amount
	stats["batzen_earned"] = stats.get("batzen_earned", 0) + amount
	changed.emit()


## Bezahlen. false (und nichts abgezogen), wenn das Geld nicht reicht.
func spend_batzen(amount: int) -> bool:
	if amount < 0 or amount > batzen:
		return false
	batzen -= amount
	changed.emit()
	return true


func add_stat(key: String, amount: int = 1) -> void:
	stats[key] = stats.get(key, 0) + amount
	changed.emit()


## Mehrere Zähler mit nur einer Änderungsmeldung erhöhen.
func add_stats(amounts: Dictionary) -> void:
	for key: String in amounts:
		stats[key] = stats.get(key, 0) + int(amounts[key])
	changed.emit()


## Zähler auf mindestens diesen Wert setzen (z. B. erreichtes Story-Kapitel).
func raise_stat(key: String, value: int) -> void:
	if value > stats.get(key, 0):
		stats[key] = value
		changed.emit()


## Bestzeit: Zähler nur setzen, wenn der Wert kleiner ist (oder es noch keinen gibt).
func lower_stat(key: String, value: int) -> void:
	if not stats.has(key) or value < stats[key]:
		stats[key] = value
		changed.emit()


## Ist dieser Gegenstand schon zu haben (ItemData.needs_stat)?
func is_unlocked(item: ItemData) -> bool:
	return item.needs_stat.is_empty() or get_stat(item.needs_stat) >= item.needs_stat_amount


func get_stat(key: String) -> int:
	return stats.get(key, 0)


func has_badge(badge_id: String) -> bool:
	return badge_id in badges


## Kann man Abzeichen dieser Stufe schon verdienen? Allgemeine Erfolge («») immer.
func is_stage_open(stage_id: String) -> bool:
	return BadgeData.STAGES.find(stage_id) <= BadgeData.STAGES.find(stage)


## Ist diese Etappe an der Reihe? Ihre Stufe ist offen und die Etappe davor verdient (Aufgabe «badge:…»).
func is_step_open(step: BadgeData) -> bool:
	return is_stage_open(step.stage) and step.tasks.all(func(task: BadgeTask) -> bool:
		return not task.stat.begins_with("badge:") or task.is_done(self))


## Die nächste Stufe (leer = man ist in der höchsten).
func next_stage() -> String:
	var index: int = BadgeData.STAGES.find(stage) + 1
	return BadgeData.STAGES[index] if index < BadgeData.STAGES.size() else ""


## Abzeichen der eigenen Stufe: (verdient, für den Aufstieg nötig).
func stage_progress(all_badges: Array) -> Vector2i:
	var own: Array = all_badges.filter(func(badge: BadgeData) -> bool: return badge.stage == stage)
	var earned: int = own.filter(func(badge: BadgeData) -> bool: return has_badge(badge.id)).size()
	return Vector2i(earned, ceili(own.size() * config.stage_up_share))


func can_rise(all_badges: Array) -> bool:
	var progress: Vector2i = stage_progress(all_badges)
	return not next_stage().is_empty() and progress.x >= progress.y


## In die nächste Stufe aufsteigen (die Bedingung prüft der Server mit can_rise).
func rise() -> void:
	stage = next_stage()
	changed.emit()


## Prüft alle Abzeichen und vergibt die neu verdienten. Gibt sie zurück (für Meldungen).
func award_badges(all_badges: Array) -> Array[BadgeData]:
	var earned: Array[BadgeData] = []
	var found: bool = true
	while found:  # Ein Abzeichen kann das nächste auslösen: Etappen zählen Spezabzeichen.
		found = false
		for badge: BadgeData in all_badges:
			if has_badge(badge.id) or not is_stage_open(badge.stage) or not badge.is_reached(self):
				continue
			badges.append(badge.id)
			earned.append(badge)
			stats["badge:" + badge.id] = 1
			if badge.path == "spez":
				var key: String = "spez:" + badge.stage
				stats[key] = get_stat(key) + 1
			found = true
	if not earned.is_empty():
		changed.emit()
	return earned


# --------------------------------------------------------------------------------------------
# Speichern
# --------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"xp": xp_total, "batzen": batzen, "skills": skill_xp.duplicate(), "stats": stats.duplicate(),
		"badges": badges.duplicate(), "stage": stage, "week": week_index, "week_counts": week_counts.duplicate()}


func load_from_dict(data: Dictionary) -> void:
	xp_total = int(data.get("xp", 0))
	batzen = int(data.get("batzen", config.start_batzen))
	skill_xp.clear()
	for key: Variant in data.get("skills", {}):
		skill_xp[String(key)] = int(data.skills[key])
	stats.clear()
	for key: Variant in data.get("stats", {}):
		stats[String(key)] = int(data.stats[key])
	stage = String(data.get("stage", BadgeData.STAGES[0]))
	if stage not in BadgeData.STAGES:
		stage = BadgeData.STAGES[0]
	badges.clear()
	for badge_id: Variant in data.get("badges", []):
		badges.append(String(badge_id))
	week_index = int(data.get("week", -1))
	week_counts.clear()
	for key: Variant in data.get("week_counts", {}):
		week_counts[String(key)] = int(data.week_counts[key])
	changed.emit()


func _rank_and_rest() -> Vector2i:
	var rank_number: int = 1
	var rest: int = xp_total
	while rest >= xp_for_rank(rank_number) and xp_for_rank(rank_number) > 0:
		rest -= xp_for_rank(rank_number)
		rank_number += 1
	return Vector2i(rank_number, rest)


# Fähigkeiten beginnen auf Stufe 1 (Konzept 8.2: Stufe 1–10).
func _skill_level_and_rest(xp: int) -> Vector2i:
	var level: int = 1
	var rest: int = xp
	while level < config.skill_max_level and rest >= xp_for_skill_level(level) and xp_for_skill_level(level) > 0:
		rest -= xp_for_skill_level(level)
		level += 1
	return Vector2i(level, rest)
