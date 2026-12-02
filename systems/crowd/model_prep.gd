@tool
class_name ModelPrep
extends RefCounted
## Prepares character models for crowds: merges the skinned parts of an imported model into one
## MeshInstance3D (one skin instance, one surface per material), cached per model. The KayKit minion ships
## as 9 skinned parts; merged it is 1 mesh instance, which cuts culling, skin and draw-call cost.

static var _merged := {}   # model resource path -> {"mesh": ArrayMesh, "skin": Skin} (or {} if unmergeable)

## Skinned MeshInstance3Ds under a model's first Skeleton3D.
static func skinned_parts(model: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n in model.find_children("*", "MeshInstance3D"):
		var mi := n as MeshInstance3D
		if mi.skin and mi.mesh:
			out.append(mi)
	return out

## Merge every skinned part of `model` into one MeshInstance3D under its skeleton. Returns the new
## instance (or null if the model cannot be merged, in which case it is left as it was).
## one_surface (perf part 2): a body drawn with one material_override (the night look, tints, corpses) draws every
## surface with that one material, so its surfaces are concatenated into one: one draw per pass instead of one per
## source material (2 for most families), the same pixels. Cached apart from the per-material merge.
static func merge_skinned(model: Node, key: String, one_surface := false) -> MeshInstance3D:
	var parts := skinned_parts(model)
	if parts.size() < 2:
		return null
	var ck := key + ":one" if one_surface else key
	if not _merged.has(ck):
		_merged[ck] = _build(parts, one_surface)
	var data: Dictionary = _merged[ck]
	if data.is_empty():
		return null
	var skel := parts[0].get_parent()
	var mi := MeshInstance3D.new()
	mi.name = "Merged"
	mi.mesh = data.mesh
	mi.skin = data.skin
	for p in parts:
		p.get_parent().remove_child(p)
		p.free()
	skel.add_child(mi)
	mi.skeleton = mi.get_path_to(skel)
	return mi

static func _build(parts: Array[MeshInstance3D], one_surface := false) -> Dictionary:
	var skin := parts[0].skin
	var skel := parts[0].get_parent()
	var by_mat := {}   # material -> Array of [mesh, surface]
	var fmt_flags := -1
	for p in parts:
		if p.skin != skin or p.get_parent() != skel or p.transform != Transform3D.IDENTITY:
			return {}
		for s in p.mesh.get_surface_count():
			var f: int = p.mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			if fmt_flags == -1:
				fmt_flags = f
			elif f != fmt_flags:
				return {}
			var mat := p.get_active_material(s)
			if one_surface and not by_mat.is_empty():
				mat = by_mat.keys()[0]
			if not by_mat.has(mat):
				by_mat[mat] = []
			by_mat[mat].append([p.mesh, s])
	var out := ArrayMesh.new()
	for mat: Material in by_mat:
		var arrays := concat_surfaces(by_mat[mat])
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt_flags)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return {"mesh": out, "skin": skin}

## Concatenate surfaces ([mesh, index] pairs) into one arrays list, keeping only the channels every surface has.
static func concat_surfaces(list: Array) -> Array:
	var channels := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV,
			Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]
	var srcs: Array = []
	for pair: Array in list:
		srcs.append((pair[0] as Mesh).surface_get_arrays(pair[1]))
	var keep: Array = []
	for c: int in channels:
		var all := true
		for a: Array in srcs:
			if a[c] == null:
				all = false
		if all:
			keep.append(c)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var index := PackedInt32Array()
	var base := 0
	for a: Array in srcs:
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for c: int in keep:
			out[c] = a[c] if out[c] == null else out[c] + a[c]
		if a[Mesh.ARRAY_INDEX] != null:
			for i: int in a[Mesh.ARRAY_INDEX]:
				index.append(i + base)
		else:
			for i in verts.size():
				index.append(i + base)
		base += verts.size()
	out[Mesh.ARRAY_INDEX] = index
	return out
