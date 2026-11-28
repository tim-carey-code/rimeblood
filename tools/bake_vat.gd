extends SceneTree
## (Untyped on purpose: in a -s script, classes that use the Tuning autoload must be loaded at run time.)
## Bakes the far-tier vertex animation (walk and attack clips) for every enemy type in data/enemies/ into
## its EnemyDef.vat_path. Re-run after changing a model or its animations:
##   godot --headless --audio-driver Dummy --path . -s res://tools/bake_vat.gd

const DEFS_DIR := "res://data/enemies/"

func _initialize() -> void:
	_bake_all.call_deferred()

func _bake_all() -> void:
	var failed := 0
	for f in DirAccess.get_files_at(DEFS_DIR):
		if not f.ends_with(".tres"):
			continue
		var def: Resource = load(DEFS_DIR + f)
		if def.vat_path == "":
			continue
		var model: Node3D = def.model_scene.instantiate()
		root.add_child(model)
		var t0 := Time.get_ticks_msec()
		var anims: Array[StringName] = [def.walk_anim, def.attack_anim]
		var fps: float = root.get_node("Tuning").get("vat_fps")   # autoload names do not resolve in -s scripts
		var data: Resource = load("res://systems/crowd/vat_baker.gd").bake(model, anims, fps, def.model_scene.resource_path)
		model.queue_free()
		if data == null:
			push_error("bake_vat: %s has no skinned mesh or animations" % def.id)
			failed += 1
			continue
		DirAccess.make_dir_recursive_absolute(def.vat_path.get_base_dir())
		var err := ResourceSaver.save(data, def.vat_path, ResourceSaver.FLAG_COMPRESS)
		print("bake_vat: %s -> %s: %d vertices x %d frames, clips %s, %d ms (%s)" % [def.id, def.vat_path,
				data.vertex_count, data.pos_tex.get_height(), data.clips, Time.get_ticks_msec() - t0, error_string(err)])
		if err != OK:
			failed += 1
	quit(1 if failed else 0)
