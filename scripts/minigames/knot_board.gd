# Das Brett des Knoten-Minispiels: zeichnet Stangen, Seile und die Punkte zum Anklicken.
# Ein Klick auf den richtigen Punkt führt das Seilende auf seinem Weg dorthin, sonst wackelt das Brett kurz.
# Was vorne liegt, sagt die Höhe (z) im Weg des Seils. Der Server prüft am Ende die ganze Reihenfolge
# (KnotPanel → Client.tie_knot).
#
# So entsteht das «drüber» und «drunter»: Zuerst werden alle Seile ganz gezeichnet, danach an jeder Kreuzung ein
# kurzes Stück des oberen Seils nochmals. Stangen teilen das Bild in Schichten: hinter, zwischen und vor den Stangen.
class_name KnotBoard
extends Control

## Ein Schritt geschafft (richtiger Punkt).
signal step_done(done: int)
## Falscher Punkt angeklickt.
signal mistake
## Alle Schritte geschafft – die Reihenfolge für den Server.
signal finished(sequence: PackedInt32Array)

const BACKGROUND: Color = Color(0.93, 0.87, 0.74)
const FRAME: Color = Color(0.55, 0.4, 0.25)
const WOOD_COLOR: Color = Color(0.58, 0.42, 0.27)
const TEXT_COLOR: Color = Color(0.25, 0.17, 0.1)
const POINT_RADIUS: float = 13.0
## So weit neben einem Punkt zählt ein Klick noch (Radien). Mit Touch gilt TouchConfig.knot_reach.
const MOUSE_REACH: float = 1.6
## Abstand der schrägen Litzen auf dem Seil in Bildpunkten.
const STRAND_GAP: float = 9.0
const LABEL_SIZE: int = 15
## So viele Wegpunkte pro Sekunde wandert ein Seilende.
const ROPE_SPEED: float = 7.0
const TIGHTEN_SECONDS: float = 0.9

var knot: KnotData
var sequence: PackedInt32Array = PackedInt32Array()
## Tipp: Der nächste richtige Punkt blinkt, und das nächste Stück Seil ist blass zu sehen.
var show_hint: bool = false:
	set(value):
		show_hint = value
		queue_redraw()

## Für den Ausdruck (KnotPrint): weisser Grund, keine Punkte und kein Rahmen.
var for_print: bool = false

var _shake: float = 0.0
var _hint_time: float = 0.0
# Wie weit jedes Seil gerade gezeichnet ist (Index auf der glatten Linie) und wie fest der Knoten ist: 0 = locker,
# 1 = erste Stufe (KnotRope.tight_paths) … Dazwischen läuft die Bewegung.
var _shown: PackedFloat32Array = PackedFloat32Array()
var _layout: float = 0.0
# Pro Stufe: die glatte Linie jedes Seils und alle Kreuzungen.
var _smooth: Array = []
var _crossings: Array = []
# Für das laufende Bild: Linien in Bildpunkten, z = Höhe.
var _lines: Array[PackedVector3Array] = []
var _lengths: Array[PackedFloat32Array] = []  # Länge des Seils bis zu jedem Punkt der Linie
var _scale: float = 1.0


func _ready() -> void:
	custom_minimum_size = Vector2(560, 374)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	resized.connect(queue_redraw)


func start(new_knot: KnotData) -> void:
	knot = new_knot
	sequence = PackedInt32Array()
	show_hint = false
	_smooth.clear()
	_crossings.clear()
	for layout: int in knot.layout_after(knot.order) + 1:
		var lines: Array[PackedVector3Array] = []
		for rope: KnotRope in knot.ropes:
			lines.append(KnotGeometry.smooth(rope.path_at(layout)))
		_smooth.append(lines)
		_crossings.append(KnotGeometry.crossings(lines))
	skip_animation()


func is_finished() -> bool:
	return knot != null and sequence.size() == knot.order.size()


## Einen Punkt wählen (auch für Tests). Gibt zurück, ob er richtig war.
func choose_point(point_index: int) -> bool:
	if knot == null or is_finished():
		return false
	if not knot.is_next(sequence, point_index):
		_shake = 0.35
		mistake.emit()
		queue_redraw()
		return false
	sequence.append(point_index)
	show_hint = false
	step_done.emit(sequence.size())
	if is_finished():
		finished.emit(sequence)
	queue_redraw()
	return true


## Seile sofort dorthin legen, wo sie nach den gemachten Schritten sind.
func skip_animation() -> void:
	_shown.resize(knot.ropes.size())
	for index: int in knot.ropes.size():
		_shown[index] = _target_reach(index, sequence)
	_layout = knot.layout_after(sequence)
	queue_redraw()


func _process(delta: float) -> void:
	if knot == null or not is_visible_in_tree():
		return
	var moving: bool = false
	for index: int in _shown.size():
		var target: float = _target_reach(index, sequence)
		if not is_equal_approx(_shown[index], target):
			_shown[index] = target if knot.ropes[index].is_metal \
				else move_toward(_shown[index], target, ROPE_SPEED * KnotGeometry.SUBDIVISIONS * delta)
			moving = true
	# Erst zusammenziehen, wenn die Seile am Ziel sind (KnotData.step_layouts).
	var target_layout: float = knot.layout_after(sequence)
	if not moving and _layout < target_layout:
		_layout = move_toward(_layout, target_layout, delta / TIGHTEN_SECONDS)
		moving = true
	if moving or _shake > 0.0 or show_hint:
		_shake = maxf(_shake - delta, 0.0)
		_hint_time += delta
		queue_redraw()


func _target_reach(rope_index: int, done: PackedInt32Array) -> float:
	return knot.reach_after(rope_index, done) * KnotGeometry.SUBDIVISIONS


# Die gewählten Punkte und dazu der nächste (für den Tipp).
func _with_next() -> PackedInt32Array:
	return sequence + PackedInt32Array([knot.order[knot.next_step(sequence)]])


func _gui_input(event: InputEvent) -> void:
	if knot == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var reach: float = InputMode.TOUCH_CONFIG.knot_reach if InputMode.is_touch else MOUSE_REACH
		var nearest: int = -1
		var nearest_distance: float = POINT_RADIUS * reach
		for index: int in knot.points.size():
			var distance: float = _to_screen(knot.points[index]).distance_to(event.position)
			if knot.is_point_shown(sequence, index) and distance <= nearest_distance:
				nearest = index
				nearest_distance = distance
		if nearest >= 0:
			choose_point(nearest)
			accept_event()


# Bretteinheiten → Bildpunkte. Das Brett behält sein Seitenverhältnis und sitzt in der Mitte.
func _to_screen(point: Vector2) -> Vector2:
	_scale = minf(size.x / KnotData.BOARD_SIZE.x, size.y / KnotData.BOARD_SIZE.y)
	var shake := Vector2(sin(_shake * 60.0) * 8.0 * _shake, 0)
	return size * 0.5 + (point - KnotData.BOARD_SIZE * 0.5) * _scale + shake


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE if for_print else BACKGROUND)
	if knot != null:
		_update_lines()
		if knot.prop == KnotData.Prop.TRUNK:
			_draw_trunk()
		var lowest: float = -INF
		for pole: Dictionary in knot.get_poles():
			if pole.height > lowest:  # gleich hohe Stangen liegen nebeneinander, dazwischen ist kein Seil
				_draw_ropes(lowest, pole.height)
			_draw_pole(pole)
			lowest = pole.height
		_draw_ropes(lowest, INF)
	if for_print:
		return
	if knot != null:
		_draw_points()
	draw_rect(Rect2(Vector2.ZERO, size), FRAME, false, 3.0)


func _update_lines() -> void:
	_lines.clear()
	_lengths.clear()
	var from_layout: int = mini(floori(_layout), _smooth.size() - 1)
	var to_layout: int = mini(from_layout + 1, _smooth.size() - 1)
	var part: float = smoothstep(0.0, 1.0, _layout - from_layout)
	for index: int in knot.ropes.size():
		var from: PackedVector3Array = _smooth[from_layout][index]
		var to: PackedVector3Array = _smooth[to_layout][index]
		var line := PackedVector3Array()
		var lengths := PackedFloat32Array()
		var length: float = 0.0
		for at: int in from.size():
			var point: Vector3 = from[at].lerp(to[at], part)
			var spot: Vector2 = _to_screen(Vector2(point.x, point.y))
			if at > 0:
				length += spot.distance_to(_flat(line[at - 1]))
			line.append(Vector3(spot.x, spot.y, point.z))
			lengths.append(length)
		_lines.append(line)
		_lengths.append(lengths)


func _draw_pole(pole: Dictionary) -> void:
	var rect: Rect2 = pole.rect
	var middle: Vector2 = _to_screen(KnotData.BOARD_SIZE * 0.5)
	# Schiefe Stangen: um die Brettmitte gedreht zeichnen.
	draw_set_transform(middle - middle.rotated(pole.turn), pole.turn)
	var upright: bool = rect.size.y > rect.size.x
	var from: Vector2 = _to_screen(rect.position)
	var area := Rect2(from, _to_screen(rect.end) - from)
	# Stangen reichen bis zum Rand, auch wenn das Fenster breiter ist als das Brett.
	if upright:
		area = Rect2(area.position.x, -60, area.size.x, size.y + 120)
	else:
		area = Rect2(-5, area.position.y, size.x + 10, area.size.y)
	draw_rect(area, WOOD_COLOR)
	# Rund wirken lassen: zu den Rändern hin dunkler, dazu ein paar Rindenstriche.
	for strip: int in 8:
		var shade := Color(0.2, 0.12, 0.05, absf(strip - 2.5) * 0.07)
		var strip_size: Vector2 = Vector2(area.size.x / 8.0, area.size.y) if upright else Vector2(area.size.x, area.size.y / 8.0)
		draw_rect(Rect2(area.position + strip_size * (Vector2(strip, 0) if upright else Vector2(0, strip)), strip_size), shade)
	draw_rect(area, WOOD_COLOR.darkened(0.55), false, 2.0)
	draw_set_transform(Vector2.ZERO)


# Baumstamm von oben: Rinde, Holz und Jahrringe.
func _draw_trunk() -> void:
	var center: Vector2 = _to_screen(knot.prop_center)
	var radius: float = knot.prop_width * 0.5 * _scale
	draw_circle(center, radius, WOOD_COLOR.darkened(0.45), true, -1.0, true)
	draw_circle(center, radius * 0.88, WOOD_COLOR.lightened(0.35), true, -1.0, true)
	for ring: int in range(1, 5):
		draw_arc(center + Vector2(ring, -ring) * 0.6, radius * 0.88 * ring / 5.0, 0, TAU, 40, WOOD_COLOR, 1.5, true)


# Alle Seilstücke zeichnen, deren Höhe zwischen «from_height» und «to_height» liegt.
func _draw_ropes(from_height: float, to_height: float) -> void:
	for index: int in _lines.size():
		var last: int = _visible_until(index)
		var run_start: int = -1
		for at: int in last + 1:
			var inside: bool = _lines[index][at].z >= from_height and _lines[index][at].z < to_height
			if inside and run_start < 0:
				run_start = at
			if run_start >= 0 and (not inside or at == last):
				_draw_strand(index, maxi(run_start - 1, 0), at)
				run_start = -1
	# Beim Zusammenziehen gelten die Kreuzungen der Stufe, die näher liegt.
	for crossing: Dictionary in _crossings[mini(roundi(_layout), _crossings.size() - 1)]:
		if crossing.height < from_height or crossing.height >= to_height:
			continue
		if crossing.over_at >= _visible_until(crossing.over) or crossing.under_at >= _visible_until(crossing.under):
			continue
		_draw_patch(crossing)


# Bis zu welchem Index ein Seil sichtbar ist. Beim Tipp gehört das nächste Stück (blass) dazu.
func _visible_until(rope_index: int) -> int:
	var until: float = _shown[rope_index]
	if show_hint and not is_finished():
		until = maxf(until, _target_reach(rope_index, _with_next()))
	return mini(int(until), _lines[rope_index].size() - 1)


# An einer Kreuzung das obere Seil nochmals zeichnen, gerade lang genug, um das untere zu überdecken.
func _draw_patch(crossing: Dictionary) -> void:
	var lengths: PackedFloat32Array = _lengths[crossing.over]
	var needed: float = knot.ropes[crossing.under].width * _scale * 0.95
	var from: int = crossing.over_at
	var to: int = crossing.over_at + 1
	var middle: float = lengths[from]
	while from > 0 and middle - lengths[from] < needed:
		from -= 1
	while to < _visible_until(crossing.over) and lengths[to] - middle < needed:
		to += 1
	_draw_strand(crossing.over, from, to)


# Ein Stück Seil: dunkler Rand, Farbe, heller Streifen, schräge Litzen. Was erst der Tipp zeigt, ist blass.
func _draw_strand(rope_index: int, from: int, to: int) -> void:
	var real: int = int(_shown[rope_index])
	if from < real and to > real:
		_draw_strand(rope_index, real, to)
		_draw_strand(rope_index, from, real)
		return
	if to <= from:
		return
	var rope: KnotRope = knot.ropes[rope_index]
	var color: Color = rope.color if to <= real else rope.color.lerp(BACKGROUND, 0.65)
	var edge: Color = color.darkened(0.5) if to <= real else color.darkened(0.2)
	var width: float = rope.width * _scale
	var line := PackedVector2Array()
	for at: int in range(from, to + 1):
		line.append(_flat(_lines[rope_index][at]))
	draw_polyline(line, edge, width, true)
	draw_polyline(line, color, width - 3.0, true)
	draw_polyline(line, color.lightened(0.25), width * 0.25, true)
	if rope.is_metal:
		return
	for at: int in range(from + 1, to):
		if floori(_lengths[rope_index][at] / STRAND_GAP) != floori(_lengths[rope_index][at - 1] / STRAND_GAP):
			var here: Vector2 = _flat(_lines[rope_index][at])
			var along: Vector2 = _flat(_lines[rope_index][at - 1]).direction_to(_flat(_lines[rope_index][at + 1]))
			var slant: Vector2 = (along.orthogonal() + along * 0.6) * (width * 0.5 - 1.5)
			draw_line(here - slant, here + slant, edge, 1.0, true)
	# Seilende: ein heller Klebstreifen, damit man sieht, welches Stück man führt.
	if to == _visible_until(rope_index) and to >= 2:
		var end: Vector2 = line[line.size() - 1]
		var back: Vector2 = line[line.size() - 1].direction_to(line[maxi(line.size() - 3, 0)])
		draw_line(end, end + back * width * 0.7, edge, width, true)
		draw_line(end + back * 1.5, end + back * (width * 0.7 - 1.5), Color(0.98, 0.95, 0.85), width - 3.0, true)


func _draw_points() -> void:
	var font: Font = get_theme_default_font()
	var taken: Array[Rect2] = []
	for index: int in knot.points.size():
		if knot.is_point_shown(sequence, index):
			taken.append(Rect2(_to_screen(knot.points[index]), Vector2.ZERO).grow(POINT_RADIUS))
	for index: int in knot.points.size():
		if not knot.is_point_shown(sequence, index):
			continue
		var center: Vector2 = _to_screen(knot.points[index])
		var text: String = tr(knot.point_labels[index])
		var plate: Rect2 = _find_label_place(center, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE), taken)
		taken.append(plate)
		draw_rect(plate, Color(1, 0.98, 0.9, 0.85))
		draw_string(font, plate.position + Vector2(4, font.get_ascent(LABEL_SIZE)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, TEXT_COLOR)
	# Die Kreise zuletzt, damit kein Text einen Punkt verdeckt.
	for index: int in knot.points.size():
		if not knot.is_point_shown(sequence, index):
			continue
		var color := Color(0.3, 0.22, 0.14)
		if show_hint and knot.is_next(sequence, index):
			color = Color(0.95, 0.5, 0.0).lerp(Color(1, 0.85, 0.2), 0.5 + 0.5 * sin(_hint_time * 8.0))
		draw_circle(_to_screen(knot.points[index]), POINT_RADIUS, Color(1, 0.98, 0.9, 0.75))
		draw_arc(_to_screen(knot.points[index]), POINT_RADIUS, 0, TAU, 32, color, 4.0, true)


# Platz für den Text: unter, über, rechts oder links vom Punkt – wo er am wenigsten verdeckt.
func _find_label_place(center: Vector2, text_size: Vector2, taken: Array[Rect2]) -> Rect2:
	var plate := Vector2(text_size.x + 8, text_size.y)
	var gap: float = POINT_RADIUS + 3
	var places: Array[Vector2] = [
		Vector2(-plate.x * 0.5, gap), Vector2(-plate.x * 0.5, -gap - plate.y),
		Vector2(gap, -plate.y * 0.5), Vector2(-gap - plate.x, -plate.y * 0.5),
	]
	var best := Rect2()
	var least_hidden: int = -1
	for place: Vector2 in places:
		var rect := Rect2(center + place, plate)
		rect.position = rect.position.clamp(Vector2(4, 4), size - plate - Vector2(4, 4))
		# Andere Texte und Punkte zu verdecken ist viel schlimmer als ein Stück Seil.
		var hidden: int = 0
		for other: Rect2 in taken:
			hidden += 1000 if other.intersects(rect) else 0
		for index: int in _lines.size():
			for at: int in _visible_until(index):
				hidden += 1 if rect.has_point(_flat(_lines[index][at])) else 0
		if least_hidden < 0 or hidden < least_hidden:
			best = rect
			least_hidden = hidden
	return best


func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.y)
