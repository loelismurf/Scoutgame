# Lagerbudget (Konzept 5, «Lagerbudget im Spielserver» – eCamp hat kein Finanzmodul).
# Reine Rechnung ohne Zustand, getestet in tests/unit/test_camp_budget.gd. Alle Werte in Batzen.
#
#   Einnahmen: Lagerbeitrag × Teilnehmende (man selbst + NPC-Abteilung) + Zustupf vom Dorf
#   Ausgaben:  Platzmiete × Lagertage + Lebensmittel (Einkaufspreis) + Programm-Material × Blöcke
#
# Das Budget muss aufgehen (Saldo ≥ 0), sonst startet das Lager nicht. Lebensmittel bringt man selbst mit –
# die Lagerkasse zahlt sie beim Start zurück (wie Spesen im echten Lager). Der Überschuss geht am Schluss
# in die Abteilungskasse; ein kleiner Überschuss gilt als faires Budget (Bonus).
class_name CampBudget
extends RefCounted


## Rechnet das Budget für ein geplantes Programm.
## Ergebnis: {income: [{label, amount}], expenses: [{label, amount}], total_income, total_expenses,
##            balance, food, participants, contribution}
static func calculate(template: CampTemplate, program: Array, contribution: int, rules: CampRules) -> Dictionary:
	var participants: int = 1 + rules.npc_participants.size()
	var food: int = food_cost(template, program, rules)
	var income: Array[Dictionary] = [
		{"label": TranslationServer.translate("Lagerbeitrag %d × %d Personen") % [contribution, participants],
			"amount": contribution * participants},
		{"label": TranslationServer.translate("Zustupf vom Dorf"), "amount": rules.village_subsidy},
	]
	var days: int = template.days if template != null else 0
	var expenses: Array[Dictionary] = [
		{"label": TranslationServer.translate("Platzmiete %d Lagertage") % days, "amount": rules.rent_per_day * days},
		{"label": TranslationServer.translate("Lebensmittel"), "amount": food},
		{"label": TranslationServer.translate("Programm-Material %d Blöcke") % program.size(),
			"amount": rules.program_cost_per_block * program.size()},
	]
	var total_income: int = _sum(income)
	var total_expenses: int = _sum(expenses)
	return {"income": income, "expenses": expenses, "total_income": total_income,
		"total_expenses": total_expenses, "balance": total_income - total_expenses, "food": food,
		"participants": participants, "contribution": contribution}


## Einkaufswert der Lebensmittel (verbrauchte Kategorien) fürs Programm.
static func food_cost(template: CampTemplate, program: Array, rules: CampRules) -> int:
	if template == null:
		return 0
	var total: int = 0
	var needed: Dictionary = template.material_for(program)
	for item_id: String in needed:
		var item: ItemData = GameData.get_item(item_id)
		if item != null and item.category in rules.consumed_categories:
			total += item.buy_price * int(needed[item_id])
	return total


## Ist ein Lagerbeitrag erlaubt? (innerhalb der Grenzen und auf der Schrittweite)
static func is_valid_contribution(amount: int, rules: CampRules) -> bool:
	return amount >= rules.contribution_min and amount <= rules.contribution_max \
		and (rules.contribution_step <= 1 or (amount - rules.contribution_min) % rules.contribution_step == 0)


## Fair = aufgegangen und nicht mehr Überschuss als nötig.
static func is_fair(balance: int, rules: CampRules) -> bool:
	return balance >= 0 and balance <= rules.fair_surplus_max


static func _sum(lines: Array[Dictionary]) -> int:
	var total: int = 0
	for line: Dictionary in lines:
		total += int(line["amount"])
	return total
