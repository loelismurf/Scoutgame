# Prüft, ob die Knoten der Knotenkunde wirklich diese Knoten sind: Entlang jedes Seils muss jede Kreuzung stimmen.
# Die erwarteten Folgen sind von echten Knoten abgelesen, nicht aus den Daten erzeugt.
extends GutTest

# O = dieses Seil liegt oben, U = es liegt unten. Eine Folge pro Seil, vom langen Teil zum losen Ende.
const CROSSINGS: Dictionary = {
	"samariterknoten": ["UOUUOU", "OUOOUO"],  # UOU|UOU: beide Teile auf derselben Seite, sonst wäre es ein Altweiberknoten
	"achterknoten": ["OUOUOUOU"],
	"mastwurf": ["UOOU"],  # beide Enden unter dem schrägen Seil
	"freundschaftsknoten": ["UOOUOUOOU", "UOOUUUOOU"],  # vorne UO|OU: jeder Teil einmal drüber, einmal drunter; hinten kreuzt Rot vor Gelb
	"spierenstich": ["UUOOUOOUUOOU", "UUOOUOOUUOOU"],
	"weberknoten": ["UOOUUOUO", "OUOUUO"],
	"zimmermannsstich": ["UOUOUOUOUOUOUO"],
	"palstek": ["OUUOOUOUUOUOOU"],
	"flaschenknoten": ["UOOUUOUOOU"],  # die Bucht geht unter dem langen Seil durch und über den Rand des Auges
	"fuhrmannsknoten": ["OUOOOUUUOUUOOU"],  # O U O und U O U: dreimal verdreht, dann die Bucht
	"brezelknoten": ["OUUO" + "UOUO" + "OUOU"],  # langes Seil, dann zwei gegengleiche halbe Schläge
	"doppelter_achter": ["OOUUOOUUOOUUOOUU" + "UUOOUUOOUUOOUUOO"],  # der Achter, überall mit zwei Seilen
	"ankerknoten": ["UOOU"],  # beide Enden unter dem Querstück
	"prusikknoten": ["UOUOUO" + "OUOUOU", "OUOU" + "UOUO"],  # links und rechts je zwei Windungen ums Hauptseil
	# Flaschenknoten; dann hängt der Karabiner in der Schlaufe und das Seil im Karabiner; die Brezel geht um beide Seile.
	"spannerknoten": ["UOOUUOUO" + "UO" + "OU" + "OUUO" + "OUUO" + "OU" + "UOOUUO" + "OUUOOU", "UU" + "OO"],
}
# V = vor der Stange durch, H = hinten durch. Zuerst die senkrechte, dann die waagrechte Stange.
const POLES: Dictionary = {
	"mastwurf": ["VHVHV"],  # immer in derselben Richtung herum
	"zimmermannsstich": ["HVV"],
	"brezelknoten": ["VH"],
	"ankerknoten": ["VH" + "HV"],
	"spannerknoten": ["VH"],
	"kreisbund": ["VHVHV" + "HHHHHHHH" + "VVVV", "VVVVVVVV" + "HHHH" + "VH"],  # vier Runden, zwei Würgeschläge, Brezel
	"kreuzbund": ["VHVHV" + "VHVHVHVHVHVH" + "VVVV", "VVVVVV" + "HHHH" + "VH"],  # vorne schräg über beide, hinten nur um die Senkrechte
	# Mastwurf links, dann abwechselnd vor und hinter den Stangen, in der Mitte ein zweiter Mastwurf zum Schluss.
	"dreibeinbund": ["VHVHV" + "HVHVHV", "HVHVHV" + "H" + "VHVHV", "VHVHVH"],
}


func test_crossings_match_the_real_knots() -> void:
	for id: String in CROSSINGS:
		var knot: KnotData = GameData.get_knot(id)
		var last: int = knot.layout_after(knot.order)
		var final: Array[Dictionary] = KnotGeometry.crossings(_lines(knot, last))
		for index: int in knot.ropes.size():
			assert_eq(_read_crossings(final, index), CROSSINGS[id][index], "%s, Seil %d" % [id, index])


# Beim Zusammenziehen darf sich kein Seil durch ein anderes hindurch bewegen: Was schon liegt, kreuzt sich in jeder Stufe gleich.
func test_every_stage_has_the_same_crossings() -> void:
	for knot: KnotData in GameData.get_all_knots():
		if knot.is_lashing:
			continue  # Bünde: Windungen rücken zusammen und liegen übereinander; siehe die Prüfung an den Stangen
		var last: int = knot.layout_after(knot.order)
		var final: Array[Dictionary] = KnotGeometry.crossings(_lines(knot, last))
		for layout: int in last:
			var crossings: Array[Dictionary] = KnotGeometry.crossings(_lines(knot, layout))
			var reaches: Array = _reaches(knot, layout)
			for index: int in knot.ropes.size():
				assert_eq(_read_crossings(crossings, index, reaches), _read_crossings(final, index, reaches), "%s, Seil %d, Stufe %d" % [knot.id, index, layout])


func test_ropes_never_touch_at_a_crossing() -> void:
	for knot: KnotData in GameData.get_all_knots():
		for layout: int in knot.layout_after(knot.order) + 1:
			var reaches: Array = _reaches(knot, layout)
			for crossing: Dictionary in KnotGeometry.crossings(_lines(knot, layout)):
				if not _is_there(crossing, reaches):
					continue
				assert_gt(crossing.gap, 0.3, "%s: klares Oben und Unten bei Wegpunkt %d und %d" % [knot.id,
					crossing.over_at / KnotGeometry.SUBDIVISIONS, crossing.under_at / KnotGeometry.SUBDIVISIONS])


func test_ropes_run_in_front_of_or_behind_the_poles() -> void:
	for knot: KnotData in GameData.get_all_knots():
		var poles: Array[Dictionary] = knot.get_poles()
		if knot.id in ["parallelbund", "schiefer_parallelbund"]:
			continue  # um beide Stangen gewickelt: siehe test_parallel_lashings_wrap_both_poles
		assert_eq(poles.size(), POLES.get(knot.id, []).size(), knot.id)
		for layout: int in knot.layout_after(knot.order) + 1:
			for index: int in poles.size():
				assert_eq(_read_pole(_lines(knot, layout)[0], poles[index]), POLES[knot.id][index], "%s, Stange %d, Stufe %d" % [knot.id, index, layout])


func test_parallel_lashings_wrap_both_poles() -> void:
	for id: String in ["parallelbund", "schiefer_parallelbund"]:
		var knot: KnotData = GameData.get_knot(id)
		for pole: Dictionary in knot.get_poles():
			var sides: String = "".join(_lines(knot, 0).map(func(line: PackedVector3Array) -> String: return _read_pole(line, pole)))
			assert_gt(sides.count("VHV"), 3, "%s: mehrmals vorne und hinten herum" % id)


func test_steps_lead_the_rope_to_the_points() -> void:
	for knot: KnotData in GameData.get_all_knots():
		var steps: int = knot.order.size()
		assert_eq([knot.step_ropes.size(), knot.step_reaches.size()], [steps, steps], "%s: Angaben zu jedem Schritt" % knot.id)
		for step: int in steps:
			var rope_index: int = knot.step_ropes[step]
			if rope_index == KnotData.TIGHTEN:
				continue
			var reach: int = knot.step_reaches[step]
			var before: PackedInt32Array = knot.order.slice(0, step)
			assert_gt(reach, knot.reach_after(rope_index, before), "%s, Schritt %d: Das Seil kommt weiter" % [knot.id, step + 1])
			var end: Vector3 = knot.ropes[rope_index].path_at(knot.layout_after(before))[reach]
			assert_almost_eq(knot.points[knot.order[step]], Vector2(end.x, end.y), Vector2(0.1, 0.1),
				"%s, Schritt %d: Der Punkt liegt am Seilende" % [knot.id, step + 1])
		for index: int in knot.ropes.size():
			var rope: KnotRope = knot.ropes[index]
			assert_eq(knot.reach_after(index, knot.order), rope.path.size() - 1, "%s: Am Schluss liegt das ganze Seil" % knot.id)
			for tight: PackedVector3Array in rope.tight_paths:
				assert_eq(tight.size(), rope.path.size(), "%s: gleich viele Punkte" % knot.id)


# Immer ist mindestens ein richtiger Punkt da, und Festziehen erscheint erst, wenn der Knoten so weit ist.
func test_the_next_point_is_always_on_the_board() -> void:
	for knot: KnotData in GameData.get_all_knots():
		for step: int in knot.order.size():
			var done: PackedInt32Array = knot.order.slice(0, step)
			assert_true(knot.is_point_shown(done, knot.order[step]), "%s: Schritt %d ist zu sehen" % [knot.id, step + 1])
			if knot.step_ropes[step] == KnotData.TIGHTEN:
				assert_eq(knot.step_shown_from[step], step, "%s: Festziehen erst am Schluss" % knot.id)
				assert_gt(knot.step_layouts[step], knot.layout_after(done), "%s: Schritt %d zieht zusammen" % [knot.id, step + 1])


func test_swapped_steps_are_right_too() -> void:
	var knot: KnotData = GameData.get_knot("samariterknoten")
	var swapped: PackedInt32Array = knot.order.duplicate()
	swapped[3] = knot.order[4]
	swapped[4] = knot.order[3]
	assert_true(knot.is_correct(knot.order))
	assert_true(knot.is_correct(swapped), "Zuerst Rot durch die blaue Schlaufe geht auch")
	swapped[2] = knot.order[4]
	swapped[4] = knot.order[2]
	assert_false(knot.is_correct(swapped), "Der erste halbe Knoten kommt zuerst")
	assert_false(knot.is_correct(knot.order.slice(1)), "nicht fertig")
	assert_false(knot.is_correct(PackedInt32Array([-1, 99])), "Unsinn vom Client")


# Beim Spierenstich ist es egal, mit welchem Seil man anfängt oder ob man abwechselt.
func test_fisherman_knot_may_start_with_either_rope() -> void:
	var knot: KnotData = GameData.get_knot("spierenstich")
	var steps: Array = [[], []]
	for step: int in knot.order.size():
		if knot.step_ropes[step] != KnotData.TIGHTEN:
			steps[knot.step_ropes[step]].append(knot.order[step])
	var tighten := PackedInt32Array([knot.order[-1]])
	assert_eq(steps[0].size(), steps[1].size(), "beide Seile machen dasselbe")
	assert_true(knot.is_correct(PackedInt32Array(steps[0] + steps[1]) + tighten), "Blau zuerst")
	assert_true(knot.is_correct(PackedInt32Array(steps[1] + steps[0]) + tighten), "Rot zuerst")
	var mixed: Array = []
	for index: int in steps[0].size():
		mixed.append_array([steps[1][index], steps[0][index]])
	assert_true(knot.is_correct(PackedInt32Array(mixed) + tighten), "abwechselnd")
	assert_false(knot.is_next(PackedInt32Array(), steps[1][1]), "aber jedes Seil der Reihe nach")
	assert_false(knot.is_next(PackedInt32Array(steps[1]), tighten[0]), "und festziehen erst am Schluss")
	assert_eq(knot.order[knot.next_step(PackedInt32Array([steps[1][0]]))], steps[1][1], "wer mit Rot beginnt, bekommt den Tipp zu Rot")


func test_double_figure_eight_lies_around_the_trunk() -> void:
	var knot: KnotData = GameData.get_knot("doppelter_achter")
	var near: int = 0
	for point: Vector3 in _lines(knot, 1)[0]:
		var gap: float = Vector2(point.x, point.y).distance_to(knot.prop_center) - (knot.prop_width + knot.ropes[0].width) * 0.5
		assert_gt(gap, -0.5, "nicht im Stamm")
		if gap < 1.0:
			near += 1
	assert_gt(near, 6 * KnotGeometry.SUBDIVISIONS, "rundum am Stamm")


# Zusammengezogen liegt bei Kreuz- und Kreisbund alles nahe an den Stangen.
func test_square_lashings_are_tight() -> void:
	for id: String in ["kreuzbund", "kreisbund"]:
		var knot: KnotData = GameData.get_knot(id)
		var first: int = knot.step_reaches[0]
		var last: int = knot.step_reaches[6]
		var loose: float = _farthest(knot, 0, first, last)
		var tight: float = _farthest(knot, 1, first, last)
		assert_lt(tight, loose * 0.85, "%s zieht sich sichtbar zusammen" % id)
		assert_lt(tight, knot.prop_width * 0.5 + knot.ropes[0].width * 7.0, "%s: Seil neben Seil, ohne Luft" % id)


func test_clove_hitch_of_the_parallel_lashing_stays_off_the_second_pole() -> void:
	var knot: KnotData = GameData.get_knot("parallelbund")
	var second: Rect2 = knot.get_poles()[1].rect
	for layout: int in 3:
		var line: PackedVector3Array = _lines(knot, layout)[0]
		for index: int in (knot.step_reaches[0] - 2) * KnotGeometry.SUBDIVISIONS:
			assert_lt(line[index].x + knot.ropes[0].width * 0.5, second.position.x, "Stufe %d, Punkt %d" % [layout, index])


func test_points_can_be_clicked_apart() -> void:
	for knot: KnotData in GameData.get_all_knots():
		for a: int in knot.points.size():
			assert_true(Rect2(Vector2.ZERO, KnotData.BOARD_SIZE).grow(-3).has_point(knot.points[a]), "%s: Punkt auf dem Brett" % knot.id)
		for step: int in knot.order.size():
			var done: PackedInt32Array = knot.order.slice(0, step)
			var shown: Array = range(knot.points.size()).filter(func(index: int) -> bool: return knot.is_point_shown(done, index))
			for a: int in shown:
				for b: int in shown:
					if a < b:
						assert_gt(knot.points[a].distance_to(knot.points[b]), 7.0, "%s: Punkte %d und %d" % [knot.id, a, b])


func _lines(knot: KnotData, layout: int) -> Array[PackedVector3Array]:
	var lines: Array[PackedVector3Array] = []
	for rope: KnotRope in knot.ropes:
		lines.append(KnotGeometry.smooth(rope.path_at(layout)))
	return lines


# Grösster Abstand von der Brettmitte (nach rechts oder links) zwischen zwei Wegpunkten.
func _farthest(knot: KnotData, layout: int, from: int, to: int) -> float:
	var line: PackedVector3Array = _lines(knot, layout)[0]
	var result: float = 0.0
	for index: int in range(from * KnotGeometry.SUBDIVISIONS, to * KnotGeometry.SUBDIVISIONS):
		result = maxf(result, absf(line[index].x - KnotData.BOARD_SIZE.x * 0.5))
	return result


# Wie weit jedes Seil in dieser Stufe höchstens reicht (Index auf der glatten Linie).
func _reaches(knot: KnotData, layout: int) -> Array:
	var done := PackedInt32Array()
	for step: int in knot.order.size():
		if knot.step_layouts[step] <= layout:
			done.append(knot.order[step])
	return range(knot.ropes.size()).map(func(index: int) -> int: return knot.reach_after(index, done) * KnotGeometry.SUBDIVISIONS)


func _is_there(crossing: Dictionary, reaches: Array) -> bool:
	return reaches.is_empty() or (crossing.over_at < reaches[crossing.over] and crossing.under_at < reaches[crossing.under])


func _read_crossings(crossings: Array[Dictionary], rope_index: int, reaches: Array = []) -> String:
	var passes: Array = []
	for crossing: Dictionary in crossings:
		if not _is_there(crossing, reaches):
			continue
		if crossing.over == rope_index:
			passes.append([crossing.over_at, "O"])
		if crossing.under == rope_index:
			passes.append([crossing.under_at, "U"])
	passes.sort()
	return "".join(passes.map(func(entry: Array) -> String: return entry[1]))


# Ein Seil, das mitten vor der Stange nach hinten wechselt, ergäbe zwei Buchstaben und fiele auf.
func _read_pole(line: PackedVector3Array, pole: Dictionary) -> String:
	var text: String = ""
	var last: String = ""
	for point: Vector3 in line:
		var side: String = ""
		if KnotData.is_on_pole(pole, Vector2(point.x, point.y)):
			side = "V" if point.z > pole.height else "H"
		if side != last:
			text += side
		last = side
	return text
