extends Node
## M0 GPU bench, for the owner's machine (run tools/bench/run_gpu_bench.sh; it opens one window, V-Sync off,
## audio muted). Runs every enemy count under each crowd preset for a fixed time with the full look on
## (volumetric fog, snow, the shadowed fire light), shows a counter, then writes user://bench_gpu.json and
## user://bench_gpu.txt (a short summary to paste back) and quits.
## User args after "--" (all optional): seconds=8 warmup=2 counts=50,100,150,250 presets=a,b,c out=bench_gpu
##   quick=1 (agent check: 2 configs, under a second each) enemy=skeleton_minion (C0: any data/enemies/<family>; a comma
##   list runs each count and preset with every family in turn, so an A/B shares the GPU's clocks) repeat=1

const COUNTS := [50, 100, 150, 250]
const PRESETS := ["a", "b", "c"]

var seconds := 8.0
var warmup := 2.0
var counts: Array = COUNTS.duplicate()
var presets: Array = PRESETS.duplicate()
## Output file name in user://. Empty = "bench_gpu" for the owner's real run, "bench_gpu_check" for quick or
## headless agent checks. Agent checks never write "bench_gpu" (the owner's result).
var out_name := ""
var quick := false
var enemies: Array = [""]     ## C0: families from data/enemies/ in place of the arena's minion ("" = the arena's)
var repeat := 1               ## C0: run the whole matrix this many times (an A/B on a GPU whose clocks wander)
const OWNER_OUT := "bench_gpu"
const CHECK_OUT := "bench_gpu_check"
var results: Array = []
var summary_text := ""
var read_args := true        ## false when a test embeds the bench and sets the fields itself
var quit_when_done := true
var json_path := ""
var txt_path := ""

signal finished

var _label: Label
var _arena: Arena
var _cfg := 0
var _configs: Array = []
var _phase := ""           # "warm" | "measure"
var _phase_left := 0.0
var _frame_ms := PackedFloat32Array()
var _draws := 0.0
var _prims := 0.0
var _objects := 0.0
var _cpu_proc := 0.0
var _render_cpu := 0.0
var _gpu := 0.0
var _gpu_frame := 0.0      ## C0: GPU time from the frame's start (skinning, particles) to the viewport's end
var _gpu_frame_n := 0
var _rd: RenderingDevice
var _vp := RID()
var _skinned := 0.0
var _vat := 0.0
var _last_us := 0
var _t := 0.0
var _started_us := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in InputMap.get_actions():   # only the bench drives the player
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(action, e)
	if read_args:
		_parse_args(OS.get_cmdline_user_args())
	var headless := DisplayServer.get_name() == "headless"
	out_name = resolve_out_name(out_name, quick, headless)
	if headless:
		get_window().size = Vector2i(1920, 1080)   # headless windows are 64x64; keep the game's 16:9 view
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	AudioServer.set_bus_mute(0, true)
	Tuning.enemy_health = 160.0
	for r in repeat:
		for c in counts:
			for p in presets:
				for e in enemies:
					_configs.append({"count": int(c), "preset": String(p), "enemy": String(e)})
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 24)
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_label)
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	if not headless:
		_rd = RenderingServer.get_rendering_device()
		RenderingServer.frame_pre_draw.connect(func() -> void: _rd.capture_timestamp("c0_bf"))
	_started_us = Time.get_ticks_usec()
	_start_config()

func _parse_args(args: PackedStringArray) -> void:
	for a in args:
		var kv := a.split("=", true, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"seconds": seconds = float(kv[1])
			"warmup": warmup = float(kv[1])
			"counts": counts = Array(kv[1].split(",")).map(func(s: String) -> int: return int(s))
			"presets": presets = Array(kv[1].split(","))
			"out": out_name = kv[1]
			"enemy": enemies = Array(kv[1].split(","))
			"repeat": repeat = maxi(1, int(kv[1]))
			"quick":
				if kv[1] == "1":
					set_quick()

func _driver_text() -> String:
	var parts := Array(OS.get_video_adapter_driver_info()).filter(func(p: String) -> bool: return p.strip_edges() != "")
	return " ".join(parts) if parts.size() > 0 else "unknown"

## Monitor refresh rate in Hz, or 0 when the display server cannot tell (headless, Xvfb).
func _refresh_hz() -> float:
	var hz := DisplayServer.screen_get_refresh_rate()
	return hz if is_finite(hz) and hz > 0.0 else 0.0

## The output name: agent checks (quick or headless) never write the owner's result file.
static func resolve_out_name(requested: String, is_quick: bool, is_headless: bool) -> String:
	if requested == "":
		return CHECK_OUT if is_quick or is_headless else OWNER_OUT
	if requested == OWNER_OUT and (is_quick or is_headless):
		push_warning("gpu_bench: a quick or headless check never writes %s; using %s" % [OWNER_OUT, CHECK_OUT])
		return CHECK_OUT
	return requested

## Agent check: two configs, under a second each.
func set_quick() -> void:
	quick = true
	seconds = 0.5
	warmup = 0.25
	counts = [50, 150]
	presets = ["a", "c"]

var _burst_cd := 0.0

func _start_config() -> void:
	if _arena:
		_arena.queue_free()
		_arena = null
		await get_tree().process_frame
	var cfg: Dictionary = _configs[_cfg]
	_arena = load("res://scenes/main/arena.tscn").instantiate()
	_arena.auto_spawn = false
	_arena.atmosphere = true
	_arena.with_ui = false
	add_child(_arena)
	await _arena.navigation_ready()
	_arena.player.god = true
	Tuning.hit_stop = false
	_arena.crowd.respawn = true
	_arena.crowd.spawn_ring = Vector2(3.0, 30.0)   # the mob is there from the first frame, even at low fps
	if cfg.enemy != "":
		_arena.crowd.def = load("res://data/enemies/%s.tres" % cfg.enemy)
	_arena.crowd.set_preset(cfg.preset)
	_arena.crowd.spawn(cfg.count)
	_frame_ms = PackedFloat32Array()
	_draws = 0.0
	_prims = 0.0
	_objects = 0.0
	_cpu_proc = 0.0
	_render_cpu = 0.0
	_gpu = 0.0
	_gpu_frame = 0.0
	_gpu_frame_n = 0
	_skinned = 0.0
	_vat = 0.0
	_phase = "warm"
	_phase_left = warmup
	_last_us = 0

func _process(delta: float) -> void:
	if _phase == "" or not _arena:
		return
	_t += delta
	_arena.player.scripted_stick = Vector2(cos(_t * 0.5), sin(_t * 0.5)) * 0.4
	_burst_cd -= delta
	if _burst_cd <= 0.0:
		_burst_cd = Tuning.skill_cooldown
		_arena.skill.cast(_arena.player.global_position)
	var now := Time.get_ticks_usec()
	var ms := (now - _last_us) / 1000.0 if _last_us > 0 else 0.0
	_last_us = now
	_phase_left -= delta
	if _phase == "measure" and ms > 0.0:
		_frame_ms.append(ms)
		_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		_cpu_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_render_cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu()
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(_vp)
		_read_gpu_frame()
		_skinned += _arena.crowd.skinned_count
		_vat += _arena.crowd.vat_drawn
	var cfg: Dictionary = _configs[_cfg]
	_label.text = "Rimeblood GPU bench  %d / %d\n%d enemies, crowd %s\n%d fps\n%s %.0f s left. Please don't touch anything; it closes itself." % [
		_cfg + 1, _configs.size(), cfg.count, _arena.crowd.describe(), Engine.get_frames_per_second(),
		"warming up," if _phase == "warm" else "measuring,", maxf(0.0, _phase_left)]
	if _phase_left > 0.0:
		return
	if _phase == "warm":
		_phase = "measure"
		_phase_left = seconds
		return
	_phase = ""
	results.append(_summarise(cfg))
	_cfg += 1
	if _cfg < _configs.size():
		_start_config()
	else:
		_finish()

## The last GPU frame read back: our "c0_bf" (before skinning, at frame_pre_draw) to the viewport's end.
func _read_gpu_frame() -> void:
	if _rd == null:
		return
	var t0 := -1
	var te := -1
	for i in _rd.get_captured_timestamps_count():
		var nm := _rd.get_captured_timestamp_name(i)
		if nm == "c0_bf":
			t0 = _rd.get_captured_timestamp_gpu_time(i)
		elif nm.begins_with("vp_end"):
			te = _rd.get_captured_timestamp_gpu_time(i)
	if t0 >= 0 and te > t0:
		_gpu_frame += (te - t0) / 1e6
		_gpu_frame_n += 1

func _summarise(cfg: Dictionary) -> Dictionary:
	var n := maxi(1, _frame_ms.size())
	var sorted := _frame_ms.duplicate()
	sorted.sort()
	var total := 0.0
	for v in sorted:
		total += v
	var worst := maxi(1, int(ceil(n * 0.01)))
	var worst_total := 0.0
	for i in worst:
		worst_total += sorted[sorted.size() - 1 - i] if sorted.size() > 0 else 0.0
	var avg_ms := total / n
	return {
		"count": cfg.count, "preset": cfg.preset, "enemy": cfg.enemy, "frames": _frame_ms.size(),
		"fps_avg": 1000.0 / avg_ms if avg_ms > 0.0 else 0.0,
		"fps_1pct_low": 1000.0 / (worst_total / worst) if worst_total > 0.0 else 0.0,
		"frame_ms_avg": avg_ms,
		"frame_ms_p99": sorted[mini(sorted.size() - 1, int(ceil(n * 0.99)) - 1)] if sorted.size() > 0 else 0.0,
		"draw_calls_avg": _draws / n, "primitives_avg": _prims / n, "objects_avg": _objects / n,
		"cpu_process_ms_1s_max_avg": _cpu_proc / n,
		"render_cpu_ms_avg": _render_cpu / n, "gpu_ms_avg": _gpu / n,
		"gpu_frame_ms_avg": _gpu_frame / maxi(1, _gpu_frame_n), "skinned_avg": _skinned / n, "vat_avg": _vat / n,
	}

func _finish() -> void:
	var size := get_viewport().get_visible_rect().size
	var info := {
		"godot": Engine.get_version_info().string,
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"gpu_api": RenderingServer.get_video_adapter_api_version(),
		"cpu": OS.get_processor_name(),
		"os": OS.get_name() + " " + OS.get_version(),
		"resolution": "%dx%d" % [size.x, size.y],
		"display_server": DisplayServer.get_name(),
		"gpu_driver": _driver_text(),
		"refresh_hz": _refresh_hz(),
		"vsync_off": DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED,
		"seconds_per_config": seconds,
		"date": Time.get_datetime_string_from_system(),
		"wall_seconds": (Time.get_ticks_usec() - _started_us) / 1e6,
	}
	var lines: Array[String] = []
	lines.append("Rimeblood M0 GPU bench, %s" % info.date)
	lines.append("Godot %s | %s (%s) | GPU: %s (%s, API %s) | %s | V-Sync %s" % [info.godot, info.renderer,
		info.driver, info.gpu, info.gpu_vendor, info.gpu_api, info.resolution, "off" if info.vsync_off else "ON"])
	lines.append("Display: %s | driver %s | %s | output %s" % [info.display_server, info.gpu_driver,
		("%.0f Hz" % info.refresh_hz) if info.refresh_hz > 0.0 else "refresh rate unknown", out_name])
	lines.append("CPU: %s | %s | fog, snow, fire light on | %.1f s per config" % [info.cpu, info.os, seconds])
	lines.append("%7s %6s %8s %7s %8s %8s %8s %8s %9s %6s %13s" % ["enemies", "preset", "fps avg", "1% low", "ms avg",
		"ms p99", "rend cpu", "gpu ms", "gpu frame", "draws", "skinned/VAT drawn"]
		+ (" tris(k) enemy" if enemies != [""] else ""))
	for r: Dictionary in results:
		lines.append("%7d %6s %8.1f %7.1f %8.2f %8.2f %8.2f %8.2f %9.2f %6.0f %6.0f/%-6.0f" % [r.count, r.preset, r.fps_avg,
			r.fps_1pct_low, r.frame_ms_avg, r.frame_ms_p99, r.render_cpu_ms_avg, r.gpu_ms_avg, r.gpu_frame_ms_avg,
			r.draw_calls_avg, r.skinned_avg, r.vat_avg] + (" %7.0f %s" % [r.primitives_avg / 1000.0, r.enemy] if enemies != [""] else ""))
	lines.append("presets: a = AnimationPlayer per enemy, b = a + LOD, c = b + vertex-animated far tier;")
	lines.append("rend cpu = Godot's CPU time to build the frame for the GPU; gpu ms = GPU time for the viewport;")
	lines.append("gpu frame = GPU time from the frame's start to the viewport's end (adds the skinning pass)")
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
	print("GPU_BENCH_JSON " + ProjectSettings.globalize_path(json_path))
	print("GPU_BENCH_TXT " + ProjectSettings.globalize_path(txt_path))
	if _arena:
		_arena.queue_free()
		_arena = null
	finished.emit()
	if quit_when_done:
		get_tree().quit()
