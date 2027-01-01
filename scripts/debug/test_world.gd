# Testwelt: etwas direkt ausprobieren (z. B. die Gitarre mit Griffen), ohne es vorher freizuspielen.
#
# Start: Knopf «Testwelt» im Startmenü, oder «-- --testwelt», oder gleich an einen Ort mit «-- --testwelt=gitarre».
# Drinnen öffnet F10 das Testfenster (TestPanel): Vorbereitungen aus data/testing/setups/, alle Gegenstände, Batzen.
#
# Der echte Spielstand bleibt unberührt: Hier wird nichts gespeichert (SaveSession.enabled), jeder Start beginnt frisch.
# Im fertigen Spiel gibt es die Testwelt nicht, nur im Editor und in Test-Exporten (is_available). Sie läuft immer allein (Solo),
# darum darf dieses Skript den Spielerstand direkt ändern: Es gehört zum lokalen Server.
class_name TestWorld
extends RefCounted

const COMMAND_LINE_FLAG: String = "--testwelt"
const CONFIG: TestWorldConfig = preload("res://data/testing/test_world.tres")
const SETUPS_DIR: String = "res://data/testing/setups/"
const TUTORIAL: TutorialConfig = preload("res://data/balancing/tutorial.tres")

## Läuft gerade die Testwelt? Ändern nur mit start() und stop().
static var is_active: bool = false
## Diese Vorbereitung läuft gleich nach dem Laden (leer = das Testfenster öffnet sich).
static var first_setup_id: String = ""


## Nur im Editor und in Test-Exporten.
static func is_available() -> bool:
	return OS.is_debug_build()


## Vor dem Szenenwechsel aufrufen (Startmenü). Danach wird nichts mehr gespeichert, bis stop().
static func start(setup_id: String = "") -> void:
	if not is_available():
		return
	is_active = true
	first_setup_id = setup_id
	SaveSession.enabled = false
	Network.start_solo()


## Zurück im Startmenü: Ab jetzt gilt wieder der echte Spielstand.
static func stop() -> void:
	if is_active:
		is_active = false
		first_setup_id = ""
		SaveSession.enabled = true


## Alles aufschliessen (einmal, sobald die Hauptszene steht): Ausbildung erledigt, Fähigkeiten hoch, Geld im Sack.
static func prepare(player_id: int) -> void:
	var state: PlayerState = Server.get_state(player_id)
	if not is_active or state == null:
		return
	if CONFIG.skips_training:
		state.quest_log.load_from_dict({"completed": TUTORIAL.get_quest_ids()})
		Server.start_story(player_id)
	for skill: SkillData in GameData.get_all_skills():
		var skill_ids: Array[String] = [skill.id]
		var needed: int = 0
		for level: int in range(1, CONFIG.skill_level):
			needed += state.progression.xp_for_skill_level(level)
		state.progression.add_xp(needed - state.progression.skill_xp.get(skill.id, 0), skill_ids)
	state.progression.add_batzen(CONFIG.batzen)
	state.progression.award_badges(GameData.get_all_badges())  # jetzt still, sonst stören die Meldungen später beim Testen


# --------------------------------------------------------------------------------------------
# Vorbereitungen
# --------------------------------------------------------------------------------------------

static func get_setups() -> Array[TestSetup]:
	var result: Array[TestSetup] = []
	for path: String in GameData.list_resource_files(SETUPS_DIR):
		result.append(load(path) as TestSetup)
	result.sort_custom(func(a: TestSetup, b: TestSetup) -> bool: return a.order < b.order)
	return result


## null, wenn es keine mit diesem Kurznamen gibt.
static func get_setup(id: String) -> TestSetup:
	for setup: TestSetup in get_setups():
		if setup.id == id:
			return setup
	return null


## Gibt, was fehlt, stellt die Figur hin und benutzt das Objekt dort. Mehrmals klicken schadet nicht.
static func run(player: Player, setup: TestSetup) -> void:
	if not is_active:
		return
	if StoryInstances.is_instance_position(player.global_position):
		Events.message_requested.emit(setup.display_name, "Von hier aus geht das nicht. Nimm zuerst den Ausgang.")
		return
	var inventory: Inventory = Server.get_state(player.player_id).inventory
	for entry: ItemAmount in setup.items:
		var missing: int = entry.amount - inventory.count(entry.item.id)
		if missing > 0:
			inventory.add_or_overflow(entry.item.id, missing)  # was nicht in den Rucksack passt, liegt in der Truhe
	ChaseRound.stop_current()
	Server.horses.force_dismount(player.player_id)
	Server.boats.force_leave(player.player_id)
	player.stand_up()
	if setup.round_data != null:
		ChaseRound.begin(player, setup.round_data)
		return
	var world: GameWorld = GameWorld.of(player)
	Server.teleport_player(player.player_id, place_of(world, setup), deg_to_rad(setup.yaw_degrees))
	Events.message_requested.emit(setup.display_name, setup.hint)
	if not setup.use_path.is_empty():
		(world.get_node(setup.anchor).get_node(setup.use_path) as Interactable).interact(player)


## Hier steht die Figur: neben dem Objekt, aber nie im Boden.
static func place_of(world: GameWorld, setup: TestSetup) -> WorldPosition:
	var anchor: WorldPosition = WorldPosition.of((world.get_node(setup.anchor) as Node3D).global_position)
	var place := WorldPosition.new(anchor.x + setup.offset.x, 0.0, anchor.z + setup.offset.z)
	place.y = maxf(anchor.y + setup.offset.y, world.ground_at(place, 0.1).y)
	return place


# --------------------------------------------------------------------------------------------
# Gegenstände und Geld
# --------------------------------------------------------------------------------------------

## So viele gibt ein Klick.
static func amount_of(item: ItemData) -> int:
	return 1 if item.category == "tool" else mini(CONFIG.item_step, item.max_stack)


static func give(player_id: int, item: ItemData) -> void:
	if not is_active:
		return
	var amount: int = amount_of(item)
	if Server.get_state(player_id).inventory.add(item.id, amount):
		Server.player_notified.emit(player_id, "+%d %s" % [amount, item.display_name])
	else:
		Server.player_notified.emit(player_id, "Kein Platz im Rucksack.")


static func give_batzen(player_id: int) -> void:
	if is_active:
		Server.grant_batzen(player_id, CONFIG.batzen_step)


## Leerer Rucksack, z. B. um zu sehen, was ohne Material passiert.
static func empty_backpack(player_id: int) -> void:
	if is_active:
		var inventory: Inventory = Server.get_state(player_id).inventory
		for item_id: String in inventory.get_totals():
			inventory.remove(item_id, inventory.count(item_id))
