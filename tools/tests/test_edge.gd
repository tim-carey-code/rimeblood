extends "res://tools/tests/test_base_m4a.gd"
## M4a, the zone edges (GAME_PLAN.md §2 "How the world joins"; the §11 M4 test "crossing Drift Road -> Blackpine Wood
## shows no frame over 33 ms"), headless proxy: the hero walks from Drift Road's waypoint, fighting through what wakes,
## over the bridge into Blackpine Wood while it loads in the background; every frame's wall time is recorded. Also: the
## next zone loads on a thread (never on the main thread), the edge opens only when it is dressed, no fade was needed,
## the road behind is freed once far, the way back works, Saltwick's gate works the same, and a hero who reaches an
## edge before it is ready gets the short fade, which lifts once the zone is in.
## Headless frame times leave out the GPU (the owner's benchmark, tools/bench/run_m4a_bench.sh, measures that).
## Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_edge.tscn

const BUDGET_US := 33000

func _init() -> void:
	watchdog_s = 300.0

func run() -> void:
	var w := await make_world()
	w.player.god = true
	w.player.state.find_waypoint("drift_road")
	await w.travel_to("drift_road")
	check(not w.zones.has("blackpine"), "at Drift Road's waypoint, Blackpine Wood is not loaded (it is far)")
	# Walk to the bridge and over it, fighting what wakes, recording every frame.
	var route := [Vector3(-8, 0, -360), Vector3(-14, 0, -400), Vector3(-24, 0, -435), Vector3(-31, 0, -460), Vector3(-34, 0, -480), Vector3(-38, 0, -500), Vector3(-50, 0, -525)]
	w.load_log.clear()
	frame_us.clear()
	recording = true
	var crossed_at := -1
	var load_started := -1
	var opened_at := -1
	for p: Vector3 in route:
		var t := 0.0
		while t < 40.0:
			if Overworld._flat_dist(w.player.global_position, p) < 2.0:
				break
			var e := _nearest(w, 12.0)
			if e:
				w.player.lock_target = e
				w.player.skills.cast("leech_bolt")
			if w.player.path.is_empty() or int(t * 60) % 60 == 0:
				w.player.move_to(NavigationServer3D.map_get_closest_point(w.get_world_3d().navigation_map, p))
			await frames(1)
			t += 1.0 / 60.0
			if load_started < 0 and (w._loading.has("blackpine") or w.zones.has("blackpine")):
				load_started = frame_us.size()
			if opened_at < 0 and w.zones.has("blackpine") and w.zones["blackpine"].edge_open("drift_bridge"):
				opened_at = frame_us.size()
			if crossed_at < 0 and w.current.zone_id == "blackpine":
				crossed_at = frame_us.size()
	recording = false
	check(w.current.zone_id == "blackpine" and crossed_at > 0, "the hero walked from Drift Road over the bridge into Blackpine Wood")
	check(load_started >= 0 and opened_at > load_started and crossed_at > opened_at, "Blackpine Wood started loading near the bridge, opened, then he crossed (frames %d, %d, %d)" % [load_started, opened_at, crossed_at])
	var main_loads := w.load_log.filter(func(l: Array) -> bool: return l[0] == "blackpine")
	check(main_loads.size() > 2 and main_loads.any(func(l: Array) -> bool: return l[1] == "instantiate"), "it was loaded on a background thread and dressed over %d frames" % main_loads.size())
	check(w.fades == 0 and w.fade_alpha() < 0.01, "no fade was needed: the zone was in before he reached the edge")
	var worst := 0
	var over := 0
	var sorted := frame_us.duplicate()
	sorted.sort()
	for us in frame_us:
		worst = maxi(worst, us)
		if us > BUDGET_US:
			over += 1
	var p95: int = sorted[int(sorted.size() * 0.95)]
	print("edge crossing: %d frames, worst %.1f ms, p95 %.1f ms, over 33 ms: %d; load steps (ms): %s" % [frame_us.size(), worst / 1000.0, p95 / 1000.0, over,
			", ".join(main_loads.map(func(l: Array) -> String: return "%s %.1f" % [l[1], l[2] / 1000.0]))])
	check(over == 0, "no frame over 33 ms on the crossing (headless proxy: worst %.1f ms over %d frames)" % [worst / 1000.0, frame_us.size()])
	var load_worst := 0
	for l: Array in main_loads:
		load_worst = maxi(load_worst, int(l[2]))
	check(load_worst < 16000, "no single load step takes more than 16 ms (worst %.1f ms)" % (load_worst / 1000.0))
	# Walk on: Drift Road is freed once far behind.
	await walk_to(w, Vector3(-60, 0, -560), 2.0, 30.0)
	await walk_to(w, Vector3(-58, 0, -598), 2.0, 30.0)
	await frames(5)
	check(not w.zones.has("drift_road"), "the road behind is freed once he is well into the wood")
	# Back again: Drift Road comes back the same way.
	frame_us.clear()
	recording = true
	await walk_to(w, Vector3(-38, 0, -500), 2.0, 40.0)
	await walk_to(w, Vector3(-31, 0, -460), 2.0, 30.0)
	recording = false
	worst = 0
	for us in frame_us:
		worst = maxi(worst, us)
	check(w.current.zone_id == "drift_road" and w.fades == 0, "walking back over the bridge, Drift Road loads ahead and he is in it with no fade")
	check(worst <= BUDGET_US, "no frame over 33 ms on the way back (worst %.1f ms)" % (worst / 1000.0))
	# The town gate works the same way.
	await w.travel_to("saltwick")
	await walk_to(w, Vector3(23, 0, -20), 2.0, 30.0)
	await walk_to(w, Vector3(23, 0, -60), 2.0, 30.0)
	check(w.current.zone_id == "drift_road" and w.fades == 0, "out of Saltwick's gate onto Drift Road with no pause")
	# Too fast for the loader: drop the hero at the bridge while Blackpine Wood is not loaded; the fade covers it.
	var fades0 := w.fades
	w.put_hero(Vector3(-33.6, 0, -477.5))
	if w.zones.has("blackpine"):
		w._free_zone("blackpine")
	await frames(2)
	var faded := false
	var peak := 0.0
	for i in 120:
		await frames(1)
		peak = maxf(peak, w.fade_alpha())
		if w.fade_alpha() > 0.1:
			faded = true
		if w.is_zone_ready("blackpine") and w.zones["blackpine"].edge_open("drift_bridge"):
			break
	await frames(30)
	check(faded and w.fades > fades0, "reaching an edge before the next zone is ready brings the short fade (peak %.2f)" % peak)
	check(w.fade_alpha() < 0.01 and w.zones["blackpine"].edge_open("drift_bridge"), "the fade lifts once the zone is in and the edge is open")
	var to := await walk_to(w, Vector3(-40, 0, -505), 1.5, 15.0)
	check(to and w.current.zone_id == "blackpine", "and he walks on into it")
	# The pass towards Frostgate Mill (open since M4b) is shut while the mill is not loaded, like every edge; test_mill
	# walks over it once the mill is in.
	var map := w.get_world_3d().navigation_map
	var past := w.current.layout.edge("frostgate_pass")
	var beyond: Vector2 = (past.at as Vector2) + (past.out as Vector2) * 6.0
	var q := NavigationServer3D.map_get_closest_point(map, Vector3(beyond.x, 0, beyond.y))
	check(w.current.layout.past_edge(past, Vector2(q.x, q.z)) < 0.5, "the pass to Frostgate Mill is shut while the mill is not loaded (nothing walkable beyond it; test_mill crosses it)")

func _nearest(w: Overworld, r: float) -> Enemy:
	var best: Enemy = null
	var bd := r * r
	for e in w.crowd.enemies:
		var d := e.global_position.distance_squared_to(w.player.global_position)
		if e.alive and d < bd:
			bd = d
			best = e
	return best
