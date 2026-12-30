# Berechnet den Inhalt einer Zone als reine Zahlen-Listen: Boden (Dreiecke mit Anteilen der Bodenschichten),
# Wege und Bäche als Bänder, Standorte der Streu-Objekte und Baumstämme für die Kollision.
#
# Nur Rechnung, keine Nodes – läuft deshalb in einem Hintergrund-Thread. Die Nodes baut WorldStreamer.
# Der Boden ist ein Raster mit «grid_step» Metern Abstand; jedes Rasterfeld besteht aus zwei Dreiecken
# (Diagonale von oben rechts nach unten links). surface_height() liefert genau die Höhe dieser Dreiecke.
#
# Alle Stellen im Ergebnis zählen ab der Ecke der Zone, nicht ab der Mitte der Welt: So sind sie überall gleich genau. Der Node der Zone
# steht an der Ecke (WorldStreamer).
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
## Strassen in der Fernlandschaft: Länge eines Stücks und Höhe über dem groben Boden (Meter).
const FAR_ROAD_STEP: float = 8.0
const FAR_ROAD_LIFT: float = 1.2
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
## Zahlen pro Streu-Objekt in der Liste von _find_spots.
const SPOT_NUMBERS: int = 8
## Kantenlänge der Quadrate (Meter), in denen freizuhaltende Stellen gesucht werden.
const FREE_SQUARE: float = 8.0


## Ganze Zone berechnen. detailed = false: nur grober Boden für die Fernansicht. plant_block: Kantenlänge der Blöcke, in denen
## Gras und Farn zusammen gezeichnet werden (GraphicsProfile.plant_block). extra_layers: Unterholz nur fürs Auge (NatureSet).
## is_drawn = false (reiner Server): nur Höhen, Kollision und Stellen, ohne alles, was zum Zeichnen da ist.
static func build(sampler: TerrainSampler, zone: Vector2i, detailed: bool, vegetation_density: float,
		plant_block: float = CHUNK_SIZE, extra_layers: Array[ScatterLayer] = [], is_drawn: bool = true) -> Dictionary:
	var data: WorldData = sampler.data
	if sampler.origin != data.zone_rect(zone).position:
		sampler = sampler.for_zone(zone)
	var rect := Rect2(0.0, 0.0, data.zone_size, data.zone_size)
	var step: float = data.grid_step if detailed else data.far_grid_step
	var land: PackedFloat64Array = NativeCore.describe(sampler, rect, step)  # leer = GDScript rechnet
	var heights: PackedFloat32Array = _height_grid(sampler, rect, step, land)
	var result: Dictionary = {"zone": zone, "detailed": detailed, "rect": rect,
		"terrain": _terrain(sampler, rect, step, heights, _lot_cells(sampler, rect, step) if detailed else {}, land)}
	if detailed:
		result.collision = _collision_pieces(result.terrain, _lot_cells(sampler, rect, step))
		result.merge(_scatter(sampler, rect, vegetation_density, heights, step, plant_block, extra_layers, land))
		if is_drawn:
			result.paths = _paths(sampler, rect)
		else:
			_forget_looks(result)
	else:
		_add_far_roads(result.terrain, sampler, rect, step)
	return result


# Behält nur, was der reine Server braucht: die Höhen (height_at), die Kollision und die Stellen der Bäume.
static func _forget_looks(result: Dictionary) -> void:
	result.terrain = {"vertices": result.terrain.vertices}
	for part: String in ["buffers", "centers", "near_blocks", "plants"]:
		result.erase(part)


# Strassen in der Ferne, damit sie am Rand der geladenen Zonen nicht abbrechen: flache Bänder, die mit dem groben Boden zusammen
# gezeichnet werden (gleiches Netz, gleiches Material).
static func _add_far_roads(terrain: Dictionary, sampler: TerrainSampler, rect: Rect2, step: float) -> void:
	var ground: PackedVector3Array = terrain.vertices
	var vertices: PackedVector3Array = ground.duplicate()
	var normals: PackedVector3Array = terrain.normals
	var colors: PackedColorArray = terrain.colors
	var custom: PackedFloat32Array = terrain.custom0
	var indices: PackedInt32Array = terrain.indices
	for path: TerrainPath in sampler.paths_in(rect):
		var layer: int = sampler.data.ground_layer_index(path.swatch)
		if path.is_water or layer < 0 or layer >= MAX_GROUND_LAYERS:
			continue
		var weights := PackedFloat32Array()
		weights.resize(MAX_GROUND_LAYERS)
		weights[layer] = 1.0
		var samples: PackedVector2Array = resample(path.points, FAR_ROAD_STEP)
		var last: int = -1  # erste Ecke des Querschnitts davor
		for i: int in samples.size():
			var here: Vector2 = samples[i]
			if not rect.has_point(here):
				# Eine Ecke noch auf den Rand gesetzt, sonst bliebe zwischen zwei Stücken Land eine Lücke.
				var inside: bool = last >= 0 or (i + 1 < samples.size() and rect.has_point(samples[i + 1]))
				here = here.clamp(rect.position, rect.end)
				if not inside:
					continue
			var side: Vector2 = band_side(samples, i) * path.width * 0.5
			for corner: Vector2 in [here - side, here + side]:
				var place: Vector2 = corner.clamp(rect.position, rect.end)
				vertices.append(Vector3(corner.x, grid_height(ground, rect, step, place.x, place.y) + FAR_ROAD_LIFT, corner.y))
				normals.append(Vector3.UP)
				colors.append(_weights_color(weights, 0))
				var extra: Color = _weights_color(weights, 4)
				custom.append_array([extra.r, extra.g, extra.b, extra.a])
			var first: int = vertices.size() - 2
			if last >= 0:
				indices.append_array([last, last + 1, first, last + 1, first + 1, first])
			last = first if rect.has_point(samples[i]) else -1
	terrain.vertices = vertices
	terrain.normals = normals
	terrain.colors = colors
	terrain.custom0 = custom
	terrain.indices = indices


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


## Höhe, Normale und Bodenschicht-Anteile der Bodendreiecke an (x, z) – genau so, wie der Boden dort
## gezeichnet wird. «cache» (leer übergeben) spart Rechnung, wenn viele Punkte nahe beieinander liegen.
## Ergebnis: {"height": wie surface_height, "normal": Vector3, "weights": PackedFloat32Array}
static func surface_look(sampler: TerrainSampler, x: float, z: float, cache: Dictionary = {}) -> Dictionary:
	var step: float = sampler.data.grid_step
	var height: float = 0.0
	var normal: Vector3 = Vector3.ZERO
	var weights: PackedFloat32Array = PackedFloat32Array()
	weights.resize(sampler.data.ground_layers.size())
	for corner: Array in _triangle_corners(step, x, z):
		var point: Vector2 = corner[0]
		var share: float = corner[1]
		if not cache.get(point) is Dictionary:  # leer oder erst die Höhe (corner_height)
			cache[point] = _corner_look(sampler, point.x, point.y, step)
		var look: Dictionary = cache[point]
		height += look.height * share
		normal += (look.normal as Vector3) * share
		var corner_weights: PackedFloat32Array = look.weights
		for i: int in weights.size():
			weights[i] += corner_weights[i] * share
	return {"height": height, "normal": normal.normalized(), "weights": weights}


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


# Höhe, Normale und Anteile an einem Rasterpunkt (gleiche Rechnung wie in _terrain).
static func _corner_look(sampler: TerrainSampler, x: float, z: float, step: float) -> Dictionary:
	var normal: Vector3 = _normal_from_heights(step, sampler.height_at(x - step, z), sampler.height_at(x + step, z),
		sampler.height_at(x, z - step), sampler.height_at(x, z + step))
	var height: float = sampler.height_at(x, z)
	return {"height": height, "normal": normal, "weights": sampler.ground_weights(x, z, height, _slope_of(normal))}


# Weiche Normale aus den vier Nachbarhöhen (links, rechts, vorne, hinten) im Abstand «step».
static func _normal_from_heights(step: float, left: float, right: float, back: float, front: float) -> Vector3:
	return Vector3(left - right, 2.0 * step, back - front).normalized()


static func _slope_of(normal: Vector3) -> float:
	return rad_to_deg(acos(clampf(normal.y, -1.0, 1.0)))


# Höhe an jedem Rasterpunkt. «land» (hier und unten): Ergebnis von NativeCore.describe; ist die Liste nicht leer, rechnet C++.
static func _height_grid(sampler: TerrainSampler, rect: Rect2, step: float, land: PackedFloat64Array = []) -> PackedFloat32Array:
	if not land.is_empty():
		return NativeCore.height_grid(land, sampler, rect, step)
	var count: int = int(round(rect.size.x / step)) + 1
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(count * count)
	var place: Vector2i = Vector2i.MAX
	var tile: TerrainSampler.Tile = null
	for row: int in count:
		var z: float = rect.position.y + row * step
		for column: int in count:
			var x: float = rect.position.x + column * step
			var here: Vector2i = TerrainSampler.tile_key(x, z)
			if here != place:
				place = here
				tile = sampler.tile_for(place)
			heights[row * count + column] = sampler.height_in(tile, x, z)
	return heights


# Boden mit weichen Normalen: Jeder Rasterpunkt hat eine Normale und Bodenschicht-Anteile; die Dreiecke
# übernehmen sie an ihren Ecken, die Grafikkarte blendet dazwischen weich über.
static func _terrain(sampler: TerrainSampler, rect: Rect2, step: float, heights: PackedFloat32Array, open_cells: Dictionary = {},
		land: PackedFloat64Array = []) -> Dictionary:
	var count: int = int(round(rect.size.x / step)) + 1
	# 1. Pro Rasterpunkt: Lage, Normale, Farbe (Schichten 0–3) und CUSTOM0 (Schichten 4–7). Die Dreiecke teilen sich die Punkte.
	var look: Array = _ground_look(sampler, rect, step, heights, land)
	# 2. Dreiecke: zwei pro Rasterfeld. Ecken a (0/0), b (1/0), c (0/1), d (1/1); Dreiecke a-b-c und b-d-c.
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
	return {"vertices": look[0], "normals": look[1], "colors": look[2], "custom0": look[3], "indices": indices}


# [Lagen, Normalen, Anteile der Schichten 0–3, Anteile der Schichten 4–7] aller Rasterpunkte.
static func _ground_look(sampler: TerrainSampler, rect: Rect2, step: float, heights: PackedFloat32Array, land: PackedFloat64Array) -> Array:
	if not land.is_empty():
		return NativeCore.ground_look(land, sampler, rect, step, heights)
	var count: int = int(round(rect.size.x / step)) + 1
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var custom: PackedFloat32Array = PackedFloat32Array()
	vertices.resize(count * count)
	normals.resize(count * count)
	colors.resize(count * count)
	custom.resize(count * count * 4)
	# Diese drei werden für jeden Punkt neu gefüllt statt neu angelegt.
	var weights: PackedFloat32Array = PackedFloat32Array()
	weights.resize(MAX_GROUND_LAYERS)
	var nearest := TerrainSampler.NearestPath.new()
	var tile: TerrainSampler.Tile = null
	var place: Vector2i = Vector2i.MAX
	for row: int in count:
		var z: float = rect.position.y + row * step
		for column: int in count:
			var x: float = rect.position.x + column * step
			var here: Vector2i = TerrainSampler.tile_key(x, z)
			if here != place:
				place = here
				tile = sampler.tile_for(place)
			var at: int = row * count + column
			var height: float = heights[at]
			# Am Zonenrand liegen Nachbarn ausserhalb: dann direkt rechnen, damit die Ränder zusammenpassen.
			var left: float = heights[at - 1] if column > 0 else sampler.height_at(x - step, z)
			var right: float = heights[at + 1] if column < count - 1 else sampler.height_at(x + step, z)
			var back: float = heights[at - count] if row > 0 else sampler.height_at(x, z - step)
			var front: float = heights[at + count] if row < count - 1 else sampler.height_at(x, z + step)
			var normal: Vector3 = _normal_from_heights(step, left, right, back, front)
			sampler.paint_ground(weights, tile, nearest, x, z, height, _slope_of(normal))
			vertices[at] = Vector3(x, height, z)
			normals[at] = normal
			colors[at] = Color(weights[0], weights[1], weights[2], weights[3])
			custom[at * 4] = weights[4]
			custom[at * 4 + 1] = weights[5]
			custom[at * 4 + 2] = weights[6]
			custom[at * 4 + 3] = weights[7]
	return [vertices, normals, colors, custom]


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
	var color := Color(0.0, 0.0, 0.0, 0.0)
	for i: int in mini(4, weights.size() - first):
		color[i] = weights[first + i]
	return color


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
	var raises: Dictionary[int, float] = {}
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
			var raise: float = band_raise(sampler, path, samples, i, raises, look_cache)
			for j: int in offsets.size():
				var point: Vector2 = sampler.pushed_off_paving(samples[i] + side * offsets[j])
				var look: Dictionary = surface_look(sampler, point.x, point.y, look_cache)
				section.append({
					"position": Vector3(point.x, look.height + band_lift(path, j, raise), point.y),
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


## So hoch liegt der Punkt «index» des Querschnitts über dem Boden: aussen fast bündig, damit keine Stufe entsteht. raise: band_raise.
static func band_lift(path: TerrainPath, index: int, raise: float) -> float:
	return path.lift + raise if index == 1 or index == 2 else minf(path.lift, 0.02)


## So viel höher muss der Weg am Stützpunkt i liegen, damit der Boden nirgends durch ihn hindurchragt. Das Band ist eben, der Boden
## darunter ein Netz aus Dreiecken: Über eine Kuppe käme sonst Gras durch, und die Strasse sähe unterbrochen aus.
## raises merkt sich die Stücke eines Weges, heights die Ecken des Bodens (siehe corner_height); beide leer übergeben.
static func band_raise(sampler: TerrainSampler, path: TerrainPath, samples: PackedVector2Array, i: int,
		raises: Dictionary[int, float], heights: Dictionary) -> float:
	var result: float = 0.0
	for piece: int in [i - 1, i]:  # das Stück davor und das danach
		if piece < 0 or piece >= samples.size() - 1:
			continue
		if not raises.has(piece):
			raises[piece] = _piece_raise(sampler, path, samples, piece, heights)
		result = maxf(result, raises[piece])
	return result


static func _piece_raise(sampler: TerrainSampler, path: TerrainPath, samples: PackedVector2Array, piece: int, heights: Dictionary) -> float:
	var half: float = path.width * 0.5
	var from: Vector2 = band_side(samples, piece) * half
	var to: Vector2 = band_side(samples, piece + 1) * half
	var corners: PackedVector2Array = [samples[piece] - from, samples[piece] + from, samples[piece + 1] - to, samples[piece + 1] + to]
	var levels: PackedFloat32Array = []
	for corner: Vector2 in corners:
		levels.append(corner_height(sampler, corner, heights))
	var result: float = 0.0
	for row: int in 4:  # entlang
		var u: float = row / 3.0
		for column: int in 5:  # quer
			var v: float = column / 4.0
			var place: Vector2 = corners[0].lerp(corners[2], u).lerp(corners[1].lerp(corners[3], u), v)
			result = maxf(result, corner_height(sampler, place, heights) - on_quad(levels[0], levels[1], levels[2], levels[3], u, v))
	return result


## Wie surface_height, aber die Ecken der Bodendreiecke werden in «heights» gemerkt (auch surface_look benutzt diesen Speicher).
static func corner_height(sampler: TerrainSampler, place: Vector2, heights: Dictionary) -> float:
	var result: float = 0.0
	for corner: Array in _triangle_corners(sampler.data.grid_step, place.x, place.y):
		var point: Vector2 = corner[0]
		var known: Variant = heights.get(point)
		if known == null:
			known = sampler.height_at(point.x, point.y)
			heights[point] = known
		result += (known if known is float else known.height) * corner[1]
	return result


## Höhe auf dem Viereck a–b (hinten) / c–d (vorne) aus zwei Dreiecken. u: Anteil nach vorne, v: Anteil von a nach b.
static func on_quad(a: float, b: float, c: float, d: float, u: float, v: float) -> float:
	if u + v <= 1.0:
		return a + (c - a) * u + (b - a) * v
	return d + (c - d) * (1.0 - v) + (b - d) * (1.0 - u)


## Quer zum Weg am Stützpunkt i (Länge 1).
static func band_side(samples: PackedVector2Array, i: int) -> Vector2:
	var direction: Vector2 = (samples[mini(i + 1, samples.size() - 1)] - samples[maxi(i - 1, 0)]).normalized()
	return Vector2(-direction.y, direction.x)


## Ein Weg in Stücken von höchstens «step» Metern.
static func resample(points: PackedVector2Array, step: float = PATH_SAMPLE_STEP) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	for i: int in points.size() - 1:
		var length: float = points[i].distance_to(points[i + 1])
		var pieces: int = maxi(1, int(ceil(length / step)))
		for piece: int in pieces:
			result.append(points[i].lerp(points[i + 1], float(piece) / pieces))
	if points.size() > 0:
		result.append(points[points.size() - 1])
	return result


# Streu-Objekte (Bäume, Steine, Gras …): Wo sie stehen, sagt _find_spots; hier werden sie nach Szene und Block sortiert.
static func _scatter(sampler: TerrainSampler, rect: Rect2, vegetation_density: float, heights: PackedFloat32Array, step: float,
		plant_block: float, extra_layers: Array[ScatterLayer], land: PackedFloat64Array = []) -> Dictionary:
	var data: WorldData = sampler.data
	var instances: Dictionary = {}  # "Schicht:Szene:BlockX:BlockZ" → Array[Transform3D]
	var plants: Dictionary[Vector2i, PackedStringArray] = {}  # Block in der Zone → Schlüssel der kleinen Pflanzen darin
	var spot_ids: Dictionary = {}  # wie «instances», nur abbaubare Schichten: feste Kennung pro Objekt
	var colliders: Array[Vector4] = []  # x, y, z, Radius
	var collider_ids: PackedStringArray = []  # Kennung zu jedem Stamm (leer = nicht abbaubar)
	var has_lake: bool = not sampler.lakes_in(rect).is_empty()
	var in_wild: bool = sampler.is_wild(rect.get_center().x, rect.get_center().y)
	var mix: TreeMix = TreeMix.new(sampler, rect) if in_wild and sampler.planner != null else null
	var layers: Array[ScatterLayer] = data.scatter_layers + extra_layers
	var free_spots: PackedVector3Array = []  # x, z, Umkreis: Hier wächst keine Zier, sonst fände man die Sammelstelle nicht
	var order: Array = range(layers.size()).filter(func(index: int) -> bool: return layers[index].keeps_free > 0.0)
	order.append_array(range(layers.size()).filter(func(index: int) -> bool: return layers[index].keeps_free <= 0.0))
	for layer_index: int in order:
		var layer: ScatterLayer = layers[layer_index]
		if layer.scenes.is_empty() or (layer.grows_in_lake() and not has_lake) \
				or (in_wild and layer.in_wildland == ScatterLayer.InWildland.NO):
			continue
		var area: Rect2 = rect if in_wild else Rect2(layer.area.position - sampler.origin, layer.area.size).intersection(rect)
		if area.size.x <= 0.0 or area.size.y <= 0.0:
			continue
		var is_small: bool = layer.is_small_plant()
		var block: float = plant_block if is_small else CHUNK_SIZE
		var density: float = vegetation_density if layer.follows_vegetation_setting else 1.0
		var spots: PackedFloat64Array = _find_spots(sampler, layer, area, density, rect, heights, step, in_wild, free_spots, land)
		if mix != null and (layer.follows_region or not layer.grows_with.is_empty()):
			spots = _fit_to_region(spots, layer, mix, sampler.planner.config.regions)
		var lists: Dictionary[Vector3i, Array] = {}  # Szene, Block → die Liste in «instances» (ein Text als Schlüssel wäre langsam)
		for at: int in range(0, spots.size(), SPOT_NUMBERS):
			var place := Vector3(spots[at + 2], spots[at + 3], spots[at + 4])
			var size: float = spots[at + 7]
			var group := Vector3i(int(spots[at + 5]), int((spots[at + 2] - rect.position.x) / block), int((spots[at + 4] - rect.position.y) / block))
			if not lists.has(group):
				lists[group] = []
				var new_key: String = _group_key(layer_index, group)
				instances[new_key] = lists[group]
				if is_small:
					var place_in_zone := Vector2i(group.y, group.z)
					if not plants.has(place_in_zone):
						plants[place_in_zone] = PackedStringArray()
					plants[place_in_zone].append(new_key)
			lists[group].append(Transform3D(Basis(Vector3.UP, spots[at + 6]).scaled(Vector3.ONE * size), place))
			var spot_id: String = ""
			if layer.harvest != null:
				var key: String = _group_key(layer_index, group)
				spot_id = "%d:%d:%d" % [layer.seed, int(spots[at]), int(spots[at + 1])]
				if not spot_ids.has(key):
					spot_ids[key] = PackedStringArray()
				spot_ids[key].append(spot_id)
			if layer.keeps_free > 0.0:
				free_spots.append(Vector3(place.x, place.z, layer.keeps_free))
			if layer.collision_radius > 0.0:
				colliders.append(Vector4(place.x, place.y, place.z, layer.collision_radius * size))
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


# Welche Bäume in einer Zone wachsen. Meistens gilt für die ganze Zone dieselbe Gegend, nur an einer Grenze wird für jede Stelle einzeln gefragt.
class TreeMix:
	var _regions: LandRegions
	var _origin: Vector2
	var _is_same: bool
	var _trees: Array[PackedScene] = []

	func _init(sampler: TerrainSampler, rect: Rect2) -> void:
		_regions = sampler.planner.regions
		_origin = sampler.origin
		var x: float = rect.position.x + _origin.x
		var z: float = rect.position.y + _origin.y
		_is_same = _regions.has_same_trees(x, z, rect.size)
		if _is_same:
			_trees = _regions.trees_at(x + rect.size.x * 0.5, z + rect.size.y * 0.5, Vector2.ONE * 0.5)

	## Leer = die Mischung aus dem Tannental.
	func at(x: float, z: float, chance: Vector2) -> Array[PackedScene]:
		return _trees if _is_same else _regions.trees_at(x + _origin.x, z + _origin.y, chance)

	func is_like_home() -> bool:
		return _is_same and _trees.is_empty()


# In den Gegenden des offenen Landes wachsen andere Bäume (LandRegion.trees). Die Stellen bleiben, nur die Szene wechselt. Was nur bei
# bestimmten Bäumen wächst (ScatterLayer.grows_with), fällt sonst weg.
static func _fit_to_region(spots: PackedFloat64Array, layer: ScatterLayer, mix: TreeMix, regions: Array[LandRegion]) -> PackedFloat64Array:
	if mix.is_like_home():
		return spots
	var scenes: Array[PackedScene] = layer.all_scenes(regions)
	var kept: PackedFloat64Array = []
	var rng := RandomNumberGenerator.new()
	for at: int in range(0, spots.size(), SPOT_NUMBERS):
		rng.seed = hash(Vector4i(layer.seed, int(spots[at]), int(spots[at + 1]), 1))
		var trees: Array[PackedScene] = mix.at(spots[at + 2], spots[at + 4], Vector2(rng.randf(), rng.randf()))
		if not trees.is_empty():
			if not layer.grows_with.is_empty() and not trees.any(func(tree: PackedScene) -> bool: return layer.grows_with.has(tree)):
				continue
			if layer.follows_region:
				spots[at + 5] = scenes.find(trees[rng.randi_range(0, trees.size() - 1)])
		kept.append_array(spots.slice(at, at + SPOT_NUMBERS))
	return kept


static func _group_key(layer_index: int, group: Vector3i) -> String:
	return "%d:%d:%d:%d" % [layer_index, group.x, group.y, group.z]


# Wo steht etwas aus dieser Schicht? Ein Kandidat pro Rasterzelle (Zellgrösse = spacing), zufällig verschoben, aber für dieselbe
# Zelle immer gleich. Dadurch passt der Bewuchs über Zonengrenzen hinweg zusammen.
# Ergebnis: SPOT_NUMBERS Zahlen pro Objekt (Zelle x, Zelle z, x, Höhe, z, Szene, Drehung, Grösse).
# Die Bedingungen stehen so geordnet, dass die billigen zuerst kommen; das Ergebnis hängt nicht von der Reihenfolge ab.
static func _find_spots(sampler: TerrainSampler, layer: ScatterLayer, area: Rect2, density: float, rect: Rect2,
		heights: PackedFloat32Array, step: float, in_wild: bool, free_spots: PackedVector3Array,
		land: PackedFloat64Array = []) -> PackedFloat64Array:
	if not land.is_empty():
		return NativeCore.find_spots(land, sampler, layer, area, density, rect, heights, step, in_wild, free_spots)
	var snow_height: float = sampler.data.snow_height
	var spots: PackedFloat64Array = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var spacing: float = layer.spacing
	var last_scene: int = layer.scenes.size() - 1
	var in_lake: bool = layer.grows_in_lake()
	var free_squares: Dictionary[Vector2i, PackedVector3Array] = {}
	if layer.is_decoration():
		free_squares = _by_square(free_spots)
	var nearest := TerrainSampler.NearestPath.new()
	var tile: TerrainSampler.Tile = null
	var tile_place: Vector2i = Vector2i.MAX
	# Die Zellen zählen ab der Mitte der Welt, damit der Bewuchs über Zonengrenzen hinweg zusammenpasst.
	var from_x: float = area.position.x + sampler.origin.x
	var from_z: float = area.position.y + sampler.origin.y
	for cell_z: int in range(floori(from_z / spacing), ceili((from_z + area.size.y) / spacing)):
		for cell_x: int in range(floori(from_x / spacing), ceili((from_x + area.size.x) / spacing)):
			rng.seed = hash(Vector3i(layer.seed, cell_x, cell_z))
			var x: float = (cell_x + rng.randf()) * spacing - sampler.origin.x
			var z: float = (cell_z + rng.randf()) * spacing - sampler.origin.y
			if rng.randf() >= density or not area.has_point(Vector2(x, z)):
				continue
			var scene_index: int = rng.randi_range(0, last_scene)
			var here: Vector2i = TerrainSampler.tile_key(x, z)
			if here != tile_place:
				tile_place = here
				tile = sampler.tile_for(here)
			if not _may_grow(sampler, layer, tile, nearest, in_wild, x, z):
				continue
			if not free_squares.is_empty() and _is_kept_free(free_squares, x, z):
				continue
			var height: float = _grid_height(heights, rect, step, x, z)
			if not layer.grows_in_snow and height > snow_height:
				continue
			if in_lake:
				var depth: float = sampler.lake_level_in(tile, x, z) - height
				if depth < layer.lake_depth.x or depth > layer.lake_depth.y:
					continue
			elif sampler.is_under_lake_in(tile, x, z, height, 0.3):
				continue
			if _grid_slope(heights, rect, step, x, z) > layer.max_slope:
				continue
			if layer.floats:
				height = sampler.lake_level_in(tile, x, z)
			var yaw: float = rng.randf() * TAU
			var size: float = rng.randf_range(layer.min_scale, layer.max_scale)
			var at: int = spots.size()
			spots.resize(at + SPOT_NUMBERS)
			spots[at] = cell_x
			spots[at + 1] = cell_z
			spots[at + 2] = x
			spots[at + 3] = height
			spots[at + 4] = z
			spots[at + 5] = scene_index
			spots[at + 6] = yaw
			spots[at + 7] = size
	return spots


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
		var x: Vector3 = transform.basis.x
		var y: Vector3 = transform.basis.y
		var z: Vector3 = transform.basis.z
		var origin: Vector3 = transform.origin - center
		# Zeile für Zeile ausgeschrieben: Eine Schleife über die drei Achsen braucht doppelt so lange.
		buffer[at] = x.x
		buffer[at + 1] = y.x
		buffer[at + 2] = z.x
		buffer[at + 3] = origin.x
		buffer[at + 4] = x.y
		buffer[at + 5] = y.y
		buffer[at + 6] = z.y
		buffer[at + 7] = origin.y
		buffer[at + 8] = x.z
		buffer[at + 9] = y.z
		buffer[at + 10] = z.z
		buffer[at + 11] = origin.z
		at += 12
	return buffer


# Freizuhaltende Stellen nach Quadraten von FREE_SQUARE Metern. So muss eine Pflanze nur die Stellen neben sich prüfen.
static func _by_square(spots: PackedVector3Array) -> Dictionary[Vector2i, PackedVector3Array]:
	var squares: Dictionary[Vector2i, PackedVector3Array] = {}
	for spot: Vector3 in spots:
		var first := Vector2i((Vector2(spot.x - spot.z, spot.y - spot.z) / FREE_SQUARE).floor())
		var last := Vector2i((Vector2(spot.x + spot.z, spot.y + spot.z) / FREE_SQUARE).floor())
		for x: int in range(first.x, last.x + 1):
			for y: int in range(first.y, last.y + 1):
				var square := Vector2i(x, y)
				if not squares.has(square):
					squares[square] = PackedVector3Array()
				squares[square].append(spot)
	return squares


static func _is_kept_free(squares: Dictionary[Vector2i, PackedVector3Array], x: float, z: float) -> bool:
	var square := Vector2i(floori(x / FREE_SQUARE), floori(z / FREE_SQUARE))
	if not squares.has(square):
		return false
	for spot: Vector3 in squares[square]:
		if absf(spot.x - x) < spot.z and absf(spot.y - z) < spot.z:
			return true
	return false


# Passt der Ort zur Schicht? Wald oder Wiese, Abstand zu Plätzen, Wegen, Schluchten, Spielobjekten und Grundstücken.
static func _may_grow(sampler: TerrainSampler, layer: ScatterLayer, tile: TerrainSampler.Tile, nearest: TerrainSampler.NearestPath,
		in_wild: bool, x: float, z: float) -> bool:
	if in_wild and layer.in_wildland != ScatterLayer.InWildland.ANYWHERE:
		var forest: float = sampler.wild_forest_in(tile, x, z)
		if forest <= 0.0 if layer.in_wildland == ScatterLayer.InWildland.FOREST else forest > -0.06:
			return false
	var needs_noise: bool = layer.noise_threshold > -1.0 and not (in_wild and layer.in_wildland == ScatterLayer.InWildland.FOREST)
	var asks_meadow: bool = layer.on_meadows != ScatterLayer.OnMeadows.ALSO
	var edge: float = sampler.edge_noise(x, z) if needs_noise or (asks_meadow and not tile.meadows.is_empty()) else 0.0
	if needs_noise and edge <= layer.noise_threshold:
		return false
	if asks_meadow and (sampler.meadow_amount_in(tile, x, z, edge) > 0.5) != (layer.on_meadows == ScatterLayer.OnMeadows.ONLY):
		return false
	var here := Vector2(x, z)
	var clearance: float = layer.clearance
	for pad: TerrainPad in tile.pads:
		var away: float = here.distance_to(pad.center)
		if (layer.avoids_pads and away - pad.radius < clearance) or (pad.paved_radius > 0.0 and away < pad.paved_radius):
			return false
	if not tile.gorges.is_empty() and sampler.gorge_clearance_in(tile, x, z) < clearance:
		return false
	if not tile.paths.is_empty():
		nearest.look(tile.paths, x, z, clearance + 2.0)
		if nearest.edge < (maxf(clearance, TerrainSampler.BANK_WIDTH) if nearest.is_water else clearance):
			return false
	return not sampler.is_kept_clear_in(tile, x, z)


# Höhe aus dem fertigen Raster einer Zone.
static func _grid_height(heights: PackedFloat32Array, rect: Rect2, step: float, x: float, z: float) -> float:
	var count: int = roundi(rect.size.x / step) + 1
	var gx: float = (x - rect.position.x) / step
	var gz: float = (z - rect.position.y) / step
	var column: int = clampi(int(gx), 0, count - 2)
	var row: int = clampi(int(gz), 0, count - 2)
	var u: float = gx - column
	var v: float = gz - row
	var at: int = row * count + column
	var h10: float = heights[at + 1]
	var h01: float = heights[at + count]
	if u + v <= 1.0:
		var h00: float = heights[at]
		return h00 + (h10 - h00) * u + (h01 - h00) * v
	var h11: float = heights[at + count + 1]
	return h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v)


static func _grid_slope(heights: PackedFloat32Array, rect: Rect2, step: float, x: float, z: float) -> float:
	var half: float = step * 0.5
	var dx: float = _grid_height(heights, rect, step, x + half, z) - _grid_height(heights, rect, step, x - half, z)
	var dz: float = _grid_height(heights, rect, step, x, z + half) - _grid_height(heights, rect, step, x, z - half)
	return rad_to_deg(atan(Vector2(dx, dz).length() / step))
