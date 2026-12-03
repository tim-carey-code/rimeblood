@tool
extends EditorPlugin
## C0: registers the .vat importer (vat_importer.gd). Enabled in project.godot, so the editor and every headless
## `--import` (tools/run_tests.sh, tools/play.sh) bake the far tier from the committed descriptors.

var _importer: EditorImportPlugin

func _enter_tree() -> void:
	_importer = preload("res://addons/vat_import/vat_importer.gd").new()
	add_import_plugin(_importer)

func _exit_tree() -> void:
	remove_import_plugin(_importer)
	_importer = null
