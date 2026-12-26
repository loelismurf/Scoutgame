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
	"spannerknoten": ["UOOUUOUOOUOU" + "OUUO" + "OU" + "UOUO" + "OUOU"],  # Flaschenknoten mit Schlaufe, dann die Brezel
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
	"dreibeinbund": ["VHVHV" + "HVHVHV", "HVHVHV" + "HV", "VHVHVH" + "HVH"],  # abwechselnd vor und hinter den Stangen
}


func test_crossings_match_the_real_knots() -> void:
	for id: String in CROSSINGS:
		var knot: KnotData = GameData.get_knot(id)
		for tight: bool in [false, true]:
			var crossings: Array[Dictionary] = KnotGeometry.crossings(_lines(knot, tight))
			for index: int in knot.ropes.size():
				assert_eq(_read_crossings(crossings, index), CROSSINGS[id][index], "%s, Seil %d, festgezogen: %s" % [id, index, tight])


func test_ropes_never_touch_at_a_crossing() -> void:
	for knot: KnotData in GameData.get_all_knots():
		for tight: bool in [false, true]:
			for crossing: Dictionary in KnotGeometry.crossings(_lines(knot, tight)):
				assert_gt(crossing.gap, 0.3, "%s: klares Oben und Unten bei Wegpunkt %d und %d" % [knot.id,
					crossing.over_at / KnotGeometry.SUBDIVISIONS, crossing.under_at / KnotGeometry.SUBDIVISIONS])


func test_ropes_run_in_front_of_or_behind_the_poles() -> void:
	for knot: KnotData in GameData.get_all_knots():
		var poles: Array[Dictionary] = knot.get_poles()
		if knot.id in ["parallelbund", "schiefer_parallelbund"]:
			continue  # um beide Stangen gewickelt: siehe test_parallel_lashings_wrap_both_poles
		assert_eq(poles.size(), POLES.get(knot.id, []).size(), knot.id)
		for tight: bool in [false, true]:
			for index: int in poles.size():
				assert_eq(_read_pole(_lines(knot, tight)[0], poles[index]), POLES[knot.id][index],
					"%s, Stange %d, festgezogen: %s" % [knot.id, index, tight])


func test_parallel_lashings_wrap_both_poles() -> void:
	for id: String in ["parallelbund", "schiefer_parallelbund"]:
		var knot: KnotData = GameData.get_knot(id)
		for pole: Dictionary in knot.get_poles():
			var sides: String = "".join(_lines(knot, false).map(func(line: PackedVector3Array) -> String: return _read_pole(line, pole)))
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
			assert_gt(reach, knot.reach_after(rope_index, step), "%s, Schritt %d: Das Seil kommt weiter" % [knot.id, step + 1])
			var end: Vector3 = knot.ropes[rope_index].path[reach]
			assert_almost_eq(knot.points[knot.order[step]], Vector2(end.x, end.y), Vector2(0.1, 0.1),
				"%s, Schritt %d: Der Punkt liegt am Seilende" % [knot.id, step + 1])
		for index: int in knot.ropes.size():
			var rope: KnotRope = knot.ropes[index]
			assert_eq(knot.reach_after(index, steps), rope.path.size() - 1, "%s: Am Schluss liegt das ganze Seil" % knot.id)
			assert_true(rope.tight_path.is_empty() or rope.tight_path.size() == rope.path.size(), "%s: gleich viele Punkte" % knot.id)


func test_points_can_be_clicked_apart() -> void:
	for knot: KnotData in GameData.get_all_knots():
		for a: int in knot.points.size():
			assert_true(Rect2(Vector2.ZERO, KnotData.BOARD_SIZE).grow(-3).has_point(knot.points[a]), "%s: Punkt auf dem Brett" % knot.id)
			for b: int in range(a + 1, knot.points.size()):
				assert_gt(knot.points[a].distance_to(knot.points[b]), 7.0, "%s: Punkte %d und %d" % [knot.id, a, b])


func _lines(knot: KnotData, tight: bool) -> Array[PackedVector3Array]:
	var lines: Array[PackedVector3Array] = []
	for rope: KnotRope in knot.ropes:
		lines.append(KnotGeometry.smooth(rope.tight_path if tight and not rope.tight_path.is_empty() else rope.path))
	return lines


func _read_crossings(crossings: Array[Dictionary], rope_index: int) -> String:
	var passes: Array = []
	for crossing: Dictionary in crossings:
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
