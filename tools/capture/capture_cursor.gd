extends Node
## The game cursor's contact sheet (M+KB pass, owner 2026-12-03): each look (pointer, use, attack, item in hand) in each
## colour, at 1080p size and 2x, on snow and on a dark panel. Writes one PNG outside the repo; no window needed:
##   godot --headless --audio-driver Dummy --path . res://tools/capture/capture_cursor.tscn -- out=<absolute dir>

func _ready() -> void:
	var out_dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_dir = a.trim_prefix("out=")
	if out_dir == "" or out_dir.begins_with("res://") or out_dir.begins_with("/tmp"):
		push_error("capture_cursor: give out=<absolute dir outside the repo and /tmp>")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var shapes := [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND, Input.CURSOR_CROSS, Input.CURSOR_DRAG]
	var cell := 160
	var sheet := Image.create(cell * shapes.size() * 2, cell * GameCursor.ORDER.size(), false, Image.FORMAT_RGBA8)
	for row in GameCursor.ORDER.size():
		var col: Color = GameCursor.COLORS[GameCursor.ORDER[row]]
		for i in shapes.size():
			for half in 2:                  # left: snow, right: a dark panel
				var bg := Color("#c9d6de") if half == 0 else UiSkin.PANEL
				var x0 := (i * 2 + half) * cell
				sheet.fill_rect(Rect2i(x0, row * cell, cell, cell), bg)
				var small := GameCursor.image(shapes[i], 32, col)
				var big := GameCursor.image(shapes[i], 64, col)
				sheet.blend_rect(small, Rect2i(0, 0, 32, 32), Vector2i(x0 + 16, row * cell + 16))
				sheet.blend_rect(big, Rect2i(0, 0, 64, 64), Vector2i(x0 + 70, row * cell + 70))
	var path := out_dir.path_join("cursor_sheet.png")
	sheet.save_png(path)
	print("capture_cursor: ", path)
	get_tree().quit(0)
