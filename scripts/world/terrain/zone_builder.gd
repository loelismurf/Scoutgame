# Berechnet den Inhalt einer Zone als reine Zahlen-Listen: Boden (Dreiecke mit Anteilen der Bodenschichten),
# Wege und Bäche als Bänder, Standorte der Streu-Objekte und Baumstämme für die Kollision.
#
# Nur Rechnung, keine Nodes – läuft deshalb in einem Hintergrund-Thread. Die Nodes baut WorldStreamer.
# Der Boden ist ein Raster mit «grid_step» Metern Abstand; jedes Rasterfeld besteht aus zwei Dreiecken
# (Diagonale von oben rechts nach unten links). surface_height() liefert genau die Höhe dieser Dreiecke.
#
# Jeder Rasterpunkt bekommt eine weiche Normale (aus den Nachbarhöhen, auch über Zonengrenzen hinweg) und
# die Anteile der Bodenschichten (TerrainSampler.ground_weights). Für den Boden-Shader werden die Anteile
# der Schichten 0–3 als Vertex-Farbe (colors) und 4–7 als CUSTOM0 (custom0) mitgegeben.
class_name ZoneBuilder
extends RefCounted

## Streu-Objekte werden in Blöcke dieser Grösse aufgeteilt (ein MultiMesh pro Block → bessere Sichtbarkeitsprüfung).
const CHUNK_SIZE: float = 64.0
## Bei gescannter Natur (Ultra) sind die nahen Bäume zusätzlich in kleinere Blöcke geteilt: Die Detailstufe gilt für den ganzen
## Block, gemessen ab seiner Mitte. In grossen Blöcken stünde ein Baum direkt vor der Kamera oft in der vereinfachten Form da.
const NEAR_CHUNK_SIZE: float = 32.0
## Abstand der Stützpunkte entlang eines Weges.
const PATH_SAMPLE_STEP: float = 1.5
## So weit reicht die Wasserfläche eines Bachs auf jeder Seite ins Ufer.
const WATER_OVERLAP: float = 0.8
## So voll ist das Bachbett (Anteil der Tiefe).
const WATER_FILL: float = 0.55
## Tempo eines Baches (m/s): im Flachen, zusätzlich pro Wurzel aus dem Gefälle, und höchstens (wie in water.gdshader).
const CALM_FLOW_SPEED: float = 0.5
const STEEP_FLOW_SPEED: float = 5.0
const TOP_FLOW_SPEED: float = 4.0
## Höhe der Kollisions-Zylinder für Baumstämme.
const TRUNK_HEIGHT: float = 4.0
## In so viele mal so viele Stücke ist die Kollision des Bodens geteilt.
const COLLISION_PIECES: int = 8
## So viele Bodenschichten kann der Shader mischen (2 × 4 Kanäle).
const MAX_GROUND_LAYERS: int = 8


## Ganze Zone berechnen. detailed = false: nur grober Boden für die Fernansicht. plant_block: Kantenlänge der Blöcke, in denen
## Gras und Farn zusammen gezeichnet werden (GraphicsProfile.plant_block). extra_layers: Unterholz nur fürs Auge (NatureSet).
static func build(sampler: TerrainSampler, zone: Vector2i, detailed: bool, vegetation_density: float,
		plant_block: float = CHUNK_SIZE, extra_layers: Array[ScatterLayer] = []) -> Dictionary:
	var data: WorldData = sampler.data
	var rect: Rect2 = data.zone_rect(zone)
	var step: float = data.grid_step if detailed else data.far_grid_step
	var heights: PackedFloat32Array = _height_grid(sampler, rect, step)
	var result: Dictionary = {"zone": zone, "detailed": detailed, "rect": rect,
		"terrain": _terrain(sampler, rect, step, heights, _lot_cells(sampler, rect, step) if detailed else {})}
	if detailed:
		var grid: Dictionary = {"heights": heights, "rect": rect, "step": step}
		result.collision = _collision_pieces(result.terrain, _lot_cells(sampler, rect, step))
		result.paths = _paths(sampler, rect)
		result.merge(_scatter(sampler, rect, vegetation_density, grid, plant_block, extra_layers))
	return result


## Höhe der Bodendreiecke an (x, z) – gleich wie die sichtbare und begehbare Fläche.
static func surface_height(sampler: TerrainSampler, x: float, z: float) -> float:
	var height: float = 0.0
	for corner: Array in _triangle_corners(sampler.data.grid_step, x, z):
		height += sampler.height_at(corner[0].x, corner[0].y) * corner[1]
	return height


## Wie surface_height(), aber aus den fertigen Ecken einer Zone (terrain.vertices). (x, z) muss in «rect» liegen.
static func grid_height(vertices: PackedVector3Array, rect: Rect2, step: float, x: float, z: float) -> float:
	var count: int = roundi(rect.size.x / step) + 1
	var across: float = (x - rect.position.x) / step
	var along: float = (z - rect.position.y) / step
	var column: int = mini(int(across), count - 2)
	var row: int = mini(int(along), count - 2)
	var u: float = across - column
	var v: float = along - row
	var first: int = row * count + column
	if u + v <= 1.0:
		return vertices[first].y * (1.0 - u - v) + vertices[first + 1].y * u + vertices[first + count].y * v
	return vertices[first + count + 1].y * (u + v - 1.0) + vertices[first + count].y * (1.0 - u) + vertices[first + 1].y * (1.0 - v)


## Normale und Bodenschicht-Anteile der Bodendreiecke an (x, z) – genau so, wie der Boden dort
## gezeichnet wird. «cache» (leer übergeben) spart Rechnung, wenn viele Punkte nahe beieinander liegen.
## Ergebnis: {"normal": Vector3, "weights": PackedFloat32Array}
static func surface_look(sampler: TerrainSampler, x: float, z: float, cache: Dictionary = {}) -> Dictionary:
	var step: float = sampler.data.grid_step
	var normal: Vector3 = Vector3.ZERO
	var weights: PackedFloat32Array = PackedFloat32Array()
	weights.resize(sampler.data.ground_layers.size())
	for corner: Array in _triangle_corners(step, x, z):
		var point: Vector2 = corner[0]
		var share: float = corner[1]
		if not cache.has(point):
			cache[point] = _corner_look(sampler, point.x, point.y, step)
		var look: Dictionary = cache[point]
		normal += (look.normal as Vector3) * share
		var corner_weights: PackedFloat32Array = look.weights
		for i: int in weights.size():
			weights[i] += corner_weights[i] * share
	return {"normal": normal.normalized(), "weights": weights}


# Die drei Ecken des Bodendreiecks unter (x, z) mit ihrem Anteil (baryzentrisch): [[Vector2, float], …].
static func _triangle_corners(step: float, x: float, z: float) -> Array:
	var x0: float = floor(x / step) * step
	var z0: float = floor(z / step) * step
	var u: float = (x - x0) / step
	var v: float = (z - z0) / step
	if u + v <= 1.0:
		return [[Vector2(x0, z0), 1.0 - u - v], [Vector2(x0 + step, z0), u], [Vector2(x0, z0 + step), v]]
	return [[Vector2(x0 + step, z0 + step), u + v - 1.0], [Vector2(x0, z0 + step), 1.0 - u],
		[Vector2(x0 + step, z0), 1.0 - v]]


# Normale und Anteile an einem Rasterpunkt (gleiche Rechnung wie in _terrain).
static func _corner_look(sampler: TerrainSampler, x: float, z: float, step: float) -> Dictionary:
	var normal: Vector3 = _normal_from_heights(step, sampler.height_at(x - step, z), sampler.height_at(x + step, z),
		sampler.height_at(x, z - step), sampler.height_at(x, z + step))
	var height: float = sampler.height_at(x, z)
	return {"normal": normal, "weights": sampler.ground_weights(x, z, height, _slope_of(normal))}


# Weiche Normale aus den vier Nachbarhöhen (links, rechts, vorne, hinten) im Abstand «step».
static func _normal_from_heights(step: float, left: float, right: float, back: float, front: float) -> Vector3:
	return Vector3(left - right, 2.0 * step, back - front).normalized()


static func _slope_of(normal: Vector3) -> float:
	return rad_to_deg(acos(clampf(normal.y, -1.0, 1.0)))


static func _height_grid(sampler: TerrainSampler, rect: Rect2, step: float) -> PackedFloat32Array:
	var count: int = int(round(rect.size.x / step)) + 1
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(count * count)
	for row: int in count:
		for column: int in count:
			heights[row * count + column] = sampler.height_at(rect.position.x + column * step, rect.position.y + row * step)
	return heights


# Boden mit weichen Normalen: Jeder Rasterpunkt hat eine Normale und Bodenschicht-Anteile; die Dreiecke
# übernehmen sie an ihren Ecken, die Grafikkarte blendet dazwischen weich über.
static func _terrain(sampler: TerrainSampler, rect: Rect2, step: float, heights: PackedFloat32Array, open_cells: Dictionary = {}) -> Dictionary:
	var count: int = int(round(rect.size.x / step)) + 1
	# 1. Pro Rasterpunkt: Normale, Farbe (Schichten 0–3) und CUSTOM0 (Schichten 4–7).
	var point_normals: PackedVector3Array = PackedVector3Array()
	var point_colors: PackedColorArray = PackedColorArray()
	var point_custom: PackedColorArray = PackedColorArray()
	point_normals.resize(count * count)
	point_colors.resize(count * count)
	point_custom.resize(count * count)
	for row: int in count:
		for column: int in count:
			var x: float = rect.position.x + column * step
			var z: float = rect.position.y + row * step
			var height: float = heights[row * count + column]
			# Am Zonenrand liegen Nachbarn ausserhalb: dann direkt rechnen, damit die Ränder zusammenpassen.
			var left: float = heights[row * count + column - 1] if column > 0 else sampler.height_at(x - step, z)
			var right: float = heights[row * count + column + 1] if column < count - 1 else sampler.height_at(x + step, z)
			var back: float = heights[(row - 1) * count + column] if row > 0 else sampler.height_at(x, z - step)
			var front: float = heights[(row + 1) * count + column] if row < count - 1 else sampler.height_at(x, z + step)
			var normal: Vector3 = _normal_from_heights(step, left, right, back, front)
			var weights: PackedFloat32Array = sampler.ground_weights(x, z, height, _slope_of(normal))
			point_normals[row * count + column] = normal
			point_colors[row * count + column] = _weights_color(weights, 0)
			point_custom[row * count + column] = _weights_color(weights, 4)
	# 2. Ecken: eine pro Rasterpunkt, die Dreiecke teilen sie sich.
	var vertices: PackedVector3Array = PackedVector3Array()
	var custom: PackedFloat32Array = PackedFloat32Array()
	vertices.resize(count * count)
	custom.resize(count * count * 4)
	for row: int in count:
		for column: int in count:
			var point: int = row * count + column
			vertices[point] = Vector3(rect.position.x + column * step, heights[point], rect.position.y + row * step)
			var extra: Color = point_custom[point]
			custom[point * 4] = extra.r
			custom[point * 4 + 1] = extra.g
			custom[point * 4 + 2] = extra.b
			custom[point * 4 + 3] = extra.a
	# 3. Dreiecke: zwei pro Rasterfeld. Ecken a (0/0), b (1/0), c (0/1), d (1/1); Dreiecke a-b-c und b-d-c.
	var cells: int = count - 1
	var indices: PackedInt32Array = PackedInt32Array()
	indices.resize(cells * cells * 6)
	var index: int = 0
	for row: int in cells:
		for column: int in cells:
			if open_cells.has(Vector2i(column, row)):
				continue
			var a: int = row * count + column
			indices[index] = a
			indices[index + 1] = a + 1
			indices[index + 2] = a + count
			indices[index + 3] = a + 1
			indices[index + 4] = a + count + 1
			indices[index + 5] = a + count
			index += 6
	indices.resize(index)
	return {"vertices": vertices, "normals": point_normals, "colors": point_colors, "custom0": custom, "indices": indices}


# Felder, die zu einem Grundstück gehören: Dort zeichnet HomePlot den Boden selbst (Spalte, Zeile → true).
static func _lot_cells(sampler: TerrainSampler, rect: Rect2, step: float) -> Dictionary:
	var result: Dictionary = {}
	for lot: TerrainLot in sampler.lots_in(rect):
		var inside: Rect2 = lot.rect.intersection(rect)
		var first := Vector2i(((inside.position - rect.position) / step).round())
		var last := Vector2i(((inside.end - rect.position) / step).round())
		for column: int in range(first.x, last.x):
			for row: int in range(first.y, last.y):
				result[Vector2i(column, row)] = true
	return result


# Die Bodendreiecke für die Kollision, in Stücken: Pro Bild wird nur ein Stück eingesetzt, sonst ruckelt es.
static func _collision_pieces(terrain: Dictionary, open_cells: Dictionary = {}) -> Array[PackedVector3Array]:
	var vertices: PackedVector3Array = terrain.vertices
	var count: int = int(round(sqrt(vertices.size())))
	var cells: int = count - 1
	var side: int = ceili(float(cells) / COLLISION_PIECES)
	var pieces: Array[PackedVector3Array] = []
	for part_row: int in COLLISION_PIECES:
		for part_column: int in COLLISION_PIECES:
			var faces: PackedVector3Array = PackedVector3Array()
			for row: int in range(part_row * side, mini((part_row + 1) * side, cells)):
				for column: int in range(part_column * side, mini((part_column + 1) * side, cells)):
					if open_cells.has(Vector2i(column, row)):
						continue
					var a: int = row * count + column
					faces.append(vertices[a])
					faces.append(vertices[a + 1])
					faces.append(vertices[a + count])
					faces.append(vertices[a + 1])
					faces.append(vertices[a + count + 1])
					faces.append(vertices[a + count])
			pieces.append(faces)
	return pieces


# Vier Schicht-Anteile ab «first» als Farbe (r, g, b, a); fehlende Schichten sind 0.
static func _weights_color(weights: PackedFloat32Array, first: int) -> Color:
	var channels: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for i: int in 4:
		if first + i < weights.size():
			channels[i] = weights[first + i]
	return Color(channels[0], channels[1], channels[2], channels[3])


# Wege als Bänder knapp über dem Boden, Bäche als Wasserbänder. Ein Stück gehört zu der Zone,
# in der seine Mitte liegt – so entsteht nichts doppelt.
# - Wege, deren Farbe eine Bodenschicht ist (weg, kies …), zeichnet terrain_path.gdshader. Er bekommt den Boden darunter und
#   die Lage auf dem Weg und lässt den Rand unregelmässig in den Boden übergehen (höchstens path_edge_width weit).
# - Andere Wege (z. B. Schienen «eisen») bekommen die Palettenfarbe.
static func _paths(sampler: TerrainSampler, rect: Rect2) -> Dictionary:
	var ground: Dictionary = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(),
		"colors": PackedColorArray(), "custom0": PackedFloat32Array(), "uvs": PackedVector2Array(), "uvs2": PackedVector2Array()}
	var palette_paths: Dictionary = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "uvs": PackedVector2Array()}
	var water: Dictionary = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(),
		"uvs": PackedVector2Array(), "colors": PackedColorArray()}
	var palette: ArtPalette = ArtPalette.main()
	var look_cache: Dictionary = {}
	for path: TerrainPath in sampler.paths_in(rect.grow(PATH_SAMPLE_STEP)):
		var samples: PackedVector2Array = resample(path.points)
		var layer: int = sampler.data.ground_layer_index(path.swatch)
		if layer >= 0 and layer < MAX_GROUND_LAYERS and not path.is_water:
			_add_ground_band(ground, sampler, rect, samples, path, layer, look_cache)
			continue
		if path.is_water:
			_add_water_band(water, sampler, rect, samples, path)
			continue
		var uv: Vector2 = ArtPalette.field_uv(palette.index_of(path.swatch))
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
			var lift: float = path.lift
			_add_quad(palette_paths, from, to, side * path.width * 0.5,
				func(p: Vector2) -> float: return surface_height(sampler, p.x, p.y) + lift, uv)
	return {"ground": ground, "palette": palette_paths, "water": water}


# Ein Bach als zusammenhängendes Band: quer zum Bach waagrecht, entlang des Bachs folgt es dem Bett.
# Für den Wasser-Shader kommt die Strömung mit: uvs = (Meter quer, Sekunden seit der Quelle), colors = Richtung und Tempo.
static func _add_water_band(target: Dictionary, sampler: TerrainSampler, rect: Rect2, samples: PackedVector2Array,
		path: TerrainPath) -> void:
	var half: float = path.width * 0.5 + WATER_OVERLAP
	var vertices: PackedVector3Array = target.vertices
	var normals: PackedVector3Array = target.normals
	var uvs: PackedVector2Array = target.uvs
	var colors: PackedColorArray = target.colors
	var previous: Array[Dictionary] = []
	var last_level: float = 0.0
	var travelled: float = 0.0  # Sekunden, die das Wasser bis hierher braucht
	var speed: float = CALM_FLOW_SPEED
	for i: int in samples.size():
		var direction: Vector2 = (samples[mini(i + 1, samples.size() - 1)] - samples[maxi(i - 1, 0)]).normalized()
		var side: Vector2 = Vector2(-direction.y, direction.x) * half
		var level: float = sampler.height_at(samples[i].x, samples[i].y) + path.depth * WATER_FILL
		if i > 0:
			var length: float = maxf(samples[i].distance_to(samples[i - 1]), 0.01)
			var wanted: float = CALM_FLOW_SPEED + STEEP_FLOW_SPEED * sqrt(maxf(last_level - level, 0.0) / length)
			speed = lerpf(speed, minf(wanted, TOP_FLOW_SPEED), 0.35)  # nicht ruckartig schneller
			travelled += length / speed
		last_level = level
		var flow := Color(direction.x * 0.5 + 0.5, direction.y * 0.5 + 0.5, speed / TOP_FLOW_SPEED, 1.0)
		var section: Array[Dictionary] = []
		for edge: float in [-1.0, 1.0]:
			var point: Vector2 = samples[i] + side * edge
			section.append({"position": Vector3(point.x, level, point.y), "uv": Vector2(half * edge, travelled), "flow": flow})
		# Unter dem Seespiegel kein Band mehr: Dort ist schon die Wasserfläche des Sees.
		var in_lake: bool = sampler.is_under_lake(samples[i].x, samples[i].y, level)
		if i > 0 and not in_lake and rect.has_point((samples[i - 1] + samples[i]) * 0.5):
			for corner: Dictionary in _upward_triangles(previous[0], previous[1], section[0], section[1]):
				vertices.append(corner.position)
				normals.append(Vector3.UP)
				uvs.append(corner.uv)
				colors.append(corner.flow)
		previous = section
	target.vertices = vertices
	target.normals = normals
	target.uvs = uvs
	target.colors = colors


# Ein Weg aus Bodenschicht «layer»: Quer zum Weg vier Punkte (Rand, Wegkante, Wegkante, Rand), also drei
# Streifen. Aufeinanderfolgende Stücke teilen ihre Punkte → keine Lücken und keine Überlappung.
static func _add_ground_band(target: Dictionary, sampler: TerrainSampler, rect: Rect2, samples: PackedVector2Array,
		path: TerrainPath, layer: int, look_cache: Dictionary) -> void:
	var offsets: Array[float] = band_offsets(sampler, path)
	var length: float = 0.0
	for i: int in samples.size() - 1:
		length += samples[i].distance_to(samples[i + 1])
	var travelled: float = 0.0
	var kind := Vector2(path.width * 0.5, layer)
	var vertices: PackedVector3Array = target.vertices
	var normals: PackedVector3Array = target.normals
	var colors: PackedColorArray = target.colors
	var custom: PackedFloat32Array = target.custom0
	var uvs: PackedVector2Array = target.uvs
	var uvs2: PackedVector2Array = target.uvs2
	var previous: Array = []  # Querschnitt beim vorherigen Stützpunkt
	for i: int in samples.size():
		# Seitenrichtung aus den Nachbarpunkten (an Knicken die Mitte beider Richtungen).
		var side: Vector2 = band_side(samples, i)
		if i > 0:
			travelled += samples[i - 1].distance_to(samples[i])
		var in_zone: bool = (i > 0 and rect.has_point((samples[i - 1] + samples[i]) * 0.5))
		# Unter dem Pflaster eines Platzes kein Band; das letzte Stück endet bündig am Rand (pushed_off_paving).
		if in_zone and sampler.is_paved(samples[i].x, samples[i].y) and sampler.is_paved(samples[i - 1].x, samples[i - 1].y):
			in_zone = false
		var section: Array = []
		if in_zone or (i + 1 < samples.size() and rect.has_point((samples[i] + samples[i + 1]) * 0.5)):
			for j: int in offsets.size():
				var point: Vector2 = sampler.pushed_off_paving(samples[i] + side * offsets[j])
				var look: Dictionary = surface_look(sampler, point.x, point.y, look_cache)
				section.append({
					"position": Vector3(point.x, surface_height(sampler, point.x, point.y) + band_lift(path, j), point.y),
					"normal": look.normal,
					"weights": look.weights,
					"uv": Vector2(offsets[j], minf(travelled, length - travelled))})
		if in_zone and not previous.is_empty():
			for strip: int in offsets.size() - 1:
				var a: Dictionary = previous[strip]
				var b: Dictionary = previous[strip + 1]
				var c: Dictionary = section[strip]
				var d: Dictionary = section[strip + 1]
				for corner: Dictionary in _upward_triangles(a, b, c, d):
					vertices.append(corner.position)
					normals.append(corner.normal)
					colors.append(_weights_color(corner.weights, 0))
					var extra: Color = _weights_color(corner.weights, 4)
					custom.append_array([extra.r, extra.g, extra.b, extra.a])
					uvs.append(corner.uv)
					uvs2.append(kind)
		previous = section
	target.vertices = vertices
	target.normals = normals
	target.colors = colors
	target.custom0 = custom
	target.uvs = uvs
	target.uvs2 = uvs2


# Zwei Dreiecke für ein Viereck a-b (hinten) / c-d (vorne), so gedreht, dass sie nach oben zeigen.
static func _upward_triangles(a: Dictionary, b: Dictionary, c: Dictionary, d: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for triangle: Array in [[a, c, b], [b, c, d]]:
		var normal: Vector3 = Plane(triangle[0].position, triangle[1].position, triangle[2].position).normal
		if normal.y < 0.0:
			triangle.reverse()
		for corner: Dictionary in triangle:
			result.append(corner)
	return result


static func _add_quad(target: Dictionary, from: Vector2, to: Vector2, offset: Vector2, height: Callable,
		uv: Vector2) -> void:
	var corners: Array[Vector2] = [from - offset, from + offset, to - offset, to + offset]
	var points: Array[Vector3] = []
	for corner: Vector2 in corners:
		points.append(Vector3(corner.x, height.call(corner), corner.y))
	# Gepackte Listen aus einem Dictionary sind Kopien: anhängen und wieder zurückschreiben.
	var vertices: PackedVector3Array = target.vertices
	var normals: PackedVector3Array = target.normals
	var uvs: PackedVector2Array = target.uvs
	for triangle: Array in [[points[0], points[2], points[1]], [points[1], points[2], points[3]]]:
		var normal: Vector3 = Plane(triangle[0], triangle[1], triangle[2]).normal
		if normal.y < 0.0:
			triangle.reverse()
			normal = -normal
		for point: Vector3 in triangle:
			vertices.append(point)
			normals.append(normal)
			uvs.append(uv)
	target.vertices = vertices
	target.normals = normals
	target.uvs = uvs


## Abstände der vier Punkte eines Wegquerschnitts von der Wegmitte.
static func band_offsets(sampler: TerrainSampler, path: TerrainPath) -> Array[float]:
	var half: float = path.width * 0.5
	var edge: float = sampler.data.path_edge_width
	return [-half - edge, -half, half, half + edge]


## So hoch liegt der Punkt «index» des Querschnitts über dem Boden: aussen fast bündig, damit keine Stufe entsteht.
static func band_lift(path: TerrainPath, index: int) -> float:
	return path.lift if index == 1 or index == 2 else minf(path.lift, 0.02)


## Quer zum Weg am Stützpunkt i (Länge 1).
static func band_side(samples: PackedVector2Array, i: int) -> Vector2:
	var direction: Vector2 = (samples[mini(i + 1, samples.size() - 1)] - samples[maxi(i - 1, 0)]).normalized()
	return Vector2(-direction.y, direction.x)


## Ein Weg in Stücken von höchstens PATH_SAMPLE_STEP Metern.
static func resample(points: PackedVector2Array) -> PackedVector2Array:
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
static func _scatter(sampler: TerrainSampler, rect: Rect2, vegetation_density: float, grid: Dictionary, plant_block: float,
		extra_layers: Array[ScatterLayer]) -> Dictionary:
	var data: WorldData = sampler.data
	var instances: Dictionary = {}  # "Schicht:Szene:BlockX:BlockZ" → Array[Transform3D]
	var plants: Dictionary[Vector2i, PackedStringArray] = {}  # Block in der Welt → Schlüssel der kleinen Pflanzen darin
	var spot_ids: Dictionary = {}  # wie «instances», nur abbaubare Schichten: feste Kennung pro Objekt
	var colliders: Array[Vector4] = []  # x, y, z, Radius
	var collider_ids: PackedStringArray = []  # Kennung zu jedem Stamm (leer = nicht abbaubar)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var has_lake: bool = not sampler.lakes_in(rect).is_empty()
	var layers: Array[ScatterLayer] = data.scatter_layers + extra_layers
	var free_spots: Array[Vector3] = []  # x, z, Umkreis: Hier wächst keine Zier, sonst fände man die Sammelstelle nicht
	var order: Array = range(layers.size()).filter(func(index: int) -> bool: return layers[index].keeps_free > 0.0)
	order.append_array(range(layers.size()).filter(func(index: int) -> bool: return layers[index].keeps_free <= 0.0))
	for layer_index: int in order:
		var layer: ScatterLayer = layers[layer_index]
		if layer.scenes.is_empty():
			continue
		if layer.grows_in_lake() and not has_lake:
			continue
		var in_wild: bool = sampler.is_wild(rect.get_center().x, rect.get_center().y)
		if in_wild and layer.in_wildland == ScatterLayer.InWildland.NO:
			continue
		var area: Rect2 = rect if in_wild else layer.area.intersection(rect)
		if area.size.x <= 0.0 or area.size.y <= 0.0:
			continue
		var block: float = plant_block if layer.is_small_plant() else CHUNK_SIZE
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
				if keep >= density or not area.has_point(Vector2(x, z)):
					continue
				if not _may_grow(sampler, layer, x, z):
					continue
				if layer.is_decoration() and _is_kept_free(free_spots, x, z):
					continue
				var height: float = _grid_height(grid, x, z)
				if not layer.grows_in_snow and height > data.snow_height:
					continue
				if layer.grows_in_lake():
					var level: float = sampler.lake_level_at(x, z)
					var depth: float = level - height
					if depth < layer.lake_depth.x or depth > layer.lake_depth.y:
						continue
				elif sampler.is_under_lake(x, z, height, 0.3):
					continue
				if _grid_slope(grid, x, z) > layer.max_slope:
					continue
				if layer.floats:
					height = sampler.lake_level_at(x, z)
				var chunk: Vector2i = Vector2i(int((x - rect.position.x) / block), int((z - rect.position.y) / block))
				var key: String = "%d:%d:%d:%d" % [layer_index, scene_index, chunk.x, chunk.y]
				if not instances.has(key):
					instances[key] = []
					if layer.is_small_plant():
						var place: Vector2i = Vector2i((rect.position / block).round()) + chunk
						if not plants.has(place):
							plants[place] = PackedStringArray()
						plants[place].append(key)
				var basis: Basis = Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size)
				(instances[key] as Array).append(Transform3D(basis, Vector3(x, height, z)))
				var spot_id: String = ""
				if layer.harvest != null:
					spot_id = "%d:%d:%d" % [layer.seed, cell_x, cell_z]
					if not spot_ids.has(key):
						spot_ids[key] = PackedStringArray()
					spot_ids[key].append(spot_id)
				if layer.keeps_free > 0.0:
					free_spots.append(Vector3(x, z, layer.keeps_free))
				if layer.collision_radius > 0.0:
					colliders.append(Vector4(x, height, z, layer.collision_radius * size))
					collider_ids.append(spot_id)
	var centers: Dictionary = {}
	var buffers: Dictionary = {}
	var near_blocks: Dictionary = {}  # wie «instances»: derselbe Block in kleinen Stücken (_near_blocks)
	for key: String in instances:
		centers[key] = _center_of(instances[key])
		buffers[key] = _instance_buffer(instances[key], centers[key])
		if not extra_layers.is_empty() and not layers[int(key.get_slice(":", 0))].is_small_plant():
			near_blocks[key] = _near_blocks(instances[key])
	return {"near_blocks": near_blocks, "scatter": instances, "plants": plants, "centers": centers, "buffers": buffers, "spot_ids": spot_ids, "colliders": colliders, "collider_ids": collider_ids}


# Ein Block in Stücken von NEAR_CHUNK_SIZE: [{"center", "buffer", "numbers": welche Objekte des Blocks}]
static func _near_blocks(transforms: Array) -> Array[Dictionary]:
	var pieces: Dictionary[Vector2i, Array] = {}
	var numbers: Dictionary[Vector2i, PackedInt32Array] = {}
	for index: int in transforms.size():
		var place: Vector3 = transforms[index].origin
		var key := Vector2i(floori(place.x / NEAR_CHUNK_SIZE), floori(place.z / NEAR_CHUNK_SIZE))
		if not pieces.has(key):
			pieces[key] = []
			numbers[key] = PackedInt32Array()
		pieces[key].append(transforms[index])
		numbers[key].append(index)
	var result: Array[Dictionary] = []
	for key: Vector2i in pieces:
		var center: Vector3 = _center_of(pieces[key])
		result.append({"center": center, "buffer": _instance_buffer(pieces[key], center), "numbers": numbers[key]})
	return result


# Der Node eines Blocks steht in dessen Mitte: Die Sichtweite wird ab dieser Stelle gemessen.
static func _center_of(transforms: Array) -> Vector3:
	var center: Vector3 = Vector3.ZERO
	for transform: Transform3D in transforms:
		center += transform.origin
	return center / transforms.size()


# Alle Lagen als eine Zahlenliste für MultiMesh.buffer (viel schneller als jede Lage einzeln zu setzen).
static func _instance_buffer(transforms: Array, center: Vector3) -> PackedFloat32Array:
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(transforms.size() * 12)
	var at: int = 0
	for transform: Transform3D in transforms:
		var basis: Basis = transform.basis
		var origin: Vector3 = transform.origin - center
		for axis: int in 3:
			buffer[at] = basis.x[axis]
			buffer[at + 1] = basis.y[axis]
			buffer[at + 2] = basis.z[axis]
			buffer[at + 3] = origin[axis]
			at += 4
	return buffer


static func _is_kept_free(spots: Array[Vector3], x: float, z: float) -> bool:
	for spot: Vector3 in spots:
		if absf(spot.x - x) < spot.z and absf(spot.y - z) < spot.z:
			return true
	return false


static func _may_grow(sampler: TerrainSampler, layer: ScatterLayer, x: float, z: float) -> bool:
	var in_wild: bool = sampler.is_wild(x, z)
	if in_wild and layer.in_wildland != ScatterLayer.InWildland.ANYWHERE:
		var forest: float = sampler.wild_forest(x, z)
		if forest <= 0.0 if layer.in_wildland == ScatterLayer.InWildland.FOREST else forest > -0.06:
			return false
	if layer.noise_threshold > -1.0 and not (in_wild and layer.in_wildland == ScatterLayer.InWildland.FOREST) \
			and sampler.edge_noise(x, z) <= layer.noise_threshold:
		return false
	if layer.on_meadows != ScatterLayer.OnMeadows.ALSO \
			and sampler.is_meadow(x, z) != (layer.on_meadows == ScatterLayer.OnMeadows.ONLY):
		return false
	if layer.avoids_pads and sampler.pad_clearance(x, z) < layer.clearance:
		return false
	if sampler.is_paved(x, z) or sampler.gorge_clearance(x, z) < layer.clearance:
		return false
	var path: Array = sampler.path_clearance(x, z, layer.clearance + 2.0)
	if path[0] < (maxf(layer.clearance, TerrainSampler.BANK_WIDTH) if path[1] else layer.clearance):
		return false
	return not sampler.is_kept_clear(x, z)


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
