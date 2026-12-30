# Bilder kleiner oder gar nicht laden (SmallTextureLoader, LaunchMode): halbe Grösse mit allen Stufen, auf dem Server nur Platzhalter.
extends GutTest

const BIG: String = "res://assets/textures/models/player_clothes.png"
const ICON: String = "res://assets/icons/looks/tshirt.png"


func _imported(path: String) -> String:
	var file := ConfigFile.new()
	file.load(path + ".import")
	for key: String in ["path", "path.s3tc", "path.bptc", "path.astc", "path.etc2"]:
		var found: String = file.get_value("remap", key, "")
		if not found.is_empty() and FileAccess.file_exists(found):
			return found
	return ""


func test_big_pictures_lose_their_largest_level() -> void:
	var path: String = _imported(BIG)
	var full := load(BIG) as Texture2D
	var before: Image = full.get_image()
	for shrink: int in [1, 2]:
		var small := SmallTextureLoader.new(shrink)._load(path, BIG, false, 0) as Texture2D
		assert_not_null(small)
		assert_eq(Vector2i(small.get_size()), Vector2i(full.get_width() >> shrink, full.get_height() >> shrink))
		var after: Image = small.get_image()
		assert_eq(after.get_format(), before.get_format())
		assert_eq(after.get_mipmap_count(), before.get_mipmap_count() - shrink)
		assert_eq(after.get_data(), before.get_data().slice(before.get_mipmap_offset(shrink)), "dieselben Bilddaten, nur ohne die grössten Stufen")


func test_icons_stay_as_they_are() -> void:
	assert_eq(SmallTextureLoader.new(1)._load(_imported(ICON), ICON, false, 0), ERR_FILE_UNRECOGNIZED, "Godot lädt sie selbst")


func test_server_gets_empty_pictures_of_the_right_size() -> void:
	var blank := SmallTextureLoader.new(0, true)._load(_imported(BIG), BIG, false, 0) as PlaceholderTexture2D
	assert_eq(blank.get_size(), (load(BIG) as Texture2D).get_size())


func test_foreign_files_are_left_alone() -> void:
	assert_eq(SmallTextureLoader.new(1)._load("res://project.godot", "", false, 0), ERR_FILE_UNRECOGNIZED)
