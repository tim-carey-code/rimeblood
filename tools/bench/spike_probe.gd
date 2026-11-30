extends "res://tools/bench/m4a_bench.gd"
## Perf probe (perf/world-frames): the M4a bench's own walk (same route, same fighting), logging every frame over
## `spike=` ms (default 20) with what happened in it: background zone steps (Overworld.load_log), bodies spawned,
## pipeline compilations (a real renderer only), the zones in. Never writes the owner's files (out=bench_m4a_spikes).
##   godot --headless --audio-driver Dummy --disable-vsync --path . res://tools/bench/spike_probe.tscn -- [quick=1] [spike=20]
## On a virtual display (lavapipe) every frame is slow, so use a higher spike= there and read the pipeline columns.
## Prints SPIKE lines, then the bench's table, and quits.

var spike_ms := 20.0
var _log_n := 0
var _enemies_n := 0
var _spawned_total := 0
var _pipe := {}
var spikes: Array = []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2 and kv[0] == "spike":
			spike_ms = float(kv[1])
	out_name = "bench_m4a_spikes"
	read_args = true
	super._ready()

func _pipelines() -> Dictionary:
	return {
		"canvas": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS),
		"mesh": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
		"surface": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
		"draw": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),
		"special": Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION),
	}

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var prev_last := _last_us
	var frame_ms := (t0 - prev_last) / 1000.0 if prev_last > 0 else 0.0
	super._process(delta)
	if world == null or not world.ready_done:
		return
	var self_ms := (Time.get_ticks_usec() - t0) / 1000.0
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
	if frame_ms > spike_ms and _leg >= 0:
		var leg: String = _legs[mini(_leg, _legs.size() - 1)]
		var pos := world.player.global_position
		var line := "SPIKE %7.2fms leg %-10s at %5.0f,%5.0f zone %-10s in %-28s enemies %3d (+%d) bench %.1fms crowd anim %.1f ai %.1f move %.1f nav %.1f pipelines %s | steps %s" % [
			frame_ms, leg, pos.x, pos.z, world.current.zone_id if world.current else "-", ",".join(world.zones.keys()), n, born,
			self_ms, world.crowd.anim_us / 1000.0, world.crowd.ai_us / 1000.0, world.crowd.move_us / 1000.0, world.crowd.nav_query_us / 1000.0, str(dp), " ".join(steps)]
		print(line)
		spikes.append(line)
