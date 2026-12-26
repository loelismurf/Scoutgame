# Baut die kleinen Formen für GroundCover: Grasbüschel, Klee, Blümchen, Kiesel, Zweig und Blatt.
# UV2.x: quer über den Halm, −1 am linken und 1 am rechten Rand (dort wird er dunkler, in der Mitte liegt die helle Rippe).
# UV: x = Höhe im Halm (0 = am Boden, 1 = Spitze; dort wiegt der Wind), y = 1 für Blütenblätter. Keine Eckfarben: Die gehen
# im Compatibility-Renderer verloren, sobald ein MultiMesh eigene Werte pro Stück hat.
class_name CoverMeshes
extends RefCounted


## Gibt es von dieser Form eine einfachere für weiter weg?
static func has_simple(shape: CoverLayer.Shape) -> bool:
	return shape in [CoverLayer.Shape.GRASS, CoverLayer.Shape.PEBBLE, CoverLayer.Shape.TWIG]


## simple: weniger Dreiecke bei gleichem Umriss, für Stücke ab GroundCover.SIMPLE_FROM Metern.
static func build(shape: CoverLayer.Shape, simple: bool = false) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + shape
	match shape:
		CoverLayer.Shape.GRASS:
			for index: int in 9:
				_blade(tool, rng, 0.17, Vector2(0.14, 0.33), 0.014 if simple else 0.011, not simple)
		CoverLayer.Shape.GRASS_SIMPLE:
			for index: int in 6:
				_blade(tool, rng, 0.26, Vector2(0.16, 0.32), 0.022, false)
		CoverLayer.Shape.GRASS_SHORT:
			for index: int in 6:
				_blade(tool, rng, 0.13, Vector2(0.05, 0.16), 0.008, false)
		CoverLayer.Shape.CLOVER:
			for index: int in 4:
				_clover(tool, rng)
		CoverLayer.Shape.FLOWER:
			for index: int in 2:
				_flower(tool, rng)
		CoverLayer.Shape.PEBBLE:
			_pebble(tool, rng, simple)
		CoverLayer.Shape.TWIG:
			_stick(tool, Vector3(-0.17, 0.012, 0.0), Vector3(0.16, 0.02, 0.03), 0.009)
			if not simple:
				_stick(tool, Vector3(0.03, 0.018, 0.01), Vector3(0.12, 0.03, -0.08), 0.006)
		CoverLayer.Shape.LEAF:
			_leaf(tool)
	tool.index()
	return tool.commit()


static func _corner(tool: SurfaceTool, at: Vector3, normal: Vector3, tip: float, petal: float, across: float) -> void:
	tool.set_uv2(Vector2(across, 0.0))
	tool.set_uv(Vector2(tip, petal))
	tool.set_normal(normal)
	tool.add_vertex(at)


static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tips: Vector3, petal: float = 0.0) -> void:
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	if normal.y < 0.0:
		normal = -normal
	_corner(tool, a, normal, tips.x, petal, 0.0)
	_corner(tool, b, normal, tips.y, petal, 0.0)
	_corner(tool, c, normal, tips.z, petal, 0.0)


# Ein Halm: unten breit, oben spitz, nach aussen gebogen. bent = zwei Stücke statt einem. Alle Ecken eines Halms haben dieselbe
# Normale; so teilen sich die Dreiecke ihre Ecken (index() in build), und die Grafikkarte rechnet nur halb so viele.
static func _blade(tool: SurfaceTool, rng: RandomNumberGenerator, spread: float, height: Vector2, half: float, bent: bool) -> void:
	var out := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
	var root: Vector3 = out * rng.randf() * spread
	var tall: float = rng.randf_range(height.x, height.y)
	var side: Vector3 = Vector3.UP.cross(out).rotated(Vector3.UP, rng.randf_range(-0.8, 0.8)) * half
	var lean: float = tall * rng.randf_range(0.15, 0.6)
	var tip: Vector3 = root + Vector3.UP * tall + out * lean
	var normal: Vector3 = (Vector3.UP * lean - out * tall).normalized()
	if normal.y < 0.0:
		normal = -normal
	var middle: Vector3 = root + Vector3.UP * tall * 0.58 + out * lean * 0.3
	# Ecke: Ort, Höhe im Halm, quer
	var corners: Array[Array] = [[root - side, 0.0, -1.0], [root + side, 0.0, 1.0], [tip, 1.0, 0.0]]
	if bent:
		var left: Array = [middle - side * 0.8, 0.58, -1.0]
		var right: Array = [middle + side * 0.8, 0.58, 1.0]
		corners = [corners[0], corners[1], left, corners[1], right, left, left, right, corners[2]]
	for corner: Array in corners:
		_corner(tool, corner[0], normal, corner[1], 0.0, corner[2])


# Drei Blättchen auf einem kurzen Stiel.
static func _clover(tool: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var middle := Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.05, 0.1), rng.randf_range(-0.12, 0.12))
	var turn: float = rng.randf() * TAU
	for index: int in 3:
		var out := Vector3.FORWARD.rotated(Vector3.UP, turn + index * TAU / 3.0)
		var side: Vector3 = Vector3.UP.cross(out)
		var left: Vector3 = middle + out * 0.03 - side * 0.024 + Vector3.UP * 0.008
		var right: Vector3 = middle + out * 0.03 + side * 0.024 + Vector3.UP * 0.008
		_triangle(tool, middle, left, right, Vector3(0.5, 0.9, 0.9))
		_triangle(tool, left, right, middle + out * 0.052, Vector3(0.9, 0.9, 0.8))


# Stiel mit Blüte aus sechs Blättchen, leicht geöffnet.
static func _flower(tool: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var root := Vector3(rng.randf_range(-0.1, 0.1), 0.0, rng.randf_range(-0.1, 0.1))
	var head: Vector3 = root + Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(0.17, 0.3), rng.randf_range(-0.04, 0.04))
	var side := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * 0.006
	_triangle(tool, root - side, root + side, head, Vector3(0, 0, 0.8))
	var radius: float = rng.randf_range(0.026, 0.038)
	for index: int in 6:
		var a := Vector3.FORWARD.rotated(Vector3.UP, index * TAU / 6.0) * radius + Vector3.UP * 0.012
		var b := Vector3.FORWARD.rotated(Vector3.UP, (index + 0.85) * TAU / 6.0) * radius + Vector3.UP * 0.012
		_triangle(tool, head, head + a, head + b, Vector3(0.7, 1, 1), 1.0)


static func _pebble(tool: SurfaceTool, rng: RandomNumberGenerator, simple: bool) -> void:
	var rim: PackedVector3Array = []
	for index: int in 6:
		var out := Vector3.FORWARD.rotated(Vector3.UP, index * TAU / 6.0)
		rim.append(out * rng.randf_range(0.035, 0.055) - Vector3.UP * 0.006)
	var top := Vector3(0.006, 0.032, -0.004)
	for index: int in 6:
		var a: Vector3 = rim[index]
		var b: Vector3 = rim[(index + 1) % 6]
		if simple:
			_triangle(tool, a, b, top, Vector3(0.1, 0.1, 1))
			continue
		var c: Vector3 = a * 0.6 + Vector3.UP * 0.028
		var d: Vector3 = b * 0.6 + Vector3.UP * 0.028
		_triangle(tool, a, b, c, Vector3(0.1, 0.1, 0.8))
		_triangle(tool, b, d, c, Vector3(0.1, 0.8, 0.8))
		_triangle(tool, c, d, top, Vector3(0.8, 0.8, 1))


static func _stick(tool: SurfaceTool, from: Vector3, to: Vector3, thick: float) -> void:
	var side: Vector3 = (to - from).cross(Vector3.UP).normalized() * thick
	var up: Vector3 = Vector3.UP * thick * 1.6
	for edge: float in [-1.0, 1.0]:
		_triangle(tool, from + side * edge, to + side * edge * 0.6, from + up, Vector3(0.2, 0.2, 0.9))
		_triangle(tool, to + side * edge * 0.6, to + up * 0.6, from + up, Vector3(0.2, 0.9, 0.9))


static func _leaf(tool: SurfaceTool) -> void:
	var left := Vector3(-0.026, 0.02, 0.0)
	var right := Vector3(0.026, 0.016, 0.0)
	_triangle(tool, Vector3(0, 0.006, -0.05), left, right, Vector3(0.6, 0.9, 0.9))
	_triangle(tool, left, right, Vector3(0, 0.012, 0.045), Vector3(0.9, 0.9, 0.6))
