extends "res://tools/tests/test_base.gd"
## The CPU bench runs a short measurement and prints its table; the GPU bench's logic (config loop, stats,
## the JSON and text summary) runs in quick mode. Headless, so its numbers mean nothing here: the real GPU
## numbers come from the owner's run of tools/bench/run_gpu_bench.sh. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_bench.tscn

func run() -> void:
	var b: Node = load("res://tools/bench/bench.gd").new()
	b.read_args = false
	b.quit_when_done = false
	b.count = 40
	b.preset = "c"
	b.frames = 90
	b.warmup = 60
	add_child(b)
	await b.finished
	for label in ["frame (main thread)", "process", "physics", "navigation", "animation", "avg skinned"]:
		check(b.table_text.contains(label), "the CPU bench table has a '%s' row" % label)
	check(b.result.count == 40 and b.result.frames == 90, "the CPU bench measured 40 enemies for 90 frames")
	check(b.result.ms.frame.avg > 0.0 and b.result.ms.frame.max >= b.result.ms.frame.p95, "the CPU bench stats are sane (avg %.2f ms)" % b.result.ms.frame.avg)
	b.queue_free()
	await frames(2)

	var gs: GDScript = load("res://tools/bench/gpu_bench.gd")
	check(gs.resolve_out_name("", true, false) == "bench_gpu_check" and gs.resolve_out_name("", false, true) == "bench_gpu_check",
			"GPU bench agent checks (quick or headless) write bench_gpu_check, not the owner's file")
	check(gs.resolve_out_name("bench_gpu", true, true) == "bench_gpu_check", "an agent check can't be pointed at the owner's bench_gpu file")
	check(gs.resolve_out_name("", false, false) == "bench_gpu", "the owner's windowed run writes bench_gpu")
	var g: Node = gs.new()
	g.read_args = false
	g.quit_when_done = false
	g.set_quick()
	g.out_name = "test_bench_gpu"   # never the owner's bench_gpu files
	add_child(g)
	await g.finished
	check(g.results.size() == 4, "the GPU bench ran every quick config (%d of 4)" % g.results.size())
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(g.json_path))
	check(data is Dictionary and data.results.size() == 4, "the GPU bench wrote its JSON")
	if data is Dictionary:
		for key in ["gpu", "renderer", "driver", "resolution", "vsync_off", "cpu", "display_server", "gpu_driver", "refresh_hz"]:
			check(data.info.has(key), "the GPU bench JSON records '%s'" % key)
		var r: Dictionary = data.results[0]
		check(r.fps_avg > 0.0 and r.fps_1pct_low > 0.0 and r.frames > 0, "the GPU bench computes fps and the 1%% low (%.0f / %.0f)" % [r.fps_avg, r.fps_1pct_low])
	var txt := FileAccess.get_file_as_string(g.txt_path)
	check(txt.contains("fps avg") and txt.contains("1% low") and txt.split("\n").size() >= 8, "the GPU bench wrote its paste-back summary")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.json_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.txt_path))
	check(not FileAccess.file_exists(g.json_path), "test bench files cleaned up")
