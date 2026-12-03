class_name ThrallEat
extends RefCounted
## Gorge's crouch-eat clip for the Thralls (GAME_PLAN.md §5: "Crouch-eat clip"). The KayKit skeleton rig has no eating
## clip, so this one is made from its own PickUp clip: the body held at PickUp's lowest crouch, with the head and chest
## dipping into the corpse and the two arms tearing at it in turn, looped. Built once per model, in memory (no baked
## file: it is a few dozen tracks), and added to each feeding Thrall's AnimationPlayer as its own library ("gorge/eat"),
## so the model's shared clips are never changed (Enemy.setup: a changed shared clip clears every player's caches).

const SOURCE := &"PickUp"
const LENGTH := 0.9          ## s: one tear-and-chew
const KEYS := 12             ## keys over one loop

## Bone -> [axis, amplitude (rad), phase (rad)]: a sine offset on top of the crouch pose.
const MOTION := {
	"head": [Vector3.RIGHT, 0.28, 0.0],
	"chest": [Vector3.RIGHT, 0.10, 0.5],
	"spine": [Vector3.RIGHT, 0.05, 0.8],
	"upperarm.l": [Vector3.RIGHT, 0.45, 0.0],
	"lowerarm.l": [Vector3.RIGHT, 0.50, 0.6],
	"upperarm.r": [Vector3.RIGHT, 0.45, PI],
	"lowerarm.r": [Vector3.RIGHT, 0.50, PI + 0.6],
}

static var _libraries := {}    ## model path -> AnimationLibrary

static func library(src: AnimationPlayer, key: String) -> AnimationLibrary:
	if _libraries.has(key):
		return _libraries[key]
	var lib := AnimationLibrary.new()
	var clip := build(src.get_animation(SOURCE)) if src.has_animation(SOURCE) else null
	if clip:
		lib.add_animation(&"eat", clip)
	_libraries[key] = lib
	return lib

## The time in `a` where the hips sit lowest (the crouch).
static func crouch_time(a: Animation) -> float:
	var best_t := a.length * 0.5
	for i in a.get_track_count():
		if a.track_get_type(i) == Animation.TYPE_POSITION_3D and str(a.track_get_path(i)).ends_with(":hips"):
			var low := INF
			var steps := 60
			for k in steps + 1:
				var t := a.length * k / steps
				var y := a.position_track_interpolate(i, t).y
				if y < low:
					low = y
					best_t = t
	return best_t

static func build(a: Animation) -> Animation:
	var out := Animation.new()
	out.length = LENGTH
	out.loop_mode = Animation.LOOP_LINEAR
	var tc := crouch_time(a)
	for i in a.get_track_count():
		var type := a.track_get_type(i)
		if type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_SCALE_3D:
			continue
		var path := a.track_get_path(i)
		var bone := str(path).get_slice(":", 1)
		var j := out.add_track(type)
		out.track_set_path(j, path)
		out.track_set_interpolation_type(j, Animation.INTERPOLATION_CUBIC if type == Animation.TYPE_ROTATION_3D else Animation.INTERPOLATION_LINEAR)
		match type:
			Animation.TYPE_POSITION_3D:
				out.position_track_insert_key(j, 0.0, a.position_track_interpolate(i, tc))
			Animation.TYPE_SCALE_3D:
				out.scale_track_insert_key(j, 0.0, a.scale_track_interpolate(i, tc))
			Animation.TYPE_ROTATION_3D:
				var base := a.rotation_track_interpolate(i, tc)
				if not MOTION.has(bone):
					out.rotation_track_insert_key(j, 0.0, base)
					continue
				var m: Array = MOTION[bone]
				for k in KEYS + 1:
					var t := LENGTH * k / KEYS
					var ang := float(m[1]) * sin(TAU * t / LENGTH + float(m[2]))
					out.rotation_track_insert_key(j, minf(t, LENGTH), base * Quaternion(m[0] as Vector3, ang))
	return out
