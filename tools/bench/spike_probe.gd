extends "res://tools/bench/m4a_bench.gd"
## Perf probe (perf/world-frames): the M4a bench's own walk (same route, same fighting), logging every frame over
## `spike=` ms (default 20) with what happened in it: background zone steps (Overworld.load_log), bodies spawned,
## pipeline compilations (a real renderer only), the zones in. Never writes the owner's files (out=bench_m4a_spikes).
##   godot --headless --audio-driver Dummy --disable-vsync --path . res://tools/bench/spike_probe.tscn -- [quick=1] [spike=20]
## On a virtual display (lavapipe) every frame is slow, so use a higher spike= there and read the pipeline columns.
## Prints SPIKE lines, then the bench's table, and quits.
##
## Part 2 (the fighting crowd's CPU), extra arguments:
##   uncap=1   turn off the headless 6.9 ms sleep (low-processor mode), so every frame's real work shows
##   fps=N     cap the frame rate at N (Engine.max_fps): stands in for the owner's GPU-bound pace (about 80 fps in
##             Blackpine), so the 60 Hz physics ticks fall on frames as they do on his PC (1 or 2 a frame)
##   barrows=1 after the route, walk the three barrow floors (M4c: 15-25 Rimelice a pack), fighting, as a 4th leg
## Each frame is split into: the process callbacks (first to last node), the physics callbacks (all ticks this frame),
## and the rest (the physics and navigation servers' steps, skeletons, deferred calls and frees, rendering). The crowd's
## own clocks (anim, ai, move, path queries) and the node count's change are logged too. At the end a PROFILE table:
## per leg, the mean of each part over all frames and over the slowest 5%.

var uncap := false
var pace_fps := 0
var barrows := false
var _log_n := 0
var _enemies_n := 0
var _spawned_total := 0
var _pipe := {}
var spikes: Array = []

# Spans (usec), written by the marker nodes.
var _proc_first := 0
var _proc_last := 0
var _phys_us := 0
var _phys_ticks := 0
var _phys_first := 0
var _phys_crowd := {"ai": 0, "move": 0, "nav": 0}
var _nodes_prev := 0
var _prof := {}                       ## leg -> Array of [frame_ms, proc, phys, ticks, other, anim, ai, move, nav, setup, nodes_delta, enemies, awake]
var _blevel := -1                     ## barrow leg: index of the floor being walked
var _b_floors := ["barrows_1", "barrows_2", "barrows_3"]
var _b_route: Array[Vector3] = []
var _b_wp := 0
var _b_t := 0.0
var _b_wp_t := 0.0
var _b_done := false
var _b_ms := {}

class Marker extends Node:
	var probe: Node
	var last := false
	func _process(_d: float) -> void:
		probe.call("_mark_proc", last)
		if last:
			probe.call("_frame_end")
	func _physics_process(_d: float) -> void:
		probe.call("_mark_phys", last)

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2 and kv[0] == "spike":
			spike_ms = float(kv[1])
		elif kv.size() == 2 and kv[0] == "uncap":
			uncap = kv[1] == "1"
		elif kv.size() == 2 and kv[0] == "fps":
			pace_fps = int(kv[1])
		elif kv.size() == 2 and kv[0] == "barrows":
			barrows = kv[1] == "1"
	if uncap or pace_fps > 0:
		# Headless, no window can draw, so the main loop sleeps out the low-processor period every frame (6.9 ms).
		OS.low_processor_usage_mode = false
		OS.low_processor_usage_mode_sleep_usec = 0
	if pace_fps > 0:
		Engine.max_fps = pace_fps
	out_name = "bench_m4a_spikes"
	mode = "stress"                     # the probe walks the pile, as it always has
	read_args = true
	if barrows:
		quit_when_done = false
		finished.connect(_start_barrows)
	super._ready()
	for last: bool in [false, true]:
		var m := Marker.new()
		m.probe = self
		m.last = last
		m.name = "SpanLast" if last else "SpanFirst"
		m.process_priority = 1000000 if last else -1000000
		m.process_physics_priority = 1000000 if last else -1000000
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(m)

var spike_ms := 20.0

func _mark_proc(last: bool) -> void:
	if last:
		_proc_last = Time.get_ticks_usec()
	else:
		_proc_first = Time.get_ticks_usec()

func _mark_phys(last: bool) -> void:
	var now := Time.get_ticks_usec()
	if last:
		_phys_us += now - _phys_first
		_phys_ticks += 1
		if world and world.crowd:
			_phys_crowd.ai += world.crowd.ai_us
			_phys_crowd.move += world.crowd.move_us
			_phys_crowd.nav += world.crowd.nav_query_us
	else:
		_phys_first = now

func _pipelines() -> Dictionary:
	return {
		"canvas": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS),
		"mesh": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
		"surface": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
		"draw": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),
		"special": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION),
	}

func _process(delta: float) -> void:
	if _blevel >= 0:
		var now := Time.get_ticks_usec()
		_barrow_process(delta, (now - _last_us) / 1000.0 if _last_us > 0 else 0.0)
		_last_us = now
	else:
		super._process(delta)

var _prev_end := 0
var _last_us := 0                     ## the barrow leg's own frame clock

## Called by the last marker, after every other node's _process: the frame from the previous call to this one is the
## previous frame's rendering, this frame's physics ticks and this frame's process callbacks.
func _frame_end() -> void:
	var now := Time.get_ticks_usec()
	var frame_ms := (now - _prev_end) / 1000.0 if _prev_end > 0 else 0.0
	_prev_end = now
	if world == null or not is_instance_valid(world) or not world.ready_done:
		_reset_spans()
		return
	var p := _pipelines()
	var dp := {}
	for k: String in p:
		dp[k] = int(p[k] - float(_pipe.get(k, p[k])))
	_pipe = p
	var steps := []
	while _log_n < world.load_log.size():
		var s: Array = world.load_log[_log_n]
		_log_n += 1
		steps.append("%s:%s %.1fms" % [s[0], s[1], s[2] / 1000.0])
	var n := world.crowd.enemies.size()
	var born := maxi(0, n - _enemies_n)
	_enemies_n = n
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var dn := nodes - _nodes_prev
	_nodes_prev = nodes
	var proc_ms := maxf(0.0, (now - _proc_first) / 1000.0)
	var phys_ms := _phys_us / 1000.0
	var drawn := DisplayServer.get_name() != "headless"
	# Render CPU (the previous frame's): the scene setup (culling, lists) and the viewport's whole CPU render time.
	var setup_ms := RenderingServer.get_frame_setup_time_cpu() if drawn else 0.0
	var rcpu_ms := RenderingServer.viewport_get_measured_render_time_cpu(_vp) if drawn else 0.0
	var other := maxf(0.0, frame_ms - proc_ms - phys_ms)
	var awake := 0
	for e in world.crowd.enemies:
		if e.aggro:
			awake += 1
	var leg_name := _current_leg()
	if leg_name != "" and frame_ms > 0.0 and not world._busy:
		if not _prof.has(leg_name):
			_prof[leg_name] = []
		(_prof[leg_name] as Array).append([frame_ms, proc_ms, phys_ms, _phys_ticks, other, world.crowd.anim_us / 1000.0,
				_phys_crowd.ai / 1000.0, _phys_crowd.move / 1000.0, _phys_crowd.nav / 1000.0, setup_ms, dn, n, awake, rcpu_ms])
	if frame_ms > spike_ms and leg_name != "":
		var pos := world.player.global_position
		var line := "SPIKE %7.2fms leg %-10s at %5.0f,%5.0f zone %-10s in %-28s enemies %3d (+%d, awake %d) | proc %.1f phys %.1f (%d ticks: ai %.1f move %.1f nav %.1f) other %.1f (render cpu %.1f, setup %.1f) | crowd anim %.1f | nodes %+d | pipelines %s | steps %s" % [
			frame_ms, leg_name, pos.x, pos.z, world.current.zone_id if world.current else "-", ",".join(world.zones.keys()), n, born, awake,
			proc_ms, phys_ms, _phys_ticks, _phys_crowd.ai / 1000.0, _phys_crowd.move / 1000.0, _phys_crowd.nav / 1000.0, other, rcpu_ms, setup_ms,
			world.crowd.anim_us / 1000.0, dn, str(dp), " ".join(steps)]
		print(line)
		spikes.append(line)
	_reset_spans()

func _reset_spans() -> void:
	_phys_us = 0
	_phys_ticks = 0
	_phys_crowd = {"ai": 0, "move": 0, "nav": 0}

func _current_leg() -> String:
	if _blevel >= 0:
		return "barrows" if not _b_done else ""
	if _leg < 0 or _leg >= _legs.size():
		return ""
	return _legs[_leg]

## The PROFILE table: per leg, the mean of each part over every frame and over its slowest 5%.
func profile_text() -> String:
	var lines: Array[String] = ["PROFILE (ms; 'slow' = the leg's slowest 5% of frames)"]
	lines.append("%-11s %-5s %6s %6s %6s %5s %6s %6s %6s %6s %6s %6s %6s %5s %5s %6s" % ["leg", "set", "frames", "frame", "proc",
			"phys", "ticks", "other", "anim", "ai", "move", "nav", "setup", "nodes", "awake", "rcpu"])
	for leg: String in _prof:
		var rows: Array = _prof[leg]
		if rows.is_empty():
			continue
		var sorted := rows.duplicate()
		sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var slow := sorted.slice(0, maxi(1, rows.size() / 20))
		for pair: Array in [["all", rows], ["slow", slow]]:
			var rs: Array = pair[1]
			var m := []
			m.resize(14)
			m.fill(0.0)
			for r: Array in rs:
				for k in 14:
					m[k] += float(r[k]) if k != 10 else absf(float(r[k]))
			for k in 14:
				m[k] /= rs.size()
			lines.append("%-11s %-5s %6d %6.2f %6.2f %5.2f %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f %6.2f %5.1f %5.0f %6.2f" % [leg, pair[0], rs.size(),
					m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[12], m[13]])
	return "\n".join(lines)

func _finish() -> void:
	super._finish()
	if not barrows:
		print(profile_text())
		_write_profile()

func _write_profile() -> void:
	var f := FileAccess.open("user://bench_m4a_spikes_profile.txt", FileAccess.WRITE)
	f.store_string(profile_text() + "\n" + "\n".join(spikes) + "\n")
	f.close()

# --- The barrow leg (barrows=1) ------------------------------------------------------------------------------

func _start_barrows() -> void:
	_blevel = 0
	_b_load()

func _b_load() -> void:
	var fid: String = _b_floors[_blevel]
	world.player.state.find_waypoint(fid)
	await world.travel_to(fid)
	var z: Zone = world.current
	_b_route.clear()
	for m: Node3D in z.spawn_markers():
		_b_route.append(m.global_position)
	var place := z.place("Stair Down")
	if place:
		_b_route.append(place.global_position)
	print("BARROWS %s: %d points, %d enemies, busy %s" % [fid, _b_route.size(), world.crowd.enemies.size(), world._busy])
	_b_wp = 0
	_b_t = 0.0
	_b_wp_t = 0.0

func _barrow_process(delta: float, frame_ms: float) -> void:
	if _b_done or world == null or world._busy or _b_route.is_empty():
		return
	_b_t += delta
	if frame_ms > 0.0:
		var arr: PackedFloat32Array = _b_ms.get("barrows", PackedFloat32Array())
		arr.append(frame_ms)
		_b_ms["barrows"] = arr
	var hero := world.player
	var limit := 25.0 if quick else 150.0
	if _b_wp >= _b_route.size() or _b_t > limit:
		_blevel += 1
		if _blevel >= _b_floors.size():
			_b_done = true
			var r := M2.summarise("Barrows (3 floors)", _b_ms["barrows"])
			print("%-16s %6d %7.1f %7.2f %7.2f %7.2f %7.2f %6d %5d" % [r.leg, r.frames, r.fps_avg, r.ms_p50, r.ms_p95, r.ms_p99, r.ms_max, r.over_16_6, r.over_33])
			print(profile_text())
			_write_profile()
			world.queue_free()
			get_tree().quit()
			return
		_b_route.clear()
		_b_load()
		return
	_b_wp_t += delta
	var target := _b_route[_b_wp]
	if Overworld._flat_dist(hero.global_position, target) < 2.5 or _b_wp_t > 30.0:
		_b_wp += 1
		_b_wp_t = 0.0
		return
	var foe: Enemy = null
	var bd := 144.0
	for e in world.crowd.enemies:
		if e.alive and e.aggro:
			var d := e.global_position.distance_squared_to(hero.global_position)
			if d < bd:
				bd = d
				foe = e
	if foe and fmod(_b_t, 3.0) < 2.0:
		hero.path = PackedVector3Array()
		hero.lock_target = foe
		hero.skills.cast("clot_shards" if int(_b_t * 4.0) % 3 == 0 else "leech_bolt")
		return
	if hero.path.is_empty() or int(_b_wp_t * 60.0) % 60 == 0:
		hero.move_to(NavigationServer3D.map_get_closest_point(world.get_world_3d().navigation_map, target))
