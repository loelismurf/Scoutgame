# Berechnet den Inhalt einer Zone als reine Zahlen-Listen: Boden (Dreiecke mit Farben), Wege und Bäche
# als Bänder, Standorte der Streu-Objekte und Baumstämme für die Kollision.
#
# Nur Rechnung, keine Nodes – läuft deshalb in einem Hintergrund-Thread. Die Nodes baut WorldStreamer.
# Der Boden ist ein Raster mit «grid_step» Metern Abstand; jedes Rasterfeld besteht aus zwei Dreiecken
# (Diagonale von oben rechts nach unten links). surface_height() liefert genau die Höhe dieser Dreiecke.
class_name ZoneBuilder
extends RefCounted

## Streu-Objekte werden in Blöcke dieser Grösse aufgeteilt (ein MultiMesh pro Block → bessere Sichtbarkeitsprüfung).
const CHUNK_SIZE: float = 64.0
## Abstand der Stützpunkte entlang eines Weges.
const PATH_SAMPLE_STEP: float = 1.5
## Höhe der Kollisions-Zylinder für Baumstämme.
const TRUNK_HEIGHT: float = 4.0


## Ganze Zone berechnen. detailed = false: nur grober Boden für die Fernansicht.
static func build(sampler: TerrainSampler, zone: Vector2i, detailed: bool, vegetation_density: float) -> Dictionary:
	var data: WorldData = sampler.data
	var rect: Rect2 = data.zone_rect(zone)
	var step: float = data.grid_step if detailed else data.far_grid_step
	var heights: PackedFloat32Array = _height_grid(sampler, rect, step)
	var result: Dictionary = {"zone": zone, "detailed": detailed, "rect": rect,
		"terrain": _terrain(sampler, rect, step, heights)}
	if detailed:
		var grid: Dictionary = {"heights": heights, "rect": rect, "step": step}
		result.paths = _paths(sampler, rect)
		result.merge(_scatter(sampler, rect, vegetation_density, grid))
	return result


## Höhe der Bodendreiecke an (x, z) – gleich wie die sichtbare und begehbare Fläche.
static func surface_height(sampler: TerrainSampler, x: float, z: float) -> float:
	var step: float = sampler.data.grid_step
	var x0: float = floor(x / step) * step
	var z0: float = floor(z / step) * step
	var u: float = (x - x0) / step
	var v: float = (z - z0) / step
	var h00: float = sampler.height_at(x0, z0)
	var h10: float = sampler.height_at(x0 + step, z0)
	var h01: float = sampler.height_at(x0, z0 + step)
	if u + v <= 1.0:
		return h00 + (h10 - h00) * u + (h01 - h00) * v
	var h11: float = sampler.height_at(x0 + step, z0 + step)
	return h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v)


static func _height_grid(sampler: TerrainSampler, rect: Rect2, step: float) -> PackedFloat32Array:
	var count: int = int(round(rect.size.x / step)) + 1
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(count * count)
	for row: int in count:
		for column: int in count:
			heights[row * count + column] = sampler.height_at(rect.position.x + column * step, rect.position.y + row * step)
	return heights


# Flach schattierte Dreiecke: jede Fläche hat eine eigene Farbe und Normale (Low-Poly-Look).
static func _terrain(sampler: TerrainSampler, rect: Rect2, step: float, heights: PackedFloat32Array) -> Dictionary:
	var count: int = int(round(rect.size.x / step)) + 1
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var cells: int = count - 1
	vertices.resize(cells * cells * 6)
	normals.resize(cells * cells * 6)
	colors.resize(cells * cells * 6)
	var index: int = 0
	for row: int in cells:
		for column: int in cells:
			var x0: float = rect.position.x + column * step
			var z0: float = rect.position.y + row * step
			var a: Vector3 = Vector3(x0, heights[row * count + column], z0)
			var b: Vector3 = Vector3(x0 + step, heights[row * count + column + 1], z0)
			var c: Vector3 = Vector3(x0, heights[(row + 1) * count + column], z0 + step)
			var d: Vector3 = Vector3(x0 + step, heights[(row + 1) * count + column + 1], z0 + step)
			for triangle: Array in [[a, b, c], [b, d, c]]:
				var normal: Vector3 = Plane(triangle[0], triangle[1], triangle[2]).normal
				var center: Vector3 = (triangle[0] + triangle[1] + triangle[2]) / 3.0
				var slope: float = rad_to_deg(acos(clampf(normal.y, -1.0, 1.0)))
				var color: Color = sampler.ground_color(center.x, center.z, center.y, slope)
				for corner: Vector3 in triangle:
					vertices[index] = corner
					normals[index] = normal
					colors[index] = color
					index += 1
	return {"vertices": vertices, "normals": normals, "colors": colors}


# Wege als Bänder knapp über dem Boden, Bäche als Wasserbänder. Ein Stück gehört zu der Zone,
# in der seine Mitte liegt – so entsteht nichts doppelt.
static func _paths(sampler: TerrainSampler, rect: Rect2) -> Dictionary:
	var ground: Dictionary = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "uvs": PackedVector2Array()}
	var water: Dictionary = {"vertices": PackedVector3Array(), "normals": PackedVector3Array()}
	var palette: ArtPalette = ArtPalette.main()
	for path: TerrainPath in sampler.data.paths:
		var uv: Vector2 = ArtPalette.field_uv(palette.index_of(path.swatch))
		var samples: PackedVector2Array = _resample(path.points)
		for i: int in samples.size() - 1:
			var from: Vector2 = samples[i]
			var to: Vector2 = samples[i + 1]
			if not rect.has_point((from + to) * 0.5):
				continue
			var direction: Vector2 = (to - from).normalized()
			var side: Vector2 = Vector2(-direction.y, direction.x)
			# Etwas länger als nötig, damit an Kurven keine Lücken entstehen.
			from -= direction * 0.3
			to += direction * 0.3
			if path.is_water:
				var half: float = path.width * 0.5 + 0.8
				var level: float = sampler.height_at((from.x + to.x) * 0.5, (from.y + to.y) * 0.5) + path.depth * 0.55
				_add_quad(water, from, to, side * half, func(_p: Vector2) -> float: return level, Vector2.ZERO, false)
			else:
				var lift: float = path.lift
				_add_quad(ground, from, to, side * path.width * 0.5,
					func(p: Vector2) -> float: return surface_height(sampler, p.x, p.y) + lift, uv, true)
	return {"ground": ground, "water": water}


static func _add_quad(target: Dictionary, from: Vector2, to: Vector2, offset: Vector2, height: Callable,
		uv: Vector2, with_uv: bool) -> void:
	var corners: Array[Vector2] = [from - offset, from + offset, to - offset, to + offset]
	var points: Array[Vector3] = []
	for corner: Vector2 in corners:
		points.append(Vector3(corner.x, height.call(corner), corner.y))
	# Gepackte Listen aus einem Dictionary sind Kopien: anhängen und wieder zurückschreiben.
	var vertices: PackedVector3Array = target.vertices
	var normals: PackedVector3Array = target.normals
	var uvs: PackedVector2Array = target.get("uvs", PackedVector2Array())
	for triangle: Array in [[points[0], points[2], points[1]], [points[1], points[2], points[3]]]:
		var normal: Vector3 = Plane(triangle[0], triangle[1], triangle[2]).normal
		if normal.y < 0.0:
			triangle.reverse()
			normal = -normal
		for point: Vector3 in triangle:
			vertices.append(point)
			normals.append(normal)
			if with_uv:
				uvs.append(uv)
	target.vertices = vertices
	target.normals = normals
	if with_uv:
		target.uvs = uvs


static func _resample(points: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	for i: int in points.size() - 1:
		var length: float = points[i].distance_to(points[i + 1])
		var pieces: int = maxi(1, int(ceil(length / PATH_SAMPLE_STEP)))
		for piece: int in pieces:
			result.append(points[i].lerp(points[i + 1], float(piece) / pieces))
	if points.size() > 0:
		result.append(points[points.size() - 1])
	return result


# Streu-Objekte: ein Kandidat pro Rasterzelle (Zellgrösse = spacing), zufällig verschoben, aber für
# dieselbe Zelle immer gleich. Dadurch passt der Bewuchs über Zonengrenzen hinweg zusammen.
static func _scatter(sampler: TerrainSampler, rect: Rect2, vegetation_density: float, grid: Dictionary) -> Dictionary:
	var data: WorldData = sampler.data
	var instances: Dictionary = {}  # "Schicht:Szene:BlockX:BlockZ" → Array[Transform3D]
	var colliders: Array[Vector4] = []  # x, y, z, Radius
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for layer_index: int in data.scatter_layers.size():
		var layer: ScatterLayer = data.scatter_layers[layer_index]
		if layer.scenes.is_empty():
			continue
		var area: Rect2 = layer.area.intersection(rect)
		if area.size.x <= 0.0 or area.size.y <= 0.0:
			continue
		var density: float = vegetation_density if layer.follows_vegetation_setting else 1.0
		for cell_z: int in range(int(floor(area.position.y / layer.spacing)), int(ceil(area.end.y / layer.spacing))):
			for cell_x: int in range(int(floor(area.position.x / layer.spacing)), int(ceil(area.end.x / layer.spacing))):
				rng.seed = hash(Vector3i(layer.seed, cell_x, cell_z))
				var x: float = (cell_x + rng.randf()) * layer.spacing
				var z: float = (cell_z + rng.randf()) * layer.spacing
				var keep: float = rng.randf()
				var scene_index: int = rng.randi_range(0, layer.scenes.size() - 1)
				var yaw: float = rng.randf() * TAU
				var size: float = rng.randf_range(layer.min_scale, layer.max_scale)
				if keep >= density or not rect.has_point(Vector2(x, z)) or not layer.area.has_point(Vector2(x, z)):
					continue
				if not _may_grow(sampler, layer, x, z):
					continue
				var height: float = _grid_height(grid, x, z)
				if sampler.is_under_lake(x, z, height, 0.3):
					continue
				if _grid_slope(grid, x, z) > layer.max_slope:
					continue
				var chunk: Vector2i = Vector2i(int((x - rect.position.x) / CHUNK_SIZE), int((z - rect.position.y) / CHUNK_SIZE))
				var key: String = "%d:%d:%d:%d" % [layer_index, scene_index, chunk.x, chunk.y]
				if not instances.has(key):
					instances[key] = []
				var basis: Basis = Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size)
				(instances[key] as Array).append(Transform3D(basis, Vector3(x, height, z)))
				if layer.collision_radius > 0.0:
					colliders.append(Vector4(x, height, z, layer.collision_radius * size))
	return {"scatter": instances, "colliders": colliders}


static func _may_grow(sampler: TerrainSampler, layer: ScatterLayer, x: float, z: float) -> bool:
	if layer.noise_threshold > -1.0 and sampler.edge_noise(x, z) <= layer.noise_threshold:
		return false
	if layer.avoids_pads and sampler.pad_clearance(x, z) < layer.clearance:
		return false
	var path: Array = sampler.path_clearance(x, z, layer.clearance + 2.0)
	if path[0] < (maxf(layer.clearance, TerrainSampler.BANK_WIDTH) if path[1] else layer.clearance):
		return false
	for spot: Vector3 in sampler.keep_clear:
		if Vector2(x, z).distance_to(Vector2(spot.x, spot.y)) < spot.z:
			return false
	return true


static func _grid_height(grid: Dictionary, x: float, z: float) -> float:
	var rect: Rect2 = grid.rect
	var step: float = grid.step
	var heights: PackedFloat32Array = grid.heights
	var count: int = int(round(rect.size.x / step)) + 1
	var gx: float = (x - rect.position.x) / step
	var gz: float = (z - rect.position.y) / step
	var column: int = clampi(int(gx), 0, count - 2)
	var row: int = clampi(int(gz), 0, count - 2)
	var u: float = gx - column
	var v: float = gz - row
	var h00: float = heights[row * count + column]
	var h10: float = heights[row * count + column + 1]
	var h01: float = heights[(row + 1) * count + column]
	var h11: float = heights[(row + 1) * count + column + 1]
	if u + v <= 1.0:
		return h00 + (h10 - h00) * u + (h01 - h00) * v
	return h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v)


static func _grid_slope(grid: Dictionary, x: float, z: float) -> float:
	var step: float = grid.step
	var dx: float = _grid_height(grid, x + step * 0.5, z) - _grid_height(grid, x - step * 0.5, z)
	var dz: float = _grid_height(grid, x, z + step * 0.5) - _grid_height(grid, x, z - step * 0.5)
	return rad_to_deg(atan(Vector2(dx, dz).length() / step))
