@tool
extends EditorImportPlugin
## C0 (docs/C0_RESULTS.md, "Where the far-tier files live"): the far tier's vertex animation is generated at import,
## not stored in git. A family's EnemyDef.vat_path names a small committed descriptor, assets/vat/<name>.vat (JSON):
##   {"model": "res://...glb", "clips": ["walk", "attack"], "fps": 30, "model_sha256": "..."}
## and this importer bakes it (VatBaker, CPU skinning) into a VatData in .godot/imported/, which load(vat_path) returns.
## Scenes import first (import order 200 > the scene importer's 100), so the model is ready when the bake loads it.
## model_sha256 ties the descriptor to the model's bytes: Godot reimports a .vat only when the .vat changes, so a
## changed model must change its descriptor (tools/bake_vat.gd rewrites them; test_vat checks they match).

func _get_importer_name() -> String:
	return "rimeblood.vat"

func _get_visible_name() -> String:
	return "Far-tier vertex animation"

func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray(["vat"])

func _get_save_extension() -> String:
	return "res"

func _get_resource_type() -> String:
	return "Resource"

func _get_preset_count() -> int:
	return 1

func _get_preset_name(_i: int) -> String:
	return "Default"

func _get_import_options(_path: String, _preset: int) -> Array[Dictionary]:
	return []

func _get_option_visibility(_path: String, _option: StringName, _options: Dictionary) -> bool:
	return true

func _get_priority() -> float:
	return 1.0

func _get_import_order() -> int:
	return 200

func _can_import_threaded() -> bool:
	return false   # the model is posed inside the scene tree

func _import(source_file: String, save_path: String, _options: Dictionary, _platform_variants: Array[String],
		_gen_files: Array[String]) -> Error:
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(source_file))
	if not (spec is Dictionary) or not spec.has("model") or not spec.has("clips"):
		push_error("vat import: %s is not a descriptor (model, clips)" % source_file)
		return ERR_PARSE_ERROR
	var scene: PackedScene = ResourceLoader.load(spec.model, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
	if scene == null:
		push_error("vat import: %s: cannot load %s" % [source_file, spec.model])
		return ERR_FILE_NOT_FOUND
	var model: Node3D = scene.instantiate()
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(model)
	var anims: Array[StringName] = []
	for c: String in spec.clips:
		anims.append(StringName(c))
	var t0 := Time.get_ticks_msec()
	var data: VatData = VatBaker.bake(model, anims, float(spec.get("fps", 30.0)), spec.model)
	tree.root.remove_child(model)
	model.free()
	if data == null:
		push_error("vat import: %s: %s has no skinned mesh or animations" % [source_file, spec.model])
		return ERR_INVALID_DATA
	print("vat import: %s: %d vertices x %d frames, %d ms" % [source_file, data.vertex_count,
			data.pos_tex.get_height(), Time.get_ticks_msec() - t0])
	return ResourceSaver.save(data, "%s.%s" % [save_path, _get_save_extension()], ResourceSaver.FLAG_COMPRESS)
