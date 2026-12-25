# Feuer-Minispiel: Reihenfolge der Handgriffe und Glut (data/minigames/feuer.tres).
extends GutTest

var _data: FireGameData = GameData.fire_game


func _order(ids: Array[String]) -> PackedInt32Array:
	var all_ids: Array = _data.steps.map(func(step: FireStep) -> String: return step.id)
	var result := PackedInt32Array()
	for id: String in ids:
		result.append(all_ids.find(id))
	return result


func test_steps_are_consistent() -> void:
	var ids: Array = _data.steps.map(func(step: FireStep) -> String: return step.id)
	for step: FireStep in _data.steps:
		assert_eq(ids.count(step.id), 1, "%s: nur einmal" % step.id)
		for needed: String in step.needs:
			assert_has(ids, needed, "%s braucht %s" % [step.id, needed])
		if step.is_wrong or not step.needs.is_empty():
			assert_false(step.explanation.is_empty(), "%s: erklärt, warum nicht" % step.id)
		if not step.is_wrong:
			assert_false(step.description.is_empty(), "%s: Rückmeldung" % step.id)


func test_order_is_free_where_it_makes_sense() -> void:
	assert_true(_data.is_correct(_order(["laub", "steine", "zunder", "aestchen", "dickes_holz", "wasser", "anzuenden"])))
	assert_true(_data.is_correct(_order(["wasser", "laub", "steine", "zunder", "aestchen", "dickes_holz", "anzuenden"])))
	assert_false(_data.is_correct(_order(["laub", "steine", "zunder", "aestchen", "dickes_holz", "anzuenden", "wasser"])), "Wasser zu spät")
	assert_false(_data.is_correct(_order(["laub", "steine", "zunder", "aestchen", "dickes_holz", "wasser"])), "nicht angezündet")
	assert_false(_data.is_correct(PackedInt32Array([1, 1, 99, -1])), "Unsinn vom Client")


func test_embers_need_the_right_breath() -> void:
	var never := FireEmbers.new(_data)
	var always := FireEmbers.new(_data)
	var careful := FireEmbers.new(_data)
	for i: int in 400:
		never.update(0.05, false)
		always.update(0.05, true)
		careful.update(0.05, careful.glow < 0.6)
	assert_false(never.is_burning(), "ohne Pusten geht die Glut aus")
	assert_false(always.is_burning(), "zu viel Pusten hilft nicht")
	assert_true(careful.is_burning(), "im grünen Bereich brennt es")
