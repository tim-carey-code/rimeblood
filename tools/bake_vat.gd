extends SceneTree
## (Untyped on purpose: in a -s script, classes that use the Tuning autoload must be loaded at run time.)
## C0: the far tier's vertex animation is generated at import, not stored in git (docs/C0_RESULTS.md). This writes the
## small descriptors the importer (addons/vat_import/) bakes: one assets/vat/<name>.vat per EnemyDef.vat_path, listing
## the model, every walk and attack clip of the families that share it, the bake rate (Tuning.vat_fps) and the model's
## sha256 (so a changed model changes its descriptor, and Godot reimports it). Re-run after changing a model, its clips
## or a family's vat_path, then import:
##   godot --headless --audio-driver Dummy --path . -s res://tools/bake_vat.gd
##   godot --headless --audio-driver Dummy --path . --import
## With `-- check` it writes nothing and exits 1 if a descriptor is missing or stale (test_vat runs the same check).

const DEFS_DIR := "res://data/enemies/"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var check := "check" in OS.get_cmdline_user_args()
	var fps: float = root.get_node("Tuning").get("vat_fps")   # autoload names do not resolve in -s scripts
	var want: Dictionary = load("res://tools/vat_descriptors.gd").wanted(DEFS_DIR, fps)
	var bad := 0
	for path: String in want:
		var text: String = JSON.stringify(want[path], " ", false) + "\n"
		var have := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
		if have == text:
			print("bake_vat: %s is current (%s)" % [path, ", ".join(want[path].clips)])
			continue
		if check:
			print("bake_vat: %s is %s" % [path, "stale" if have != "" else "missing"])
			bad += 1
			continue
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("bake_vat: wrote %s (%s); now run --import" % [path, ", ".join(want[path].clips)])
	quit(1 if bad else 0)
