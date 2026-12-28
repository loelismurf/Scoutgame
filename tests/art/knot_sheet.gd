# Bildbogen der Knoten: speichert für jeden Knoten ein Bild mit allen Schritten nebeneinander (zum Prüfen der
# Anleitungen von Auge).
#
#   & "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . -s tests/art/knot_sheet.gd -- --out=C:/Temp/knoten
#
# Nur einzelne Knoten: --only=palstek,kreisbund
extends SceneTree

const CELL: Vector2i = Vector2i(560, 374)
const COLUMNS: int = 3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir: String = "user://knoten"
	var only := PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(out_dir)
	for file: String in DirAccess.get_files_at("res://data/knots/"):
		if file.ends_with(".tres") and (only.is_empty() or file.get_basename() in only):
			await _draw_sheet(load("res://data/knots/" + file) as KnotData, out_dir)
	quit()


func _draw_sheet(knot: KnotData, out_dir: String) -> void:
	# Erstes Bild: alle Punkte, dazu der Tipp. Danach ein Bild pro Schritt.
	var frames: int = knot.order.size() + 1
	var viewport := SubViewport.new()
	viewport.size = Vector2i(CELL.x * COLUMNS, CELL.y * ceili(float(frames) / COLUMNS))
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for done: int in frames:
		var board := KnotBoard.new()
		board.position = Vector2(CELL.x * (done % COLUMNS), CELL.y * floori(float(done) / COLUMNS))
		board.size = Vector2(CELL)
		viewport.add_child(board)
		board.start(knot)
		for step: int in done:
			board.choose_point(knot.order[step])
		board.skip_animation()
		board.show_hint = done == 0
	for frame: int in 4:
		await process_frame
	viewport.get_texture().get_image().save_png(out_dir.path_join(knot.id + ".png"))
	viewport.queue_free()
