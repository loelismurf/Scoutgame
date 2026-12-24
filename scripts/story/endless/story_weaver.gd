# Der Geschichtenweber: erfindet die endlose Geschichte und die Entdeckungsorte (E-039).
#
# Grundidee: Eine erfundene Quest ist durch ihre ID vollständig bestimmt, z. B. «gen_ep_48213_7»
# = Episode 7 des Spielers mit Startwert 48213. Aus diesen Zahlen zieht der Weber mit einem festen
# Zufallsgenerator Thema, Handlung, Ort, Figuren und Texte. Gleiche ID → überall dieselbe Quest:
# auf dem Server, bei Mitspielern und nach dem Laden. Gespeichert werden darum nur die Zahlen
# (StoryThread), nie die erfundenen Texte.
#
# Aufbau einer Geschichte (episodes_per_story Episoden, Standard 3):
#   Auftakt (opening) → Mitte (middle) … → Finale (finale)
# Thema, auslösende Figur, wandernde Figur und Fundstück bleiben in einer Geschichte gleich –
# Handlung und Ort wechseln mit jeder Episode. Danach beginnt die nächste Geschichte. Ohne Ende.
#
# Bausteine (alles Daten, kein Code nötig): data/story/endless/ (weaver.tres, themes/, plots/, sites/).
class_name StoryWeaver
extends RefCounted

const PREFIX: String = "gen_"
const KIND_EPISODE: String = "ep"
const KIND_DISCOVERY: String = "ds"
const KIND_WANDERER: String = "wd"
const ROLE_OPENING: String = "opening"
const ROLE_MIDDLE: String = "middle"
const ROLE_FINALE: String = "finale"
const ROLE_DISCOVERY: String = "discovery"
## Höchstens so viele erfundene Quests merkt sich der Weber (danach rechnet er neu).
const CACHE_SIZE: int = 64

var config: StoryWeaverConfig
var themes: Array[StoryThemeData] = []
var plots: Array[StoryPlotData] = []
var sites: Array[StorySiteData] = []

var _sampler: TerrainSampler
# Zwischenspeicher: quest_id → QuestData bzw. quest_id → Plan (Dictionary)
var _quests: Dictionary = {}
var _plans: Dictionary = {}


func _init(weaver_config: StoryWeaverConfig, theme_list: Array[StoryThemeData],
		plot_list: Array[StoryPlotData], site_list: Array[StorySiteData]) -> void:
	config = weaver_config
	themes = theme_list
	plots = plot_list
	sites = site_list


# --------------------------------------------------------------------------------------------
# IDs
# --------------------------------------------------------------------------------------------

static func episode_id(seed_value: int, number: int) -> String:
	return "%s%s_%d_%d" % [PREFIX, KIND_EPISODE, seed_value, number]


static func discovery_id(seed_value: int, number: int) -> String:
	return "%s%s_%d_%d" % [PREFIX, KIND_DISCOVERY, seed_value, number]


static func is_generated(id: String) -> bool:
	return id.begins_with(PREFIX)


## Zerlegt eine ID: {"kind": "ep"/"ds", "seed": int, "number": int} – leer, wenn sie nicht passt.
static func parse(id: String) -> Dictionary:
	var parts: PackedStringArray = id.split("_")
	if parts.size() != 4 or parts[0] + "_" != PREFIX or parts[1] not in [KIND_EPISODE, KIND_DISCOVERY] \
			or not parts[2].is_valid_int() or not parts[3].is_valid_int():
		return {}
	return {"kind": parts[1], "seed": int(parts[2]), "number": int(parts[3])}


## Kennung der Arbeitsstelle am Ort einer erfundenen Quest (Ziel «interact»).
static func task_id(quest_id: String) -> String:
	return quest_id + "_task"


# --------------------------------------------------------------------------------------------
# Quests und Orte
# --------------------------------------------------------------------------------------------

## Die erfundene Quest zu einer ID (oder null, wenn die ID nicht passt oder Bausteine fehlen).
func build_quest(id: String) -> QuestData:
	if _quests.has(id):
		return _quests[id]
	var plan: Dictionary = describe(id)
	if plan.is_empty():
		return null
	var quest := _make_quest(id, plan)
	if _quests.size() >= CACHE_SIZE:
		_quests.clear()
	_quests[id] = quest
	return quest


## Alles, was zu einer erfundenen Quest gehört (für Quest, Ort in der Welt und Tests):
## kind, number, role, story, beat, theme, plot, site, label, position (Vector2 x/z), giver (NpcData),
## wanderer (NpcData oder null), values (Platzhalter → Text). Leer, wenn die ID nicht passt.
func describe(id: String) -> Dictionary:
	if _plans.has(id):
		return _plans[id]
	var parsed: Dictionary = parse(id)
	if parsed.is_empty() or plots.is_empty() or sites.is_empty():
		return {}
	var plan: Dictionary = _plan_episode(parsed) if parsed["kind"] == KIND_EPISODE else _plan_discovery(parsed)
	if plan.is_empty():
		return {}
	if _plans.size() >= CACHE_SIZE:
		_plans.clear()
	_plans[id] = plan
	return plan


## Ist diese Quest das Finale einer Geschichte?
func is_finale(id: String) -> bool:
	return describe(id).get("role", "") == ROLE_FINALE


## Titel der Geschichte, zu der eine Episode gehört (leer bei Entdeckungsorten).
func story_title_of(id: String) -> String:
	var plan: Dictionary = describe(id)
	return String(plan.get("values", {}).get("thema", "")) if plan.get("kind") == KIND_EPISODE else ""


## Die wandernde Figur zu einer Figuren-ID «gen_wd_…» (für GameData.get_npc), sonst null.
func wanderer_for(npc_id: String) -> NpcData:
	var parts: PackedStringArray = npc_id.split("_")
	if parts.size() != 4 or parts[1] != KIND_WANDERER or not parts[2].is_valid_int() or parts[3].length() < 2:
		return null
	var number_text: String = parts[3].substr(1)
	if not number_text.is_valid_int():
		return null
	var in_story: bool = parts[3].begins_with("s")
	return _wanderer(int(parts[2]), int(number_text), in_story)


# --------------------------------------------------------------------------------------------
# Planen
# --------------------------------------------------------------------------------------------

func _plan_episode(parsed: Dictionary) -> Dictionary:
	if themes.is_empty() or config.givers.is_empty():
		return {}
	var seed_value: int = parsed["seed"]
	var number: int = parsed["number"]
	var per_story: int = maxi(2, config.episodes_per_story)
	@warning_ignore("integer_division")
	var story: int = number / per_story
	var beat: int = number % per_story
	var role: String = _role_for(KIND_EPISODE, number)

	# Was die ganze Geschichte zusammenhält
	var story_rng: RandomNumberGenerator = _rng(seed_value, "story", story)
	var theme: StoryThemeData = _deck_pick(seed_value, "theme", story, themes)
	var giver: NpcData = GameData.get_npc(_deck_pick(seed_value, "giver", story, config.givers))
	if giver == null:
		push_warning("StoryWeaver: Unbekannte Figur in weaver.tres/givers.")
		return {}
	var title: String = _pick_text(story_rng, theme.title_patterns)
	var keepsake: String = _pick_text(story_rng, theme.keepsakes)

	# Was nur diese Episode betrifft
	var plot: StoryPlotData = _pick_plot(seed_value, KIND_EPISODE, number)
	if plot == null:
		return {}
	var plan: Dictionary = _plan_place(seed_value, KIND_EPISODE, number, plot)
	plan.merge({"kind": KIND_EPISODE, "number": number, "role": role, "story": story, "beat": beat,
		"theme": theme, "plot": plot, "giver": giver,
		"wanderer": _wanderer(seed_value, story, true) if plot.needs_wanderer() else null})
	var values: Dictionary = plan["values"]
	values["giver"] = tr(giver.display_name)
	values["wanderer"] = _wanderer(seed_value, story, true).display_name
	values["fund"] = tr(keepsake)
	values["Fund"] = _capitalize(values["fund"])
	values["fund_dativ"] = dative(values["fund"])
	values["thema"] = _fill(title, values)
	return plan


func _plan_discovery(parsed: Dictionary) -> Dictionary:
	var seed_value: int = parsed["seed"]
	var number: int = parsed["number"]
	var plot: StoryPlotData = _pick_plot(seed_value, KIND_DISCOVERY, number)
	if plot == null:
		return {}
	var plan: Dictionary = _plan_place(seed_value, KIND_DISCOVERY, number, plot)
	var wanderer: NpcData = _wanderer(seed_value, number, false)
	plan.merge({"kind": KIND_DISCOVERY, "number": number, "role": ROLE_DISCOVERY, "plot": plot,
		"wanderer": wanderer if plot.needs_wanderer() else null})
	plan["values"]["wanderer"] = wanderer.display_name
	return plan


# Ort: Ortsart, Name, Lage und Richtung.
func _plan_place(seed_value: int, kind: String, number: int, plot: StoryPlotData) -> Dictionary:
	var rng: RandomNumberGenerator = _rng(seed_value, kind + "-site", number)
	var candidates: Array = sites.filter(func(site: StorySiteData) -> bool:
		return plot.site_kinds.is_empty() or site.id in plot.site_kinds)
	if candidates.is_empty():
		candidates = sites
	var site: StorySiteData = _pick(rng, candidates)
	# Nicht zweimal hintereinander dieselbe Ortsart (sofern es Auswahl gibt)
	if number > 0 and candidates.size() > 1:
		var previous: StorySiteData = _pick(_rng(seed_value, kind + "-site", number - 1), candidates)
		if previous == site:
			site = candidates[(candidates.find(site) + 1) % candidates.size()]
	var flur: String = _pick_text(rng, config.place_names)
	var label: String = tr(_pick_text(rng, site.label_patterns)).replace("{flur}", flur)
	var position: Vector2 = _find_position(seed_value, kind, number)
	var values: Dictionary = {"ort": label, "Ort": _capitalize(label), "richtung": _direction_text(position)}
	values.merge(_place_forms(label))
	return {"site": site, "label": label, "position": position, "values": values}


## Handlung wie aus einem Kartenstapel: Alle Bausteine einer Rolle werden gemischt und der Reihe nach
## gezogen; erst wenn alle dran waren, wird neu gemischt. So wiederholt sich nichts zu früh.
## (Themen und auslösende Figuren werden genauso gezogen.)
func _pick_plot(seed_value: int, kind: String, number: int) -> StoryPlotData:
	var role: String = _role_for(kind, number)
	var candidates: Array = _plots_for(role)
	if candidates.is_empty():
		push_warning("StoryWeaver: Kein Handlungsbaustein für die Rolle «%s»." % role)
		return null
	return _deck_pick(seed_value, kind + "-" + role, _occurrence(kind, number), candidates)


## Die Karte Nr. «draw» aus einem gemischten Stapel (Stapel für Stapel neu gemischt).
static func _deck_pick(seed_value: int, topic: String, draw: int, list: Array) -> Variant:
	if list.is_empty():
		return null
	@warning_ignore("integer_division")
	var deck: int = draw / list.size()
	var order: Array = range(list.size())
	_shuffle(_rng(seed_value, topic + "-deck", deck), order)
	return list[order[draw % list.size()]]


## Die wievielte Episode mit dieser Rolle ist das? (Auftakt Nr. 0, 1, 2 … – Mitte Nr. 0, 1, 2 …)
func _occurrence(kind: String, number: int) -> int:
	if kind == KIND_DISCOVERY:
		return number
	var per_story: int = maxi(2, config.episodes_per_story)
	@warning_ignore("integer_division")
	var story: int = number / per_story
	var beat: int = number % per_story
	if beat == 0 or beat == per_story - 1:
		return story
	return story * (per_story - 2) + beat - 1


## Mischt eine Liste mit festem Zufall (Fisher-Yates).
static func _shuffle(rng: RandomNumberGenerator, list: Array) -> void:
	for index: int in range(list.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var temp: Variant = list[index]
		list[index] = list[other]
		list[other] = temp


func _plots_for(role: String) -> Array:
	return plots.filter(func(plot: StoryPlotData) -> bool: return role in plot.roles)


## Stelle in der Geschichte: Auftakt, Mitte, Finale – oder Entdeckungsort.
func _role_for(kind: String, number: int) -> String:
	if kind == KIND_DISCOVERY:
		return ROLE_DISCOVERY
	var per_story: int = maxi(2, config.episodes_per_story)
	var beat: int = number % per_story
	return ROLE_OPENING if beat == 0 else (ROLE_FINALE if beat == per_story - 1 else ROLE_MIDDLE)


## Eine wandernde Figur: in einer Geschichte immer dieselbe (in_story), sonst pro Entdeckungsort.
func _wanderer(seed_value: int, number: int, in_story: bool) -> NpcData:
	var rng: RandomNumberGenerator = _rng(seed_value, "wanderer-" + ("s" if in_story else "d"), number)
	var npc := NpcData.new()
	npc.id = "%s%s_%d_%s%d" % [PREFIX, KIND_WANDERER, seed_value, "s" if in_story else "d", number]
	var known_name: String = _pick_text(rng, config.wanderer_names)
	npc.display_name = tr(known_name)
	npc.greeting = tr(_pick_text(rng, config.wanderer_greetings))
	if not config.wanderer_models.is_empty():
		npc.model = config.wanderer_models[config.wanderer_names.find(known_name) % config.wanderer_models.size()]
	return npc


# --------------------------------------------------------------------------------------------
# Quest zusammensetzen
# --------------------------------------------------------------------------------------------

func _make_quest(id: String, plan: Dictionary) -> QuestData:
	var parsed: Dictionary = parse(id)
	var rng: RandomNumberGenerator = _rng(parsed["seed"], plan["kind"] + "-text", parsed["number"])
	var plot: StoryPlotData = plan["plot"]
	var values: Dictionary = plan["values"]
	var quest := QuestData.new()
	quest.id = id
	quest.generated = true
	quest.title = _fill(_pick_text(rng, plot.title_patterns), values)
	var offer: String = _fill(_pick_text(rng, plot.offer_patterns), values)
	var completion: String = _fill(_pick_text(rng, plot.completion_patterns), values)
	if plan["kind"] == KIND_EPISODE:
		var theme: StoryThemeData = plan["theme"]
		quest.category = "main"
		quest.description = tr("Geschichte «%s» – Teil %d von %d") % [values["thema"], plan["beat"] + 1,
			maxi(2, config.episodes_per_story)]
		if plan["role"] == ROLE_OPENING:
			offer = _fill(_pick_text(rng, theme.intro_patterns), values) + "\n\n" + offer
		if plan["role"] == ROLE_FINALE:
			completion += "\n\n" + _fill(_pick_text(rng, theme.finale_patterns), values)
			quest.reward_xp = config.finale_xp
			quest.reward_batzen = config.finale_batzen
			if not config.finale_items.is_empty():
				var reward := ItemAmount.new()
				reward.item = config.finale_items[rng.randi_range(0, config.finale_items.size() - 1)]
				quest.reward_items.append(reward)
		else:
			completion += "\n\n" + _fill(_pick_text(rng, theme.teaser_patterns), values)
			quest.reward_xp = config.episode_xp
			quest.reward_batzen = config.episode_batzen
		quest.reward_skills = theme.reward_skills.duplicate()
	else:
		quest.category = "side"
		quest.description = tr("Entdeckt: %s, %s.") % [values["Ort"], values["richtung"]]
		quest.reward_xp = config.discovery_xp
		quest.reward_batzen = config.discovery_batzen
		quest.reward_skills = plot.reward_skills.duplicate()
	quest.offer_text = offer
	quest.completion_text = completion
	for step: StoryPlotStep in plot.steps:
		quest.objectives.append_array(_make_objectives(step, id, plan, rng))
	return quest


func _make_objectives(step: StoryPlotStep, quest_id: String, plan: Dictionary,
		rng: RandomNumberGenerator) -> Array[QuestObjective]:
	var values: Dictionary = (plan["values"] as Dictionary).duplicate()
	var result: Array[QuestObjective] = []
	var item: ItemData = null
	var amount: int = 1
	if not step.items.is_empty():
		item = step.items[rng.randi_range(0, step.items.size() - 1)]
		amount = rng.randi_range(step.amount_min, maxi(step.amount_min, step.amount_max))
		values["menge"] = str(amount)
		values["gegenstand"] = tr(item.display_name) if item != null else ""
	var text: String = _fill(_pick_text(rng, step.description_patterns), values)
	var giver_id: String = (plan["giver"] as NpcData).id if plan.get("giver") != null else ""
	var wanderer_id: String = (plan["wanderer"] as NpcData).id if plan.get("wanderer") != null else ""
	match step.kind:
		"talk_giver", "talk_wanderer":
			var talk := TalkObjective.new()
			talk.npc_id = giver_id if step.kind == "talk_giver" else wanderer_id
			talk.description = text
			result.append(talk)
		"go_to_site":
			var go_to := GoToObjective.new()
			go_to.location_id = quest_id
			go_to.description = text
			result.append(go_to)
		"interact_site":
			var interact := InteractObjective.new()
			interact.interaction_id = task_id(quest_id)
			interact.grant_item = step.grant_item
			interact.description = text
			result.append(interact)
		"collect", "bring_giver", "bring_wanderer":
			if item == null:
				return result
			var collect := CollectObjective.new()
			collect.item = item
			collect.amount = amount
			collect.description = text
			result.append(collect)
			if step.kind != "collect":
				var deliver := DeliverObjective.new()
				deliver.item = item
				deliver.amount = amount
				deliver.npc_id = giver_id if step.kind == "bring_giver" else wanderer_id
				var name: String = values["giver"] if step.kind == "bring_giver" else values["wanderer"]
				deliver.description = tr("Bring %s × %s zu %s") % [amount, values["gegenstand"], name]
				result.append(deliver)
	return result


# --------------------------------------------------------------------------------------------
# Lage in der Welt
# --------------------------------------------------------------------------------------------

## Sucht einen freien, flachen Platz ohne Bäume, nicht im Wasser und nicht bei Häusern.
## Entdeckungsorte verteilen sich wie Sonnenblumenkerne rundherum (goldener Winkel), damit sie nicht
## alle auf einer Seite liegen; Episoden-Orte liegen in einer zufälligen Richtung.
func _find_position(seed_value: int, kind: String, number: int) -> Vector2:
	var rng: RandomNumberGenerator = _rng(seed_value, kind + "-place", number)
	var center: Vector2 = config.reference_point
	var preferred: float = deg_to_rad(fposmod(number * 137.508 + float(seed_value % 360), 360.0))
	var fallback := Vector2.INF
	for attempt: int in config.max_tries:
		var angle: float = rng.randf() * TAU
		if kind == KIND_DISCOVERY and attempt * 2 < config.max_tries:
			angle = preferred + rng.randf_range(-0.9, 0.9)
		var radius: float = sqrt(rng.randf_range(config.min_distance ** 2, config.max_distance ** 2))
		# Kompass: 0° = Norden = −z, 90° = Osten = +x
		var candidate: Vector2 = center + Vector2(sin(angle), -cos(angle)) * radius
		if not _inside_world(candidate):
			continue
		if fallback == Vector2.INF:
			fallback = candidate
		if is_good_place(candidate):
			return candidate
	if fallback == Vector2.INF:
		fallback = center + Vector2(0, -config.min_distance)
	push_warning("StoryWeaver: Kein guter Platz für %s %d gefunden – nehme einen Ersatzplatz." % [kind, number])
	return fallback


## Taugt dieser Punkt (x, z) für einen neuen Ort? (öffentlich für Tests)
func is_good_place(point: Vector2) -> bool:
	var sampler: TerrainSampler = _get_sampler()
	if sampler == null:
		return true
	if sampler.pad_clearance(point.x, point.y) < config.pad_margin or sampler.gorge_clearance(point.x, point.y) < config.pad_margin:
		return false
	var clearance: Array = sampler.path_clearance(point.x, point.y, config.water_margin + 5.0)
	var edge: float = clearance[0]
	if edge < 2.5 or (clearance[1] and edge < config.water_margin):
		return false  # nicht auf dem Weg, nicht am Bach
	var ring: Array[Vector2] = [Vector2.ZERO]
	for index: int in 8:
		ring.append(Vector2.from_angle(index * TAU / 8.0) * config.clear_radius)
	for offset: Vector2 in ring:
		var x: float = point.x + offset.x
		var z: float = point.y + offset.y
		if sampler.slope_degrees_at(x, z) > config.max_slope or not sampler.is_tree_free(x, z) \
				or sampler.is_under_lake(x, z, sampler.height_at(x, z), 0.5):
			return false
	return true


func _inside_world(point: Vector2) -> bool:
	if config.world == null:
		return true
	var limit: float = config.world.size * 0.5 - config.world_margin
	return absf(point.x) <= limit and absf(point.y) <= limit


func _get_sampler() -> TerrainSampler:
	if _sampler == null and config.world != null:
		_sampler = TerrainSampler.new(config.world)
	return _sampler


## «etwa 300 m nordwestlich vom Pfadiheim»
func _direction_text(point: Vector2) -> String:
	var offset: Vector2 = point - config.reference_point
	var bearing: float = fposmod(rad_to_deg(atan2(offset.x, -offset.y)), 360.0)
	var words: Array[String] = [tr("nördlich"), tr("nordöstlich"), tr("östlich"), tr("südöstlich"), tr("südlich"),
		tr("südwestlich"), tr("westlich"), tr("nordwestlich")]
	var word: String = words[int(round(bearing / 45.0)) % 8]
	var meters: int = maxi(50, int(round(offset.length() / 50.0)) * 50)
	return tr("etwa %d m %s %s") % [meters, word, tr(config.reference_phrase)]


# --------------------------------------------------------------------------------------------
# Hilfen
# --------------------------------------------------------------------------------------------

## Fester Zufall: gleiche Eingaben → gleiche Folge, auf jedem Rechner.
static func _rng(seed_value: int, topic: String, number: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:%d" % [seed_value, topic, number])
	return rng


static func _pick(rng: RandomNumberGenerator, list: Array) -> Variant:
	return list[rng.randi_range(0, list.size() - 1)] if not list.is_empty() else null


static func _pick_text(rng: RandomNumberGenerator, list: Array[String]) -> String:
	return list[rng.randi_range(0, list.size() - 1)] if not list.is_empty() else ""


## Setzt Platzhalter ein: «Finde {ort}» → «Finde die alte Mauer am Krähenfels».
func _fill(pattern: String, values: Dictionary) -> String:
	var text: String = tr(pattern)
	for key: String in values:
		text = text.replace("{%s}" % key, String(values[key]))
	return text


## Dativ einer Wortgruppe mit «die»/«das»: «die alte Mauer am Krähenfels» → «der alten Mauer am Krähenfels»,
## «das verlassene Biwak» → «dem verlassenen Biwak». Adjektive zwischen Artikel und Nomen bekommen «-n».
## Andere Texte bleiben, wie sie sind (deshalb: Fundstücke und Orte immer mit «die» oder «das»).
static func dative(text: String) -> String:
	var words: PackedStringArray = text.split(" ")
	if words.size() < 2 or words[0] not in ["die", "das"]:
		return text
	words[0] = "der" if words[0] == "die" else "dem"
	var index: int = 1
	while index < words.size() - 1 and words[index] == words[index].to_lower():
		if words[index].ends_with("e"):
			words[index] += "n"
		index += 1
	return " ".join(words)


## «zur alten Mauer …» / «zum alten Biwak …», «bei der alten Mauer …» / «beim alten Biwak …»
static func _place_forms(label: String) -> Dictionary:
	var dative_label: String = dative(label)
	var rest: String = dative_label.substr(4)  # ohne «der »/«dem »
	var feminine: bool = dative_label.begins_with("der ")
	var forms: Dictionary = {"ort_dativ": dative_label,
		"zum_ort": ("zur " if feminine else "zum ") + rest,
		"beim_ort": ("bei der " if feminine else "beim ") + rest}
	if not dative_label.begins_with("der ") and not dative_label.begins_with("dem "):
		forms["zum_ort"] = "zu " + label
		forms["beim_ort"] = "bei " + label
	forms["Beim_ort"] = _capitalize(forms["beim_ort"])
	return forms


static func _capitalize(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1) if not text.is_empty() else text
