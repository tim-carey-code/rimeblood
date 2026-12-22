extends "res://tools/tests/test_base_m4a.gd"
## Perf pass (perf/world-frames, docs/PERF_RESULTS.md), headless budgets for what the renderer is asked to draw (draw
## counts need a real renderer: tools/bench/zone_draws.tscn on a virtual display):
## - the pines, rocks and road props of each outdoor zone are merged per cell (ZoneDressing.TREE_CELL), so the camera
##   and each shadow split cull them by area: no merged piece wider than a cell (plus the widest crown), every tree
##   placed, and a budget of drawable instances per zone;
## - a spawn never marks the family's shared clips changed (that cleared every enemy's animation caches: the hitches);
## - an enemy whose shadow cannot reach the screen casts none, one on screen does, and the switch puts all back;
## - the moon's shadow reaches just past what the camera sees, its first three splits still end at 7, 14 and 35 m;
##   Saltwick (its valley far below) and the switch off keep M4a's 70 m.
## - (fix/blackpine-prep-stall) the merged cells are built from a CPU copy of each kit mesh (scripts/world/cpu_mesh.gd:
##   no GPU readback per pine), read once per kit mesh, and merging from it gives exactly the same arrays.
## Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_perf.tscn

## Drawable instances (MeshInstance3D, MultiMeshInstance3D, particles) in a zone's dressing. M4a's were 96 MultiMeshes
## plus ~420 kit meshes in Blackpine Wood; merged, about 230 (measured 2026-11-29). The budget leaves room for props.
const DRESSING_BUDGET := {"drift_road": 340, "blackpine": 300}
const CELL_SLACK := 14.0              ## m: a merged cell's mesh may reach past its cell by a crown or a big rock

func _init() -> void:
	watchdog_s = 240.0

func run() -> void:
	var w := await make_world()
	w.player.god = true
	_check_moon(w, "saltwick", true)
	for id: String in ["drift_road", "blackpine"]:
		w.player.state.find_waypoint(id)
		await w.travel_to(id)
		await frames(30)
		_check_dressing(w, id)
		_check_moon(w, id, false)
	_check_cpu_mesh(w)
	await _check_spawn_clips(w)
	await _check_tree_spawns(w)
	await _check_one_surface(w)
	await _check_shadow_cull(w)
	await _check_leash(w)
	await _check_crowd_cpu(w)
	# The moon with the switch off: M4a's 70 m and Godot's default split fractions.
	Tuning.moon_shadow_fit = false
	await frames(3)
	var sun := w.sun
	check(is_equal_approx(sun.directional_shadow_max_distance, 70.0) and is_equal_approx(sun.directional_shadow_split_3, 0.5)
			and is_equal_approx(sun.directional_shadow_split_1, 0.1), "moon_shadow_fit off: the moon's shadow back to 70 m, splits 0.1/0.2/0.5")
	Tuning.moon_shadow_fit = true
	# M4c's barrows (merged in part 2): the walls and pillars merged per cell; the floor is flat, nothing far below.
	w.player.state.find_waypoint("barrows_3")
	await w.travel_to("barrows_3")
	await frames(30)
	_check_barrow(w, "barrows_3")
	_check_moon(w, "barrows_3", false)
	w.queue_free()
	await frames(2)

func _check_dressing(w: Overworld, id: String) -> void:
	var z: Zone = w.zones[id]
	var d := z.dressing
	var expect := z.layout.trees().size()
	check(d.tree_cells > 0 and d.trees_placed == expect, "%s: %d pines in %d merged cells (all %d placed)" % [id, d.trees_placed, d.tree_cells, expect])
	var widest := 0.0
	var merged := 0
	var drawables := 0
	var wide_mm := 0
	for n in d.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		drawables += 1
		var nm := str(g.name)
		if nm.begins_with("Trees_") or nm.begins_with("Rocks_") or nm.begins_with("SeaLip_") or nm.begins_with("Road_"):
			merged += 1
			var box := (g as MeshInstance3D).get_aabb()
			widest = maxf(widest, maxf(box.size.x, box.size.z))
		elif g is MultiMeshInstance3D and nm != "Drifts":
			wide_mm += 1
	check(merged > 0 and widest <= ZoneDressing.TREE_CELL + CELL_SLACK,
			"%s: %d merged pieces, the widest %.1f m (a cell is %.0f m): the camera and the shadow splits cull them by area" % [id, merged, widest, ZoneDressing.TREE_CELL])
	check(wide_mm == 0, "%s: no zone-wide MultiMesh of pines or rocks left (%d)" % [id, wide_mm])
	check(drawables <= int(DRESSING_BUDGET[id]), "%s: %d drawable instances in the dressing (budget %d)" % [id, drawables, DRESSING_BUDGET[id]])

## fix/blackpine-prep-stall: with a real renderer every surface_get_arrays() read the kit mesh back from the GPU, once
## per pine (Blackpine's island stands took 40-50 ms in one step on the owner's PC). The dressing now merges from a CPU
## copy made once per kit mesh: the same arrays reach SurfaceTool, so the merged cells are unchanged.
func _check_cpu_mesh(w: Overworld) -> void:
	var d := (w.zones["blackpine"] as Zone).dressing
	var kit_meshes := 0
	for m: String in ZoneDressing.PINE_MODELS + ZoneDressing.ROCK_MODELS + ["ai/cliff_block"]:
		kit_meshes += d.kit(m).size()
	check(d._cpu.size() > 0 and d._cpu.size() <= kit_meshes + 16,
			"blackpine: merged from %d CPU copies of kit meshes (one per mesh, not one per pine; %d pines)" % [d._cpu.size(), d.trees_placed])
	var differ := 0
	var n := 0
	for model: String in ["nature/tree_pineTallA", "ai/rock_large_a", "ai/cliff_block"]:
		for part: Array in d.kit(model):
			var mesh: Mesh = part[0]
			for si in mesh.get_surface_count():
				var outs := []
				for m: Mesh in [mesh, ZoneDressing.CpuMesh.of(mesh)]:
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					for k in 3:
						st.append_from(m, si, Transform3D(Basis(Vector3.UP, 0.7 * k).scaled(Vector3.ONE * (1.3 + k)), Vector3(k * 3.1, 0.2, -k)))
					var am := ArrayMesh.new()
					st.commit(am)
					outs.append([am.surface_get_format(0), am.surface_get_arrays(0)])
				n += 1
				if str(outs[0]) != str(outs[1]):
					differ += 1
	check(n > 0 and differ == 0, "merging from the CPU copy gives the same arrays as from the kit mesh (%d surfaces, %d differ)" % [n, differ])

## Part 2: a barrow floor's wall boxes and pillars (one node each in M4c: 8 + segments + pillars) are merged per cell.
const BARROW_BUDGET := 120
func _check_barrow(w: Overworld, id: String) -> void:
	var d: ZoneDressing = (w.zones[id] as Zone).dressing
	var merged := 0
	var widest := 0.0
	var drawables := 0
	var loose := 0
	for n in d.find_children("*", "GeometryInstance3D", true, false):
		drawables += 1
		var g := n as GeometryInstance3D
		if str(g.name).begins_with("Walls_"):
			merged += 1
			var box := (g as MeshInstance3D).get_aabb()
			widest = maxf(widest, maxf(box.size.x, box.size.z))
		elif g is MeshInstance3D and ((g as MeshInstance3D).mesh is BoxMesh or (g as MeshInstance3D).mesh is CylinderMesh) and g.get_parent() == d:
			loose += 1
	check(d.barrow_wall_pieces > 0 and merged > 0 and merged < d.barrow_wall_pieces and loose == 0,
			"%s: %d wall boxes and pillars merged into %d cells (%d left as their own node)" % [id, d.barrow_wall_pieces, merged, loose])
	check(widest <= ZoneDressing.TREE_CELL * 2.0 + 2.0, "%s: the widest merged wall piece %.1f m (a cell is %.0f m, a room side at most 24 m)" % [id, widest, ZoneDressing.TREE_CELL])
	check(drawables <= BARROW_BUDGET, "%s: %d drawable instances in the dressing (budget %d; %d before the merge)" % [id, drawables, BARROW_BUDGET, drawables - merged + d.barrow_wall_pieces])

func _check_moon(w: Overworld, id: String, full: bool) -> void:
	var sun := w.sun
	var reach := sun.directional_shadow_max_distance
	var splits := [sun.directional_shadow_split_1 * reach, sun.directional_shadow_split_2 * reach, sun.directional_shadow_split_3 * reach]
	var same := absf(splits[0] - 7.0) < 0.01 and absf(splits[1] - 14.0) < 0.01 and absf(splits[2] - 35.0) < 0.01
	var depth := w.look.visible_depth()
	if full:
		check(is_equal_approx(reach, 70.0) and same, "%s (its valley far below in view): the moon keeps 70 m (depth %.0f m)" % [id, depth])
	else:
		check(reach < 70.0 and reach >= depth + 2.0 and sun.directional_shadow_fade_start * reach >= depth and same,
				"%s: the moon's shadow reaches %.0f m, past the farthest visible floor (%.1f m), fading only beyond it; splits still end at 7, 14, 35 m" % [id, reach, depth])

## A spawn must leave the family's clips alone once they loop (setting loop_mode marks them changed even when equal).
func _check_spawn_clips(w: Overworld) -> void:
	var def := GameData.enemy_def("hollowed")
	var at := w.player.global_position + Vector3(4, 0, 0)
	var first := w.crowd.spawn_enemy(def, at, {"level": 4, "aggro": false})
	await frames(2)
	var changed := [0]
	var clips: Array[Animation] = []
	for a: StringName in [def.walk_anim, def.idle_anim]:
		if first.anim_player.has_animation(a):
			clips.append(first.anim_player.get_animation(a))
	# The clips are shared, cached resources that outlive this test: a lambda left connected to them is freed with the
	# script while still connected, and the engine's exit then corrupts the heap (abort 134). Disconnect it.
	var count := func() -> void: changed[0] += 1
	for c in clips:
		c.changed.connect(count)
	for k in 5:
		w.crowd.spawn_enemy(def, at + Vector3(k, 0, 1), {"level": 4, "aggro": false})
	await frames(2)
	check(clips.size() == 2 and changed[0] == 0, "spawning 5 more of a family never marks its shared clips changed (%d signals): no cache rebuild for the crowd" % changed[0])
	for c in clips:
		c.changed.disconnect(count)

## Part 2: under preset a_tree every spawn gets its AnimationTree (eda41c0 had put the tree behind the attack clip's
## loop_mode test, so only the first enemy of a family got one), and neither the spawns nor the preset switch mark the
## shared attack clip changed once it loops.
func _check_tree_spawns(w: Overworld) -> void:
	var def := GameData.enemy_def("hollowed")
	var at := w.player.global_position + Vector3(-4, 0, 2)
	var was: String = w.crowd.preset
	w.crowd.set_preset("a_tree")
	await frames(2)
	var attack: Animation = null
	var changed := [0]
	var count := func() -> void: changed[0] += 1
	var list: Array[Enemy] = []
	for k in 6:
		var e := w.crowd.spawn_enemy(def, at + Vector3(k * 0.8, 0, 0), {"level": 4, "aggro": false})
		list.append(e)
		if attack == null:
			attack = e.anim_player.get_animation(def.attack_anim)
			attack.changed.connect(count)   # disconnected below (see _check_spawn_clips)
	await frames(3)
	var with_tree := 0
	for e in list:
		if is_instance_valid(e) and e.anim_tree != null and e.anim_tree.active and e.anim_tree.get_parent() == e.model:
			with_tree += 1
	check(with_tree == list.size(), "a_tree: each of %d enemies spawned in a row has its own active AnimationTree (%d do)" % [list.size(), with_tree])
	w.crowd.set_preset("b")
	await frames(1)
	w.crowd.set_preset("a_tree")
	await frames(2)
	check(changed[0] == 0, "a_tree: 5 more spawns and a preset switch over %d enemies never mark the shared attack clip changed (%d signals)" % [w.crowd.enemies.size(), changed[0]])
	attack.changed.disconnect(count)
	w.crowd.set_preset(was)
	await frames(2)

## Part 2: a body drawn with one override material (the night look) is one surface, so each pass draws it once; the
## switch off gives M4c's one surface per source material (the KayKit minion had 2; the Meshy Leeched has 1). Same pixels: perf_look enemies=1.
func _check_one_surface(w: Overworld) -> void:
	var def := GameData.enemy_def("hollowed")
	var at := w.player.global_position + Vector3(0, 0, -3)
	var e := w.crowd.spawn_enemy(def, at, {"level": 4, "aggro": false})
	Tuning.enemy_one_surface = false
	var old := w.crowd.spawn_enemy(def, at + Vector3(1, 0, 0), {"level": 4, "aggro": false})
	Tuning.enemy_one_surface = true
	await frames(2)
	var one: MeshInstance3D = e.mesh
	var per: MeshInstance3D = old.mesh
	# The KayKit minion had 2 source materials (body and eyes); the Meshy Leeched has one (its eyes are a mask): either way 1.
	var sources := 0
	var src_m: Node = def.model_scene.instantiate()
	for mi: MeshInstance3D in src_m.find_children("*", "MeshInstance3D"):
		sources += mi.mesh.get_surface_count()
	src_m.free()
	check(one.material_override != null and one.mesh.get_surface_count() == 1 and per.mesh.get_surface_count() == sources,
			"a Leeched under its night material is 1 surface (switch off: %d, one per source material)" % per.mesh.get_surface_count())
	var tri := func(m: Mesh) -> int:
		var n := 0
		for i in m.get_surface_count():
			n += m.surface_get_array_index_len(i)
		return n
	check(tri.call(one.mesh) == tri.call(per.mesh) and one.skin == per.skin, "the same triangles (%d indices) and the same skin" % tri.call(one.mesh))

## Part 2: Tuning.hostile_leash_m (PROPOSED, off). Off, a woken pack monster chases however far it is from home (M4c);
## on, past the leash it gives up and walks home, and a hit wakes it again.
func _check_leash(w: Overworld) -> void:
	var def := GameData.enemy_def("hollowed")
	var map := w.get_world_3d().navigation_map
	var hero := w.player.global_position
	var e := w.crowd.spawn_enemy(def, w.crowd.ground(NavigationServer3D.map_get_closest_point(map, hero + Vector3(3, 0, 0))), {"level": 4, "aggro": false, "pack": 9001})
	await frames(2)
	e.home = w.crowd.ground(NavigationServer3D.map_get_closest_point(map, hero + w.rig.ground_forward() * -48.0))
	var far := e.global_position.distance_to(e.home)
	w.crowd.wake(e)
	check(Tuning.hostile_leash_m == 0.0, "hostile_leash_m is off by default (M4c's chase)")
	await frames(30)
	check(e.aggro and not e.returning, "leash off: a woken monster %.0f m from home keeps chasing" % far)
	Tuning.hostile_leash_m = 40.0
	await frames(20)
	check(not e.aggro and e.returning and e.foe == null, "leash 40 m: %.0f m from home it gives up and walks home" % far)
	w.crowd.damage_enemy(e, 0.5)
	check(e.aggro and not e.returning, "leash 40 m: a hit wakes it again")
	Tuning.hostile_leash_m = 0.0
	await frames(2)

## Part 2: a fighting crowd's CPU, the bench's worst case: 140 awake enemies piled on the hero (the god-mode bench hero
## gathered 108-144 in Blackpine). The crowd's own clocks (animation, AI, movement and path queries) per frame, one
## physics tick a frame (--fixed-fps 60). Measured on the owner's CPU (2026-11-30): 3.0 ms a frame on average, worst 4.9 ms.
const CROWD_CPU_MEAN_MS := 6.0
const CROWD_CPU_MAX_MS := 16.0
const VIRTUAL_SLACK := 3.0

## True on a virtual machine or container whose CPU says so (the x86 "hypervisor" flag in /proc/cpuinfo): its time is
## shared with other guests, so a CPU budget measured on real hardware means nothing there. The owner's PC is bare metal.
static func virtual_cpu() -> bool:
	var f := FileAccess.open("/proc/cpuinfo", FileAccess.READ)
	if f == null:
		return false
	# A /proc file reports a length of 0, so it is read line by line, not with get_as_text().
	while not f.eof_reached():
		var line := f.get_line()
		if line.begins_with("flags"):
			return " hypervisor" in line
	return false
func _check_crowd_cpu(w: Overworld) -> void:
	var map := w.get_world_3d().navigation_map
	var hero := w.player.global_position
	var defs := [GameData.enemy_def("hollowed"), GameData.enemy_def("frostjaw_hound")]
	var n := 0
	for i in 140:
		var a := TAU * i / 140.0
		var r := 4.0 + 10.0 * fmod(i * 0.618, 1.0)
		var p := NavigationServer3D.map_get_closest_point(map, hero + Vector3(cos(a) * r, 0, sin(a) * r))
		if w.crowd.spawn_enemy(defs[i % 2] if defs[i % 2] else defs[0], w.crowd.ground(p), {"level": 4, "aggro": true}):
			n += 1
	await frames(30)
	var costs := PackedFloat32Array()
	for k in 240:
		await frames(1)
		costs.append((w.crowd.anim_us + w.crowd.ai_us + w.crowd.move_us + w.crowd.nav_query_us) / 1000.0)
	var total := 0.0
	var worst := 0.0
	for c in costs:
		total += c
		worst = maxf(worst, c)
	var mean := total / costs.size()
	var what := "%d awake enemies on the hero: the crowd's CPU %.2f ms a frame on average (budget %.0f), worst %.2f ms (budget %.0f)" % [n, mean, CROWD_CPU_MEAN_MS, worst, CROWD_CPU_MAX_MS]
	if virtual_cpu() and OS.get_environment("RIMEBLOOD_PERF") != "strict":
		# A shared virtual CPU (a cloud container) measured 7-8 ms on average, worst 17-18 ms: the budget is the owner's
		# machine's, so here it is reported, not judged. A gross regression still fails: three times the mean budget.
		print("SKIP (virtual CPU; RIMEBLOOD_PERF=strict to judge it) " + what)
		check(n >= 130 and mean < CROWD_CPU_MEAN_MS * VIRTUAL_SLACK,
				"%d awake enemies on a virtual CPU: %.2f ms a frame on average, under %.0f ms (%d x the budget)" % [n, mean, CROWD_CPU_MEAN_MS * VIRTUAL_SLACK, int(VIRTUAL_SLACK)])
	else:
		check(n >= 130 and mean < CROWD_CPU_MEAN_MS and worst < CROWD_CPU_MAX_MS, what)
	w.crowd.clear_hostiles()
	await frames(2)

func _check_shadow_cull(w: Overworld) -> void:
	var def := GameData.enemy_def("hollowed")
	var hero := w.player.global_position
	var map := w.get_world_3d().navigation_map
	var near := w.crowd.spawn_enemy(def, w.crowd.ground(NavigationServer3D.map_get_closest_point(map, hero + Vector3(2, 0, 0))), {"level": 4, "aggro": false})
	# Far behind the camera's view (the view looks along the rig's ground forward), out of reach of any shadow on screen.
	var back := -w.rig.ground_forward()
	var far := w.crowd.spawn_enemy(def, hero + back * 45.0, {"level": 4, "aggro": false})
	await frames(10)
	check(near.mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "an enemy on screen casts its shadow")
	check(far.mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and w.crowd.shadow_culled > 0,
			"an enemy 45 m behind the view casts none (%d enemies shadowless)" % w.crowd.shadow_culled)
	Tuning.enemy_shadow_cull = false
	await frames(2)
	var all_on := true
	for e in w.crowd.enemies:
		if e.mesh and e.mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			all_on = false
	check(all_on and w.crowd.shadow_culled == 0, "enemy_shadow_cull off: every enemy casts again")
	Tuning.enemy_shadow_cull = true
