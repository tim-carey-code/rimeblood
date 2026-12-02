extends RefCounted
## C0: what each far-tier descriptor (assets/vat/*.vat) must say, from the EnemyDefs that point at it: the model, the
## union of their walk and attack clips (families sharing a model share one bake), the bake rate and the model's
## sha256. Used by tools/bake_vat.gd (writes them) and test_vat (checks them). Untyped loads: -s scripts cannot name
## classes that use autoloads at compile time.

static func wanted(defs_dir: String, fps: float) -> Dictionary:
	var out := {}
	var files := Array(DirAccess.get_files_at(defs_dir))
	files.sort()
	for f: String in files:
		if not f.ends_with(".tres"):
			continue
		var def: Resource = load(defs_dir + f)
		var path: String = def.vat_path
		if path == "" or not path.ends_with(".vat"):
			continue
		var model: String = def.model_scene.resource_path
		if not out.has(path):
			out[path] = {"model": model, "clips": [], "fps": fps, "model_sha256": FileAccess.get_sha256(model)}
		elif out[path].model != model:
			push_error("vat: %s is shared by two models (%s, %s)" % [path, out[path].model, model])
		for c: StringName in [def.walk_anim, def.attack_anim]:
			if c != &"" and not out[path].clips.has(String(c)):
				out[path].clips.append(String(c))
	for p: String in out:
		out[p].clips.sort()
	return out
