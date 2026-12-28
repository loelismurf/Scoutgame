# Woher ein Gegenstand kommt: sammeln, abbauen, herstellen, angeln, kaufen oder als Belohnung.
# Steht als Hinweis bei jedem Bild eines Gegenstands (mit der Maus darauf zeigen): Rucksack, Werkbank, Baumenü, Laden …
#
# Alles wird aus den Spieldaten gelesen (data/gathering, harvest, recipes, fish, shops, quests). Kommt dort etwas dazu,
# stimmt der Hinweis von selbst. Der Fundort steht im Feld find_text der Sammelstelle.
class_name ItemSources
extends RefCounted

const STATIONS: Dictionary[StringName, String] = {
	&"werkbank": "an der Werkbank", &"feuerstelle": "an der Feuerstelle", &"naehtisch": "am Nähtisch", &"backofen": "am Backofen"}
## Von Aufgaben, die etwas geben, stehen höchstens so viele im Hinweis – und nur, wenn es sonst keinen Weg gibt.
const MOST_QUESTS: int = 3

# Gegenstand-ID → Zeilen (einmal gerechnet)
static var _cache: Dictionary[String, PackedStringArray] = {}


## Name, Beschreibung und Herkunft, fertig für tooltip_text.
static func tooltip(item: ItemData) -> String:
	var text: String = _t(item.display_name)
	if not item.description.is_empty():
		text += "\n" + _t(item.description)
	return text + hint(item)


## Nur die Herkunft als Absatz («So bekommst du es: …»), leer, wenn die Daten nichts hergeben.
static func hint(item: ItemData) -> String:
	var lines: PackedStringArray = lines_of(item)
	if lines.is_empty():
		return ""
	return "\n\n" + _t("So bekommst du es:") + "\n• " + "\n• ".join(lines)


## Eine Zeile pro Weg, am einfachsten zuerst.
static func lines_of(item: ItemData) -> PackedStringArray:
	if item == null or item.id.is_empty():
		return []
	if not _cache.has(item.id):
		_cache[item.id] = _collect(item)
	return _cache[item.id]


## Nach dem Neuladen der Daten oder einem Sprachwechsel neu rechnen.
static func clear() -> void:
	_cache.clear()


static func _collect(item: ItemData) -> PackedStringArray:
	var lines: PackedStringArray = []
	for source: GatherSourceData in GameData.get_all_gather_sources():
		if source.item == item:
			_add(lines, _t("Sammeln: %s") % _t(source.find_text) + _tools_of([source]))
	for harvest: HarvestData in GameData.get_all_harvests():
		var steps: Array[HarvestStep] = [harvest.first_step, harvest.fallen_step]
		steps.append_array(harvest.growth.map(func(stage: GrowthStage) -> HarvestStep: return stage.own_step))
		steps = steps.filter(func(step: HarvestStep) -> bool: return step != null and step.item == item)
		if not steps.is_empty():
			_add(lines, _t("Sammeln: %s") % _t(harvest.find_text) + _tools_of(steps))
	for fish: FishData in GameData.get_all_fish():
		if fish.item == item:
			_add(lines, _t("Angeln: am See, dort wo das Wasser mindestens %.1f m tief ist") % fish.min_depth)
	for recipe: RecipeData in GameData.get_all_recipes():
		if recipe.result != null and recipe.result.item == item:
			var needed: PackedStringArray = []
			for entry: ItemAmount in recipe.ingredients:
				needed.append("%d × %s" % [entry.amount, _t(entry.item.display_name)])
			_add(lines, _t("Herstellen %s aus %s") % [_t(STATIONS.get(recipe.station_id, recipe.station_id)), ", ".join(needed)])
	for shop: ShopData in GameData.get_all_shops():
		if shop.sells(item.id):
			_add(lines, _t("Kaufen: %s, %d Batzen") % [_t(shop.display_name), item.buy_price])
	if lines.is_empty():
		for quest: QuestData in GameData.get_all_quests():
			if lines.size() < MOST_QUESTS and quest.reward_items.any(func(entry: ItemAmount) -> bool: return entry.item == item):
				_add(lines, _t("Belohnung der Aufgabe «%s»") % _t(quest.title))
	return lines


# « (schneller mit: Beil)», wenn ein Werkzeug hilft, « (nur mit: Beil, Säge)», wenn es eines braucht.
static func _tools_of(steps: Array) -> String:
	var names: PackedStringArray = []
	for step: HarvestStep in steps:
		for tool: ItemData in step.tools:
			if not _t(tool.display_name) in names:
				names.append(_t(tool.display_name))
	var is_needed: bool = steps.any(func(step: HarvestStep) -> bool: return step.needs_tool)
	return "" if names.is_empty() else (_t(" (nur mit: %s)") if is_needed else _t(" (schneller mit: %s)")) % ", ".join(names)


static func _add(lines: PackedStringArray, line: String) -> void:
	if not line in lines:
		lines.append(line)


static func _t(text: String) -> String:
	return TranslationServer.translate(text)
