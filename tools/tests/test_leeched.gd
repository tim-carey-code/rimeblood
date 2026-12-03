extends "res://tools/tests/test_base.gd"
## The Leeched shamble like Diablo II's zombies (owner 2026-12-02: "slower, kind of dumb, like a zombie"): slow next to
## the hero, short-sighted, late to react once woken (each body on its own draw, so a pack lurches off raggedly), a
## short lurch instead of a sprint at a target standing still, and the walk clip played so the feet match the ground
## speed. The Leeched wear the owner's Meshy body (his call, 2026-12-02), walking on its zombie shamble; `hollowed_meshy`
## (C0's `swap=` family) stays identical. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_leeched.tscn

const HOL := preload("res://data/enemies/hollowed.tres")
const MESHY := preload("res://data/enemies/hollowed_meshy.tres")
## Feet: the planted foot's sweep along the walk axis, twice per cycle (tools/art/build_creature.py's ground_speed).
const FEET := ["mixamorig_LeftFoot", "mixamorig_RightFoot"]

func run() -> void:
	# --- The numbers ---
	check(HOL.speed <= 0.3 * Tuning.player_speed, "they shamble: %.1f m/s against the hero's %.1f (Diablo II's zombies walk at about a quarter of a running hero)" % [HOL.speed, Tuning.player_speed])
	check(HOL.lunge_speed > HOL.speed and HOL.lunge_speed < 0.5 * Tuning.player_speed, "the lunge is a lurch (%.1f m/s), never a sprint" % HOL.lunge_speed)
	check(HOL.get_sight() < Tuning.aggro_radius and HOL.wake_delay.x >= 0.4 and HOL.wake_delay.y > HOL.wake_delay.x,
		"short-sighted (%.0f m, others %.0f m) and slow on the uptake (%.1f-%.1f s)" % [HOL.get_sight(), Tuning.aggro_radius, HOL.wake_delay.x, HOL.wake_delay.y])
	for k in ["speed", "lunge_speed", "sight", "turn_rate"]:
		check(is_equal_approx(float(MESHY.get(k)), float(HOL.get(k))), "the Meshy body moves the same: %s" % k)
	check(MESHY.wake_delay == HOL.wake_delay and MESHY.walk_anim == &"shamble", "the Meshy body reacts the same and walks on its zombie shamble")
	check(HOL.model_scene == MESHY.model_scene and HOL.walk_anim == &"shamble" and HOL.vat_path == MESHY.vat_path and HOL.eye_mask == MESHY.eye_mask and HOL.eye_mask != null,
		"the Leeched wear the owner's Meshy body by default, shambling, with its night eyes (owner 2026-12-02)")
	# --- The feet match the ground ---
	for d: EnemyDef in [HOL, MESHY]:
		var natural := await _ground_speed(d)
		var shown := natural * d.model_scale * d.walk_anim_speed
		check(absf(shown - d.speed) < 0.1 * d.speed, "%s: %s at %.2fx carries the feet at %.2f m/s, the body walks %.2f (no sliding)" % [d.id, d.walk_anim, d.walk_anim_speed, shown, d.speed])

	# --- In play ---
	var arena := await make_arena()
	var crowd := arena.crowd
	var p := arena.player
	p.god = true
	crowd.respawn = false
	var map := arena.get_world_3d().navigation_map
	var hero := p.global_position
	var far := crowd.spawn_enemy(HOL, crowd.ground(NavigationServer3D.map_get_closest_point(map, hero + Vector3(11.0, 0, 0))), {"level": 1, "aggro": false})
	var near := crowd.spawn_enemy(HOL, crowd.ground(NavigationServer3D.map_get_closest_point(map, hero + Vector3(-7.0, 0, 0))), {"level": 1, "aggro": false})
	await frames(6)
	check(near.aggro and not far.aggro, "one at 7 m notices the hero, one at 11 m does not (%s, %s)" % [near.aggro, far.aggro])
	check(near.react_t > 0.0 and near.state == Enemy.State.IDLE, "woken, it stands a moment first (%.2f s)" % near.react_t)
	var start := near.global_position
	var held := int(HOL.wake_delay.x * 60.0) - 12
	await frames(held)
	check(near.global_position.distance_to(start) < 0.05, "it has not moved in its first %.2f s awake" % ((held + 6) / 60.0))
	await frames(int(HOL.wake_delay.y * 60.0))
	check(near.state == Enemy.State.CHASE or near.is_attacking(), "then it shambles after him")
	var a := near.global_position
	await frames(60)
	var v := Vector2(near.global_position.x - a.x, near.global_position.z - a.z).length()
	# The hero stands still, so one 0.35 s lurch may come in this second (the Leeched lunge at a target standing still).
	var most := HOL.speed + 0.35 * (HOL.lunge_speed - HOL.speed)
	check(v > 0.5 * HOL.speed and v < 1.1 * most, "at its own pace: %.2f m in a second (a shamble and at most one lurch: %.2f)" % [v, most])
	# A pack wakes together but lurches off raggedly.
	var pack: Array[Enemy] = []
	for i in 6:
		var q := crowd.ground(NavigationServer3D.map_get_closest_point(map, hero + Vector3(0, 0, 15.0 + i * 0.9)))
		pack.append(crowd.spawn_enemy(HOL, q, {"level": 1, "aggro": false, "pack": 77}))
	await frames(2)
	crowd.wake(pack[0])
	var delays := pack.map(func(e: Enemy) -> float: return e.react_t)
	check(pack.all(func(e: Enemy) -> bool: return e.aggro), "the whole pack wakes")
	check(delays.max() - delays.min() > 0.1, "each starts on its own beat (%.2f-%.2f s)" % [delays.min(), delays.max()])
	# A hit wakes one too, and it still takes its moment.
	far.take_hit(1.0)
	check(far.aggro and far.react_t > 0.0, "a hit wakes it, late (%.2f s)" % far.react_t)

func _ground_speed(d: EnemyDef) -> float:
	var m: Node3D = d.model_scene.instantiate()
	add_child(m)
	await frames(1)
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer")[0]
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D")[0]
	var acc := Transform3D()
	var nd: Node = sk
	while nd != m:
		acc = (nd as Node3D).transform * acc
		nd = nd.get_parent()
	var clip := ap.get_animation(d.walk_anim)
	ap.play(d.walk_anim)
	var sweep := 0.0
	for f: String in FEET:
		var b := sk.find_bone(f)
		var lo := 1e9
		var hi := -1e9
		for i in 120:
			ap.seek(clip.length * i / 120.0, true)
			var z := (acc * sk.get_bone_global_pose(b)).origin.z
			lo = minf(lo, z)
			hi = maxf(hi, z)
		sweep = maxf(sweep, hi - lo)
	m.queue_free()
	return 2.0 * sweep / clip.length
