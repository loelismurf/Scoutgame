# Listen aus Text, Punkten oder Farben (PackedStringArray, PackedVector2Array …) dürfen in @export-Feldern nicht mit «= []» vorbelegt sein:
# Beim Bauen des reinen Servers (Export mit weggelassener Grafik) speichert Godot 4.8 solche Felder nicht mit. Der Server hätte dann zum
# Beispiel keine Strassen an den Toren des Tannentals und Dörfer ohne Namen. Ohne Vorbelegung ist die Liste genauso leer und bleibt erhalten.
extends GutTest


func test_packed_lists_have_no_default() -> void:
	var pattern := RegEx.create_from_string("(?m)^@export[^\\n]*:\\s*Packed\\w+Array\\s*=\\s*\\[\\s*\\]")
	var wrong: Array[String] = []
	_search("res://scripts", pattern, wrong)
	assert_eq(wrong, [] as Array[String], "«= []» weglassen, die Liste ist auch so leer")


func _search(folder: String, pattern: RegEx, wrong: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
				wrong.append("%s: %s" % [file, found.get_string()])
	for sub: String in DirAccess.get_directories_at(folder):
		_search(folder.path_join(sub), pattern, wrong)
