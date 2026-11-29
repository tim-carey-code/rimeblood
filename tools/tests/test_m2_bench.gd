extends "res://tools/tests/test_base_m2.gd"
## M2's performance check (tools/bench/run_m2_bench.sh, the pass rule with full lighting): its logic, headless. The
## numbers mean nothing here (dummy renderer); they come from the owner's run. The bench runs the square with the
## night look on, walks a scripted hero the whole road out at night and back in the Whiteout fighting with Leech Bolt
## and Open Vein, times every frame, applies the §10 rule (p95 under 16.6 ms, no frame over 33 ms) and writes its
## summary, never to the owner's bench_m2 files and never touching the save. Run:
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/tests/test_m2_bench.tscn

const BenchScript := preload("res://tools/bench/m2_bench.gd")

func run() -> void:
	check(BenchScript.resolve_out_name("", true, false) == "bench_m2_check" and BenchScript.resolve_out_name("", false, true) == "bench_m2_check",
		"agent checks (quick or headless) write bench_m2_check")
	check(BenchScript.resolve_out_name("bench_m2", true, true) == "bench_m2_check", "an agent check can't be pointed at the owner's bench_m2 file")
	check(BenchScript.resolve_out_name("", false, false) == "bench_m2", "the owner's windowed run writes bench_m2")
	var ms := PackedFloat32Array()
	for i in 100:
		ms.append(10.0)
	ms[0] = 30.0
	var ok := BenchScript.summarise("a", ms)
	ms[1] = 40.0
	var spike := BenchScript.summarise("b", ms)
	for i in 10:
		ms[10 + i] = 20.0
	var slow := BenchScript.summarise("c", ms)
	check(ok.pass and near(ok.ms_p95, 10.0) and near(ok.ms_max, 30.0) and ok.over_33 == 0, "p95 10 ms, worst 30 ms: passes")
	check(not spike.pass and spike.over_33 == 1, "one frame over 33 ms fails")
	check(not slow.pass and slow.ms_p95 > 16.6, "a 95th percentile over 16.6 ms fails (%.1f)" % slow.ms_p95)
	Tuning.whiteout = false
	var bench: Node = BenchScript.new()
	bench.read_args = false
	bench.quit_when_done = false
	bench.set_quick()
	bench.leg = 6.0
	add_child(bench)
	var done := [false]
	bench.finished.connect(func() -> void: done[0] = true)
	for i in 3000:
		await frames(1)
		if done[0]:
			break
	check(done[0], "the bench finished")
	if not done[0]:
		return
	var sq: Square = bench.square
	check(bench.out_name == "bench_m2_check" and bench.txt_path == "user://bench_m2_check.txt" and FileAccess.file_exists(bench.txt_path),
		"it wrote its summary to %s" % bench.txt_path)
	check(sq.night_look and sq.look != null and sq.look.env.volumetric_fog_enabled and sq.look.env.glow_enabled and sq.look.snow_fine.emitting,
		"with the full night look on (fog, bloom, snow)")
	check(not sq.save_enabled and not sq.load_on_start, "and the save untouched")
	var legs: Array = bench.results.map(func(r: Dictionary) -> String: return r.leg)
	check(legs == ["night (out)", "Whiteout (back)", "whole run"] and (bench.results[0].frames as int) > 100 and (bench.results[1].frames as int) > 100,
		"two timed legs, night and the Whiteout, and the whole run (%s frames)" % [str(bench.results.map(func(r: Dictionary) -> int: return r.frames))])
	check(bench.reached.has("out") and bench.reached.has("back"), "both legs walked (%s)" % str(bench.reached))
	check(sq.projectiles.fired > 0 and sq.player.skills.channel_ticks >= 0 and sq.feedback.decals_placed > 0,
		"the hero fought on the way (%d bolts, %d blood decals)" % [sq.projectiles.fired, sq.feedback.decals_placed])
	check(not Tuning.whiteout, "the Whiteout is off again at the end")
	check(bench.summary_text.contains("Pass rule") and bench.summary_text.contains("16.6 ms"), "the summary states the pass rule and the verdict")
	for p in ["user://bench_m2_check.txt", "user://bench_m2_check.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	bench.queue_free()
	await frames(2)
