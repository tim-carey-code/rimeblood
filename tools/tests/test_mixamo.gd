extends "res://tools/tests/test_base.gd"
## The Mixamo clips are never committed (2026-12-09, the public-release plan; assets/art/mixamo.json): the committed
## hero and Skarrow hold none of them, and MixamoClips gives each model every clip the game plays: the builder's own
## (tools/setup_mixamo.sh) when they are on this machine, else CC0 stand-ins stretched to the real clips' lengths, so
## no timing changes. The retarget is checked against itself (a clip onto its own skeleton is unchanged). Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_mixamo.tscn

const HERO := "res://assets/art/hero/leechwright.glb"
const SKARROW := "res://assets/art/skarrow/skarrow.glb"

func run() -> void:
	check(MixamoClips.names(HERO).size() == 8 and MixamoClips.names(SKARROW).size() == 11,
		"assets/art/mixamo.json lists the hero's 8 Mixamo clips and Skarrow's 11")
	_committed()
	await _identity()
	await _model(HERO)
	await _model(SKARROW)

## [root, AnimationPlayer (through MixamoClips.player: Skarrow is imported with none), Skeleton3D].
func _parts(path: String) -> Array:
	var root: Node = (load(path) as PackedScene).instantiate()
	add_child(root)
	var ap := MixamoClips.player(root, path)
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	return [root, ap, sk]

## The committed files hold no Mixamo clip (raw: read the .glb's own JSON, not through Godot's shared import).
func _committed() -> void:
	for path: String in [HERO, SKARROW]:
		var f := FileAccess.open(path, FileAccess.READ)
		f.seek(12)
		var n := f.get_32()
		f.seek(20)
		var gl: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
		var have := (gl.get("animations", []) as Array).map(func(a: Dictionary) -> String: return String(a.get("name", "")))
		var leaked := MixamoClips.names(path).filter(func(c: String) -> bool: return have.has(c))
		check(leaked.is_empty(), "%s commits none of its Mixamo clips (found %s)" % [path.get_file(), str(leaked)])

## A clip retargeted onto its own skeleton poses every bone as the original does.
func _identity() -> void:
	var p := _parts(HERO)
	var ap: AnimationPlayer = p[1]
	var sk: Skeleton3D = p[2]
	var prefix := String((p[0] as Node).get_path_to(sk))
	var src := ap.get_animation(&"cast")
	var copy := MixamoClips.retarget(src, sk, sk, prefix)
	var worst := 0.0
	for t: float in [0.0, src.length * 0.37, src.length * 0.81]:
		var a := _pose_at(ap, sk, src, t)
		var b := _pose_at(ap, sk, copy, t)
		for i in a.size():
			worst = maxf(worst, (a[i] as Quaternion).angle_to(b[i]))
	check(worst < 0.01 and near(copy.length, src.length), "a clip retargeted onto its own skeleton is unchanged (worst bone %.4f rad)" % worst)
	(p[0] as Node).queue_free()
	await get_tree().process_frame

## Each bone's global rotation at `t` of `anim`, played through a temporary library.
func _pose_at(ap: AnimationPlayer, sk: Skeleton3D, anim: Animation, t: float) -> Array:
	var lib: AnimationLibrary = ap.get_animation_library(&"")
	var key := &"_probe"
	if lib.has_animation(key):
		lib.remove_animation(key)
	lib.add_animation(key, anim)
	ap.play(key)
	ap.seek(t, true)
	var out := []
	for i in sk.get_bone_count():
		out.append(sk.get_bone_global_pose(i).basis.get_rotation_quaternion())
	ap.stop()
	lib.remove_animation(key)
	return out

func near(a: float, b: float, eps := 0.02) -> bool:
	return absf(a - b) < eps

## A model gets every Mixamo clip, real or stand-in, each the real clip's length and moving the skeleton.
func _model(path: String) -> void:
	var p := _parts(path)
	var ap: AnimationPlayer = p[1]
	var sk: Skeleton3D = p[2]
	var spec: Dictionary = MixamoClips.spec()[path]
	var local := MixamoClips.has_local(path)
	var want := "real" if local else "stand-in"
	check(MixamoClips.status(path) == want, "%s: the Mixamo clips are %s (%s)" % [path.get_file(), want, MixamoClips.status(path)])
	if not local:
		print("SKIP %s: the builder's own Mixamo clips are not on this machine (tools/setup_mixamo.sh); stand-ins checked" % path.get_file())
	var bad := []
	var still := []
	for n: String in MixamoClips.names(path):
		if not ap.has_animation(n) or not near(ap.get_animation(n).length, float(spec.clips[n].length)):
			bad.append(n)
			continue
		var a := ap.get_animation(n)
		var p0 := _pose_at(ap, sk, a, 0.0)
		var most := 0.0
		for share: float in [0.25, 0.5, 0.75]:
			var p1 := _pose_at(ap, sk, a, a.length * share)
			for i in p0.size():
				most = maxf(most, (p0[i] as Quaternion).angle_to(p1[i]))
		if most < 0.01:
			still.append(n)
	check(bad.is_empty(), "%s: every Mixamo clip is there at its real length (wrong or missing: %s)" % [path.get_file(), str(bad)])
	check(still.is_empty(), "%s: every Mixamo clip moves the skeleton (still: %s)" % [path.get_file(), str(still)])
	var again := _parts(path)
	var all := MixamoClips.names(path).all(func(n: String) -> bool: return (again[1] as AnimationPlayer).has_animation(n))
	check(all and MixamoClips.status(path) == want, "%s: a second model of the same file has every clip too" % path.get_file())
	(again[0] as Node).queue_free()
	(p[0] as Node).queue_free()
	await get_tree().process_frame
