extends Node
## M2's performance check (GAME_PLAN.md §10, "Performance"; M2 "Tests: the pass rule with full lighting"), for the
## owner's machine: run tools/bench/run_m2_bench.sh (one window, V-Sync off, audio muted). The look-test square with
## its full night look (volumetric fog, two snow layers, the shadowed fire light, bloom, the grade, SSAO, the
## vignette) and its 20 Hollowed. A scripted hero walks from the fire to the end of the road fighting with Leech Bolt
## and Open Vein, then turns the Whiteout on (the road refills: the 20 Hollowed again) and walks back. Every frame is timed (wall clock). Pass: the
## 95th-percentile frame under 16.6 ms and no frame over 33 ms. Writes user://bench_m2.json and .txt and quits.
## The owner's save is never read or written (a fresh level-1 hero; Open Vein lent as in the square).
## User args after "--" (all optional): warmup=3 leg=45 out=bench_m2
##   quick=1 (agent check: short legs; never writes the owner's bench_m2 files)
##   clip=1 (the owner's 2-minute clip, with Godot's --write-movie: no overlay text, 6 s at the fire first, longer
##   fights, each leg walked to and fro for its full length; writes bench_m2_clip)

const L := preload("res://scripts/world/square_layout.gd")
const OWNER_OUT := "bench_m2"
const CHECK_OUT := "bench_m2_check"
const CLIP_OUT := "bench_m2_clip"
const P95_LIMIT := 16.6
const MAX_LIMIT := 33.0

var warmup := 3.0
var leg := 45.0                 ## s at most per leg (out at night, back in the Whiteout)
var out_name := ""
var quick := false
var clip := false               ## recording the clip: no overlay, and never the owner's result file
var fight_cycle := 4.0          ## s per walk-and-fight cycle: 2 walking, the rest fighting (the clip fights longer)
var read_args := true           ## false when a test embeds the bench and sets the fields itself
var quit_when_done := true
var results: Array = []
var summary_text := ""
var json_path := ""
var txt_path := ""
var square: Square

signal finished

var _label: Label
var _vp := RID()
var _phase := "load"            # load | warm | out | back | done
var _phase_t := 0.0
var _route: Array[Vector3] = []
var _wp := 0
var _wp_t := 0.0
var _act_t := 0.0
var _last_us := 0
var _started_us := 0
var _legs := {}                 ## leg name -> {draws, prims, gpu, cpu, enemies} (sums)
var _ms_out := PackedFloat32Array()   ## frame times per leg (packed arrays are values: kept as members)
var _ms_back := PackedFloat32Array()
var _kills0 := 0
var reached := {}               ## leg -> route points reached of the route's length (the hero really walked it)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in InputMap.get_actions():   # only the bench drives the hero
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	if read_args:
		for a in OS.get_cmdline_user_args():
			var kv := a.split("=", true, 1)
			if kv.size() != 2:
				continue
			match kv[0]:
				"warmup": warmup = float(kv[1])
				"leg": leg = float(kv[1])
				"out": out_name = kv[1]
				"quick":
					if kv[1] == "1":
						set_quick()
				"clip":
					clip = kv[1] == "1"
	var headless := DisplayServer.get_name() == "headless"
	out_name = CLIP_OUT if clip else resolve_out_name(out_name, quick, headless)
	if headless or clip:
		get_window().size = Vector2i(1920, 1080)
	if clip:
		warmup = maxf(warmup, 6.0)      # the clip opens on the square and the fire
		fight_cycle = 6.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	AudioServer.set_bus_mute(0, true)
	Tuning.whiteout = false
	square = load("res://scenes/main/square.tscn").instantiate()
	square.save_enabled = false
	square.load_on_start = false
	add_child(square)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 24)
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_label)
	_label.visible = not clip
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	_started_us = Time.get_ticks_usec()
	for p: Vector2 in L.ROAD:
		_route.append(Vector3(p.x, 0, p.y))
	_route.append(L.ROAD_END)

## Agent check: short legs (numbers meaningless).
func set_quick() -> void:
	quick = true
	warmup = 0.5
	leg = 4.0

static func resolve_out_name(requested: String, is_quick: bool, is_headless: bool) -> String:
	if requested == "":
		return CHECK_OUT if is_quick or is_headless else OWNER_OUT
	if requested == OWNER_OUT and (is_quick or is_headless):
		push_warning("m2_bench: a quick or headless check never writes %s; using %s" % [OWNER_OUT, CHECK_OUT])
		return CHECK_OUT
	return requested

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last_us) / 1000.0 if _last_us > 0 else 0.0
	_last_us = now
	_phase_t += delta
	match _phase:
		"load":
			if square.player and square.crowd and square.crowd.enemies.size() >= 20 and square.look:
				square.player.god = true
				_kills0 = square.crowd.kills
				_set_phase("warm")
		"warm":
			if _phase_t >= warmup:
				_wp = 0
				_set_phase("out")
		"out", "back":
			_record(_phase, ms)
			_drive(delta)
			var arrived := _wp >= _route.size()
			if arrived and clip and _phase_t < leg:
				_route.reverse()                  # the clip keeps walking to and fro until its leg is up
				_wp = 0
				arrived = false
			if arrived or _phase_t >= leg:
				_release()
				reached[_phase] = "%d/%d" % [mini(_wp, _route.size()), _route.size()]
				if _phase == "out":
					square.look.set_whiteout(true)
					square.reset_area()
					_route.reverse()
					_route.append(L.HERO_START)
					_wp = 0
					_set_phase("back")
				else:
					square.look.set_whiteout(false)
					_set_phase("done")
					_finish()
	_label.text = "Rimeblood M2 bench (the look-test square, full lighting)\n%s, %d fps\n%s Please don't touch anything; it closes itself." % [
		{"load": "loading", "warm": "warming up", "out": "night: walking the road", "back": "Whiteout: walking back", "done": "done"}[_phase],
		Engine.get_frames_per_second(), ("%.0f s left in this leg." % maxf(0.0, leg - _phase_t)) if _phase in ["out", "back"] else ""]

func _set_phase(p: String) -> void:
	_phase = p
	_phase_t = 0.0
	_wp_t = 0.0
	_act_t = 0.0

## Walk the route; every few seconds stop and fight the nearest Hollowed within reach: Leech Bolt, then Open Vein.
func _drive(delta: float) -> void:
	var hero := square.player
	if _wp >= _route.size():
		return
	_act_t += delta
	_wp_t += delta
	var target := _route[_wp]
	var to := Vector3(target.x - hero.global_position.x, 0, target.z - hero.global_position.z)
	if to.length() < 1.6 or _wp_t > 12.0:
		_wp += 1
		_wp_t = 0.0
		return
	var cycle := fmod(_act_t, fight_cycle)
	var foe := _nearest(14.0)
	if foe and cycle >= 2.0:
		hero.scripted_stick = Vector2.ZERO
		hero.scripted_aim = foe.global_position
		if cycle < 2.0 + (fight_cycle - 2.0) * 0.5:
			Input.action_release("skill_5")
			Input.action_press("skill_1")
		else:
			Input.action_release("skill_1")
			Input.action_press("skill_5")
		return
	_release()
	var dir := to.normalized()
	hero.scripted_stick = Vector2(dir.dot(square.rig.ground_right()), -dir.dot(square.rig.ground_forward())).normalized()

func _release() -> void:
	Input.action_release("skill_1")
	Input.action_release("skill_5")
	if square.player:
		square.player.scripted_stick = Vector2.ZERO
		square.player.scripted_aim = Vector3.INF

func _nearest(r: float) -> Enemy:
	var best: Enemy = null
	var bd := r * r
	for e in square.crowd.enemies:
		if not e.alive:
			continue
		var d := e.global_position.distance_squared_to(square.player.global_position)
		if d < bd:
			bd = d
			best = e
	return best

func _record(name: String, ms: float) -> void:
	if ms <= 0.0:
		return
	if not _legs.has(name):
		_legs[name] = {"draws": 0.0, "prims": 0.0, "gpu": 0.0, "cpu": 0.0, "enemies": 0.0}
	var g: Dictionary = _legs[name]
	if name == "out":
		_ms_out.append(ms)
	else:
		_ms_back.append(ms)
	g.draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	g.prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	g.gpu += RenderingServer.viewport_get_measured_render_time_gpu(_vp)
	g.cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu()
	g.enemies += square.crowd.enemies.size()

## p95, p99, max, frames over the limits, and the pass rule, for one list of frame times.
static func summarise(name: String, ms: PackedFloat32Array) -> Dictionary:
	var sorted := ms.duplicate()
	sorted.sort()
	var n := sorted.size()
	var total := 0.0
	var over_16 := 0
	var over_33 := 0
	for v in sorted:
		total += v
		if v > P95_LIMIT:
			over_16 += 1
		if v > MAX_LIMIT:
			over_33 += 1
	var pick := func(q: float) -> float: return sorted[clampi(int(ceil(n * q)) - 1, 0, n - 1)] if n > 0 else 0.0
	var avg := total / maxi(1, n)
	var p95: float = pick.call(0.95)
	var worst: float = sorted[n - 1] if n > 0 else 0.0
	return {"leg": name, "frames": n, "fps_avg": 1000.0 / avg if avg > 0.0 else 0.0, "ms_avg": avg,
		"ms_p50": pick.call(0.5), "ms_p95": p95, "ms_p99": pick.call(0.99), "ms_max": worst,
		"over_16_6": over_16, "over_33": over_33, "pass": n > 0 and p95 < P95_LIMIT and worst <= MAX_LIMIT}

func _finish() -> void:
	var all := PackedFloat32Array()
	for name: String in ["out", "back"]:
		if not _legs.has(name):
			continue
		var g: Dictionary = _legs[name]
		var ms: PackedFloat32Array = _ms_out if name == "out" else _ms_back
		all.append_array(ms)
		var r := summarise({"out": "night (out)", "back": "Whiteout (back)"}[name], ms)
		var n := maxi(1, ms.size())
		r.draws_avg = g.draws / n
		r.primitives_avg = g.prims / n
		r.gpu_ms_avg = g.gpu / n
		r.render_cpu_ms_avg = g.cpu / n
		r.enemies_avg = g.enemies / n
		results.append(r)
	var total := summarise("whole run", all)
	results.append(total)
	var size := get_viewport().get_visible_rect().size
	var info := {
		"godot": Engine.get_version_info().string, "renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(), "gpu": RenderingServer.get_video_adapter_name(),
		"cpu": OS.get_processor_name(), "os": OS.get_name() + " " + OS.get_version(),
		"resolution": "%dx%d" % [size.x, size.y], "display_server": DisplayServer.get_name(),
		"vsync_off": DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED,
		"date": Time.get_datetime_string_from_system(), "wall_seconds": (Time.get_ticks_usec() - _started_us) / 1e6,
		"kills": square.crowd.kills - _kills0, "route_out": reached.get("out", "-"), "route_back": reached.get("back", "-"), "decals": square.feedback.decals_placed, "quick": quick,
	}
	var lines: Array[String] = []
	lines.append("Rimeblood M2 bench (look-test square, full lighting), %s" % info.date)
	lines.append("Godot %s | %s (%s) | GPU: %s | %s | V-Sync %s | %s" % [info.godot, info.renderer, info.driver,
		info.gpu, info.resolution, "off" if info.vsync_off else "ON", info.display_server])
	lines.append("CPU: %s | %s | %d kills, %d blood decals, route points out %s, back %s | output %s" % [info.cpu, info.os,
		info.kills, info.decals, info.route_out, info.route_back, out_name])
	lines.append("%-16s %6s %7s %7s %7s %7s %7s %6s %5s %6s %7s %s" % ["leg", "frames", "fps avg", "ms p50", "ms p95",
		"ms p99", "ms max", ">16.6", ">33", "draws", "gpu ms", "pass"])
	for r: Dictionary in results:
		lines.append("%-16s %6d %7.1f %7.2f %7.2f %7.2f %7.2f %6d %5d %6s %7s %s" % [r.leg, r.frames, r.fps_avg, r.ms_p50,
			r.ms_p95, r.ms_p99, r.ms_max, r.over_16_6, r.over_33, ("%.0f" % r.draws_avg) if r.has("draws_avg") else "",
			("%.2f" % r.gpu_ms_avg) if r.has("gpu_ms_avg") else "", "PASS" if r.pass else "FAIL"])
	lines.append("Pass rule (GAME_PLAN §10): 95th-percentile frame under %.1f ms and no frame over %.0f ms. Result: %s" % [
		P95_LIMIT, MAX_LIMIT, "PASS" if total.pass else "FAIL"])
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
	print("M2_BENCH_JSON " + ProjectSettings.globalize_path(json_path))
	print("M2_BENCH_TXT " + ProjectSettings.globalize_path(txt_path))
	finished.emit()
	if quit_when_done:
		square.queue_free()
		get_tree().quit()
