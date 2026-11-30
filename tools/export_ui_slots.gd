extends SceneTree
## Writes every UI texture slot's code-drawn placeholder (scripts/ui/ui_skin.gd, SLOTS) as a PNG template, at the slot's
## size, for the art pass: paint over a template and save it as assets/ui/<slot>.png to replace the placeholder.
## Writes outside the repo only:
##   godot --headless --audio-driver Dummy --path . -s res://tools/export_ui_slots.gd -- out=$HOME/.local/share/openclaw/rimeblood/ui-overhaul/slot-templates

func _init() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	if out == "" or out.begins_with("res://") or out.begins_with("/tmp"):
		push_error("export_ui_slots: give out=<absolute dir outside the repo and /tmp>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var skin: GDScript = load("res://scripts/ui/ui_skin.gd")
	for slot: String in skin.SLOTS:
		var img: Image = skin.placeholder(slot)
		var path := out.path_join(slot + ".png")
		img.save_png(path)
		print("export_ui_slots: %s %s margin %d" % [path, img.get_size(), int(skin.SLOTS[slot].margin)])
	quit(0)
