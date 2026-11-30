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
		"window_ok": _win_sizes.size() == 1 and _win_sizes.has(_expect),
	}
	var lines: Array[String] = []
	lines.append("Rimeblood M4a bench (the road out: Saltwick -> Drift Road -> Blackpine Wood), %s" % info.date)
	lines.append("Godot %s | %s | GPU: %s | %s | V-Sync %s | %s" % [info.godot, info.renderer, info.gpu, info.resolution,
		"off" if info.vsync_off else "ON", info.display_server])
	lines.append("CPU: %s | %d kills, hero level %d | crossed the bridge: %s, edge fades: %d | routes %s | output %s" % [info.cpu,
		info.kills, info.level, "yes" if crossed else "NO", info.fades, str(reached), out_name])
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
