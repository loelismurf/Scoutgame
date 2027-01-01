# Alles, was der Server über EINEN Spieler weiss: Rucksack, Truhe, Quests und Fortschritt (Rang, Batzen …).
# Gespeichert wird dieser Zustand von SaveSession (scripts/save/save_session.gd).
class_name PlayerState
extends RefCounted

## Verbindungs-Nummer im laufenden Spiel (Solo: immer 1). Wechselt bei jeder Verbindung.
var player_id: int
## Dauerhafte Spieler-ID (UUID v4, Persistenzmodell 2). Unter dieser ID wird gespeichert.
var account_id: String = ""
var inventory: Inventory
## Persönliche Truhe. Überall derselbe Inhalt, egal welche Truhe man öffnet (ChestService).
var chest: Inventory
var quest_log: QuestLog
var progression: Progression
var needs: Needs
var deed_board: GoodDeedBoard
## Lager (Planung, laufendes Lager, Lagerchronik).
var camp: CampState
## Faden der endlosen Geschichte (Episoden, Entdeckungsorte, Chronik) – scripts/story/endless/.
var story_thread: StoryThread
## Kleider, die dieser Person gehören.
var wardrobe: Wardrobe
## Gewähltes Aussehen, wie es die Person eingestellt hat. null = noch nie gewählt. Was sie wirklich trägt, sagt worn_look.
var look: CharacterLook = null
## Gekauftes Zubehör fürs Reiten (TackData.id). Gehört der Person, nicht dem Pferd.
var tack: Array[String] = []
## Pfadiname aus der Taufe (Kapitel 1), leer bis dahin.
var pfadiname: String = ""
## Stummgeschaltete und blockierte Spieler (Konto-IDs). Blockieren wirkt in beide Richtungen.
var muted: Array[String] = []
var blocked: Array[String] = []
## Darf die eigene Gruppe dieser Person Streiche spielen (E-174)?
var allows_pranks: bool = true
## Hier war diese Person, bevor sie zuletzt mit einem Befehl von weit her gereist ist (null = nirgends). Für «/zurück».
var way_back: WorldPosition = null
## Was diese Person selbst entdeckt hat (Nebel auf der Karte). Steht wie die Position neben dem Zustand in der Spielerdatei
## (SaveSession), damit nicht jede Buchung die ganze Karte mitschreibt.
var explored: ExploredMap = ExploredMap.new()


func _init(id: int, backpack_slots: int) -> void:
	player_id = id
	inventory = Inventory.new(backpack_slots)
	chest = Inventory.new(GameData.rules.chest_slots)
	quest_log = QuestLog.new()
	progression = Progression.new(GameData.progression)
	needs = Needs.new()
	deed_board = GoodDeedBoard.new()
	camp = CampState.new()
	story_thread = StoryThread.new()
	wardrobe = Wardrobe.new()


## Abzeichen am Ärmel einer Uniform: die höchste verdiente Etappe ihrer Stufe (BadgeData.id), leer = noch keine.
func get_step_badge(uniform_id: String) -> String:
	var uniform: UniformData = GameData.get_uniform(uniform_id)
	var highest: BadgeData = null
	for badge_id: String in progression.badges:
		var badge: BadgeData = GameData.get_badge(badge_id)
		if badge == null or uniform == null or not badge.is_step() or badge.stage != uniform.stage:
			continue
		if highest == null or badge.order > highest.order:
			highest = badge
	return highest.id if highest != null else ""


## Uniformen der eigenen Stufe. Nur in der Piostufe gibt es mehr als eine.
func own_uniforms() -> Array[UniformData]:
	return GameData.get_all_uniforms().filter(func(uniform: UniformData) -> bool: return uniform.stage == progression.stage)


## Was die Figur mit diesem Aussehen wirklich trägt: die Uniform der eigenen Stufe, nur eigene Kleider, am Ärmel die höchste
## verdiente Etappe.
func fit_look(wanted: CharacterLook) -> CharacterLook:
	var result: CharacterLook = wardrobe.fit(wanted)
	var uniforms: Array[UniformData] = own_uniforms()
	if not uniforms.any(func(uniform: UniformData) -> bool: return uniform.id == wanted.uniform):
		result.uniform = uniforms[0].id
	result.step_badge = get_step_badge(result.uniform)
	return result


## Neues Aussehen merken. Was sie davon wirklich trägt, sagt worn_look.
func choose_look(wanted: CharacterLook) -> void:
	wardrobe.adopt(wanted)
	look = wanted.duplicate(true) as CharacterLook
	look.step_badge = ""  # verdient, nicht gewählt


## Das trägt die Figur gerade.
func worn_look() -> CharacterLook:
	return fit_look(look if look != null else GameData.default_look)


## Für den Spielstand und das Journal (ohne Position – die speichert SaveSession separat).
func to_dict() -> Dictionary:
	return {"inventory": inventory.to_dict(), "chest": chest.to_compact_dict(), "quests": quest_log.to_dict(), "progression": progression.to_dict(),
		"needs": needs.to_dict(), "deed_board": deed_board.to_dict(),
		"camp": camp.to_dict(), "story_thread": story_thread.to_dict(), "wardrobe": wardrobe.to_dict(), "tack": tack.duplicate(),
		"look": look.to_dict() if look != null else {},
		"pfadiname": pfadiname, "muted": muted.duplicate(), "blocked": blocked.duplicate(), "allows_pranks": allows_pranks,
		"way_back": way_back.to_list() if way_back != null else []}


func load_from_dict(data: Dictionary) -> void:
	# Lager zuerst: Es macht Vorlagen aus eCamp oder Exporten bekannt, deren Missionen im Tagebuch stehen.
	camp.load_from_dict(data.get("camp", {}))
	tack.assign(data.get("tack", []).filter(func(tack_id: Variant) -> bool: return tack_id is String and GameData.get_tack(tack_id) != null))
	chest.load_from_dict(data.get("chest", {}))
	inventory.load_from_dict(data.get("inventory", {}))
	quest_log.load_from_dict(data.get("quests", {}))
	wardrobe.load_from_dict(data.get("wardrobe"))
	look = CharacterLook.from_dict(data["look"]) if data.get("look") is Dictionary and not data["look"].is_empty() else null
	progression.load_from_dict(data.get("progression", {}))  # meldet: Kleider und Aussehen stehen da schon
	needs.load_from_dict(data.get("needs", {}))
	deed_board.load_from_dict(data.get("deed_board", {}))
	story_thread.load_from_dict(data.get("story_thread", {}))
	pfadiname = String(data.get("pfadiname", ""))
	way_back = WorldPosition.from_list(data.get("way_back"))
	muted.assign(data.get("muted", []).map(func(value: Variant) -> String: return String(value)))
	allows_pranks = bool(data.get("allows_pranks", true))
	blocked.assign(data.get("blocked", []).map(func(value: Variant) -> String: return String(value)))
