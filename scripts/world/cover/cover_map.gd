# Rechnet für eine Zone die zwei Bilder, aus denen die Grafikkarte den Kleinkram am Boden aufstellt (ground_cover.gdshader):
# - Höhenkarte: die Höhe jedes Rasterpunkts,
# - Bewuchskarte: Rot = Wiese, Grün = Wald, Blau = steinig, Alpha = ungemäht. Wege, Pflaster und Häuser sind ausgespart.
# Läuft im Hintergrund-Thread.
class_name CoverMap
extends RefCounted

## Bildpunkte der Bewuchskarte pro Meter.
const PIXELS_PER_METER: float = 2.0
## Neben einem Weg ist das Gras bis zu dieser Entfernung kurz getreten.
const TRODDEN: float = 2.5


## zone_result: Ergebnis von ZoneBuilder.build; der Nullpunkt von «sampler» wird auf die Ecke dieser Zone gelegt. Ergebnis: {"heights": Image, "cover": Image}
static func build(sampler: TerrainSampler, zone_result: Dictionary) -> Dictionary:
	sampler = sampler.for_zone(zone_result.zone)
	var rect: Rect2 = zone_result.rect
	var vertices: PackedVector3Array = zone_result.terrain.vertices
	var count: int = int(round(sqrt(vertices.size())))
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(vertices.size())
	for index: int in vertices.size():
		heights[index] = vertices[index].y
	var cover := Image.create_from_data(count, count, false, Image.FORMAT_RGBA8, _cover_bytes(sampler, zone_result))
	var side: int = int(rect.size.x * PIXELS_PER_METER)
	cover.resize(side, side, Image.INTERPOLATE_BILINEAR)
	for path: TerrainPath in sampler.paths_in(rect.grow(TRODDEN)):
		_clear_path(cover, rect, path)
	for pad: TerrainPad in sampler.pads_in(rect):
		if pad.paved_radius > 0.0:
			_clear_disc(cover, rect, pad.center, pad.paved_radius)
	for area: Rect2 in sampler.data.bare_areas:
		var here := Rect2(area.position - sampler.origin, area.size)
		if here.intersects(rect):
			_clear_house(cover, rect, here.get_center(), here.size * 0.5, 0.0)
	for lot: TerrainLot in sampler.lots_in(rect):
		_clear_house(cover, rect, lot.rect.get_center(), lot.rect.size * 0.5, 0.0)
	for plan: SettlementPlan in sampler.settlements_in(rect.grow(60.0)):
		_clear_house(cover, rect, plan.stable_place - Vector2(0.0, 5.4).rotated(-plan.stable_yaw), Vector2(5.2, 2.7), plan.stable_yaw)
		for lot: SettlementPlan.Lot in plan.lots:
			_clear_house(cover, rect, lot.place, sampler.planner.config.houses[lot.house].half_size, lot.yaw)
	return {"heights": Image.create_from_data(count, count, false, Image.FORMAT_RF, heights.to_byte_array()), "cover": cover}


# Aus den Bodenschichten jedes Rasterpunkts: Was wächst hier?
static func _cover_bytes(sampler: TerrainSampler, zone_result: Dictionary) -> PackedByteArray:
	var data: WorldData = sampler.data
	var terrain: Dictionary = zone_result.terrain
	var vertices: PackedVector3Array = terrain.vertices
	var colors: PackedColorArray = terrain.colors
	var custom: PackedFloat32Array = terrain.custom0
	var kinds: Array[Vector3] = []  # pro Bodenschicht: Wiese, Wald, steinig
	for layer: StringName in data.ground_layers:
		if layer == data.ground_swatch or layer == data.high_ground_swatch:
			kinds.append(Vector3(1, 0, 0))
		elif layer == data.forest_floor_swatch:
			kinds.append(Vector3(0, 1, 0))
		elif layer == data.snow_swatch:
			kinds.append(Vector3.ZERO)
		else:
			kinds.append(Vector3(0, 0, 1))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(vertices.size() * 4)
	for index: int in vertices.size():
		var amount: Vector3 = Vector3.ZERO
		for layer: int in kinds.size():
			var weight: float = colors[index][layer] if layer < 4 else custom[index * 4 + layer - 4]
			if weight > 0.0:
				amount += kinds[layer] * weight
		var here: Vector3 = vertices[index]
		if sampler.is_under_lake(here.x, here.z, here.y, 0.05):
			amount = Vector3.ZERO
		bytes[index * 4] = int(clampf(amount.x, 0.0, 1.0) * 255.0)
		bytes[index * 4 + 1] = int(clampf(amount.y, 0.0, 1.0) * 255.0)
		bytes[index * 4 + 2] = int(clampf(amount.z, 0.0, 1.0) * 255.0)
		bytes[index * 4 + 3] = int(smoothstep(-2.0, 9.0, sampler.pad_clearance(here.x, here.z)) * 255.0)
	return bytes


# Auf dem Weg wächst nichts, am Rand liegen Kiesel, daneben ist das Gras kurz.
static func _clear_path(cover: Image, rect: Rect2, path: TerrainPath) -> void:
	var half: float = path.width * 0.5
	if path.is_water:
		half += TerrainSampler.BANK_WIDTH * 0.45
	var samples: PackedVector2Array = ZoneBuilder.resample(path.points)
	var seen: Dictionary[Vector2i, float] = {}
	for index: int in samples.size() - 1:
		var from: Vector2 = samples[index]
		var to: Vector2 = samples[index + 1]
		if not rect.grow(half + TRODDEN + 2.0).has_point(from):
			continue
		var area := Rect2(from, Vector2.ZERO).expand(to).grow(half + TRODDEN)
		var first: Vector2i = _pixel(cover, rect, area.position)
		var last: Vector2i = _pixel(cover, rect, area.end)
		for y: int in range(first.y, last.y + 1):
			for x: int in range(first.x, last.x + 1):
				var point: Vector2 = rect.position + (Vector2(x, y) + Vector2(0.5, 0.5)) / PIXELS_PER_METER
				var distance: float = Geometry2D.get_closest_point_to_segment(point, from, to).distance_to(point) - half
				var key := Vector2i(x, y)
				if distance < TRODDEN and distance < seen.get(key, INF):
					seen[key] = distance
	for key: Vector2i in seen:
		var distance: float = seen[key]
		var color: Color = cover.get_pixelv(key)
		var growth: float = smoothstep(-0.1, 0.55, distance)
		var gravel: float = 0.0 if path.is_water and distance < 0.0 else 0.75 * (1.0 - smoothstep(0.1, 0.9, absf(distance))) + (0.12 if distance < 0.0 else 0.0)
		cover.set_pixelv(key, Color(color.r * growth, color.g * growth, maxf(color.b * growth, gravel),
			minf(color.a, smoothstep(0.2, TRODDEN, distance))))


static func _clear_disc(cover: Image, rect: Rect2, center: Vector2, radius: float) -> void:
	var first: Vector2i = _pixel(cover, rect, center - Vector2.ONE * (radius + 1.0))
	var last: Vector2i = _pixel(cover, rect, center + Vector2.ONE * (radius + 1.0))
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var point: Vector2 = rect.position + (Vector2(x, y) + Vector2(0.5, 0.5)) / PIXELS_PER_METER
			var growth: float = smoothstep(radius - 0.2, radius + 0.6, point.distance_to(center))
			if growth < 1.0:
				cover.set_pixel(x, y, cover.get_pixel(x, y) * growth)


# Grundfläche eines Hauses (halbe Breite, halbe Tiefe, Drehung).
static func _clear_house(cover: Image, rect: Rect2, center: Vector2, half: Vector2, yaw: float) -> void:
	var reach: Vector2 = Vector2.ONE * half.length()
	if not Rect2(center - reach, reach * 2.0).intersects(rect):
		return
	var first: Vector2i = _pixel(cover, rect, center - reach)
	var last: Vector2i = _pixel(cover, rect, center + reach)
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var point: Vector2 = rect.position + (Vector2(x, y) + Vector2(0.5, 0.5)) / PIXELS_PER_METER
			var local: Vector2 = (point - center).rotated(yaw).abs()
			if local.x < half.x + 0.1 and local.y < half.y + 0.1:
				cover.set_pixel(x, y, Color(0, 0, 0, 0))


static func _pixel(cover: Image, rect: Rect2, point: Vector2) -> Vector2i:
	var pixel := Vector2i(((point - rect.position) * PIXELS_PER_METER).floor())
	return pixel.clamp(Vector2i.ZERO, cover.get_size() - Vector2i.ONE)
