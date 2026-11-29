class_name Corpses
extends Node3D
## Static corpses (plan §7): after its death clip a monster becomes one instance of a static, non-skinned
## mesh (its death pose, baked once per family), drawn by one MultiMesh per family and variant. Cap 40,
## the oldest goes first. Raise Thrall uses corpses up.

var cap := 40
var records: Array[Dictionary] = []   ## {key, def, variant, level, pos, yaw, scale, t}
var _batches := {}                    ## key -> MultiMeshInstance3D
var _baked := {}                      ## def id -> {"mesh": ArrayMesh, "rel": Transform3D} ({} = cannot bake)
var _dirty := false
var _time := 0.0
var crowd: Node                       ## for the family materials

func _ready() -> void:
	process_priority = 20

func count() -> int:
	return records.size()

## Adds a corpse for a body that just finished dying. Returns false if the family cannot be baked.
func add(def: EnemyDef, variant: String, level: int, pos: Vector3, yaw: float, scale_mult: float, source: MeshInstance3D = null) -> bool:
	var bake := _bake(def, source)
	if bake.is_empty():
		return false
	while records.size() >= cap and cap > 0:
		records.pop_front()
	var key := "%s:%s" % [def.id, variant]
	_next_id += 1
	records.append({"key": key, "def": def, "variant": variant, "level": level, "pos": pos, "yaw": yaw,
			"scale": scale_mult, "t": _time, "id": _next_id})
	_dirty = true
	return true

var _next_id := 0

## M4c: the index of the corpse with this id (each corpse gets one when it is added), or -1 once it is gone.
func index_of(id: int) -> int:
	for i in records.size():
		if int(records[i].get("id", -1)) == id:
			return i
	return -1

## Index of the nearest corpse within `radius` of `p` (flat distance), or -1.
func nearest(p: Vector3, radius: float) -> int:
	var best := -1
	var best_d := radius * radius
	for i in records.size():
		var q: Vector3 = records[i].pos
		var d := Vector2(q.x - p.x, q.z - p.z).length_squared()
		if d <= best_d:
			best_d = d
			best = i
	return best

## Removes and returns a corpse (used up by Raise Thrall).
func take(index: int) -> Dictionary:
	if index < 0 or index >= records.size():
		return {}
	var r: Dictionary = records[index]
	records.remove_at(index)
	_dirty = true
	return r

func clear() -> void:
	records.clear()
	_dirty = true

func drawn_instances() -> int:
	var n := 0
	for k: String in _batches:
		n += (_batches[k] as MultiMeshInstance3D).multimesh.instance_count
	return n

func _process(delta: float) -> void:
	_time += delta
	if _dirty:
		_dirty = false
		_rebuild()

## The death pose of a family, baked once into a static mesh. Uses the dying body's own mesh when given
## (already posed at the end of its death clip), otherwise poses a throwaway copy of the model.
func _bake(def: EnemyDef, source: MeshInstance3D) -> Dictionary:
	if _baked.has(def.id):
		return _baked[def.id]
	var out := {}
	var tmp: Node3D = null
	var mi := source
	var root: Node3D = null
	if mi == null or not mi.is_inside_tree():
		tmp = def.model_scene.instantiate()
		add_child(tmp)
		mi = ModelPrep.merge_skinned(tmp, def.model_scene.resource_path)
		if mi == null:
			var parts := ModelPrep.skinned_parts(tmp)
			mi = parts[0] if parts.size() > 0 else null
		var ap: AnimationPlayer = tmp.find_children("*", "AnimationPlayer")[0]
		if def.death_anim != &"" and ap.has_animation(def.death_anim):
			ap.play(def.death_anim)
			ap.seek(ap.get_animation(def.death_anim).length, true)
		root = tmp
	else:
		root = mi.get_parent() as Node3D
		while root and root.name != "Model":
			root = root.get_parent() as Node3D
	if mi:
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		var baked: ArrayMesh = null
		if skel and mi.skin:
			skel.force_update_all_bone_transforms()
			baked = bake_pose(mi.mesh, mi.skin, skel)
		if baked and baked.get_surface_count() > 0 and root:
			# The mesh in the model's own space (the model root's scale and turn removed).
			out = {"mesh": baked, "rel": root.global_transform.affine_inverse() * mi.global_transform}
	if tmp:
		tmp.queue_free()
	_baked[def.id] = out
	return out

## The skinned mesh in the skeleton's current pose as a static mesh, skinned on the CPU (Godot's own
## MeshInstance3D.bake_mesh_from_current_skeleton_pose needs a real renderer, so it fails headless).
static func bake_pose(mesh: Mesh, skin: Skin, skel: Skeleton3D) -> ArrayMesh:
	var mats: Array[Transform3D] = []
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0:
			bone = skel.find_bone(skin.get_bind_name(i))
		mats.append(skel.get_bone_global_pose(bone) * skin.get_bind_pose(i) if bone >= 0 else Transform3D.IDENTITY)
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES] if a[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS] if a[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var per := bones.size() / maxi(1, verts.size())
		var nv := PackedVector3Array()
		nv.resize(verts.size())
		var nn := PackedVector3Array()
		nn.resize(norms.size())
		for v in verts.size():
			var p := Vector3.ZERO
			var n := Vector3.ZERO
			var total := 0.0
			for k in per:
				var w := weights[v * per + k]
				if w <= 0.0:
					continue
				var m := mats[bones[v * per + k]]
				p += (m * verts[v]) * w
				if norms.size() > 0:
					n += (m.basis * norms[v]) * w
				total += w
			nv[v] = p / total if total > 0.0 else verts[v]
			if norms.size() > 0:
				nn[v] = n.normalized() if total > 0.0 else norms[v]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = nv
		if norms.size() > 0:
			arrays[Mesh.ARRAY_NORMAL] = nn
		arrays[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
		arrays[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	return out

func _rebuild() -> void:
	var by_key := {}
	for r in records:
		if not by_key.has(r.key):
			by_key[r.key] = []
		by_key[r.key].append(r)
	for k: String in _batches:
		if not by_key.has(k):
			(_batches[k] as MultiMeshInstance3D).multimesh.instance_count = 0
	for k: String in by_key:
		var list: Array = by_key[k]
		var first: Dictionary = list[0]
		var def: EnemyDef = first.def
		var bake: Dictionary = _baked[def.id]
		var mmi: MultiMeshInstance3D = _batches.get(k)
		if mmi == null:
			mmi = MultiMeshInstance3D.new()
			mmi.name = "Corpses_" + k.replace(":", "_")
			mmi.top_level = true
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = bake.mesh
			mmi.multimesh = mm
			if crowd and crowd.has_method("materials_for"):
				var mats: Array = crowd.materials_for(def, str(first.variant), true)
				if mats.size() > 0:
					mmi.material_override = mats[0]
			add_child(mmi)
			_batches[k] = mmi
		var mmesh := mmi.multimesh
		# Exactly as many instances as corpses: unwritten instances hold garbage transforms, which blow up
		# the batch's bounding box (and it then fails to draw).
		mmesh.visible_instance_count = -1
		mmesh.instance_count = list.size()
		var rel: Transform3D = bake.rel
		var i := 0
		var lo := Vector3(INF, INF, INF)
		var hi := Vector3(-INF, -INF, -INF)
		for r: Dictionary in list:
			var s: float = def.model_scale * float(r.scale)
			var xf := Transform3D(Basis(Vector3.UP, float(r.yaw)).scaled(Vector3.ONE * s), r.pos) * rel
			mmesh.set_instance_transform(i, xf)
			lo = lo.min(r.pos)
			hi = hi.max(r.pos)
			i += 1
		mmi.custom_aabb = AABB(lo - Vector3(2.5, 0.5, 2.5), hi - lo + Vector3(5.0, 2.5, 5.0))
