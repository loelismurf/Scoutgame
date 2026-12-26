# Das Fotoalbum auf diesem Computer: Bilder und ihre Beschriftung in user://photos/. Nichts davon geht an den Server
# oder an andere Leute (E-105). Bilder verschwinden nur, wenn man sie selbst löscht.
class_name PhotoAlbum
extends RefCounted

const FOLDER: String = "user://photos/"
const INDEX: String = "album.json"
const QUALITY: float = 0.92

## Ordner des Albums (Tests nehmen einen eigenen).
static var folder: String = FOLDER


## Alle Bilder, das neueste zuerst: [{file, place, day, time, animals}].
static func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(folder + INDEX):
		return result
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + INDEX))
	if parsed is Array:
		for entry: Variant in parsed:
			if entry is Dictionary and entry.get("file") is String and FileAccess.file_exists(folder + entry["file"]):
				result.append(entry)
	return result


static func is_full() -> bool:
	return entries().size() >= GameData.photo.album_size


## Legt ein Bild ab. Rückgabe: Dateiname, leer = hat nicht geklappt.
static func add(image: Image, caption: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var file: String = stamp + ".jpg"
	var number: int = 2
	while FileAccess.file_exists(folder + file):
		file = "%s_%d.jpg" % [stamp, number]
		number += 1
	if is_full() or image.save_jpg(folder + file, QUALITY) != OK:
		return ""
	var entry: Dictionary = caption.duplicate()
	entry["file"] = file
	var all: Array[Dictionary] = entries()
	all.push_front(entry)
	return file if _write(all) else ""


static func remove(file: String) -> void:
	var all: Array[Dictionary] = entries()
	for entry: Dictionary in all:
		if entry["file"] == file:  # nur Bilder aus dem Album, nie eine andere Datei
			DirAccess.remove_absolute(folder + file)
			all.erase(entry)
			_write(all)
			return


static func load_image(file: String) -> Image:
	return Image.load_from_file(folder + file)


static func _write(all: Array[Dictionary]) -> bool:
	var target: FileAccess = FileAccess.open(folder + INDEX, FileAccess.WRITE)
	if target == null:
		return false
	target.store_string(JSON.stringify(all, "\t"))
	return true
