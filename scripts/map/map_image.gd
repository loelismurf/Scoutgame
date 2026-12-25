# Zeichnet die Karte aus dem Gelände: Farben im Stil einer Wanderkarte, Schummerung (Licht von Nordwesten),
# Höhenlinien, Wege und Gewässer. Läuft einmal im Hintergrund (WorkerThreadPool) und wird dann behalten.
class_name MapImage
extends RefCounted

const MEADOW: Color = Color(0.86, 0.91, 0.74)
const FOREST: Color = Color(0.64, 0.8, 0.56)
const HIGH: Color = Color(0.9, 0.87, 0.74)
const ROCK: Color = Color(0.74, 0.72, 0.7)
const SNOW: Color = Color(0.97, 0.97, 0.98)
const WATER: Color = Color(0.56, 0.76, 0.9)
const PATH: Color = Color(0.55, 0.28, 0.18)
const CONTOUR: Color = Color(0.6, 0.42, 0.25)


## Erzeugt das Kartenbild (kann in einem Hintergrund-Thread laufen).
static func build(sampler: TerrainSampler, map: MapData) -> Image:
	var size: int = map.resolution
	var step: Vector2 = (map.area_max - map.area_min) / float(size)
	var heights := PackedFloat32Array()
	heights.resize((size + 1) * (size + 1))
	for row: int in size + 1:
		for column: int in size + 1:
			var x: float = map.area_min.x + column * step.x
			var z: float = map.area_min.y + row * step.y
			heights[row * (size + 1) + column] = sampler.height_at(x, z)
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	var world: WorldData = sampler.data
	for row: int in size:
		for column: int in size:
			var x: float = map.area_min.x + (column + 0.5) * step.x
			var z: float = map.area_min.y + (row + 0.5) * step.y
			var h00: float = heights[row * (size + 1) + column]
			var h10: float = heights[row * (size + 1) + column + 1]
			var h01: float = heights[(row + 1) * (size + 1) + column]
			var h11: float = heights[(row + 1) * (size + 1) + column + 1]
			var height: float = (h00 + h10 + h01 + h11) * 0.25
			var dx: float = ((h10 + h11) - (h00 + h01)) * 0.5 / step.x
			var dz: float = ((h01 + h11) - (h00 + h10)) * 0.5 / step.y
			var slope: float = rad_to_deg(atan(Vector2(dx, dz).length()))
			var color: Color = _base_color(sampler, world, x, z, height, slope)
			var is_water: bool = color == WATER
			# Schummerung: Licht von Nordwesten (−x, −z).
			var normal := Vector3(-dx, 1.0, -dz).normalized()
			var light: float = clampf(normal.dot(Vector3(-0.6, 0.7, -0.6).normalized()), 0.0, 1.0)
			color = color * (0.72 + 0.4 * light)
			# Höhenlinien: Wechsel der Stufe innerhalb dieses Bildpunkts.
			var low: float = minf(minf(h00, h10), minf(h01, h11))
			var high: float = maxf(maxf(h00, h10), maxf(h01, h11))
			var low_band: int = floori(low / map.contour_interval)
			var high_band: int = floori(high / map.contour_interval)
			if high_band != low_band and not is_water:
				var index_line: bool = high_band % 5 == 0
				color = color.lerp(CONTOUR, 0.75 if index_line else 0.4)
			var clearance: Array = sampler.path_clearance(x, z, 4.0)
			if clearance[0] < maxf(step.x * 0.5, 1.0):
				color = WATER.darkened(0.2) if clearance[1] else PATH
			image.set_pixel(column, row, Color(color, 1.0))
	return image


static func _base_color(sampler: TerrainSampler, world: WorldData, x: float, z: float, height: float,
		slope: float) -> Color:
	if sampler.is_under_lake(x, z, height):
		return WATER
	if height > world.snow_height and slope < world.steep_angle + 10.0:
		return SNOW
	if slope > world.steep_angle:
		return ROCK
	if sampler.is_forest(x, z):
		return FOREST
	if height > world.high_ground_height:
		return HIGH
	return MEADOW


## Weltposition → Punkt auf der Karte (0–1).
static func to_map(map: MapData, position: Vector3) -> Vector2:
	return Vector2((position.x - map.area_min.x) / (map.area_max.x - map.area_min.x),
		(position.z - map.area_min.y) / (map.area_max.y - map.area_min.y))


## Punkt auf der Karte (0–1) → Weltposition (x = Osten, y = Süden).
static func from_map(map: MapData, point: Vector2) -> Vector2:
	return map.area_min + point * (map.area_max - map.area_min)


## Kompassrichtung in Grad (0 = Norden = −z, 90 = Osten = +x) von «from» nach «to».
static func bearing(from: Vector3, to: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(to.x - from.x, -(to.z - from.z))), 360.0)


## Kompassrichtung, in die eine Blickrichtung zeigt.
static func heading_of(forward: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)
