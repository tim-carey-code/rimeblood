class_name MixamoClips
extends RefCounted
## The Mixamo clips are never committed (Mixamo's terms bar redistributing its animation files; 2026-12-09, the
## public-release plan). The committed hero and Skarrow carry only their CC0 clips; this adds the rest to a model's
## AnimationPlayer, as assets/art/mixamo.json lists them:
##   - "real": the builder's own clips, from the whole model the pipeline or tools/setup_mixamo.sh wrote to the
##     entry's "local" path (assets/local/, git-ignored);
##   - "stand-in": with no local model, each clip is a CC0 clip of "stand_in_from" retargeted onto the model and
##     stretched to the real clip's length, so every timing that reads a clip's length stays the same.
## Clips are retargeted rest-aware (each bone takes the source bone's rotation change from rest, in skeleton space;
## the pelvis also its move, scaled by hip height), the same rule as the art pipeline's artlib.retarget, so a local
## model whose bones were re-oriented on the way through Blender still drives the committed skeleton.
## Clips go into the model's shared animation library once: later instances already have them.

const SPEC := "res://assets/art/mixamo.json"
const FPS := 30.0
const ROOT_BONE := "pelvis"

static var _spec: Dictionary = {}
static var _status: Dictionary = {}     ## model path -> "real" or "stand-in"
static var _libs: Dictionary = {}       ## model path -> the clips' library, for models imported with no clips at all

static func spec() -> Dictionary:
	if _spec.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SPEC))
		_spec = parsed if parsed is Dictionary else {}
	return _spec

## The Mixamo clip names of a model (empty for a model with none).
static func names(model_path: String) -> Array:
	var s: Dictionary = spec().get(model_path, {})
	return (s.get("clips", {}) as Dictionary).keys()

## "real", "stand-in", or "" (not applied yet, or the model has no Mixamo clips).
static func status(model_path: String) -> String:
	return _status.get(model_path, "")

## True when the builder's own Mixamo clips for this model are on this machine.
static func has_local(model_path: String) -> bool:
	var s: Dictionary = spec().get(model_path, {})
	return not s.is_empty() and ResourceLoader.exists(String(s.local))

## The AnimationPlayer of a model instanced from `model_path`, with its Mixamo clips added. A model whose every clip
## is Mixamo's (Skarrow) is imported with no AnimationPlayer at all: it gets one, sharing one library per model.
static func player(model: Node, model_path: String) -> AnimationPlayer:
	var found := model.find_children("*", "AnimationPlayer", true, false)
	var ap: AnimationPlayer = null
	if not found.is_empty():
		ap = found[0]
	else:
		ap = AnimationPlayer.new()
		ap.name = "AnimationPlayer"
		model.add_child(ap)     # root_node ".." is the model, as for an imported one
	apply(ap, model_path)
	return ap

## Adds the model's Mixamo clips (real, else stand-ins) to `ap`, whose model was instanced from `model_path`.
static func apply(ap: AnimationPlayer, model_path: String) -> void:
	var s: Dictionary = spec().get(model_path, {})
	if ap == null or s.is_empty():
		return
	var clips: Dictionary = s.clips
	var lib: AnimationLibrary = ap.get_animation_library(&"") if ap.has_animation_library(&"") else null
	if lib == null:
		if not _libs.has(model_path):
			_libs[model_path] = AnimationLibrary.new()
		lib = _libs[model_path]
		ap.add_animation_library(&"", lib)
	var todo := clips.keys().filter(func(n: String) -> bool: return not lib.has_animation(n))
	if todo.is_empty():
		if not _status.has(model_path):
			_status[model_path] = "real"
		return
	var root := ap.get_node_or_null(ap.root_node)
	if root == null:
		return
	var found := root.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var dst: Skeleton3D = found[0]
	var prefix := String(root.get_path_to(dst))
	var real := has_local(model_path)
	var src_root: Node = (load(String(s.local if real else s.stand_in_from)) as PackedScene).instantiate()
	var src_ap: AnimationPlayer = src_root.find_children("*", "AnimationPlayer", true, false)[0]
	var src_sk: Skeleton3D = src_root.find_children("*", "Skeleton3D", true, false)[0]
	for n: String in todo:
		var c: Dictionary = clips[n]
		var from: String = n if real else String(c.stand_in)
		if not src_ap.has_animation(from):
			push_warning("MixamoClips: %s has no clip %s" % [src_root.name, from])
			continue
		var stretch := 1.0 if real else float(c.length) / maxf(src_ap.get_animation(from).length, 0.001)
		lib.add_animation(n, retarget(src_ap.get_animation(from), src_sk, dst, prefix, stretch))
	src_root.free()
	_status[model_path] = "real" if real else "stand-in"

## `anim` (on src's bones) as a clip for dst's bones, its tracks at `prefix`:<bone>, its keys' times x `stretch`.
static func retarget(anim: Animation, src: Skeleton3D, dst: Skeleton3D, prefix: String, stretch := 1.0) -> Animation:
	var rot_tr := {}
	var pos_tr := {}
	for t in anim.get_track_count():
		var b := src.find_bone(String(anim.track_get_path(t).get_concatenated_subnames()))
		if b < 0:
			continue
		match anim.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				rot_tr[b] = t
			Animation.TYPE_POSITION_3D:
				pos_tr[b] = t
	var s_order := _parents_first(src)
	var d_order := _parents_first(dst)
	var s_rest_g: Array[Transform3D] = []
	for b in src.get_bone_count():
		s_rest_g.append(src.get_bone_global_rest(b))
	var d_rest_g: Array[Transform3D] = []
	for b in dst.get_bone_count():
		d_rest_g.append(dst.get_bone_global_rest(b))
	var pair := PackedInt32Array()
	for d in dst.get_bone_count():
		pair.append(src.find_bone(dst.get_bone_name(d)))
	var d_root := dst.find_bone(ROOT_BONE)
	var s_root := src.find_bone(ROOT_BONE)
	var scale := 1.0
	if d_root >= 0 and s_root >= 0 and absf(s_rest_g[s_root].origin.y) > 1e-4:
		scale = d_rest_g[d_root].origin.y / s_rest_g[s_root].origin.y
	var out := Animation.new()
	out.length = anim.length * stretch
	var out_rot := {}
	for d in dst.get_bone_count():
		var tr := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(tr, NodePath("%s:%s" % [prefix, dst.get_bone_name(d)]))
		out_rot[d] = tr
		if pair[d] < 0:      # a bone the source lacks (Skarrow's fingers, belly, root) holds its rest
			out.rotation_track_insert_key(tr, 0.0, dst.get_bone_rest(d).basis.get_rotation_quaternion())
	var out_pos := -1
	if d_root >= 0 and s_root >= 0:
		out_pos = out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(out_pos, NodePath("%s:%s" % [prefix, ROOT_BONE]))
	var frames := maxi(1, ceili(anim.length * FPS - 0.001))
	var g_src: Array[Transform3D] = []
	g_src.resize(src.get_bone_count())
	var g_dst: Array[Transform3D] = []
	g_dst.resize(dst.get_bone_count())
	for f in frames + 1:
		var t := minf(f / FPS, anim.length)
		for b in s_order:
			var rest := src.get_bone_rest(b)
			var q: Quaternion = anim.rotation_track_interpolate(rot_tr[b], t) if rot_tr.has(b) else rest.basis.get_rotation_quaternion()
			var p: Vector3 = anim.position_track_interpolate(pos_tr[b], t) if pos_tr.has(b) else rest.origin
			var local := Transform3D(Basis(q), p)
			var par := src.get_bone_parent(b)
			g_src[b] = g_src[par] * local if par >= 0 else local
		for d in d_order:
			var par := dst.get_bone_parent(d)
			var pg: Transform3D = g_dst[par] if par >= 0 else Transform3D.IDENTITY
			var rl := dst.get_bone_rest(d)
			var s := pair[d]
			if s < 0:
				g_dst[d] = pg * rl
				continue
			var delta := g_src[s].basis.get_rotation_quaternion() * s_rest_g[s].basis.get_rotation_quaternion().inverse()
			var rot := (delta * d_rest_g[d].basis.get_rotation_quaternion()).normalized()
			var pos: Vector3 = (d_rest_g[d].origin + (g_src[s].origin - s_rest_g[s].origin) * scale) if d == d_root else pg * rl.origin
			g_dst[d] = Transform3D(Basis(rot), pos)
			var local := pg.affine_inverse() * g_dst[d]
			out.rotation_track_insert_key(out_rot[d], t * stretch, local.basis.get_rotation_quaternion())
			if d == d_root and out_pos >= 0:
				out.position_track_insert_key(out_pos, t * stretch, local.origin)
	return out

static func _parents_first(sk: Skeleton3D) -> Array[int]:
	var depth := {}
	var order: Array[int] = []
	for b in sk.get_bone_count():
		var n := 0
		var p := sk.get_bone_parent(b)
		while p >= 0:
			n += 1
			p = sk.get_bone_parent(p)
		depth[b] = n
		order.append(b)
	order.sort_custom(func(a: int, b: int) -> bool: return depth[a] < depth[b] or (depth[a] == depth[b] and a < b))
	return order
