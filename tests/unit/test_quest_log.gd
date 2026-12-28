# Tests für das Quest-Tagebuch (scripts/quests/quest_log.gd) mit den echten Quests aus data/quests/.
extends GutTest

var _log: QuestLog
var _inventory: Inventory
var _feuerholz: QuestData


func before_each() -> void:
	_log = QuestLog.new()
	_inventory = Inventory.new(10)
	_feuerholz = GameData.get_quest("side_feuerholz")
	_log.load_from_dict({"completed": ["main_1_5"]})  # Feuer macht man zuerst mit der Eule


func _event(type: StringName, target: String = "") -> QuestEvent:
	return QuestEvent.new(type, target)


func test_accept() -> void:
	assert_true(_log.can_accept(_feuerholz))
	assert_true(_log.accept(_feuerholz))
	assert_true(_log.is_active("side_feuerholz"))
	assert_eq(_log.get_step("side_feuerholz"), 0)
	assert_false(_log.accept(_feuerholz), "nicht zweimal annehmbar")


func test_requirements_block_follow_up_quest() -> void:
	assert_false(_log.can_accept(GameData.get_quest("scout_aussicht")), "braucht zuerst Feuerholz")


func test_collect_counts_inventory() -> void:
	_log.accept(_feuerholz)
	_inventory.add("holz", 3)
	_log.handle_event(_event(QuestEvent.INVENTORY_CHANGED), _inventory)
	assert_eq(_log.get_step("side_feuerholz"), 0)
	assert_eq(_log.get_progress("side_feuerholz"), 3)
	_inventory.add("holz", 2)
	_log.handle_event(_event(QuestEvent.INVENTORY_CHANGED), _inventory)
	assert_eq(_log.get_step("side_feuerholz"), 1, "5 Holz → weiter zum Abgeben")


func test_full_quest() -> void:
	_log.accept(_feuerholz)
	_inventory.add("holz", 6)
	_log.handle_event(_event(QuestEvent.INVENTORY_CHANGED), _inventory)

	_log.handle_event(_event(QuestEvent.NPC_TALKED, "npc_rueegg"), _inventory)
	assert_eq(_log.get_step("side_feuerholz"), 1, "falsche Figur zählt nicht fürs Abgeben")

	_log.handle_event(_event(QuestEvent.NPC_TALKED, "npc_eule"), _inventory)
	assert_eq(_log.get_step("side_feuerholz"), 2)
	assert_eq(_inventory.count("holz"), 1, "5 Holz wurden abgegeben")

	_log.handle_event(_event(QuestEvent.OBJECT_INTERACTED, "feuerschale_falkennest"), _inventory)
	assert_eq(_log.get_step("side_feuerholz"), 3)

	var finished: Array[String] = _log.handle_event(_event(QuestEvent.NPC_TALKED, "npc_rueegg"), _inventory)
	assert_eq(finished, ["side_feuerholz"] as Array[String])
	assert_true(_log.is_completed("side_feuerholz"))
	assert_false(_log.is_active("side_feuerholz"))
	assert_false(_log.can_accept(_feuerholz), "erledigte Quest nicht nochmals annehmbar")
	assert_true(_log.can_accept(GameData.get_quest("scout_aussicht")), "Folgequest jetzt frei")


func test_already_collected_items_count_immediately() -> void:
	_inventory.add("holz", 5)
	_log.accept(_feuerholz)
	_log.handle_event(_event(QuestEvent.INVENTORY_CHANGED), _inventory)
	assert_eq(_log.get_step("side_feuerholz"), 1)


func test_changed_signal() -> void:
	watch_signals(_log)
	_log.accept(_feuerholz)
	assert_signal_emitted(_log, "changed")


func test_interact_objective_needs_tool() -> void:
	var objective := InteractObjective.new()
	objective.interaction_id = "ast"
	objective.required_tool = GameData.get_item("wanderstock")
	var event: QuestEvent = _event(QuestEvent.OBJECT_INTERACTED, "ast")
	assert_true(objective.is_missing_tool(_inventory))
	assert_eq(objective.update_progress(0, event, _inventory), 0, "ohne Werkzeug zählt es nicht")
	_inventory.add("wanderstock", 1)
	assert_false(objective.is_missing_tool(_inventory))
	assert_eq(objective.update_progress(0, event, _inventory), 1, "mit Werkzeug erledigt")
