@tool
class_name VatData
extends Resource
## Baked vertex animation for one character (written by tools/bake_vat.gd, read by the Crowd's far tier).
## pos_tex / nrm_tex: one column per mesh vertex, one row per baked frame; all clips stacked vertically.

@export var mesh: ArrayMesh            ## static mesh; its vertex order matches the texture columns
@export var pos_tex: Texture2D
@export var nrm_tex: Texture2D
@export var albedo: Texture2D
@export var fps := 30.0
@export var clips := {}                ## clip name -> Vector2i(first row, frame count)
@export var vertex_count := 0
@export var source := ""               ## model the bake came from

func clip(anim: StringName) -> Vector2i:
	return clips.get(String(anim), Vector2i(0, 1))
