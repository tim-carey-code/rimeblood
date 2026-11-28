extends SceneTree
## Loads every GDScript in the project and prints any that fail to compile (a quick parse check).
##   godot --headless --audio-driver Dummy --path . -s res://tools/check_scripts.gd
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var bad := 0
	var n := 0
	for path in _scripts("res://"):
		n += 1
		var s: Script = load(path)
		if s == null or not s.can_instantiate() and not path.ends_with("check_scripts.gd"):
			print("BROKEN ", path)
			bad += 1
	print("check_scripts: %d scripts, %d broken" % [n, bad])
	quit(1 if bad else 0)

func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with("."):
			continue
		out.append_array(_scripts(dir.path_join(d)))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	return out
