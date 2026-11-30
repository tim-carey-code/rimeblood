extends Node
## M4a's performance check (GAME_PLAN.md §10 "Performance", §11 M4 "cross the Drift Road -> Blackpine edge without a
## pause"), for the owner's machine: run tools/bench/run_m4a_bench.sh (one window, V-Sync off, audio muted).
## The world as the game plays it (the night look in every zone, the packs, drops) with a fresh, never-saved hero who
## cannot die: he walks Saltwick Hold from the fire to the gate, the whole of Drift Road fighting on the way, over the
## bridge into Blackpine Wood while it loads in the background, and on to Blackpine's waypoint. Every frame is timed
## (wall clock) per leg; the 60 m either side of the bridge are also timed on their own ("edge"). Pass (§10): the
## 95th-percentile frame under 16.6 ms and no frame over 33 ms. Writes user://bench_m4a.json and .txt and quits.
## User args after "--": quick=1 (agent check: the legs cut short; never writes the owner's files), out=<name>.

const M2 := preload("res://tools/bench/m2_bench.gd")
const OWNER_OUT := "bench_m4a"
const CHECK_OUT := "bench_m4a_check"
const BRIDGE := Vector3(-34, 0, -480)
const EDGE_SPAN := 60.0

var quick := false
var out_name := ""
var read_args := true
var quit_when_done := true
var results: Array = []
var summary_text := ""
var txt_path := ""
var json_path := ""
var world: Overworld
var reached := {}                     ## leg -> "points reached / route length"
var crossed := false

signal finished

var _label: Label
var _vp := RID()
var _legs := ["saltwick", "drift_road", "blackpine"]
var _leg := -1
var _route: Array[Vector3] = []
var _wp := 0
var _wp_t := 0.0
var _leg_t := 0.0
var _last_us := 0
var _started_us := 0
var _ms := {}                         ## leg -> PackedFloat32Array
var _stats := {}                      ## leg -> {draws, gpu, enemies, frames}
var _warm := 2.0
var _expect := "1920x1080"        ## expect=WxH: the window size this run must render at
var _win_sizes := {}                  ## real window sizes seen on recorded frames
## Part 2 diagnostics (perf/world-frames): each recorded frame's game CPU (the process callbacks, first node to last,
## plus this frame's physics callbacks), the render CPU and the GPU time Godot measures (both of a frame a little
## earlier). Printed under the table; they change neither the route, the table nor the pass rule.
var _diag := {}                       ## leg -> Array of [frame ms, game cpu ms, render cpu ms, gpu ms, gpu frame ms, gpu pre ms]
var _rd: RenderingDevice
var _d_first := 0
var _d_phys := 0
var _d_phys_first := 0
var _d_prev := 0

class _Mark extends Node:
	var bench: Node
	var last := false
	func _process(_d: float) -> void:
		bench.call("_diag_mark", last)
	func _physics_process(_d: float) -> void:
		bench.call("_diag_phys", last)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in InputMap.get_actions():
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	if read_args:
		for a in OS.get_cmdline_user_args():
			var kv := a.split("=", true, 1)
			if kv.size() == 2 and kv[0] == "quick" and kv[1] == "1":
				quick = true
			elif kv.size() == 2 and kv[0] == "out":
				out_name = kv[1]
			elif kv.size() == 2 and kv[0] == "expect":
				_expect = kv[1]
			elif kv.size() == 2 and kv[0] == "tune":
				_tune(kv[1])
	var headless := DisplayServer.get_name() == "headless"
	if out_name == "" or ((quick or headless) and out_name == OWNER_OUT):
		out_name = CHECK_OUT if quick or headless else OWNER_OUT
	if headless:
		get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Tuning.hit_stop = false
	Tuning.whiteout = false
	world = load("res://scenes/main/world.tscn").instantiate()
	world.save_enabled = false
	world.load_on_start = false
	add_child(world)
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	for last: bool in [false, true]:
		var m := _Mark.new()
		m.bench = self
		m.last = last
		m.name = "DiagLast" if last else "DiagFirst"
		m.process_priority = 1000000 if last else -1000000
		m.process_physics_priority = 1000000 if last else -1000000
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(m)
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 140)
	_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(_label)
	_started_us = Time.get_ticks_usec()

func _route_for(leg: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	match leg:
		"saltwick":
			out = [Vector3(12, 0, 0), Vector3(23, 0, -9), Vector3(23, 0, -30), Vector3(23, 0, -44)]
		"drift_road", "blackpine":
			var lay: ZoneLayout = load("res://scripts/world/zones/%s_layout.gd" % leg).new()
			for c: Array in lay.centre:
				out.append(Vector3(c[0], 0, c[1]))
			if leg == "blackpine":
				var cut := 0
				for i in out.size():
					if Overworld._flat_dist(out[i], Vector3(lay.waypoint.x, 0, lay.waypoint.y)) < 25.0:
						cut = i
						break
				out = out.slice(0, cut)
				out.append(Vector3(lay.waypoint.x, 0, lay.waypoint.y + 1.0))
	return out

func _start_leg(i: int) -> void:
	_leg = i
	_wp = 0
	_wp_t = 0.0
	_leg_t = 0.0
	var leg: String = _legs[i]
	_route = _route_for(leg)
	if quick:
		# The agent check: start each leg near its end, and the road leg just before the bridge.
		var keep := 3 if leg != "drift_road" else 4
		_route = _route.slice(maxi(0, _route.size() - keep))
		world.put_hero(world.crowd.ground(NavigationServer3D.map_get_closest_point(world.get_world_3d().navigation_map, _route[0])))
	_ms[leg] = PackedFloat32Array()
	_stats[leg] = {"draws": 0.0, "gpu": 0.0, "enemies": 0.0}
	if not _ms.has("edge"):
		_ms["edge"] = PackedFloat32Array()
		_stats["edge"] = {"draws": 0.0, "gpu": 0.0, "enemies": 0.0}

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last_us) / 1000.0 if _last_us > 0 else 0.0
	_last_us = now
	if world == null or not world.ready_done:
		return
	if _leg < 0:
		world.player.god = true
		_warm -= delta
		if _warm <= 0.0:
			_start_leg(0)
		return
	if _leg >= _legs.size():
		return
	var leg: String = _legs[_leg]
	_leg_t += delta
	if ms > 0.0 and not world._busy:
		var ws := get_window().size
		_win_sizes["%dx%d" % [ws.x, ws.y]] = true
		_record(leg, ms)
		if Overworld._flat_dist(world.player.global_position, BRIDGE) < EDGE_SPAN:
			_record("edge", ms)
	if world.current and world.current.zone_id == "blackpine":
		crossed = true
	_drive(delta)
	var limit := 25.0 if quick else 600.0
	if _wp >= _route.size() or _leg_t > limit:
		reached[leg] = "%d/%d" % [mini(_wp, _route.size()), _route.size()]
		if _leg + 1 < _legs.size():
			_start_leg(_leg + 1)
		else:
			_leg += 1
			_finish()
	_label.text = "Rimeblood M4a bench (Saltwick -> Drift Road -> Blackpine Wood)\n%s, %d fps\nPlease don't touch anything; it closes itself." % [
		leg if _leg < _legs.size() else "done", Engine.get_frames_per_second()]

## Walk the route; fight whatever is awake within 12 m (Leech Bolt, Clot Shards) without stopping for long.
func _drive(delta: float) -> void:
	var hero := world.player
	if _wp >= _route.size():
		return
	_wp_t += delta
	var target := _route[_wp]
	if Overworld._flat_dist(hero.global_position, target) < 2.5 or _wp_t > 40.0:
		_wp += 1
		_wp_t = 0.0
		return
	var foe: Enemy = null
	var bd := 144.0
	for e in world.crowd.enemies:
		if e.alive and e.aggro:
			var d := e.global_position.distance_squared_to(hero.global_position)
			if d < bd:
				bd = d
				foe = e
	if foe and fmod(_leg_t, 3.0) < 2.0:
		hero.path = PackedVector3Array()
		hero.lock_target = foe
		hero.skills.cast("clot_shards" if int(_leg_t * 4.0) % 3 == 0 else "leech_bolt")
		return
	if hero.path.is_empty() or int(_wp_t * 60.0) % 60 == 0:
		hero.move_to(NavigationServer3D.map_get_closest_point(world.get_world_3d().navigation_map, target))

func _record(leg: String, ms: float) -> void:
	var arr: PackedFloat32Array = _ms[leg]      # packed arrays are values: append and put back
	arr.append(ms)
	_ms[leg] = arr
	var g: Dictionary = _stats[leg]
	g.draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	g.gpu += RenderingServer.viewport_get_measured_render_time_gpu(_vp)
	g.enemies += world.crowd.enemies.size()

## tune=<name>:<value>[,<name>:<value>]: Tuning values for an A/B run (perf part 2: hostile_leash_m, lod_near ...).
## Printed with the results; the route and the pass rule are unchanged.
var tuned := {}
func _tune(spec: String) -> void:
	for pair in spec.split(",", false):
		var nv := pair.split(":", true, 1)
		if nv.size() != 2 or not (nv[0] in Tuning):
			push_error("m4a_bench: unknown tune %s" % pair)
			continue
		var cur: Variant = Tuning.get(nv[0])
		var v: Variant = nv[1]
		match typeof(cur):
			TYPE_BOOL:
				v = nv[1] in ["1", "true", "on"]
			TYPE_INT:
				v = int(nv[1])
			TYPE_FLOAT:
				v = float(nv[1])
		Tuning.set(nv[0], v)
		tuned[nv[0]] = v

func _diag_phys(last: bool) -> void:
	var now := Time.get_ticks_usec()
	if last:
		_d_phys += now - _d_phys_first
	else:
		_d_phys_first = now

func _diag_mark(last: bool) -> void:
	var now := Time.get_ticks_usec()
	if not last:
		_d_first = now
		# A GPU timestamp at the head of the frame: with the viewport's own (vp_begin/vp_end) it gives the whole frame's
		# GPU time, including the work Godot does before the viewport (skinning, particles), which the viewport's
		# measured GPU time leaves out.
		if _rd == null and DisplayServer.get_name() != "headless":
			_rd = RenderingServer.get_rendering_device()
		if _rd:
			_rd.capture_timestamp("bench_frame")
		return
	var frame := (now - _d_prev) / 1000.0 if _d_prev > 0 else 0.0
	_d_prev = now
	var game := (now - _d_first + _d_phys) / 1000.0
	_d_phys = 0
	if world == null or not world.ready_done or world._busy or _leg < 0 or _leg >= _legs.size() or frame <= 0.0:
		return
	var leg: String = _legs[_leg]
	if not _diag.has(leg):
		_diag[leg] = []
	var gpu_frame := 0.0
	var gpu_pre := 0.0
	if _rd:
		var t0 := -1
		var tb := -1
		var te := -1
		for i in _rd.get_captured_timestamps_count():
			var nm := _rd.get_captured_timestamp_name(i)
			if nm == "bench_frame":
				t0 = _rd.get_captured_timestamp_gpu_time(i)
			elif nm.begins_with("vp_begin") and tb < 0:
				tb = _rd.get_captured_timestamp_gpu_time(i)
			elif nm.begins_with("vp_end"):
				te = _rd.get_captured_timestamp_gpu_time(i)
		if t0 >= 0 and te > t0:
			gpu_frame = (te - t0) / 1e6
			gpu_pre = maxf(0.0, (tb - t0) / 1e6) if tb >= 0 else 0.0
	(_diag[leg] as Array).append([frame, game, RenderingServer.viewport_get_measured_render_time_cpu(_vp),
			RenderingServer.viewport_get_measured_render_time_gpu(_vp), gpu_frame, gpu_pre])

## Per leg: p50 / p95 / max of the game CPU, render CPU and GPU, and on the frames over 33 ms their means.
func diag_lines() -> Array[String]:
	var out: Array[String] = ["Where the time goes (ms, p50 / p95 / max; GPU and render CPU are Godot's measures):"]
	for leg: String in ["saltwick", "drift_road", "blackpine"]:
		var rows: Array = _diag.get(leg, [])
		if rows.is_empty():
			continue
		var cols := []
		for k in 6:
			var a := PackedFloat32Array()
			for r: Array in rows:
				if k < 4 or float(r[4]) > 0.0:       # the whole-frame GPU columns: only frames whose timestamps were read
					a.append(float(r[k]))
			if a.is_empty():
				a.append(0.0)
			a.sort()
			cols.append(a)
		var q := func(a: PackedFloat32Array, f: float) -> float: return a[clampi(int(ceil(a.size() * f)) - 1, 0, a.size() - 1)]
		var slow := rows.filter(func(r: Array) -> bool: return float(r[0]) > 33.0)
		var sm := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var timed := 0
		for r: Array in slow:
			for k in 6:
				if k < 4 or float(r[4]) > 0.0:
					sm[k] += float(r[k])
			if float(r[4]) > 0.0:
				timed += 1
		for k in 6:
			sm[k] /= maxf(1.0, slow.size() if k < 4 else timed)
		var f3 := func(c: int) -> String: return "%5.2f / %5.2f / %6.2f" % [q.call(cols[c], 0.5), q.call(cols[c], 0.95), cols[c][cols[c].size() - 1]]
		out.append("%-16s game cpu %s | render cpu %s | gpu (viewport) %s | gpu (whole frame) %s, of it before the viewport (skinning, particles) %s" % [
			{"saltwick": "Saltwick Hold", "drift_road": "Drift Road", "blackpine": "Blackpine Wood"}[leg], f3.call(1), f3.call(2), f3.call(3), f3.call(4), f3.call(5)])
		out.append("%-16s frames over 33 ms: %d; on them, means: frame %.1f, game cpu %.1f, render cpu %.1f, gpu (viewport) %.1f, gpu (whole frame) %.1f, before the viewport %.1f" % [
			"", slow.size(), sm[0], sm[1], sm[2], sm[3], sm[4], sm[5]])
	return out

func _finish() -> void:
	var all := PackedFloat32Array()
	for leg: String in ["saltwick", "drift_road", "blackpine", "edge"]:
		var ms: PackedFloat32Array = _ms.get(leg, PackedFloat32Array())
		if leg != "edge":
			all.append_array(ms)
		var r := M2.summarise({"saltwick": "Saltwick Hold", "drift_road": "Drift Road", "blackpine": "Blackpine Wood", "edge": "edge (bridge)"}[leg], ms)
		var n := maxi(1, ms.size())
		r.draws_avg = float(_stats[leg].draws) / n
		r.gpu_ms_avg = float(_stats[leg].gpu) / n
		r.enemies_avg = float(_stats[leg].enemies) / n
		results.append(r)
	var total := M2.summarise("whole run", all)
	results.append(total)
	var size := get_viewport().get_visible_rect().size
	var info := {
		"godot": Engine.get_version_info().string, "renderer": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(), "resolution": "%dx%d" % [size.x, size.y],
		"display_server": DisplayServer.get_name(), "vsync_off": DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED,
		"date": Time.get_datetime_string_from_system(), "wall_seconds": (Time.get_ticks_usec() - _started_us) / 1e6,
		"kills": world.crowd.kills, "level": world.player.state.level, "fades": world.fades, "crossed": crossed, "routes": reached, "quick": quick,
		"window": ",".join(_win_sizes.keys()), "window_expected": _expect,
		"window_ok": _win_sizes.size() == 1 and _win_sizes.has(_expect), "tuned": tuned,
	}
	var lines: Array[String] = []
	lines.append("Rimeblood M4a bench (the road out: Saltwick -> Drift Road -> Blackpine Wood), %s" % info.date)
	lines.append("Godot %s | %s | GPU: %s | %s | V-Sync %s | %s" % [info.godot, info.renderer, info.gpu, info.resolution,
		"off" if info.vsync_off else "ON", info.display_server])
	lines.append("CPU: %s | %d kills, hero level %d | crossed the bridge: %s, edge fades: %d | routes %s | output %s" % [info.cpu,
		info.kills, info.level, "yes" if crossed else "NO", info.fades, str(reached), out_name])
	if not tuned.is_empty():
		lines.append("Tuning changed for this run: %s" % str(tuned))
	lines.append("%-16s %6s %7s %7s %7s %7s %7s %6s %5s %6s %7s %s" % ["leg", "frames", "fps_avg", "p50_ms", "p95_ms",
		"p99_ms", "max_ms", ">16.6", ">33", "draws", "gpu_ms", "pass"])
	for r: Dictionary in results:
		lines.append("%-16s %6d %7.1f %7.2f %7.2f %7.2f %7.2f %6d %5d %6s %7s %s" % [r.leg, r.frames, r.fps_avg, r.ms_p50,
			r.ms_p95, r.ms_p99, r.ms_max, r.over_16_6, r.over_33, ("%.0f" % r.draws_avg) if r.has("draws_avg") else "",
			("%.2f" % r.gpu_ms_avg) if r.has("gpu_ms_avg") else "", "PASS" if r.pass else "FAIL"])
	var edge: Dictionary = results[3]
	lines.append("Pass rule (GAME_PLAN §10): 95th-percentile frame under 16.6 ms and no frame over 33 ms. Whole run: %s. The edge (§11 M4: no pause crossing Drift Road -> Blackpine Wood): %s" % [
		"PASS" if total.pass else "FAIL", "PASS" if edge.pass and crossed and world.fades == 0 else "FAIL"])
	lines.append("Real window size (every recorded frame): %s, expected %s: %s" % [info.window, _expect,
		"VALID" if info.window_ok else "INVALID RUN, the numbers are not comparable"])
	lines.append_array(diag_lines())
	summary_text = "\n".join(lines)
	json_path = "user://%s.json" % out_name
	txt_path = "user://%s.txt" % out_name
	var f := FileAccess.open(json_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"info": info, "results": results}, "  "))
	f.close()
	f = FileAccess.open(txt_path, FileAccess.WRITE)
	f.store_string(summary_text + "\n")
	f.close()
	print(summary_text)
	print("M4A_BENCH_JSON " + ProjectSettings.globalize_path(json_path))
	print("M4A_BENCH_TXT " + ProjectSettings.globalize_path(txt_path))
	finished.emit()
	if quit_when_done:
		world.queue_free()
		get_tree().quit()
