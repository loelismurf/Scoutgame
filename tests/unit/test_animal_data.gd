# Tierarten: Modell mit Skelett, alle nötigen Bewegungen, sinnvolle Werte.
extends GutTest

const ALWAYS: Array[StringName] = [Animal.IDLE, Animal.WALK, Animal.RUN, &"eat", Animal.REST, Animal.CALL]


func test_models_and_moves() -> void:
	assert_eq(GameData.get_all_animals().size(), 16, "16 Tierarten")
	for data: AnimalData in GameData.get_all_animals():
		assert_not_null(data.model, data.id)
		var model: Node = data.model.instantiate()
		add_child_autofree(model)
		var player := model.get_node("AnimationPlayer") as AnimationPlayer
		assert_eq(model.find_children("*", "Skeleton3D", true, false).size(), 1, "%s: Skelett" % data.id)
		var needed: Array[StringName] = ALWAYS.duplicate()
		needed.append_array(data.pastimes.keys())
		if not data.greet_move.is_empty():
			needed.append(data.greet_move)
		if data.fright == AnimalData.Fright.FLY or data.home == AnimalData.Home.SKY:
			needed.append(Animal.FLY)
		if data.home == AnimalData.Home.SKY:
			needed.append(Animal.GLIDE)
		if data.home == AnimalData.Home.WATER:
			needed.append(Animal.SWIM)
		for move: StringName in needed:
			assert_true(player.has_animation(move), "%s: Bewegung %s" % [data.id, move])
			if player.has_animation(move):
				assert_eq(player.get_animation(move).loop_mode != Animation.LOOP_NONE, move != Animal.CALL, "%s: %s endlos?" % [data.id, move])


func test_values_make_sense() -> void:
	for data: AnimalData in GameData.get_all_animals():
		assert_gt(data.walk_speed, 0.0, data.id)
		assert_gt(data.run_speed, data.walk_speed, data.id)
		assert_gt(data.walk_stride, 0.0, data.id)
		assert_lt(data.pause_seconds.x, data.pause_seconds.y, data.id)
		assert_false(data.pastimes.is_empty(), data.id)
		assert_true(data.shy_distance == 0.0 or data.flight_distance > data.shy_distance * 0.5, "%s: flüchtet weit genug" % data.id)


func test_pastime_follows_the_weights() -> void:
	var pastimes: Dictionary[StringName, float] = {&"eat": 3.0, &"idle": 1.0}
	assert_eq(Animal.pick_pastime(pastimes, 0.0), &"eat")
	assert_eq(Animal.pick_pastime(pastimes, 0.74), &"eat")
	assert_eq(Animal.pick_pastime(pastimes, 0.76), &"idle")
	assert_eq(Animal.pick_pastime(pastimes, 1.0), &"idle")
