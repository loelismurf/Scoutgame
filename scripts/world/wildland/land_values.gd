# Macht aus einer Datei unter data/world/ eine einfache Liste (Name → Zahl, Text, Liste) und umgekehrt.
#
# So kann das Landbuch (LandBook) die Werte einer Gegend im Spielstand aufbewahren, der Server sie verschicken und GameVersion merken,
# ob zwei Spiele dieselbe Landschaft haben. Von Modellen steht nur der Pfad in der Liste, von Spieldaten (Gegenstände, Leute, Tiere) nur
# die Kennung, Materialien fehlen. Alles andere steht mit seinen Werten da. Neue @export-Felder kommen von selbst dazu.
class_name LandValues
extends RefCounted

const NOT_VALUES: Array[String] = ["script", "resource_local_to_scene", "resource_path", "resource_name", "resource_scene_unique_id"]
const MODEL_PREFIX: String = "res://"


## Alle Werte dieser Datei, ausser den genannten. Sie sehen genau so aus, wie sie später aus dem Spielstand kommen (JSON kennt nur
## Kommazahlen). Darum darf man zwei Listen mit == vergleichen.
static func read(resource: Resource, left_out: Array[StringName] = []) -> Dictionary:
	return JSON.parse_string(JSON.stringify(_plain_values(resource, left_out)))


## Setzt die Werte in «resource». Was in der Liste fehlt oder nicht passt, bleibt, wie es ist. Zahlen bleiben in den Grenzen, die im
## Skript stehen (@export_range): Die Liste kann von einem fremden Server kommen.
static func write(values: Dictionary, resource: Resource) -> void:
	for property: Dictionary in _properties(resource):
		if values.has(property.name):
			var value: Variant = _from_plain(values[property.name], resource.get(property.name), property)
			if value != null:
				resource.set(property.name, value)


## Alle Modelle, die in diesen Werten vorkommen.
static func models_in(values: Variant) -> PackedStringArray:
	var result: PackedStringArray = []
	if values is String and values.begins_with(MODEL_PREFIX):
		result.append(values)
	elif values is Dictionary or values is Array:
		for entry: Variant in (values.values() if values is Dictionary else values):
			for path: String in models_in(entry):
				if not result.has(path):
					result.append(path)
	return result


static func _properties(resource: Resource) -> Array[Dictionary]:
	return resource.get_property_list().filter(func(property: Dictionary) -> bool:
		return property.usage & PROPERTY_USAGE_STORAGE != 0 and not NOT_VALUES.has(property.name) and not property.name.begins_with("metadata/"))


static func _plain_values(resource: Resource, left_out: Array[StringName] = []) -> Dictionary:
	var values: Dictionary = {}
	for property: Dictionary in _properties(resource):
		if not left_out.has(StringName(property.name)):
			values[property.name] = _to_plain(resource.get(property.name))
	return values


static func _to_plain(value: Variant) -> Variant:
	match typeof(value):
		TYPE_STRING_NAME:
			return String(value)
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [value.x, value.y]
		TYPE_VECTOR3:
			return [value.x, value.y, value.z]
		TYPE_RECT2:
			return [value.position.x, value.position.y, value.size.x, value.size.y]
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			return Array(value).map(_to_plain)
		TYPE_OBJECT:
			if value is PackedScene:
				return (value as PackedScene).resource_path
			if value is Material or not value is Resource:
				return null
			return String(value.id) if "id" in value else _plain_values(value)
	return value


# before: der bisherige Wert, er sagt, welche Art hierhin gehört. null = passt nicht.
static func _from_plain(value: Variant, before: Variant, property: Dictionary) -> Variant:
	match property.type:
		TYPE_BOOL:
			return value if value is bool else null
		TYPE_INT, TYPE_FLOAT:
			if not _is_number(value):
				return null
			return type_convert(_in_range(float(value), property), property.type)
		TYPE_STRING, TYPE_STRING_NAME:
			return type_convert(value, property.type) if value is String else null
		TYPE_VECTOR2:
			return Vector2(value[0], value[1]) if _are_numbers(value, 2) else null
		TYPE_VECTOR2I:
			return Vector2i(int(value[0]), int(value[1])) if _are_numbers(value, 2) else null
		TYPE_VECTOR3:
			return Vector3(value[0], value[1], value[2]) if _are_numbers(value, 3) else null
		TYPE_PACKED_STRING_ARRAY:
			return PackedStringArray(value.filter(func(entry: Variant) -> bool: return entry is String)) if value is Array else null
		TYPE_PACKED_VECTOR2_ARRAY:
			if not value is Array:
				return null
			var points: PackedVector2Array = []
			for point: Variant in value:
				if _are_numbers(point, 2):
					points.append(Vector2(point[0], point[1]))
			return points
		TYPE_ARRAY:
			return _list(value, before) if value is Array else null
		TYPE_OBJECT:
			if value is String:
				return _model(value)
			if value is Dictionary and before is Resource:
				var copy: Resource = (before as Resource).duplicate()
				write(value, copy)
				return copy
	return null


# Eine Liste von Modellen oder von kleinen Beschreibungen (z. B. VillageHouse).
static func _list(entries: Array, before: Array) -> Array:
	var result: Array = before.duplicate()
	result.clear()
	var kind: Script = before.get_typed_script()
	for entry: Variant in entries:
		if entry is Dictionary and kind != null:
			var item: Resource = kind.new()
			write(entry, item)
			result.append(item)
		elif entry is String and before.get_typed_class_name() == &"PackedScene":
			var model: PackedScene = _model(entry)
			if model != null:
				result.append(model)
	return result


# Nur Modelle aus dem Spiel selbst. Gibt es eines hier nicht, fehlt es einfach.
static func _model(path: String) -> PackedScene:
	if not path.begins_with(MODEL_PREFIX) or path.contains("..") or not ResourceLoader.exists(path, "PackedScene"):
		return null
	return load(path) as PackedScene


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


static func _are_numbers(value: Variant, count: int) -> bool:
	return value is Array and value.size() == count and value.all(_is_number)


static func _in_range(number: float, property: Dictionary) -> float:
	if property.hint != PROPERTY_HINT_RANGE or property.hint_string.contains("or_"):  # or_greater, or_less: nur ein Vorschlag
		return number
	var limits: PackedStringArray = property.hint_string.split(",")
	return clampf(number, float(limits[0]), float(limits[1]))
