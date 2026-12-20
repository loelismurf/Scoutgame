# Lagerbudget (Block E): reine Rechnung mit den Werten aus data/camps/camp_rules.tres.
extends GutTest

const TEMPLATE: String = "wochenendlager_falkennest"

var _rules: CampRules
var _template: CampTemplate


func before_all() -> void:
	_rules = GameData.camp_rules
	_template = GameData.get_camp_template(TEMPLATE)


func _expected_balance(contribution: int, program: Array) -> int:
	var participants: int = 1 + _rules.npc_participants.size()
	var food: int = CampBudget.food_cost(_template, program, _rules)
	return contribution * participants + _rules.village_subsidy \
		- _rules.rent_per_day * _template.days - food - _rules.program_cost_per_block * program.size()


func test_food_counts_only_consumed_items() -> void:
	var program: Array = [{"activity": "zmittag", "day": 1, "slot": 1}, {"activity": "lagerbau", "day": 1, "slot": 0}]
	var expected: int = GameData.get_item("brot").buy_price * 2 + GameData.get_item("apfel").buy_price * 2
	assert_eq(CampBudget.food_cost(_template, program, _rules), expected, "Holz und Bretter sind keine Lebensmittel")


func test_income_minus_expenses() -> void:
	var program: Array = _template.suggested_program
	var budget: Dictionary = CampBudget.calculate(_template, program, _rules.contribution_default, _rules)
	assert_eq(budget["participants"], 1 + _rules.npc_participants.size(), "man selbst + NPC-Abteilung")
	assert_eq(budget["balance"], budget["total_income"] - budget["total_expenses"])
	assert_eq(budget["balance"], _expected_balance(_rules.contribution_default, program))
	assert_gte(int(budget["balance"]), 0, "Startwerte: das Falkennest-Lager geht auf")


func test_fair_and_unfair_budget() -> void:
	var program: Array = _template.suggested_program
	var nothing: Dictionary = CampBudget.calculate(_template, program, 0, _rules)
	assert_lt(int(nothing["balance"]), 0, "ohne Lagerbeitrag geht es nicht auf")
	var fair_found: bool = false
	var amount: int = _rules.contribution_min
	while amount <= _rules.contribution_max:
		if CampBudget.is_fair(int(CampBudget.calculate(_template, program, amount, _rules)["balance"]), _rules):
			fair_found = true
		amount += _rules.contribution_step
	assert_true(fair_found, "mit den Werten aus data/ gibt es einen fairen Lagerbeitrag")
	assert_false(CampBudget.is_fair(-1, _rules))
	assert_false(CampBudget.is_fair(_rules.fair_surplus_max + 1, _rules))


func test_contribution_limits() -> void:
	assert_true(CampBudget.is_valid_contribution(_rules.contribution_default, _rules))
	assert_false(CampBudget.is_valid_contribution(_rules.contribution_max + _rules.contribution_step, _rules))
	assert_false(CampBudget.is_valid_contribution(_rules.contribution_min - 1, _rules))
	if _rules.contribution_step > 1:
		assert_false(CampBudget.is_valid_contribution(_rules.contribution_min + 1, _rules), "nur in Schritten")


func test_duties_are_complete() -> void:
	var duties: Array[CampDutyData] = GameData.get_camp_duties()
	assert_gte(duties.size(), 4, "Küche, Feuer, Material, Sanität")
	var own: int = 0
	for duty: CampDutyData in duties:
		var quest: QuestData = GameData.get_quest(duty.quest_id)
		assert_not_null(quest, "Quest für Ämtli %s" % duty.id)
		if quest != null:
			assert_eq(quest.category, "camp")
			assert_true(quest.repeatable, "jedes Lager wieder")
		if duty.default_assignee.is_empty():
			own += 1
		else:
			assert_has(_rules.npc_participants, duty.default_assignee, "NPC ist im Lager")
	assert_gte(own, _rules.min_own_duties, "Startverteilung erfüllt die Regel")
